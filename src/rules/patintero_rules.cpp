#include "patintero_rules.h"
#include "game_state.h"

#include <cassert>
#include <cmath>

namespace kanto {

namespace {

int abs_int(int x) {
    return x < 0 ? -x : x;
}

void dir_delta(PatinteroDir dir, int& dr, int& dc) {
    dr = 0;
    dc = 0;
    switch (dir) {
        case PatinteroDir::Up:
            dr = -1;
            break;
        case PatinteroDir::Down:
            dr = 1;
            break;
        case PatinteroDir::Left:
            dc = -1;
            break;
        case PatinteroDir::Right:
            dc = 1;
            break;
        case PatinteroDir::UpLeft:
            dr = -1;
            dc = -1;
            break;
        case PatinteroDir::DownLeft:
            dr = 1;
            dc = -1;
            break;
        case PatinteroDir::DownRight:
            dr = 1;
            dc = 1;
            break;
        case PatinteroDir::UpRight:
            dr = -1;
            dc = 1;
            break;
        case PatinteroDir::None:
        default:
            break;
    }
}

// Moves a tile-plus-offset position by `tiles`, stopping at the ends. True if it moved.
bool slide(int& tile, float& offset, float tiles, int low, int high) {
    const float from = tile + offset;
    float to = from + tiles;
    if (to < low) to = static_cast<float>(low);
    if (to > high) to = static_cast<float>(high);
    tile = static_cast<int>(std::lround(to));
    offset = to - tile;
    return to != from;
}

}  // namespace

PatinteroRules::PatinteroRules()
    : court_(kPatinteroRows, kPatinteroCols, PatinteroTile::Road),
      attackers_(kPatinteroAttackerCount),
      defenders_(kPatinteroDefenderCount) {
    build_court_grid();
    reset(PatinteroRole::Attacker, false, 3);
}

void PatinteroRules::build_court_grid() {
    court_.fill(PatinteroTile::Road);

    for (int c = 0; c < kPatinteroCols; ++c) {
        court_.set(0, c, PatinteroTile::FinishZone);
        court_.set(kPatinteroRows - 1, c, PatinteroTile::StartZone);
    }

    for (int i = 0; i < kPatinteroLineCount; ++i) {
        int line_row = kPatinteroLineRows[i];
        for (int c = 0; c < kPatinteroCols; ++c) {
            court_.set(line_row, c, PatinteroTile::HorizontalLine);
        }
    }

    for (int r = kPatinteroCenterMinRow; r <= kPatinteroCenterMaxRow; ++r) {
        PatinteroTile current = PatinteroTile::Road;
        court_.get(r, kPatinteroCenterCol, current);
        if (current == PatinteroTile::HorizontalLine) {
            court_.set(r, kPatinteroCenterCol, PatinteroTile::Intersection);
        } else {
            court_.set(r, kPatinteroCenterCol, PatinteroTile::CenterLine);
        }
    }
}

void PatinteroRules::reset(PatinteroRole player_role, bool ice_candy_buff,
                           int controlled_defender_index, unsigned seed) {
    player_role_ = player_role;
    ice_candy_active_ = ice_candy_buff;
    outcome_ = PatinteroOutcome::Ongoing;
    elapsed_ms_ = 0;
    rng_.seed(seed);
    player_pause_ = 0.0f;

    controlled_attacker_index_ = 1;  // Middle attacker (ID 2)
    if (controlled_defender_index < 0 || controlled_defender_index >= kPatinteroDefenderCount) {
        controlled_defender_index = 3;  // Default to center-column defender (ID 14)
    }
    controlled_defender_index_ = controlled_defender_index;

    // Attackers: IDs 1, 2, 3 on row 12 at cols 1, 3, 5.
    for (int i = 0; i < kPatinteroAttackerCount; ++i) {
        PatinteroAttacker att;
        att.id = 1 + i;
        att.row = kPatinteroRows - 1;
        att.col = 1 + i * 2;
        att.facing = PatinteroDir::Up;
        att.anim = PatinteroAnimState::Idle;
        att.alive = true;
        att.reached_top = false;
        att.finished = false;
        att.pause_ticks = 0;
        att.rest_ticks = (player_role == PatinteroRole::Attacker && i == controlled_attacker_index_) ? 0 : 3 * i;
        att.lines_crossed = 0;
        attackers_[i] = att;
    }

    // Defenders: IDs 11..13 on rows 3, 6, 9; ID 14 on center col 3 (rows 1..11).
    const int start_cols[kPatinteroLineCount] = {1, 5, 3};
    for (int i = 0; i < kPatinteroLineCount; ++i) {
        PatinteroDefender def;
        def.id = 11 + i;
        def.row = kPatinteroLineRows[i];
        def.col = start_cols[i];
        def.facing = PatinteroDir::Down;
        def.anim = PatinteroAnimState::Idle;
        def.line_type = DefenderLineType::HorizontalRow;
        def.locked_coord = kPatinteroLineRows[i];
        def.min_coord = 0;
        def.max_coord = kPatinteroCols - 1;
        defenders_[i] = def;
    }

    PatinteroDefender center_def;
    center_def.id = 14;
    center_def.row = 6;
    center_def.col = kPatinteroCenterCol;
    center_def.facing = PatinteroDir::Down;
    center_def.anim = PatinteroAnimState::Idle;
    center_def.line_type = DefenderLineType::CenterColumn;
    center_def.locked_coord = kPatinteroCenterCol;
    center_def.min_coord = kPatinteroCenterMinRow;
    center_def.max_coord = kPatinteroCenterMaxRow;
    defenders_[3] = center_def;
    for (int i = 0; i < kPatinteroDefenderCount; ++i) {
        defenders_[i].rest_ticks = (player_role == PatinteroRole::Defender && i == controlled_defender_index_) ? 0 : i;
    }
}

bool PatinteroRules::is_horizontal_line_row(int row) {
    for (int i = 0; i < kPatinteroLineCount; ++i) {
        if (kPatinteroLineRows[i] == row) {
            return true;
        }
    }
    return false;
}

bool PatinteroRules::defender_tags_tile(const PatinteroDefender& def, int att_row, int att_col) {
    if (def.line_type == DefenderLineType::HorizontalRow) {
        return att_row == def.row && att_col == def.col;
    }
    return att_col == def.col &&
           att_row >= def.min_coord && att_row <= def.max_coord &&
           att_row == def.row;
}

PatinteroTickEvents PatinteroRules::step_tick() {
    PatinteroTickEvents events;
    if (outcome_ != PatinteroOutcome::Ongoing) {
        return events;
    }

    elapsed_ms_ += kPatinteroTickMs;
    for (int i = 0; i < kPatinteroDefenderCount; ++i) {
        if (defenders_[i].tag_recovery_ticks > 0) {
            --defenders_[i].tag_recovery_ticks;
        }
    }
    // 1. Move attackers
    move_attackers(events);

    // 2. Check tags (prevents tile-swap phasing)
    check_tags(events);

    if (check_attackers_result(events)) {
        return events;
    }

    // 3. Move defenders
    move_defenders(events);

    // 4. Check tags again after defender movement
    check_tags(events);

    // 5. Check defender win (all tagged or 90 s timeout)
    if (alive_attacker_count() == 0 || elapsed_ms_ >= kPatinteroDurationMs) {
        outcome_ = PatinteroOutcome::DefendersWin;
        events.match_ended_this_tick = true;
    }

    return events;
}

PatinteroTickEvents PatinteroRules::step_tick(GameState& game_state) {
    PatinteroTickEvents events = step_tick();
    pay_if_won(events, game_state);
    return events;
}

PatinteroTickEvents PatinteroRules::move_player(PatinteroDir input, float seconds) {
    PatinteroTickEvents events;
    if (outcome_ != PatinteroOutcome::Ongoing || !(seconds > 0.0f)) {
        return events;
    }
    if (seconds > kPatinteroPlayerTileSeconds) {
        seconds = kPatinteroPlayerTileSeconds;  // a long frame never skips a tile
    }
    if (player_role_ == PatinteroRole::Attacker) {
        move_player_attacker(input, seconds, events);
    } else if (player_role_ == PatinteroRole::Defender) {
        move_player_defender(input, seconds, events);
    }
    check_attackers_result(events);
    return events;
}

PatinteroTickEvents PatinteroRules::move_player(PatinteroDir input, float seconds, GameState& game_state) {
    PatinteroTickEvents events = move_player(input, seconds);
    pay_if_won(events, game_state);
    return events;
}

void PatinteroRules::move_player_attacker(PatinteroDir input, float seconds, PatinteroTickEvents& events) {
    PatinteroAttacker& att = attackers_[controlled_attacker_index_];
    if (!att.alive) {
        return;
    }
    // The stop on a line runs down whether or not a key is held.
    if (player_pause_ >= seconds) {
        player_pause_ -= seconds;
        return;
    }
    seconds -= player_pause_;
    player_pause_ = 0.0f;

    int dr = 0;
    int dc = 0;
    dir_delta(input, dr, dc);
    const float tiles = seconds / kPatinteroPlayerTileSeconds;
    const int prev_row = att.row;
    const int prev_col = att.col;
    // Each axis stops at the court edge by itself, so a diagonal slides along it.
    const bool moved_row = slide(att.row, att.row_offset, dr * tiles, 0, kPatinteroRows - 1);
    const bool moved_col = slide(att.col, att.col_offset, dc * tiles, 0, kPatinteroCols - 1);
    if (!moved_row && !moved_col) {
        att.anim = PatinteroAnimState::Idle;
        return;
    }
    att.facing = input;
    att.anim = PatinteroAnimState::Walk;
    events.any_moved = true;

    if (att.row != prev_row && enter_row(att, events)) {
        player_pause_ = kPatinteroLinePauseSeconds;
        att.anim = PatinteroAnimState::Crossing;
    }
    if (att.row != prev_row || att.col != prev_col) {
        check_tags(events);
    }
}

void PatinteroRules::move_player_defender(PatinteroDir input, float seconds, PatinteroTickEvents& events) {
    PatinteroDefender& def = defenders_[controlled_defender_index_];
    int dr = 0;
    int dc = 0;
    dir_delta(input, dr, dc);
    const float tiles = seconds / kPatinteroPlayerTileSeconds;
    const bool along_row = def.line_type == DefenderLineType::HorizontalRow;
    const int prev_row = def.row;
    const int prev_col = def.col;
    const bool moved = along_row ? slide(def.col, def.col_offset, dc * tiles, def.min_coord, def.max_coord)
                                 : slide(def.row, def.row_offset, dr * tiles, def.min_coord, def.max_coord);
    if (!moved) {
        def.anim = PatinteroAnimState::Idle;
        return;
    }
    if (along_row) {
        def.facing = dc < 0 ? PatinteroDir::Left : PatinteroDir::Right;
    } else {
        def.facing = dr < 0 ? PatinteroDir::Up : PatinteroDir::Down;
    }
    def.anim = PatinteroAnimState::Walk;
    events.any_moved = true;
    if (def.row != prev_row || def.col != prev_col) {
        check_tags(events);
    }
}

bool PatinteroRules::enter_row(PatinteroAttacker& att, PatinteroTickEvents& events) {
    bool stop = false;
    if (is_horizontal_line_row(att.row)) {
        events.any_crossed_line = true;
        if (events.dust_count < kPatinteroAttackerCount) {
            events.dust_rows[events.dust_count] = att.row;
            events.dust_cols[events.dust_count] = att.col;
            ++events.dust_count;
        }
        stop = !ice_candy_active_;
    }

    update_lines_crossed(att);

    if (att.row == 0 && !att.reached_top) {
        att.reached_top = true;
        att.lines_crossed = kPatinteroLineCount;
        events.any_reached_top = true;
    }
    if (att.row == kPatinteroRows - 1 && att.reached_top) {
        att.finished = true;
    }
    return stop;
}

bool PatinteroRules::check_attackers_result(PatinteroTickEvents& events) {
    if (outcome_ != PatinteroOutcome::Ongoing) {
        return true;
    }
    for (int i = 0; i < kPatinteroAttackerCount; ++i) {
        if (attackers_[i].alive && attackers_[i].finished) {
            outcome_ = PatinteroOutcome::AttackersWin;
            events.match_ended_this_tick = true;
            return true;
        }
    }
    if (alive_attacker_count() == 0) {
        outcome_ = PatinteroOutcome::DefendersWin;
        events.match_ended_this_tick = true;
        return true;
    }
    return false;
}

void PatinteroRules::pay_if_won(PatinteroTickEvents& events, GameState& game_state) const {
    if (events.match_ended_this_tick && player_won() && game_state.can_pay_patintero()) {
        game_state.earn(kPatinteroRewardPesos);
        game_state.record_patintero_win();
        events.paid_pesos = kPatinteroRewardPesos;
    }
}

void PatinteroRules::move_attackers(PatinteroTickEvents& events) {
    for (int i = 0; i < kPatinteroAttackerCount; ++i) {
        PatinteroAttacker& att = attackers_[i];
        if (!att.alive) {
            att.anim = PatinteroAnimState::Tagged;
            continue;
        }
        if (player_role_ == PatinteroRole::Attacker && i == controlled_attacker_index_) {
            continue;  // moved by move_player
        }

        if (att.pause_ticks > 0) {
            --att.pause_ticks;
            att.anim = PatinteroAnimState::Crossing;
            continue;
        }

        if (att.rest_ticks > 0) {
            --att.rest_ticks;
            att.anim = PatinteroAnimState::Idle;
            continue;
        }

        const PatinteroDir dir = choose_attacker_ai_move(i);
        int dr = 0;
        int dc = 0;
        dir_delta(dir, dr, dc);
        const int next_row = att.row + dr;
        const int next_col = att.col + dc;

        if (dir == PatinteroDir::None || !court_.in_bounds(next_row, next_col) ||
            is_occupied_by_other_attacker(i, next_row, next_col)) {
            att.anim = PatinteroAnimState::Idle;
            continue;
        }

        const int prev_row = att.row;
        att.row = next_row;
        att.col = next_col;
        att.row_offset = 0.0f;  // a runner the player left between tiles lines up again
        att.col_offset = 0.0f;
        att.facing = dir;
        att.rest_ticks = std::uniform_int_distribution<int>(kAiAttackerRestMinTicks, kAiAttackerRestMaxTicks)(rng_);
        att.anim = PatinteroAnimState::Walk;
        events.any_moved = true;

        if (att.row != prev_row && enter_row(att, events)) {
            att.pause_ticks = 1;
            att.anim = PatinteroAnimState::Crossing;
        }
    }
}

void PatinteroRules::move_defenders(PatinteroTickEvents& events) {
    for (int j = 0; j < kPatinteroDefenderCount; ++j) {
        PatinteroDefender& def = defenders_[j];
        if (player_role_ == PatinteroRole::Defender && j == controlled_defender_index_) {
            continue;  // moved by move_player
        }
        if (def.rest_ticks > 0) {
            --def.rest_ticks;
            def.anim = PatinteroAnimState::Idle;
            continue;
        }

        if (try_move_defender(j, choose_defender_ai_move(j))) {
            def.rest_ticks = std::uniform_int_distribution<int>(kAiDefenderRestMinTicks, kAiDefenderRestMaxTicks)(rng_);
            events.any_moved = true;
            def.anim = PatinteroAnimState::Walk;
        } else {
            def.anim = PatinteroAnimState::Idle;
            // A waiting guard takes a moment to react when a runner changes lanes.
            def.rest_ticks = 2;
        }
    }
}

bool PatinteroRules::try_move_defender(int index, PatinteroDir dir) {
    if (!defenders_.in_bounds(index) || dir == PatinteroDir::None) {
        return false;
    }

    PatinteroDefender& def = defenders_[index];
    if (def.line_type == DefenderLineType::HorizontalRow) {
        int next_col = def.col;
        PatinteroDir move_dir = PatinteroDir::None;
        if (dir == PatinteroDir::Left || dir == PatinteroDir::UpLeft || dir == PatinteroDir::DownLeft) {
            --next_col;
            move_dir = PatinteroDir::Left;
        } else if (dir == PatinteroDir::Right || dir == PatinteroDir::UpRight || dir == PatinteroDir::DownRight) {
            ++next_col;
            move_dir = PatinteroDir::Right;
        } else {
            return false;  // Horizontal defender cannot leave its row.
        }
        if (next_col < def.min_coord || next_col > def.max_coord) {
            return false;
        }
        def.col = next_col;
        def.row = def.locked_coord;
        def.facing = move_dir;
        return true;
    }

    // Center-column defender: locked to col 3, rows [min_coord, max_coord].
    int next_row = def.row;
    PatinteroDir move_dir = PatinteroDir::None;
    if (dir == PatinteroDir::Up || dir == PatinteroDir::UpLeft || dir == PatinteroDir::UpRight) {
        --next_row;
        move_dir = PatinteroDir::Up;
    } else if (dir == PatinteroDir::Down || dir == PatinteroDir::DownLeft || dir == PatinteroDir::DownRight) {
        ++next_row;
        move_dir = PatinteroDir::Down;
    } else {
        return false;  // Center defender cannot leave col 3.
    }
    if (next_row < def.min_coord || next_row > def.max_coord) {
        return false;
    }
    def.row = next_row;
    def.col = def.locked_coord;
    def.facing = move_dir;
    return true;
}

void PatinteroRules::check_tags(PatinteroTickEvents& events) {
    for (int i = 0; i < kPatinteroAttackerCount; ++i) {
        PatinteroAttacker& att = attackers_[i];
        if (!att.alive) {
            continue;
        }

        bool tagged = false;
        for (int j = 0; j < kPatinteroDefenderCount; ++j) {
            if (defenders_[j].tag_recovery_ticks == 0 && defender_tags_tile(defenders_[j], att.row, att.col)) {
                tagged = true;
                // Guard cannot tag again for 2 seconds (kPatinteroTagRecoveryTicks).
                defenders_[j].tag_recovery_ticks = kPatinteroTagRecoveryTicks;
                if (player_role_ != PatinteroRole::Defender || j != controlled_defender_index_) {
                    defenders_[j].rest_ticks = 7;
                }
                break;
            }
        }

        if (tagged) {
            att.alive = false;
            att.pause_ticks = 0;
            att.anim = PatinteroAnimState::Tagged;
            if (events.tagged_count < kPatinteroAttackerCount) {
                events.tagged_rows[events.tagged_count] = att.row;
                events.tagged_cols[events.tagged_count] = att.col;
                ++events.tagged_count;
            }
            if (player_role_ == PatinteroRole::Attacker && i == controlled_attacker_index_) {
                switch_to_next_alive_attacker();
            }
        }
    }
}

void PatinteroRules::switch_to_next_alive_attacker() {
    for (int offset = 1; offset <= kPatinteroAttackerCount; ++offset) {
        int candidate = (controlled_attacker_index_ + offset) % kPatinteroAttackerCount;
        if (attackers_[candidate].alive) {
            controlled_attacker_index_ = candidate;
            player_pause_ = 0.0f;
            return;
        }
    }
}

PatinteroDir PatinteroRules::choose_defender_ai_move(int defender_index) const {
    const PatinteroDefender& def = defenders_[defender_index];
    int best_idx = -1;
    int best_dist = 9999;

    for (int i = 0; i < kPatinteroAttackerCount; ++i) {
        if (!attackers_[i].alive) {
            continue;
        }
        // Watch the approach to this line. Distant runners should be able to change lanes
        // before every guard on the court has lined up to intercept them.
        int approach = def.line_type == DefenderLineType::HorizontalRow
                           ? abs_int(attackers_[i].row - def.row)
                           : abs_int(attackers_[i].col - def.col);
        if (approach > 1 || attackers_[i].row == 0 || attackers_[i].row == kPatinteroRows - 1) {
            continue;
        }
        int dist = abs_int(attackers_[i].row - def.row) + abs_int(attackers_[i].col - def.col);
        if (dist < best_dist) {
            best_dist = dist;
            best_idx = i;
        }
    }

    if (best_idx < 0) {
        if (def.line_type == DefenderLineType::CenterColumn) {
            if (def.row == def.min_coord) return PatinteroDir::Down;
            if (def.row == def.max_coord) return PatinteroDir::Up;
            return def.facing;
        }
        return PatinteroDir::None;
    }

    const PatinteroAttacker& target = attackers_[best_idx];
    if (def.line_type == DefenderLineType::HorizontalRow) {
        if (target.col < def.col) {
            return PatinteroDir::Left;
        }
        if (target.col > def.col) {
            return PatinteroDir::Right;
        }
        return PatinteroDir::None;
    }

    // Center-column defender slides vertically toward the nearest attacker's row.
    if (target.row < def.row && def.row > def.min_coord) {
        return PatinteroDir::Up;
    }
    if (target.row > def.row && def.row < def.max_coord) {
        return PatinteroDir::Down;
    }
    return PatinteroDir::None;
}

PatinteroDir PatinteroRules::choose_attacker_ai_move(int attacker_index) const {
    const PatinteroAttacker& att = attackers_[attacker_index];
    PatinteroDir forward = att.reached_top ? PatinteroDir::Down : PatinteroDir::Up;
    int dr = 0;
    int dc = 0;
    dir_delta(forward, dr, dc);
    int next_row = att.row + dr;
    int next_col = att.col + dc;

    int blocker = blocking_defender_for_tile(next_row, next_col);
    if (court_.in_bounds(next_row, next_col) && blocker < 0 &&
        !is_occupied_by_other_attacker(attacker_index, next_row, next_col)) {
        return forward;
    }

    // Scan the current row for the nearest reachable opening on the next row.
    // If neither side has an opening, wait for a guard or teammate to move.
    int preferred = (att.id % 2 == 0) ? -1 : 1;
    if (blocker >= 0 && att.col != defenders_[blocker].col) {
        preferred = att.col < defenders_[blocker].col ? -1 : 1;
    }
    int directions[2] = {preferred, -preferred};
    int best_distance = kPatinteroCols;
    PatinteroDir best_move = PatinteroDir::None;
    for (int side : directions) {
        for (int distance = 1; distance < best_distance; ++distance) {
            int col = att.col + side * distance;
            if (!court_.in_bounds(att.row, col) || blocking_defender_for_tile(att.row, col) >= 0 ||
                is_occupied_by_other_attacker(attacker_index, att.row, col)) {
                break;
            }
            if (blocking_defender_for_tile(next_row, col) < 0 &&
                !is_occupied_by_other_attacker(attacker_index, next_row, col)) {
                best_distance = distance;
                best_move = side < 0 ? PatinteroDir::Left : PatinteroDir::Right;
                break;
            }
        }
    }
    return best_move;
}

int PatinteroRules::blocking_defender_for_tile(int row, int col) const {
    for (int j = 0; j < kPatinteroDefenderCount; ++j) {
        const auto& def = defenders_[j];
        // Allow time for the runner to cross and leave the line.
        constexpr int crossing_ticks = 4;
        if (def.tag_recovery_ticks > crossing_ticks) {
            continue;
        }
        if (defender_tags_tile(def, row, col)) {
            return j;
        }
        if (def.rest_ticks >= crossing_ticks ||
            (player_role_ == PatinteroRole::Defender && controlled_defender_index_ == j)) {
            continue;
        }
        // A guard one tile away can close onto this tile with one step during the crossing.
        if (def.line_type == DefenderLineType::HorizontalRow && row == def.row && abs_int(col - def.col) == 1) {
            return j;
        }
        if (def.line_type == DefenderLineType::CenterColumn && col == def.col &&
            row >= def.min_coord && row <= def.max_coord && abs_int(row - def.row) == 1) {
            return j;
        }
    }
    return -1;
}

bool PatinteroRules::is_occupied_by_other_attacker(int attacker_index, int row, int col) const {
    for (int i = 0; i < kPatinteroAttackerCount; ++i) {
        if (i != attacker_index && attackers_[i].alive &&
            attackers_[i].row == row && attackers_[i].col == col) {
            return true;
        }
    }
    return false;
}

void PatinteroRules::update_lines_crossed(PatinteroAttacker& att) {
    int crossed = 0;
    if (att.row < 3) {
        crossed = 3;
    } else if (att.row < 6) {
        crossed = 2;
    } else if (att.row < 9) {
        crossed = 1;
    }
    if (crossed > att.lines_crossed) {
        att.lines_crossed = crossed;
    }
}

bool PatinteroRules::player_won() const {
    if (player_role_ == PatinteroRole::Attacker) {
        return outcome_ == PatinteroOutcome::AttackersWin;
    }
    return player_role_ == PatinteroRole::Defender && outcome_ == PatinteroOutcome::DefendersWin;
}

int PatinteroRules::remaining_seconds() const {
    int rem_ms = kPatinteroDurationMs - elapsed_ms_;
    if (rem_ms <= 0) {
        return 0;
    }
    return (rem_ms + 999) / 1000;
}

int PatinteroRules::alive_attacker_count() const {
    int count = 0;
    for (int i = 0; i < kPatinteroAttackerCount; ++i) {
        if (attackers_[i].alive) {
            ++count;
        }
    }
    return count;
}

int PatinteroRules::tagged_attacker_count() const {
    return kPatinteroAttackerCount - alive_attacker_count();
}

int PatinteroRules::lines_crossed_pips() const {
    int best = 0;
    for (int i = 0; i < kPatinteroAttackerCount; ++i) {
        if (attackers_[i].alive && attackers_[i].lines_crossed > best) {
            best = attackers_[i].lines_crossed;
        }
    }
    return best;
}

int PatinteroRules::controlled_actor_id() const {
    if (player_role_ == PatinteroRole::Attacker) {
        return attackers_[controlled_attacker_index_].id;
    }
    if (player_role_ == PatinteroRole::Defender) {
        return defenders_[controlled_defender_index_].id;
    }
    return 0;
}

const PatinteroAttacker& PatinteroRules::attacker(int index) const {
    assert(attackers_.in_bounds(index));
    return attackers_[index];
}

const PatinteroDefender& PatinteroRules::defender(int index) const {
    assert(defenders_.in_bounds(index));
    return defenders_[index];
}

void PatinteroRules::set_attacker_state(int index, int row, int col, bool reached_top, bool alive) {
    if (!attackers_.in_bounds(index) || !court_.in_bounds(row, col)) {
        return;
    }
    attackers_[index].row = row;
    attackers_[index].col = col;
    attackers_[index].row_offset = 0.0f;
    attackers_[index].col_offset = 0.0f;
    attackers_[index].reached_top = reached_top;
    attackers_[index].alive = alive;
    attackers_[index].pause_ticks = 0;
    attackers_[index].rest_ticks = 0;
    attackers_[index].finished = false;
    attackers_[index].anim = alive ? PatinteroAnimState::Idle : PatinteroAnimState::Tagged;
    if (reached_top) {
        attackers_[index].lines_crossed = kPatinteroLineCount;
    } else {
        attackers_[index].lines_crossed = 0;
        update_lines_crossed(attackers_[index]);
    }
}

void PatinteroRules::set_defender_pos(int index, int row, int col) {
    if (!defenders_.in_bounds(index) || !court_.in_bounds(row, col)) {
        return;
    }
    PatinteroDefender& def = defenders_[index];
    def.row_offset = 0.0f;
    def.col_offset = 0.0f;
    if (def.line_type == DefenderLineType::HorizontalRow) {
        def.row = def.locked_coord;
        if (col < def.min_coord) col = def.min_coord;
        if (col > def.max_coord) col = def.max_coord;
        def.col = col;
    } else {
        def.col = def.locked_coord;
        if (row < def.min_coord) row = def.min_coord;
        if (row > def.max_coord) row = def.max_coord;
        def.row = row;
    }
}

void PatinteroRules::set_elapsed_ms(int ms) {
    elapsed_ms_ = ms < 0 ? 0 : ms;
}

}  // namespace kanto
