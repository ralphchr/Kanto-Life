#ifndef KANTO_RULES_POGS_RULES_H
#define KANTO_RULES_POGS_RULES_H

#include "../adt/stack.h"
#include "pogs_opponents.h"

#include <random>
#include <string>

namespace kanto {

constexpr int kMaxMatchStack = 16;  // max stake is 5 per side -> 10 pogs

enum class Hand {
    Bato = 0,
    Gunting = 1,
    Papel = 2,
};

enum class MatchSide {
    Player = 0,
    Opponent = 1,
};

struct PogsTuning {
    double base_p = 0.10;
    double skill_weight = 0.45;
    double min_p = 0.05;
    double max_p = 0.85;
    double top_bonus = 0.15;
    int top_bonus_depth = 3;

    double bigat_strength = 0.10;
    double gilid_penalty = 0.05;
    double sweet_spot_base_width = 0.20;
    double bigat_narrow = 0.40;
    double gilid_widen = 0.60;
    double softdrinks_multiplier = 1.50;

    double aim_drift_speed = 1.0;
    double power_meter_speed = 1.2;
};

struct SlamAttempt {
    double aim_accuracy = 0.0;    // 0..1
    double power_accuracy = 0.0;  // 0..1
};

struct SlamOutcome {
    MatchSide slammer_side = MatchSide::Player;
    SlamAttempt attempt;
    int total_before = 0;
    int flipped_ids[kMaxMatchStack]{};
    int flipped_count = 0;
    int remaining_ids[kMaxMatchStack]{};
    int remaining_count = 0;
};

struct PogsMatchState {
    Stack<int> stack;
    MatchSide turn = MatchSide::Player;
    SlammerStats player_slammer{};
    SlammerStats opponent_slammer{};
    bool softdrinks_buff = false;
    int slam_count = 0;

    int player_won[kMaxMatchStack]{};
    int player_won_count = 0;
    int opponent_won[kMaxMatchStack]{};
    int opponent_won_count = 0;

    bool is_over() const {
        return stack.empty();
    }

    const SlammerStats& active_slammer() const {
        return turn == MatchSide::Player ? player_slammer : opponent_slammer;
    }
};

// Validates whether a stake of n pogs per side is accepted by the opponent.
bool stake_ok(int n, const OpponentProfile& opp, int player_bag_count,
              int opp_bag_count, std::string& out_reason);

// Returns 1 if a beats b, -1 if b beats a, 0 on a tie (replay).
int bato_bato_pik(Hand a, Hand b);

// Shuffles both sides' pogs with Fisher-Yates (seeded RNG) and pushes them onto a Stack
// so that shuffled index 0 is on top of the stack.
Stack<int> build_stack(const int* player_pogs, int player_count,
                       const int* opponent_pogs, int opponent_count,
                       std::mt19937& rng);

// Computes the probability (clamped to min_p..max_p) that a pog at `depth` from top flips.
double flip_probability(double aim_accuracy, double power_accuracy,
                        const SlammerStats& slammer, int depth,
                        const PogsTuning& tuning = PogsTuning{});

// Computes the power-meter sweet spot width (0.01..1.0) for a slammer and optional buff.
double sweet_spot_width(const SlammerStats& slammer, bool softdrinks_buff,
                        const PogsTuning& tuning = PogsTuning{});

// Samples an AI slam attempt from the opponent's accuracy mean and spread.
SlamAttempt sample_ai_attempt(const OpponentProfile& opp, std::mt19937& rng);

// Executes one slam using pop-roll-restack on state.stack.
// Survivors are pushed back in their original top-to-bottom order.
SlamOutcome resolve_slam(PogsMatchState& state, const SlamAttempt& attempt,
                         std::mt19937& rng,
                         const PogsTuning& tuning = PogsTuning{});

}  // namespace kanto

#endif  // KANTO_RULES_POGS_RULES_H
