#ifndef KANTO_RULES_GAME_STATE_H
#define KANTO_RULES_GAME_STATE_H

#include "../adt/vector.h"
#include "pogs_album.h"
#include "pogs_opponents.h"

#include <string>

namespace kanto {

enum class Buff {
    IceCandy = 0,
    Softdrinks = 1,
};

struct ItemEntry {
    std::string id;
    int qty = 0;
};

int minutes_for_hits(int hits);
bool npc_available(const std::string& id, int minute_of_day);
bool any_activity_available(int minute_of_day);
std::string npc_closed_hint(const std::string& spot_id, int minute_of_day);

// Shared game state read and written by all activities (BRIEF §4–6, TEAM.md).
class GameState {
public:
    GameState();

    // Wallet (starts at P50)
    int pesos() const;
    bool spend(int amount);  // false if not enough, nothing changes
    void earn(int amount);

    // Inventory
    int item_count(const std::string& item_id) const;
    void add_item(const std::string& item_id, int qty);
    bool use_item(const std::string& item_id);  // false if none

    // Playing bag & Pog album (AVL)
    Vector<int>& bag();
    const Vector<int>& bag() const;
    void add_pog(int design_id);       // also stamps the album
    bool remove_pog(int design_id);    // never un-stamps the album
    bool album_has(int design_id) const;
    int album_count() const;
    const PogAlbum& album() const;

    // NPC persistent pog collections & Pogs betting history
    Vector<int>& opponent_bag(OpponentId id);
    const Vector<int>& opponent_bag(OpponentId id) const;
    Vector<int>& betting_history();
    const Vector<int>& betting_history() const;
    void record_bet(int stake_n);

    // Clock & daily state (10 real minutes = 1 day, 9:00 AM to 10:00 PM)
    static constexpr int kDayStartMinutes = 9 * 60;   // 9:00 AM
    static constexpr int kDayEndMinutes = 22 * 60;    // 10:00 PM
    static constexpr float kStartOfDay = 0.0f;        // 9:00 AM

    int day() const;
    float time_of_day() const;         // 0..1, 9:00 AM -> 10:00 PM
    int minute_of_day() const;         // 540..1320 (minutes since midnight)
    void advance_time(float dt_seconds);
    void apply_activity_time(int minutes);
    void set_minute_of_day(int minute);  // debug/test helper clamped to day range
    bool is_night() const;
    bool curfew_reached() const;
    bool consume_curfew_reached();
    void sleep_to_dawn();

    bool can_pay_patintero() const;    // fewer than 3 paid wins today
    void record_patintero_win();

    // Active buffs
    bool buff_active(Buff b) const;
    void set_buff(Buff b, bool on);

private:
    int pesos_ = 50;
    Vector<ItemEntry> items_;
    Vector<int> bag_;
    PogAlbum album_;

    Vector<int> opponent_bags_[kOpponentCount];
    Vector<int> betting_history_;

    int day_ = 1;
    float time_of_day_ = kStartOfDay;
    bool curfew_triggered_today_ = false;
    bool curfew_pending_ = false;
    int patintero_wins_today_ = 0;

    void check_curfew();
    bool buffs_[2]{false, false};
};

}  // namespace kanto

#endif  // KANTO_RULES_GAME_STATE_H
