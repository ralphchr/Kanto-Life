#ifndef KANTO_RULES_PATINTERO_RULES_H
#define KANTO_RULES_PATINTERO_RULES_H

#include "../adt/fixed_array.h"
#include <random>

namespace kanto {

class GameState;

constexpr int kPatinteroCols = 7;
constexpr int kPatinteroRows = 13;
constexpr int kPatinteroLineCount = 3;
constexpr int kPatinteroLineRows[kPatinteroLineCount] = {3, 6, 9};
constexpr int kPatinteroCenterCol = 3;
constexpr int kPatinteroCenterMinRow = 1;
constexpr int kPatinteroCenterMaxRow = 11;

constexpr int kPatinteroAttackerCount = 3;
constexpr int kPatinteroDefenderCount = 4;
constexpr int kPatinteroTickMs = 150;
constexpr int kPatinteroDurationMs = 90000;
constexpr int kPatinteroRewardPesos = 20;
constexpr int kPatinteroTagRecoveryMs = 2000;
constexpr int kPatinteroTagRecoveryTicks =
    (kPatinteroTagRecoveryMs + kPatinteroTickMs - 1) / kPatinteroTickMs;  // 14 ticks (2100 ms >= 2000 ms)

// The player's character moves only while a key is held, one tile per 450 ms. A tap moves it a little.
constexpr float kPatinteroPlayerTileSeconds = 0.45f;
constexpr float kPatinteroLinePauseSeconds = kPatinteroTickMs / 1000.0f;  // runners stop on reaching a line

// Computer movement cooldowns (rest ticks after each step; 1 step every rest_ticks + 1 ticks).
constexpr int kAiAttackerRestMinTicks = 2;
constexpr int kAiAttackerRestMaxTicks = 3;
constexpr int kAiDefenderRestMinTicks = 4;
constexpr int kAiDefenderRestMaxTicks = 7;

enum class PatinteroTile {
    Road = 0,
    StartZone,
    FinishZone,
    HorizontalLine,
    CenterLine,
    Intersection,
};

enum class PatinteroDir {
    None = 0,
    Up,         // dr = -1, dc =  0  (screen Right: D)
    Down,       // dr = +1, dc =  0  (screen Left: A)
    Left,       // dr =  0, dc = -1  (screen Up: W)
    Right,      // dr =  0, dc = +1  (screen Down: S)
    UpLeft,     // dr = -1, dc = -1  (screen Top-Right: W+D)
    DownLeft,   // dr = +1, dc = -1  (screen Top-Left: W+A)
    DownRight,  // dr = +1, dc = +1  (screen Bottom-Left: S+A)
    UpRight,    // dr = -1, dc = +1  (screen Bottom-Right: S+D)
};

enum class PatinteroRole {
    Attacker = 0,
    Defender = 1,
    ComputerOnly,  // Rules simulation: neither team has a player-controlled character.
};

enum class PatinteroOutcome {
    Ongoing = 0,
    AttackersWin,
    DefendersWin,
};

enum class PatinteroAnimState {
    Idle = 0,
    Walk,
    Crossing,
    Tagged,
    Cheer,
};

enum class DefenderLineType {
    HorizontalRow = 0,
    CenterColumn = 1,
};

struct PatinteroAttacker {
    int id = 1;
    int row = kPatinteroRows - 1;
    int col = 1;
    PatinteroDir facing = PatinteroDir::Up;
    PatinteroAnimState anim = PatinteroAnimState::Idle;
    bool alive = true;
    bool reached_top = false;
    bool finished = false;
    int pause_ticks = 0;
    int rest_ticks = 0;
    int lines_crossed = 0;
    // The player's runner can stand between tiles: offset from (row, col) in tiles, -0.5 to 0.5.
    // (row, col) is the nearest tile, which every rule uses. Zero for computer runners.
    float row_offset = 0.0f;
    float col_offset = 0.0f;
};

struct PatinteroDefender {
    int id = 11;
    int row = 3;
    int col = 1;
    PatinteroDir facing = PatinteroDir::Down;
    PatinteroAnimState anim = PatinteroAnimState::Idle;
    DefenderLineType line_type = DefenderLineType::HorizontalRow;
    int locked_coord = 3;
    int min_coord = 0;
    int max_coord = kPatinteroCols - 1;
    int rest_ticks = 0;
    int tag_recovery_ticks = 0;
    float row_offset = 0.0f;  // as PatinteroAttacker: only the player's guard stands between tiles
    float col_offset = 0.0f;
};

struct PatinteroTickEvents {
    bool any_moved = false;
    bool any_crossed_line = false;
    bool any_reached_top = false;
    bool match_ended_this_tick = false;
    int paid_pesos = 0;
    int tagged_count = 0;
    int tagged_rows[kPatinteroAttackerCount]{};
    int tagged_cols[kPatinteroAttackerCount]{};
    int dust_count = 0;
    int dust_rows[kPatinteroAttackerCount]{};
    int dust_cols[kPatinteroAttackerCount]{};
};

// Pure C++17 Patintero rules engine backed by a 7x13 Grid<PatinteroTile>.
class PatinteroRules {
public:
    PatinteroRules();

