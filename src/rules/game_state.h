#ifndef KANTO_RULES_GAME_STATE_H
#define KANTO_RULES_GAME_STATE_H

#include "../adt/vector.h"
#include "../adt/hash_table.h"
#include "pogs_album.h"
#include "event_scheduler.h"
#include "save_state.h"
#include "bunot_board.h"
#include "pogs_opponents.h"

#include <string>

namespace kanto {

enum class Buff {
    IceCandy = 0,
    Softdrinks = 1,
};

struct DayWeather {
    bool has_rain = false;
    int start_minute = 0;
    int end_minute = 0;
};

// Calendar: day 1 is December 18 and each day adds one. It stops at December 31 (no new year).
constexpr int kFirstDecemberDate = 18;
constexpr int kLastDecemberDate = 31;
constexpr int kDeadlineDate = 25;  // the album must be complete before this date (BRIEF section 4)
int december_date_for_day(int day);           // 18..31
std::string date_label_for_day(int day);      // "Dec 18" .. "Dec 31"

DayWeather weather_for_day(int day);
bool is_raining_at(int day, int minute_of_day);
float rain_amount_at(int day, int minute_of_day);
float overcast_amount_at(int day, int minute_of_day);

int minutes_for_hits(int hits);
bool npc_available(const std::string& id, int minute_of_day);
bool any_activity_available(int minute_of_day);
std::string npc_closed_hint(const std::string& spot_id, int minute_of_day);

// Shared game state read and written by all activities (docs/BRIEF.md sections 4 to 6).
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

    // Units the Sari-Sari Store sold today (to the player and to the pila), kept here so a saved game
    // cannot refill the shelf. Cleared at dawn.
    int store_sold_today(const std::string& item_id) const;
    void add_store_sold(const std::string& item_id, int qty);

    // Playing bag & Pog album (AVL)
    Vector<int>& bag();
    const Vector<int>& bag() const;
    void add_pog(int design_id);       // also stamps the album
    bool remove_pog(int design_id);    // never un-stamps the album
    bool album_has(int design_id) const;
    // O(n) for a bag of n pogs: copies held; at least 1 once the album has it, so it never shows as new again.
    int owned_copies(int design_id) const;
    int album_count() const;
    const PogAlbum& album() const;

    // NPC persistent pog collections & Pogs betting history
    Vector<int>& opponent_bag(OpponentId id);
    const Vector<int>& opponent_bag(OpponentId id) const;
    Vector<int>& betting_history();
    const Vector<int>& betting_history() const;
    void record_bet(int stake_n);

    // Clock & daily state (10 real minutes = 1 playable day 9:00 AM -> 10:00 PM; time_of_day is 24h 0..1)
    static constexpr int kMinutesPerDay = 24 * 60;    // 1440
    static constexpr int kDayStartMinutes = 9 * 60;   // 9:00 AM (540)
    static constexpr int kDayEndMinutes = 22 * 60;    // 10:00 PM (1320)
    static constexpr int kNightStartMinutes = 20 * 60;  // 8:00 PM (1200)
    static constexpr int kNightEndMinutes = 5 * 60;     // 5:00 AM (300)
    static constexpr float kStartOfDay =
        static_cast<float>(kDayStartMinutes) / static_cast<float>(kMinutesPerDay);  // 0.375 (9:00 AM)

    int day() const;
    std::string date_label() const;    // "Dec 18" for day 1, capped at "Dec 31"
    // O(1). True from December 25 on if the album is still incomplete. Derived, so nothing extra is saved.
    bool is_game_over() const;
    // O(1). Days from today to Pasko: 0 on December 25, negative after it.
    int days_to_pasko() const;
    // O(1). The rival hailed as Kanto champion: most pogs; a tie goes to the sharper kid.
    OpponentId champion() const;
    float time_of_day() const;         // 0..1 across 24h (0.0 = 00:00, 0.375 = 9:00, 0.5 = 12:00)
    int minute_of_day() const;         // 0..1439 (minutes since midnight)
    void advance_time(float dt_seconds);
    void apply_activity_time(int minutes);
    void set_minute_of_day(int minute);  // debug/test helper in 0..1439
    bool is_night() const;
    bool is_raining() const;
    float rain_amount() const;
    float overcast_amount() const;
    bool curfew_reached() const;
    bool consume_curfew_reached();
    void sleep_to_dawn();
    void schedule(EventKind kind, double seconds_from_now, int number = 0);
    Vector<Event> drain_events();

    bool can_pay_patintero() const;    // fewer than 3 paid wins today
    int patintero_wins_left() const;   // paid wins still available today (3 at dawn, 0 when tired)
    void record_patintero_win();

    // O(1): shares the current Bunot board across screen visits.
    BunotBoard& bunot_board() { return bunot_board_; }

    SaveData export_state() const;
    bool import_state(const SaveData& data);

    // Active buffs
    bool buff_active(Buff b) const;
    void set_buff(Buff b, bool on);

private:
    BunotBoard bunot_board_;
    int pesos_ = 50;
    HashTable<std::string, int> items_;
    HashTable<std::string, int> store_sold_;
    Vector<int> bag_;
    PogAlbum album_;

    Vector<int> opponent_bags_[kOpponentCount];
    Vector<int> betting_history_;

    int day_ = 1;
    float minute_of_day_ = static_cast<float>(kDayStartMinutes);
    bool curfew_triggered_today_ = false;
    bool curfew_pending_ = false;
    int patintero_wins_today_ = 0;

    EventScheduler scheduler_;
    Vector<Event> pending_events_;
    double elapsed_seconds_ = 0.0;
    void begin_day();
    void advance_clock(double seconds);
    void check_curfew();
    bool buffs_[2]{false, false};
};

}  // namespace kanto

#endif  // KANTO_RULES_GAME_STATE_H
