#include "pogs_rules.h"

#include <cassert>

namespace kanto {

namespace {

double clamp_d(double v, double lo, double hi) {
    if (v < lo) return lo;
    if (v > hi) return hi;
    return v;
}

double max_d(double a, double b) {
    return a > b ? a : b;
}

}  // namespace

bool stake_ok(int n, const OpponentProfile& opp, int player_bag_count,
              int opp_bag_count, std::string& out_reason) {
    if (opp_bag_count < opp.min_stake) {
        out_reason = opp.refusal_broke;
        return false;
    }
    if (n <= 0) {
        out_reason = "Pick at least 1 pog to stake.";
        return false;
    }
    if (n > player_bag_count) {
        out_reason = "You don't have enough pogs.";
        return false;
    }
    if (n < opp.min_stake) {
        out_reason = opp.refusal_too_small;
        return false;
    }
    if (n > opp.max_stake) {
        out_reason = opp.refusal_too_big;
        return false;
    }
    if (n > opp_bag_count) {
        out_reason = "Opponent doesn't have enough pogs for that stake.";
        return false;
    }
    out_reason.clear();
    return true;
}

int bato_bato_pik(Hand a, Hand b) {
    if (a == b) {
        return 0;
    }
    if ((a == Hand::Bato && b == Hand::Gunting) ||
        (a == Hand::Gunting && b == Hand::Papel) ||
        (a == Hand::Papel && b == Hand::Bato)) {
        return 1;
    }
    return -1;
}

Stack<int> build_stack(const int* player_pogs, int player_count,
                       const int* opponent_pogs, int opponent_count,
                       std::mt19937& rng) {
    int total = player_count + opponent_count;
    assert(total >= 0 && total <= kMaxMatchStack);

    int buf[kMaxMatchStack]{};
    for (int i = 0; i < player_count; ++i) {
        buf[i] = player_pogs[i];
    }
    for (int i = 0; i < opponent_count; ++i) {
        buf[player_count + i] = opponent_pogs[i];
    }

    // Fisher-Yates shuffle.
    for (int i = total - 1; i > 0; --i) {
        std::uniform_int_distribution<int> dist(0, i);
        int j = dist(rng);
        int tmp = buf[i];
        buf[i] = buf[j];
        buf[j] = tmp;
    }

    // Push from bottom to top so buf[0] sits at the top of the Stack.
    Stack<int> stack;
    for (int i = total - 1; i >= 0; --i) {
        stack.push(buf[i]);
    }
    return stack;
}

double flip_probability(double aim_accuracy, double power_accuracy,
                        const SlammerStats& slammer, int depth,
                        const PogsTuning& tuning) {
    double aim = clamp_d(aim_accuracy, 0.0, 1.0);
    double power = clamp_d(power_accuracy, 0.0, 1.0);
    double skill = aim * power;
    double slammer_bonus = slammer.bigat * tuning.bigat_strength -
                           slammer.gilid * tuning.gilid_penalty;
    double depth_fraction = static_cast<double>(depth) /
                            static_cast<double>(tuning.top_bonus_depth);
    double top = tuning.top_bonus * max_d(0.0, 1.0 - depth_fraction);
    double p = tuning.base_p + skill * tuning.skill_weight + slammer_bonus + top;
    return clamp_d(p, tuning.min_p, tuning.max_p);
}

double sweet_spot_width(const SlammerStats& slammer, bool softdrinks_buff,
                        const PogsTuning& tuning) {
    double scale = 1.0 + slammer.gilid * tuning.gilid_widen -
                   slammer.bigat * tuning.bigat_narrow;
    double width = tuning.sweet_spot_base_width * scale;
    if (softdrinks_buff) {
        width *= tuning.softdrinks_multiplier;
    }
    return clamp_d(width, 0.01, 1.0);
}

SlamAttempt sample_ai_attempt(const OpponentProfile& opp, std::mt19937& rng) {
    std::normal_distribution<double> dist(opp.accuracy_mean, opp.accuracy_spread);
    SlamAttempt attempt;
    attempt.aim_accuracy = clamp_d(dist(rng), 0.0, 1.0);
    attempt.power_accuracy = clamp_d(dist(rng), 0.0, 1.0);
    return attempt;
}

SlamOutcome resolve_slam(PogsMatchState& state, const SlamAttempt& attempt,
                         std::mt19937& rng, const PogsTuning& tuning) {
    SlamOutcome outcome;
    outcome.slammer_side = state.turn;
    outcome.attempt = attempt;
    outcome.total_before = state.stack.size();
    if (state.stack.empty()) return outcome;  // the match is over: no slam, no turn change

    const SlammerStats& slammer = state.active_slammer();
    std::uniform_real_distribution<double> roll_dist(0.0, 1.0);

    // Pop every pog top-down (depth = 0, 1, ...) and roll.
    // Face-down survivors are pushed onto a temporary stack so we can restore
    // their original top-to-bottom order when pushing back.
    Stack<int> survivors_reversed;
    int depth = 0;
    while (!state.stack.empty()) {
        int pog_id = state.stack.pop();
        double p = flip_probability(attempt.aim_accuracy, attempt.power_accuracy,
                                    slammer, depth, tuning);
        if (roll_dist(rng) < p) {
            outcome.flipped_ids[outcome.flipped_count++] = pog_id;
            if (state.turn == MatchSide::Player) {
                state.player_won[state.player_won_count++] = pog_id;
            } else {
                state.opponent_won[state.opponent_won_count++] = pog_id;
            }
        } else {
            outcome.remaining_ids[outcome.remaining_count++] = pog_id;
            survivors_reversed.push(pog_id);
        }
        ++depth;
    }

    // Restack survivors in original top-to-bottom order.
    while (!survivors_reversed.empty()) {
        state.stack.push(survivors_reversed.pop());
    }

    ++state.slam_count;
    state.turn = (state.turn == MatchSide::Player) ? MatchSide::Opponent
                                                   : MatchSide::Player;
    return outcome;
}

}  // namespace kanto
