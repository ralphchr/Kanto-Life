#include "patintero_session.h"

#include <godot_cpp/core/class_db.hpp>

namespace godot {

void PatinteroSession::_bind_methods() {
    ClassDB::bind_method(
        D_METHOD("setup_fake_session", "ice_candy_buff", "fake_wins_today"),
        &PatinteroSession::setup_fake_session);
    ClassDB::bind_method(
        D_METHOD("setup_from_game_state", "game_state"),
        &PatinteroSession::setup_from_game_state);
    ClassDB::bind_method(D_METHOD("get_court_config"),
                         &PatinteroSession::get_court_config);
    ClassDB::bind_method(D_METHOD("get_defender_choices"),
                         &PatinteroSession::get_defender_choices);
    ClassDB::bind_method(D_METHOD("get_reward_info"),
                         &PatinteroSession::get_reward_info);
    ClassDB::bind_method(
        D_METHOD("start_match", "is_attacker", "defender_index"),
        &PatinteroSession::start_match);
    ClassDB::bind_method(D_METHOD("step_tick", "input_dir"),
                         &PatinteroSession::step_tick);
    ClassDB::bind_method(D_METHOD("get_snapshot"),
                         &PatinteroSession::get_snapshot);
}

PatinteroSession::PatinteroSession() {
    setup_fake_session(false, 0);
}

void PatinteroSession::setup_fake_session(bool p_ice_candy_buff, int p_fake_wins_today) {
    game_state_.unref();
    fake_ice_candy_ = p_ice_candy_buff;
    if (p_fake_wins_today < 0) {
        p_fake_wins_today = 0;
    } else if (p_fake_wins_today > 3) {
        p_fake_wins_today = 3;
    }
    fake_wins_today_ = p_fake_wins_today;
    fake_pesos_ = 50;
    integrated_session_paid_wins_ = 0;
    payout_applied_ = false;
    last_paid_pesos_ = 0;
    last_result_text_ = "";
}

void PatinteroSession::setup_from_game_state(const Ref<KantoGameState>& p_game_state) {
    if (p_game_state.is_null()) {
        setup_fake_session(false, 0);
        return;
    }
    game_state_ = p_game_state;
    integrated_session_paid_wins_ = 0;
    payout_applied_ = false;
    last_paid_pesos_ = 0;
    last_result_text_ = "";
}

Dictionary PatinteroSession::get_court_config() const {
    Array line_rows;
    for (int i = 0; i < kanto::kPatinteroLineCount; ++i) {
        line_rows.append(kanto::kPatinteroLineRows[i]);
    }
    Dictionary d;
    d["cols"] = kanto::kPatinteroCols;
    d["rows"] = kanto::kPatinteroRows;
    d["line_rows"] = line_rows;
    d["center_col"] = kanto::kPatinteroCenterCol;
    d["tick_ms"] = kanto::kPatinteroTickMs;
    d["reward_pesos"] = kanto::kPatinteroRewardPesos;
    return d;
}

Array PatinteroSession::get_defender_choices() const {
    struct ChoiceSpec {
        int index;
        int id;
        const char* title;
        const char* description;
    };
    static const ChoiceSpec kChoices[kanto::kPatinteroDefenderCount] = {
        {3, 14, "Center Line (Patotot, Col 3)",
         "Patrols up and down col 3 (rows 1-11) to tag runners crossing the center."},
        {2, 13, "Front Line (Row 9)",
         "Guards the first chalk line right above the attackers' start zone."},
        {1, 12, "Mid Line (Row 6)",
         "Holds the middle line and intercepts runners who slip past the front."},
        {0, 11, "Back Line (Row 3)",
         "Guards the last chalk line right before the finish zone (row 0)."},
    };

    Array list;
    for (int i = 0; i < kanto::kPatinteroDefenderCount; ++i) {
        Dictionary item;
        item["index"] = kChoices[i].index;
        item["id"] = kChoices[i].id;
        item["title"] = String(kChoices[i].title);
        item["description"] = String(kChoices[i].description);
        list.append(item);
    }
    return list;
}

Dictionary PatinteroSession::get_reward_info() const {
    Dictionary d;
    d["reward_pesos"] = kanto::kPatinteroRewardPesos;
    d["wins_left"] = current_wins_left();
    d["can_pay"] = can_pay_today();
    d["ice_candy_ready"] = has_ice_candy_ready();
    d["pesos"] = current_pesos();
    return d;
}

Dictionary PatinteroSession::start_match(bool p_is_attacker, int p_defender_index) {
    bool ice_candy = consume_ice_candy_buff();
    kanto::PatinteroRole role = p_is_attacker ? kanto::PatinteroRole::Attacker
                                              : kanto::PatinteroRole::Defender;
    rules_.reset(role, ice_candy, p_defender_index);
    payout_applied_ = false;
    last_paid_pesos_ = 0;
    last_result_text_ = "";
    return build_snapshot(nullptr);
}

Dictionary PatinteroSession::step_tick(int p_input_dir) {
    kanto::PatinteroDir dir = kanto::PatinteroDir::None;
    if (p_input_dir >= 0 && p_input_dir <= 4) {
        dir = static_cast<kanto::PatinteroDir>(p_input_dir);
    }

    kanto::PatinteroTickEvents events = rules_.step_tick(dir);
    if (rules_.is_over() && !payout_applied_) {
        apply_match_payout();
    }
    return build_snapshot(&events);
}

Dictionary PatinteroSession::get_snapshot() const {
    return build_snapshot(nullptr);
}

bool PatinteroSession::consume_ice_candy_buff() {
    if (game_state_.is_valid()) {
        kanto::GameState& gs = game_state_->raw();
        bool active = gs.buff_active(kanto::Buff::IceCandy);
        if (active) {
            gs.set_buff(kanto::Buff::IceCandy, false);
        }
        return active;
    }
    bool active = fake_ice_candy_;
    fake_ice_candy_ = false;
    return active;
}

bool PatinteroSession::has_ice_candy_ready() const {
    if (game_state_.is_valid()) {
        return game_state_->raw().buff_active(kanto::Buff::IceCandy);
    }
    return fake_ice_candy_;
}

bool PatinteroSession::can_pay_today() const {
    if (game_state_.is_valid()) {
        return game_state_->raw().can_pay_patintero();
    }
    return fake_wins_today_ < 3;
}

int PatinteroSession::current_wins_left() const {
    if (game_state_.is_valid()) {
        if (!game_state_->raw().can_pay_patintero()) {
            return 0;
        }
        // Once Member A adds GameState::patintero_wins_left(), return that directly.
        int est = 3 - integrated_session_paid_wins_;
        return est > 0 ? est : 1;
    }
    int left = 3 - fake_wins_today_;
    return left > 0 ? left : 0;
}

int PatinteroSession::current_pesos() const {
    if (game_state_.is_valid()) {
        return game_state_->raw().pesos();
    }
    return fake_pesos_;
}

void PatinteroSession::apply_match_payout() {
    payout_applied_ = true;
    last_paid_pesos_ = 0;

    if (rules_.player_won()) {
        if (game_state_.is_valid()) {
            kanto::GameState& gs = game_state_->raw();
            if (gs.can_pay_patintero()) {
                gs.earn(kanto::kPatinteroRewardPesos);
                gs.record_patintero_win();
                ++integrated_session_paid_wins_;
                last_paid_pesos_ = kanto::kPatinteroRewardPesos;
                last_result_text_ = String::utf8("You won! +\xE2\x82\xB1" "20");
            } else {
                last_result_text_ = String("Pagod na kami, bukas ulit!");
            }
        } else {
            if (fake_wins_today_ < 3) {
                fake_pesos_ += kanto::kPatinteroRewardPesos;
                ++fake_wins_today_;
                last_paid_pesos_ = kanto::kPatinteroRewardPesos;
                last_result_text_ = String::utf8("You won! +\xE2\x82\xB1" "20");
            } else {
                last_result_text_ = String("Pagod na kami, bukas ulit!");
            }
        }
    } else {
        if (rules_.remaining_seconds() == 0 &&
            rules_.player_role() == kanto::PatinteroRole::Attacker) {
            last_result_text_ = String("Time's up! Try again.");
        } else {
            last_result_text_ = String("You lost! Try again.");
        }
    }
}

Dictionary PatinteroSession::build_snapshot(const kanto::PatinteroTickEvents* events) const {
    Array actors;

    for (int i = 0; i < kanto::kPatinteroAttackerCount; ++i) {
        const kanto::PatinteroAttacker& att = rules_.attacker(i);
        Dictionary a;
        a["id"] = att.id;
        a["team"] = StringName("attacker");
        a["col"] = att.col;
        a["row"] = att.row;
        a["facing"] = dir_to_facing(att.facing);
        a["state"] = anim_to_state(att.anim);
        a["alive"] = att.alive;
        actors.append(a);
    }

    for (int j = 0; j < kanto::kPatinteroDefenderCount; ++j) {
        const kanto::PatinteroDefender& def = rules_.defender(j);
        Dictionary d;
        d["id"] = def.id;
        d["team"] = StringName("defender");
        d["col"] = def.col;
        d["row"] = def.row;
        d["facing"] = dir_to_facing(def.facing);
        d["state"] = anim_to_state(def.anim);
        d["alive"] = true;
        actors.append(d);
    }

    Dictionary ev_dict;
    Array tags;
    Array dusts;
    if (events != nullptr) {
        ev_dict["any_moved"] = events->any_moved;
        ev_dict["any_crossed_line"] = events->any_crossed_line;
        ev_dict["any_reached_top"] = events->any_reached_top;
        ev_dict["match_ended"] = events->match_ended_this_tick;
        for (int i = 0; i < events->tagged_count; ++i) {
            Dictionary p;
            p["row"] = events->tagged_rows[i];
            p["col"] = events->tagged_cols[i];
            tags.append(p);
        }
        for (int i = 0; i < events->dust_count; ++i) {
            Dictionary p;
            p["row"] = events->dust_rows[i];
            p["col"] = events->dust_cols[i];
            dusts.append(p);
        }
    } else {
        ev_dict["any_moved"] = false;
        ev_dict["any_crossed_line"] = false;
        ev_dict["any_reached_top"] = false;
        ev_dict["match_ended"] = false;
    }
    ev_dict["tags"] = tags;
    ev_dict["dusts"] = dusts;

    Dictionary snap;
    snap["actors"] = actors;
    snap["events"] = ev_dict;
    snap["my_player_id"] = rules_.controlled_actor_id();
    snap["remaining_seconds"] = rules_.remaining_seconds();
    snap["alive"] = rules_.alive_attacker_count();
    snap["tagged"] = rules_.tagged_attacker_count();
    snap["lines_crossed"] = rules_.lines_crossed_pips();
    snap["lines_total"] = kanto::kPatinteroLineCount;
    snap["is_over"] = rules_.is_over();
    snap["player_won"] = rules_.player_won();
    snap["reward_text"] = last_result_text_;
    snap["paid_pesos"] = last_paid_pesos_;
    snap["reward_pesos"] = kanto::kPatinteroRewardPesos;
    snap["wins_left"] = current_wins_left();
    snap["ice_candy_active"] = rules_.ice_candy_active();
    snap["pesos"] = current_pesos();
    return snap;
}

StringName PatinteroSession::dir_to_facing(kanto::PatinteroDir dir) {
    switch (dir) {
        case kanto::PatinteroDir::Up:
            return StringName("up");
        case kanto::PatinteroDir::Down:
            return StringName("down");
        case kanto::PatinteroDir::Left:
            return StringName("left");
        case kanto::PatinteroDir::Right:
            return StringName("right");
        case kanto::PatinteroDir::None:
        default:
            return StringName("down");
    }
}

StringName PatinteroSession::anim_to_state(kanto::PatinteroAnimState anim) {
    switch (anim) {
        case kanto::PatinteroAnimState::Walk:
            return StringName("walk");
        case kanto::PatinteroAnimState::Crossing:
            return StringName("crossing");
        case kanto::PatinteroAnimState::Tagged:
            return StringName("tagged");
        case kanto::PatinteroAnimState::Cheer:
            return StringName("cheer");
        case kanto::PatinteroAnimState::Idle:
        default:
            return StringName("idle");
    }
}

}  // namespace godot