    // Resets the court, teams, timer and role for a new match.
    // controlled_defender_index: 0=Back(row 3), 1=Mid(row 6), 2=Front(row 9), 3=Center(col 3).
    void reset(PatinteroRole player_role, bool ice_candy_buff, int controlled_defender_index = 3,
               unsigned seed = 1);

    // Moves the player's character for `seconds` of held input, then checks tags and wins.
    // Call it every frame, with None when nothing is held. One call moves at most one tile.
    PatinteroTickEvents move_player(PatinteroDir input, float seconds);

    // Advances the clock and the computer players by one 150 ms tick:
    // move attackers -> check tags -> move defenders -> check tags -> win/timeout.
    PatinteroTickEvents step_tick();

    // These also credit the shared wallet if the call ends a payable player win.
    PatinteroTickEvents move_player(PatinteroDir input, float seconds, GameState& game_state);
    PatinteroTickEvents step_tick(GameState& game_state);

    // Checks whether a defender at (def.row, def.col) tags an attacker at (att_row, att_col)
    // under the locked line-only same-tile rule.
    static bool defender_tags_tile(const PatinteroDefender& def, int att_row, int att_col);

    // Returns true if row is one of the horizontal defender lines (3, 6, 9).
    static bool is_horizontal_line_row(int row);

    // Accessors for UI, bindings, and tests.
    const Grid<PatinteroTile>& court() const { return court_; }
    PatinteroRole player_role() const { return player_role_; }
    bool ice_candy_active() const { return ice_candy_active_; }
    PatinteroOutcome outcome() const { return outcome_; }
    bool is_over() const { return outcome_ != PatinteroOutcome::Ongoing; }
    bool player_won() const;

    int elapsed_ms() const { return elapsed_ms_; }
    int remaining_seconds() const;
    int alive_attacker_count() const;
    int tagged_attacker_count() const;
    int lines_crossed_pips() const;
    int controlled_actor_id() const;  // 0 when both teams use AI.
    int controlled_attacker_index() const { return controlled_attacker_index_; }
    int controlled_defender_index() const { return controlled_defender_index_; }

    const PatinteroAttacker& attacker(int index) const;
    const PatinteroDefender& defender(int index) const;

    // Deterministic setup helpers for unit tests.
    void set_attacker_state(int index, int row, int col, bool reached_top = false, bool alive = true);
    void set_defender_pos(int index, int row, int col);
    void set_elapsed_ms(int ms);
    bool try_move_defender(int index, PatinteroDir dir);

private:
    Grid<PatinteroTile> court_;
    FixedArray<PatinteroAttacker> attackers_;
    FixedArray<PatinteroDefender> defenders_;

    PatinteroRole player_role_ = PatinteroRole::Attacker;
    bool ice_candy_active_ = false;
    PatinteroOutcome outcome_ = PatinteroOutcome::Ongoing;
    int elapsed_ms_ = 0;
    std::mt19937 rng_;
    float player_pause_ = 0.0f;  // seconds left of the player's stop on a line
    int controlled_attacker_index_ = 1;  // ID 2 (middle attacker)
    int controlled_defender_index_ = 3;  // ID 14 (center-column defender)

    void build_court_grid();
    void move_attackers(PatinteroTickEvents& events);
    void move_defenders(PatinteroTickEvents& events);
    void move_player_attacker(PatinteroDir input, float seconds, PatinteroTickEvents& events);
    void move_player_defender(PatinteroDir input, float seconds, PatinteroTickEvents& events);
    // Line crossing, reaching the far end and getting back. True if the runner just reached a line
    // and has to stop there.
    bool enter_row(PatinteroAttacker& att, PatinteroTickEvents& events);
    bool check_attackers_result(PatinteroTickEvents& events);
    void pay_if_won(PatinteroTickEvents& events, GameState& game_state) const;
    void check_tags(PatinteroTickEvents& events);
    void switch_to_next_alive_attacker();

    PatinteroDir choose_attacker_ai_move(int attacker_index) const;
    PatinteroDir choose_defender_ai_move(int defender_index) const;
    int blocking_defender_for_tile(int row, int col) const;
    bool is_occupied_by_other_attacker(int attacker_index, int row, int col) const;
    static void update_lines_crossed(PatinteroAttacker& att);
};

}  // namespace kanto

#endif  // KANTO_RULES_PATINTERO_RULES_H
