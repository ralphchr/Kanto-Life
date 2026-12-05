#ifndef KANTO_BIND_PATINTERO_SESSION_H
#define KANTO_BIND_PATINTERO_SESSION_H

#include <godot_cpp/classes/ref.hpp>
#include <godot_cpp/classes/ref_counted.hpp>
#include <godot_cpp/variant/array.hpp>
#include <godot_cpp/variant/dictionary.hpp>
#include <godot_cpp/variant/string.hpp>
#include <godot_cpp/variant/string_name.hpp>

#include "../rules/patintero_rules.h"
#include "kanto_game_state.h"

namespace godot {

// Godot-facing wrapper around C++ PatinteroRules.
// Supports both standalone fake state (Gate 3) and shared KantoGameState (Gate 4).
class PatinteroSession : public RefCounted {
    GDCLASS(PatinteroSession, RefCounted);

protected:
    static void _bind_methods();

public:
    PatinteroSession();

    void setup_fake_session(bool p_ice_candy_buff, int p_fake_wins_today);
    void setup_from_game_state(const Ref<KantoGameState>& p_game_state);

    Dictionary get_court_config() const;
    Array get_defender_choices() const;
    Dictionary get_reward_info() const;

    // Starts a match, consuming the Ice Candy buff if active.
    // p_defender_index: 0=Back(row 3), 1=Mid(row 6), 2=Front(row 9), 3=Center(col 3).
    Dictionary start_match(bool p_is_attacker, int p_defender_index);

    // Advances one 150 ms tick. p_input_dir: 0=None, 1=Up, 2=Down, 3=Left, 4=Right.
    Dictionary step_tick(int p_input_dir);

    Dictionary get_snapshot() const;

private:
    kanto::PatinteroRules rules_;
    Ref<KantoGameState> game_state_;

    // Standalone (Gate 3) fake state used when game_state_ is null.
    bool fake_ice_candy_ = false;
    int fake_wins_today_ = 0;
    int fake_pesos_ = 50;

    // Session payout tracking (used until GameState exposes patintero_wins_left()).
    int integrated_session_paid_wins_ = 0;
    bool payout_applied_ = false;
    int last_paid_pesos_ = 0;
    String last_result_text_;

    bool consume_ice_candy_buff();
    bool has_ice_candy_ready() const;
    bool can_pay_today() const;
    int current_wins_left() const;
    int current_pesos() const;
    void apply_match_payout();

    Dictionary build_snapshot(const kanto::PatinteroTickEvents* events) const;
    static StringName dir_to_facing(kanto::PatinteroDir dir);
    static StringName anim_to_state(kanto::PatinteroAnimState anim);
};

}  // namespace godot

#endif  // KANTO_BIND_PATINTERO_SESSION_H
