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
    pending_input_ = PatinteroDir::None;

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

PatinteroTickEvents PatinteroRules::step_tick(PatinteroDir player_input) {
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
    if (player_role_ != PatinteroRole::ComputerOnly && player_input != PatinteroDir::None) {
        pending_input_ = player_input;
    }

    // 1. Move attackers
    move_attackers(events);

    // 2. Check tags (prevents tile-swap phasing)
    check_tags(events);

    // Check attacker round-trip win
    for (int i = 0; i < kPatinteroAttackerCount; ++i) {
        if (attackers_[i].alive && attackers_[i].finished) {
            outcome_ = PatinteroOutcome::AttackersWin;
            events.match_ended_this_tick = true;
            return events;
        }
    }

    // Check if all attackers were tagged
    if (alive_attacker_count() == 0) {
        outcome_ = PatinteroOutcome::DefendersWin;
        events.match_ended_this_tick = true;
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

PatinteroTickEvents PatinteroRules::step_tick(PatinteroDir player_input, GameState& game_state) {
    PatinteroTickEvents events = step_tick(player_input);
    if (events.match_ended_this_tick && player_won() && game_state.can_pay_patintero()) {
        game_state.earn(kPatinteroRewardPesos);
        game_state.record_patintero_win();
        events.paid_pesos = kPatinteroRewardPesos;
    }
    return events;
}

void PatinteroRules::move_attackers(PatinteroTickEvents& events) {
    for (int i = 0; i < kPatinteroAttackerCount; ++i) {
        PatinteroAttacker& att = attackers_[i];
        if (!att.alive) {
            att.anim = PatinteroAnimState::Tagged;
            continue;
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
        PatinteroDir dir = PatinteroDir::None;
        bool is_player = (player_role_ == PatinteroRole::Attacker && i == controlled_attacker_index_);
        if (is_player) {
            dir = pending_input_;
            pending_input_ = PatinteroDir::None;
        } else {
            dir = choose_attacker_ai_move(i);
        }

        int dr = 0;
        int dc = 0;
        dir_delta(dir, dr, dc);
        int next_row = att.row + dr;
        int next_col = att.col + dc;

        // Wall-slide diagonal player input along the valid court edge axis if one axis hits a boundary.
        if (is_player && dr != 0 && dc != 0 && !court_.in_bounds(next_row, next_col)) {
            if (court_.in_bounds(att.row + dr, att.col)) {
                next_row = att.row + dr;
                next_col = att.col;
                dir = (dr < 0) ? PatinteroDir::Up : PatinteroDir::Down;
            } else if (court_.in_bounds(att.row, att.col + dc)) {
                next_row = att.row;
                next_col = att.col + dc;
                dir = (dc < 0) ? PatinteroDir::Left : PatinteroDir::Right;
            }
        }

        bool can_move = (dir != PatinteroDir::None) && court_.in_bounds(next_row, next_col);
        if (can_move && !is_player && is_occupied_by_other_attacker(i, next_row, next_col)) {
            can_move = false;
        }

        if (!can_move) {
            att.anim = PatinteroAnimState::Idle;
            continue;
        }

        int prev_row = att.row;
        att.row = next_row;
        att.col = next_col;
        att.facing = dir;
        att.rest_ticks = is_player
            ? kPlayerAttackerRestTicks
            : std::uniform_int_distribution<int>(kAiAttackerRestMinTicks, kAiAttackerRestMaxTicks)(rng_);
        events.any_moved = true;

        bool stepped_onto_line = (att.row != prev_row) && is_horizontal_line_row(att.row);
        if (stepped_onto_line) {
            events.any_crossed_line = true;
            if (events.dust_count < kPatinteroAttackerCount) {
                events.dust_rows[events.dust_count] = att.row;
                events.dust_cols[events.dust_count] = att.col;
                ++events.dust_count;
            }
            if (!ice_candy_active_) {
                att.pause_ticks = 1;
                att.anim = PatinteroAnimState::Crossing;
            } else {
                att.anim = PatinteroAnimState::Walk;
            }
        } else {
            att.anim = PatinteroAnimState::Walk;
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
    }
}

void PatinteroRules::move_defenders(PatinteroTickEvents& events) {
    for (int j = 0; j < kPatinteroDefenderCount; ++j) {
        PatinteroDefender& def = defenders_[j];
        if (def.rest_ticks > 0) {
            --def.rest_ticks;
            def.anim = PatinteroAnimState::Idle;
            continue;
        }
        PatinteroDir dir = PatinteroDir::None;
        bool is_player = player_role_ == PatinteroRole::Defender && j == controlled_defender_index_;
        if (is_player) {
            dir = pending_input_;
            pending_input_ = PatinteroDir::None;
        } else {
            dir = choose_defender_ai_move(j);
        }

        if (try_move_defender(j, dir)) {
            def.rest_ticks = is_player
                ? kPlayerDefenderRestTicks
                : std::uniform_int_distribution<int>(kAiDefenderRestMinTicks, kAiDefenderRestMaxTicks)(rng_);
            events.any_moved = true;
            defenders_[j].anim = PatinteroAnimState::Walk;
        } else {
            defenders_[j].anim = PatinteroAnimState::Idle;
            // A waiting guard takes a moment to react when a runner changes lanes.
            if (!is_player) {
                def.rest_ticks = 2;
            }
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
            pending_input_ = PatinteroDir::None;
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

int PatinteroRules::controlled_rest_ticks() const {
    if (player_role_ == PatinteroRole::Attacker) {
        const auto& att = attackers_[controlled_attacker_index_];
        return att.pause_ticks + att.rest_ticks;
    }
    if (player_role_ == PatinteroRole::Defender) {
        return defenders_[controlled_defender_index_].rest_ticks;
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
