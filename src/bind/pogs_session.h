#ifndef KANTO_BIND_POGS_SESSION_H
#define KANTO_BIND_POGS_SESSION_H

#include <godot_cpp/classes/ref.hpp>
#include <godot_cpp/classes/ref_counted.hpp>
#include <godot_cpp/variant/dictionary.hpp>
#include <godot_cpp/variant/packed_int32_array.hpp>

#include "../rules/pogs_album.h"
#include "../rules/pogs_rules.h"
#include "kanto_game_state.h"

#include <random>

namespace godot {

// Godot-facing wrapper around C++ PogsMatchState and rules.
// Supports both standalone fake state (Gate 3) and shared KantoGameState (Gate 4).
class PogsSession : public RefCounted {
    GDCLASS(PogsSession, RefCounted);

protected:
    static void _bind_methods();

public:
    PogsSession();

    void setup_fake_session(int p_seed, int p_opponent_index,
                            bool p_softdrinks_buff, bool p_has_bigat, bool p_has_gilid);
    void setup_from_game_state(const Ref<KantoGameState>& p_game_state,
                               int p_seed, int p_opponent_index);

    Dictionary get_opponent_info(int p_opponent_index) const;
    Dictionary check_stake(int p_n) const;
    bool start_match(int p_n);
    Dictionary play_bato_bato_pik(int p_player_hand);
    double get_sweet_spot_width() const;
    String get_player_slammer_kind() const;  // "bigat", "gilid" or "default": what the slam animation draws
    Dictionary player_slam(double p_aim_accuracy, double p_power_accuracy);
    Dictionary opponent_slam();
    PackedInt32Array get_stack_ids() const;
    Dictionary get_match_summary() const;
    Dictionary get_design_info(int p_design_id) const;
    // Leaving mid-match: gives every staked pog back to its owner and restores an unused Softdrinks buff.
    void abandon_match();

private:
    std::mt19937 rng_;
    kanto::OpponentId opponent_id_;
    kanto::PogsMatchState state_;
    kanto::PogsTuning tuning_;
    // The pogs taken from each bag at start_match, kept so abandon_match can return them.
    int stake_player_[kanto::kMaxMatchStack]{};
    int stake_opponent_[kanto::kMaxMatchStack]{};
    int stake_count_ = 0;

    Ref<KantoGameState> game_state_;

    // Standalone (Gate 3) fake bags used when game_state_ is null.
    int fake_player_bag_[64]{};
    int fake_player_bag_count_ = 0;
    int fake_opponent_bag_[64]{};
    int fake_opponent_bag_count_ = 0;

    int current_player_bag_count() const;
    int current_opponent_bag_count() const;
    int pop_player_pog();
    int pop_opponent_pog();
    void push_player_pog(int design_id);
    void push_opponent_pog(int design_id);

    Dictionary outcome_to_dict(const kanto::SlamOutcome& out) const;
    void finish_match_payout();
};

}  // namespace godot

#endif  // KANTO_BIND_POGS_SESSION_H
