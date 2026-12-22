#include "pogs_session.h"

#include <godot_cpp/core/class_db.hpp>

#include "../rules/pogs_catalogue.h"

namespace godot {

void PogsSession::_bind_methods() {
    ClassDB::bind_method(
        D_METHOD("setup_fake_session", "seed", "opponent_index",
                 "softdrinks_buff", "has_bigat", "has_gilid"),
        &PogsSession::setup_fake_session);
    ClassDB::bind_method(
        D_METHOD("setup_from_game_state", "game_state", "seed", "opponent_index"),
        &PogsSession::setup_from_game_state);
    ClassDB::bind_method(D_METHOD("get_opponent_info", "opponent_index"),
                         &PogsSession::get_opponent_info);
    ClassDB::bind_method(D_METHOD("check_stake", "n"), &PogsSession::check_stake);
    ClassDB::bind_method(D_METHOD("start_match", "n"), &PogsSession::start_match);
    ClassDB::bind_method(D_METHOD("abandon_match"), &PogsSession::abandon_match);
    ClassDB::bind_method(D_METHOD("play_bato_bato_pik", "player_hand"),
                         &PogsSession::play_bato_bato_pik);
    ClassDB::bind_method(D_METHOD("get_sweet_spot_width"),
                         &PogsSession::get_sweet_spot_width);
    ClassDB::bind_method(D_METHOD("get_player_slammer_kind"),
                         &PogsSession::get_player_slammer_kind);
    ClassDB::bind_method(D_METHOD("player_slam", "aim_accuracy", "power_accuracy"),
                         &PogsSession::player_slam);
    ClassDB::bind_method(D_METHOD("opponent_slam"), &PogsSession::opponent_slam);
    ClassDB::bind_method(D_METHOD("get_stack_ids"), &PogsSession::get_stack_ids);
    ClassDB::bind_method(D_METHOD("get_match_summary"), &PogsSession::get_match_summary);
    ClassDB::bind_method(D_METHOD("get_design_info", "design_id"),
                         &PogsSession::get_design_info);
}

PogsSession::PogsSession()
    : rng_(2026u), opponent_id_(kanto::OpponentId::Buboy) {
    setup_fake_session(2026, 0, false, false, false);
}

void PogsSession::setup_fake_session(int p_seed, int p_opponent_index,
                                     bool p_softdrinks_buff, bool p_has_bigat,
                                     bool p_has_gilid) {
    game_state_.unref();
    rng_.seed(static_cast<unsigned int>(p_seed));
    if (p_opponent_index < 0 || p_opponent_index >= kanto::kOpponentCount) {
        p_opponent_index = 0;
    }
    opponent_id_ = static_cast<kanto::OpponentId>(p_opponent_index);
    const auto& opp = kanto::get_opponent_profile(opponent_id_);

    static const int kStarterBag[10] = {1, 1, 2, 2, 3, 3, 4, 4, 5, 6};
    fake_player_bag_count_ = 10;
    for (int i = 0; i < fake_player_bag_count_; ++i) {
        fake_player_bag_[i] = kStarterBag[i];
    }

    fake_opponent_bag_count_ = kanto::fill_starting_opponent_collection(
        opponent_id_, fake_opponent_bag_, 64);

    state_ = kanto::PogsMatchState{};
    state_.softdrinks_buff = p_softdrinks_buff;
    state_.player_slammer = kanto::SlammerStats{p_has_bigat ? 1 : 0, p_has_gilid ? 1 : 0};
    state_.opponent_slammer = opp.slammer;
}

void PogsSession::setup_from_game_state(const Ref<KantoGameState>& p_game_state,
                                        int p_seed, int p_opponent_index) {
    if (p_game_state.is_null()) {
        setup_fake_session(p_seed, p_opponent_index, false, false, false);
        return;
    }
    game_state_ = p_game_state;
    rng_.seed(static_cast<unsigned int>(p_seed));
    if (p_opponent_index < 0 || p_opponent_index >= kanto::kOpponentCount) {
        p_opponent_index = 0;
    }
    opponent_id_ = static_cast<kanto::OpponentId>(p_opponent_index);
    const auto& opp = kanto::get_opponent_profile(opponent_id_);

    kanto::GameState& gs = game_state_->raw();
    // Switching rival must not wipe the pogs won in the last match (start_match clears them).
    const kanto::PogsMatchState previous = state_;
    state_ = kanto::PogsMatchState{};
    for (int i = 0; i < previous.player_won_count; ++i) {
        state_.player_won[i] = previous.player_won[i];
    }
    state_.player_won_count = previous.player_won_count;
    for (int i = 0; i < previous.opponent_won_count; ++i) {
        state_.opponent_won[i] = previous.opponent_won[i];
    }
    state_.opponent_won_count = previous.opponent_won_count;
    state_.slam_count = previous.slam_count;  // the hub charges every slam of this visit when it closes
    // The buff is taken out of the game state on the first setup, so switching rival must keep it.
    state_.softdrinks_buff = previous.softdrinks_buff || gs.buff_active(kanto::Buff::Softdrinks);
    if (state_.softdrinks_buff) {
        gs.set_buff(kanto::Buff::Softdrinks, false);  // Consumed at match start.
    }
    state_.player_slammer = kanto::SlammerStats{
        gs.item_count("slammer_bigat") > 0 ? 1 : 0,  // ids the store sells (store_rules.cpp)
        gs.item_count("slammer_gilid") > 0 ? 1 : 0,
    };
    state_.opponent_slammer = opp.slammer;
}

int PogsSession::current_player_bag_count() const {
    if (game_state_.is_valid()) {
        return game_state_->raw().bag().size();
    }
    return fake_player_bag_count_;
}

int PogsSession::current_opponent_bag_count() const {
    if (game_state_.is_valid()) {
        return game_state_->raw().opponent_bag(opponent_id_).size();
    }
    return fake_opponent_bag_count_;
}

int PogsSession::pop_player_pog() {
    if (game_state_.is_valid()) {
        auto& b = game_state_->raw().bag();
        int id = b[b.size() - 1];
        b.pop_back();
        return id;
    }
    return fake_player_bag_[--fake_player_bag_count_];
}

int PogsSession::pop_opponent_pog() {
    if (game_state_.is_valid()) {
        auto& b = game_state_->raw().opponent_bag(opponent_id_);
        int id = b[b.size() - 1];
        b.pop_back();
        return id;
    }
    return fake_opponent_bag_[--fake_opponent_bag_count_];
}

void PogsSession::push_player_pog(int design_id) {
    if (game_state_.is_valid()) {
        game_state_->raw().add_pog(design_id);  // Also stamps AVL album.
        return;
    }
    if (fake_player_bag_count_ < 64) {
        fake_player_bag_[fake_player_bag_count_++] = design_id;
    }
}

void PogsSession::push_opponent_pog(int design_id) {
    if (game_state_.is_valid()) {
        game_state_->raw().opponent_bag(opponent_id_).push_back(design_id);
        return;
    }
    if (fake_opponent_bag_count_ < 64) {
        fake_opponent_bag_[fake_opponent_bag_count_++] = design_id;
    }
}

Dictionary PogsSession::get_opponent_info(int p_opponent_index) const {
    if (p_opponent_index < 0 || p_opponent_index >= kanto::kOpponentCount) {
        p_opponent_index = 0;
    }
    auto opp_id = static_cast<kanto::OpponentId>(p_opponent_index);
    const auto& opp = kanto::get_opponent_profile(opp_id);
    int opp_bag_cnt = game_state_.is_valid()
                          ? game_state_->raw().opponent_bag(opp_id).size()
                          : fake_opponent_bag_count_;
    Dictionary d;
    d["key"] = String(opp.key);
    d["display_name"] = String(opp.display_name);
    d["template"] = String(opp.template_name);
    d["min_stake"] = opp.min_stake;
    d["max_stake"] = opp.max_stake;
    d["challenge_splash"] = String(opp.challenge_splash);
    d["opponent_bag_count"] = opp_bag_cnt;
    d["player_bag_count"] = current_player_bag_count();
    return d;
}

Dictionary PogsSession::check_stake(int p_n) const {
    const auto& opp = kanto::get_opponent_profile(opponent_id_);
    std::string reason;
    bool ok = kanto::stake_ok(p_n, opp, current_player_bag_count(),
                              current_opponent_bag_count(), reason);
    Dictionary d;
    d["ok"] = ok;
    d["reason"] = String(reason.c_str());
    return d;
}

bool PogsSession::start_match(int p_n) {
    const auto& opp = kanto::get_opponent_profile(opponent_id_);
    std::string reason;
    if (!kanto::stake_ok(p_n, opp, current_player_bag_count(),
                         current_opponent_bag_count(), reason)) {
        return false;
    }

    if (game_state_.is_valid()) {
        game_state_->raw().record_bet(p_n);
    }

    int p_stake[kanto::kMaxMatchStack]{};
    int o_stake[kanto::kMaxMatchStack]{};
    for (int i = 0; i < p_n; ++i) {
        p_stake[i] = pop_player_pog();
        o_stake[i] = pop_opponent_pog();
    }

    kanto::SlammerStats p_slammer = state_.player_slammer;
    kanto::SlammerStats o_slammer = state_.opponent_slammer;
    bool buff = state_.softdrinks_buff;
    const int slams = state_.slam_count;  // counted across the whole visit

    for (int i = 0; i < p_n; ++i) {
        stake_player_[i] = p_stake[i];
        stake_opponent_[i] = o_stake[i];
    }
    stake_count_ = p_n;

    state_ = kanto::PogsMatchState{};
    state_.player_slammer = p_slammer;
    state_.opponent_slammer = o_slammer;
    state_.softdrinks_buff = buff;
    state_.slam_count = slams;
    state_.stack = kanto::build_stack(p_stake, p_n, o_stake, p_n, rng_);
    return true;
}

Dictionary PogsSession::play_bato_bato_pik(int p_player_hand) {
    if (p_player_hand < 0 || p_player_hand > 2) {
        p_player_hand = 0;
    }
    std::uniform_int_distribution<int> hand_dist(0, 2);
    int opp_hand_idx = hand_dist(rng_);

    auto p_hand = static_cast<kanto::Hand>(p_player_hand);
    auto o_hand = static_cast<kanto::Hand>(opp_hand_idx);
    int result = kanto::bato_bato_pik(p_hand, o_hand);
    if (result == 1) {
        state_.turn = kanto::MatchSide::Player;
    } else if (result == -1) {
        state_.turn = kanto::MatchSide::Opponent;
    }

    Dictionary d;
    d["result"] = result;
    d["player_hand"] = p_player_hand;
    d["opponent_hand"] = opp_hand_idx;
    return d;
}

String PogsSession::get_player_slammer_kind() const {
    if (state_.player_slammer.bigat > 0) return "bigat";
    if (state_.player_slammer.gilid > 0) return "gilid";
    return "default";
}

double PogsSession::get_sweet_spot_width() const {
    return kanto::sweet_spot_width(state_.player_slammer, state_.softdrinks_buff, tuning_);
}

Dictionary PogsSession::player_slam(double p_aim_accuracy, double p_power_accuracy) {
    kanto::SlamAttempt attempt{p_aim_accuracy, p_power_accuracy};
    kanto::SlamOutcome out = kanto::resolve_slam(state_, attempt, rng_, tuning_);
    if (state_.is_over()) {
        finish_match_payout();
    }
    return outcome_to_dict(out);
}

Dictionary PogsSession::opponent_slam() {
    const auto& opp = kanto::get_opponent_profile(opponent_id_);
    kanto::SlamAttempt attempt = kanto::sample_ai_attempt(opp, rng_);
    kanto::SlamOutcome out = kanto::resolve_slam(state_, attempt, rng_, tuning_);
    if (state_.is_over()) {
        finish_match_payout();
    }
    Dictionary d = outcome_to_dict(out);
    d["aim"] = attempt.aim_accuracy;
    d["power"] = attempt.power_accuracy;
    return d;
}

PackedInt32Array PogsSession::get_stack_ids() const {
    PackedInt32Array arr;
    kanto::Stack<int> copy(state_.stack);
    while (!copy.empty()) {
        arr.push_back(copy.pop());
    }
    return arr;
}

Dictionary PogsSession::get_match_summary() const {
    PackedInt32Array p_won;
    for (int i = 0; i < state_.player_won_count; ++i) {
        p_won.push_back(state_.player_won[i]);
    }
    PackedInt32Array o_won;
    for (int i = 0; i < state_.opponent_won_count; ++i) {
        o_won.push_back(state_.opponent_won[i]);
    }
    Dictionary d;
    d["player_won"] = p_won;
    d["opponent_won"] = o_won;
    d["is_over"] = state_.is_over();
    d["turn"] = static_cast<int>(state_.turn);
    d["slam_count"] = state_.slam_count;
    d["player_bag_count"] = current_player_bag_count();
    d["opponent_bag_count"] = current_opponent_bag_count();
    return d;
}

Dictionary PogsSession::get_design_info(int p_design_id) const {
    const auto& info = kanto::get_pog_design(p_design_id);
    Dictionary d;
    d["id"] = info.id;
    d["name"] = String(info.name);
    d["rarity"] = String(kanto::pog_rarity_label(info.rarity));
    d["rarity_index"] = static_cast<int>(info.rarity);
    return d;
}

Dictionary PogsSession::outcome_to_dict(const kanto::SlamOutcome& out) const {
    PackedInt32Array flipped;
    for (int i = 0; i < out.flipped_count; ++i) {
        flipped.push_back(out.flipped_ids[i]);
    }
    Dictionary d;
    d["flipped_ids"] = flipped;
    d["remaining_count"] = out.remaining_count;
    d["is_over"] = state_.is_over();
    d["player_won_count"] = state_.player_won_count;
    d["opponent_won_count"] = state_.opponent_won_count;
    d["next_turn"] = static_cast<int>(state_.turn);
    return d;
}

void PogsSession::abandon_match() {
    bool unused_buff = state_.softdrinks_buff;  // still set means the match never paid out
    if (stake_count_ > 0) {  // a match is running: nobody wins, everyone gets their own pogs back
        for (int i = 0; i < stake_count_; ++i) {
            push_player_pog(stake_player_[i]);
            push_opponent_pog(stake_opponent_[i]);
        }
        stake_count_ = 0;
        const int slams = state_.slam_count;
        state_ = kanto::PogsMatchState{};
        state_.slam_count = slams;  // slams already taken still cost clock time
    }
    if (unused_buff && game_state_.is_valid()) {
        game_state_->raw().set_buff(kanto::Buff::Softdrinks, true);  // consumed at setup, never used
    }
    state_.softdrinks_buff = false;
}

void PogsSession::finish_match_payout() {
    if (stake_count_ == 0) return;  // already paid: a repeated slam call must not copy the winnings
    stake_count_ = 0;
    for (int i = 0; i < state_.player_won_count; ++i) {
        push_player_pog(state_.player_won[i]);
    }
    for (int i = 0; i < state_.opponent_won_count; ++i) {
        push_opponent_pog(state_.opponent_won[i]);
    }
    if (state_.softdrinks_buff && game_state_.is_valid()) {
        // The match is over, so its drink leaves the bag. Another one there counts for the next match.
        game_state_->raw().use_item("softdrinks");
        state_.softdrinks_buff = game_state_->raw().item_count("softdrinks") > 0;
    } else {
        state_.softdrinks_buff = false;
    }
}

}  // namespace godot
