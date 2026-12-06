#include "../src/adt/avl.h"
#include "../src/adt/bst.h"
#include "../src/adt/fixed_array.h"
#include "../src/adt/stack.h"
#include "../src/adt/vector.h"
#include "../src/rules/game_state.h"
#include "../src/rules/patintero_rules.h"
#include "../src/rules/pogs_album.h"
#include "../src/rules/pogs_catalogue.h"
#include "../src/rules/pogs_opponents.h"
#include "../src/rules/pogs_rules.h"

#include <cmath>
#include <cstdio>
#include <random>
#include <string>

static int g_tests_passed = 0;
static int g_tests_failed = 0;

#define CHECK(cond, name)                                                   \
    do {                                                                    \
        if (cond) {                                                         \
            ++g_tests_passed;                                               \
            std::printf("PASS: %s\n", (name));                              \
        } else {                                                            \
            ++g_tests_failed;                                               \
            std::printf("FAIL: %s (line %d)\n", (name), __LINE__);          \
        }                                                                   \
    } while (0)

static bool approx_eq(double a, double b, double eps = 1e-6) {
    return std::fabs(a - b) <= eps;
}

static void test_vector() {
    kanto::Vector<int> v;
    CHECK(v.empty() && v.size() == 0, "Vector starts empty");
    for (int i = 0; i < 15; ++i) {
        v.push_back(i);
    }
    CHECK(v.size() == 15 && v[14] == 14, "Vector grows past initial capacity");
    v.remove_at(0);
    CHECK(v.size() == 14 && v[0] == 1, "Vector remove_at shifts elements left");
    v.pop_back();
    CHECK(v.size() == 13 && v[12] == 13, "Vector pop_back removes last");
}

static void test_stack() {
    kanto::Stack<int> s;
    CHECK(s.empty() && s.size() == 0, "Stack starts empty");
    for (int i = 1; i <= 20; ++i) {
        s.push(i);
    }
    CHECK(s.size() == 20 && s.top() == 20, "Stack grows past initial capacity");

    kanto::Stack<int> copy(s);
    bool lifo_ok = true;
    for (int i = 20; i >= 1; --i) {
        if (s.pop() != i) {
            lifo_ok = false;
        }
    }
    CHECK(lifo_ok && s.empty(), "Stack pops in LIFO order");
    CHECK(copy.size() == 20 && copy.top() == 20, "Stack copy constructor deep-copies");
}

static void test_bst_and_avl() {
    kanto::AVL<int> ll;
    ll.insert(30);
    ll.insert(20);
    ll.insert(10);
    CHECK(ll.height() == 2 && ll.count() == 3, "AVL LL rotation balances to height 2");

    kanto::AVL<int> rr;
    rr.insert(10);
    rr.insert(20);
    rr.insert(30);
    CHECK(rr.height() == 2 && rr.count() == 3, "AVL RR rotation balances to height 2");

    kanto::AVL<int> lr;
    lr.insert(30);
    lr.insert(10);
    lr.insert(20);
    CHECK(lr.height() == 2 && lr.contains(20), "AVL LR rotation balances to height 2");

    kanto::AVL<int> rl;
    rl.insert(10);
    rl.insert(30);
    rl.insert(20);
    CHECK(rl.height() == 2 && rl.contains(20), "AVL RL rotation balances to height 2");

    kanto::BST<int> bst;
    kanto::AVL<int> avl;
    for (int id = 1; id <= 30; ++id) {
        bst.insert(id);
        avl.insert(id);
    }
    CHECK(bst.height() == 30, "BST sorted insert 1..30 degrades to height 30");
    CHECK(avl.height() == 5, "AVL sorted insert 1..30 stays balanced at height 5");

    int range_expected = 10;
    bool range_ok = true;
    avl.range(10, 20, [&](int k) {
        if (k != range_expected++) {
            range_ok = false;
        }
    });
    CHECK(range_ok && range_expected == 21, "AVL range(10, 20) visits 10..20 in order");
}

static void test_pogs_rules() {
    int counts[4] = {0, 0, 0, 0};
    for (int id = 1; id <= kanto::kTotalPogDesigns; ++id) {
        ++counts[static_cast<int>(kanto::get_pog_design(id).rarity)];
    }
    CHECK(counts[0] == 15 && counts[1] == 8 && counts[2] == 5 && counts[3] == 2,
          "Catalogue has 15 common, 8 uncommon, 5 rare, 2 legendary");

    CHECK(kanto::bato_bato_pik(kanto::Hand::Bato, kanto::Hand::Gunting) == 1, "Bato beats Gunting");
    CHECK(kanto::bato_bato_pik(kanto::Hand::Bato, kanto::Hand::Bato) == 0, "Tie returns 0");

    const auto& ineng = kanto::get_opponent_profile(kanto::OpponentId::Ineng);
    std::string reason;
    CHECK(!kanto::stake_ok(3, ineng, 10, 2, reason) && reason == "Wala na akong pogs!",
          "Broke NPC refuses to play with exact line");

    kanto::SlammerStats none{0, 0};
    kanto::SlammerStats bigat{1, 0};
    kanto::SlammerStats gilid{0, 1};
    CHECK(approx_eq(kanto::flip_probability(0.0, 0.0, gilid, 5), 0.05),
          "flip_probability clamps to min_p (0.05)");
    CHECK(kanto::flip_probability(0.5, 0.5, none, 0) > kanto::flip_probability(0.5, 0.5, none, 3),
          "top_bonus fades over depth");
    CHECK(approx_eq(kanto::sweet_spot_width(none, true), 0.30),
          "Softdrinks buff widens sweet spot +50%");

    int p_pogs[3] = {1, 2, 3};
    int o_pogs[3] = {4, 5, 6};
    std::mt19937 rng1(12345u);
    std::mt19937 rng2(12345u);
    kanto::PogsMatchState m1;
    m1.stack = kanto::build_stack(p_pogs, 3, o_pogs, 3, rng1);
    kanto::PogsMatchState m2;
    m2.stack = kanto::build_stack(p_pogs, 3, o_pogs, 3, rng2);

    kanto::SlamOutcome out1 = kanto::resolve_slam(m1, {0.7, 0.7}, rng1);
    kanto::SlamOutcome out2 = kanto::resolve_slam(m2, {0.7, 0.7}, rng2);
    bool same = (out1.flipped_count == out2.flipped_count) &&
                (out1.remaining_count == out2.remaining_count);
    for (int i = 0; i < out1.remaining_count && same; ++i) {
        if (out1.remaining_ids[i] != out2.remaining_ids[i]) {
            same = false;
        }
    }
    CHECK(same, "Fixed seed produces identical slam outcome and restack order");

    int safety = 0;
    while (!m1.is_over() && safety++ < 200) {
        kanto::resolve_slam(m1, {0.8, 0.8}, rng1);
    }
    CHECK(m1.is_over() && (m1.player_won_count + m1.opponent_won_count == 6),
          "Match ends when stack is empty and all pogs are accounted for");

    kanto::PogsMatchState turn_state;
    turn_state.turn = kanto::MatchSide::Player;
    turn_state.stack = kanto::build_stack(p_pogs, 3, o_pogs, 3, rng1);
    bool saw_keep = false;
    bool saw_switch = false;
    for (int i = 0; i < 40 && !turn_state.is_over(); ++i) {
        kanto::MatchSide before = turn_state.turn;
        kanto::SlamOutcome step = kanto::resolve_slam(turn_state, {0.5, 0.5}, rng1);
        if (step.flipped_count > 0) {
            if (turn_state.turn == before) {
                saw_keep = true;
            }
            if (saw_switch) {
                break;
            }
        } else {
            if (turn_state.turn != before) {
                saw_switch = true;
            }
            if (saw_keep) {
                break;
            }
        }
    }
    CHECK(saw_keep && saw_switch,
          "Hitter keeps turn on flip and switches turn when 0 pogs flip");
}

static void test_game_state_integration() {
    kanto::GameState gs;
    CHECK(gs.pesos() == 50, "GameState starts with P50");
    CHECK(gs.bag().size() == 10 && gs.album_count() == 6,
          "GameState starts with 10 pogs across 6 designs (album 6/30)");

    CHECK(!gs.spend(100) && gs.pesos() == 50, "spend() rejects insufficient pesos");
    CHECK(gs.spend(10) && gs.pesos() == 40, "spend() deducts pesos");
    gs.earn(20);
    CHECK(gs.pesos() == 60, "earn() adds pesos");

    gs.add_pog(29);
    CHECK(gs.album_has(29) && gs.album_count() == 7, "add_pog stamps album");
    CHECK(gs.remove_pog(29) && gs.album_has(29), "remove_pog never un-stamps album");

    gs.opponent_bag(kanto::OpponentId::Buboy).clear();
    gs.sleep_to_dawn();
    CHECK(gs.day() == 2 && gs.opponent_bag(kanto::OpponentId::Buboy).size() == 3,
          "sleep_to_dawn advances day and gives broke NPC +3 commons");
}

static void test_fixed_array() {
    kanto::FixedArray<int> arr(30, -1);
    CHECK(arr.size() == 30 && arr[0] == -1 && arr[29] == -1,
          "FixedArray allocates fixed size and fills initial value");

    CHECK(arr.set(0, 10) && arr.set(29, 99), "FixedArray set succeeds in bounds");
    int val = 0;
    CHECK(arr.get(0, val) && val == 10 && arr.get(29, val) && val == 99,
          "FixedArray get returns stored values");
    CHECK(!arr.in_bounds(-1) && !arr.in_bounds(30),
          "FixedArray in_bounds rejects negative and >= size indices");
    CHECK(!arr.set(-1, 5) && !arr.set(30, 5) && !arr.get(-1, val) && !arr.get(30, val),
          "FixedArray get/set return false out of bounds");

    kanto::FixedArray<int> arr_copy(arr);
    arr_copy[0] = 777;
    CHECK(arr[0] == 10 && arr_copy[0] == 777,
          "FixedArray copy constructor deep-copies");

    kanto::FixedArray<int> arr_assigned(2, 0);
    arr_assigned = arr;
    arr_assigned.fill(42);
    CHECK(arr[29] == 99 && arr_assigned.size() == 30 && arr_assigned[29] == 42,
          "FixedArray copy assignment deep-copies and fill overwrites all slots");

    const kanto::FixedArray<int>& const_arr = arr;
    arr.at(0) = 17;
    CHECK(arr.in_range(0) && arr.in_range(29) && !arr.in_range(-1) && !arr.in_range(30),
          "FixedArray checks both ends of its index range");
    CHECK(const_arr.at(0) == 17 && const_arr[29] == 99,
          "FixedArray supports mutable and const indexed access");
}

static void test_grid() {
    int val = 0;
    kanto::Grid<int> grid(13, 7, 0);
    for (int row = 0; row < grid.rows(); ++row) {
        for (int col = 0; col < grid.cols(); ++col) {
            grid.at(row, col) = row * grid.cols() + col;
        }
    }
    const kanto::Grid<int>& const_grid = grid;
    bool distinct = true;
    for (int row = 0; row < grid.rows(); ++row) {
        for (int col = 0; col < grid.cols(); ++col) {
            distinct = distinct && const_grid.at(row, col) == row * grid.cols() + col;
        }
    }
    CHECK(distinct, "Grid stores a distinct value at all 91 court coordinates");
    CHECK(grid.rows() == 13 && grid.cols() == 7 && grid.size() == 91,
          "Grid stores fixed 13x7 dimensions");
    CHECK(grid.set(0, 0, 1) && grid.set(12, 6, 91),
          "Grid set succeeds at corners");
    CHECK(grid.get(0, 0, val) && val == 1 && grid.at(12, 6) == 91,
          "Grid get/at return stored corner values");
    CHECK(!grid.in_bounds(-1, 0) && !grid.in_bounds(13, 0) &&
              !grid.in_bounds(0, -1) && !grid.in_bounds(0, 7),
          "Grid in_bounds rejects out-of-bounds rows and cols");
    CHECK(!grid.set(13, 0, 5) && !grid.set(0, 7, 5) &&
              !grid.get(-1, 3, val) && !grid.get(6, 7, val),
          "Grid get/set return false out of bounds");

    kanto::Grid<int> grid_copy(grid);
    grid_copy.at(0, 0) = 55;
    CHECK(grid.at(0, 0) == 1 && grid_copy.at(0, 0) == 55,
          "Grid copy constructor deep-copies");

    kanto::Grid<int> grid_assigned(1, 1, 0);
    grid_assigned = grid;
    grid_assigned.fill(7);
    CHECK(grid.at(12, 6) == 91 && grid_assigned.rows() == 13 &&
              grid_assigned.cols() == 7 && grid_assigned.at(12, 6) == 7,
          "Grid copy assignment deep-copies and fill overwrites all cells");
}

static void test_patintero_rules() {
    // 1. Defender line locking (row defender and center-column defender)
    {
        kanto::PatinteroRules r;
        r.reset(kanto::PatinteroRole::Defender, false, 2);  // row-9 defender
        CHECK(!r.try_move_defender(2, kanto::PatinteroDir::Up) &&
                  !r.try_move_defender(2, kanto::PatinteroDir::Down) &&
                  r.defender(2).row == 9,
              "Patintero row defender cannot leave its row");

        r.set_defender_pos(2, 9, 0);
        CHECK(!r.try_move_defender(2, kanto::PatinteroDir::Left) && r.defender(2).col == 0,
              "Patintero row defender stays inside left bound");
        r.set_defender_pos(2, 9, 6);
        CHECK(!r.try_move_defender(2, kanto::PatinteroDir::Right) && r.defender(2).col == 6,
              "Patintero row defender stays inside right bound");

        // Center-column defender (index 3, col 3, rows 1..11)
        CHECK(!r.try_move_defender(3, kanto::PatinteroDir::Left) &&
                  !r.try_move_defender(3, kanto::PatinteroDir::Right) &&
                  r.defender(3).col == 3,
              "Patintero center defender cannot leave col 3");

        r.set_defender_pos(3, 1, 3);
        CHECK(!r.try_move_defender(3, kanto::PatinteroDir::Up) && r.defender(3).row == 1,
              "Patintero center defender cannot enter row 0 finish zone");
        r.set_defender_pos(3, 11, 3);
        CHECK(!r.try_move_defender(3, kanto::PatinteroDir::Down) && r.defender(3).row == 11,
              "Patintero center defender cannot enter row 12 start zone");
    }

    // 2. Tagging on same or line-adjacent tile, and safe spaces/zones
    {
        kanto::PatinteroRules r;
        r.reset(kanto::PatinteroRole::Attacker, false, 3);
        r.set_defender_pos(2, 9, 3);  // row 9, col 3
        const auto& row_def = r.defender(2);
        CHECK(kanto::PatinteroRules::defender_tags_tile(row_def, 9, 3),
              "Patintero row defender tags attacker on same tile");
        CHECK(kanto::PatinteroRules::defender_tags_tile(row_def, 9, 2) &&
                  kanto::PatinteroRules::defender_tags_tile(row_def, 9, 4),
              "Patintero row defender tags attacker on adjacent tile along its line");
        CHECK(!kanto::PatinteroRules::defender_tags_tile(row_def, 8, 3) &&
                  !kanto::PatinteroRules::defender_tags_tile(row_def, 10, 3) &&
                  !kanto::PatinteroRules::defender_tags_tile(row_def, 9, 5),
              "Patintero row defender does not tag open space between lines or far tiles");

        r.set_defender_pos(3, 6, 3);  // center col 3, row 6
        const auto& center_def = r.defender(3);
        CHECK(kanto::PatinteroRules::defender_tags_tile(center_def, 6, 3) &&
                  kanto::PatinteroRules::defender_tags_tile(center_def, 5, 3) &&
                  kanto::PatinteroRules::defender_tags_tile(center_def, 7, 3),
              "Patintero center defender tags same or vertical-adjacent tile on col 3");
        CHECK(!kanto::PatinteroRules::defender_tags_tile(center_def, 6, 2) &&
                  !kanto::PatinteroRules::defender_tags_tile(center_def, 6, 4),
              "Patintero center defender does not tag off col 3");

        r.set_defender_pos(3, 1, 3);
        CHECK(!kanto::PatinteroRules::defender_tags_tile(r.defender(3), 0, 3),
              "Patintero finish zone (row 0) stays safe from center defender");
        r.set_defender_pos(3, 11, 3);
        CHECK(!kanto::PatinteroRules::defender_tags_tile(r.defender(3), 12, 3),
              "Patintero start zone (row 12) stays safe from center defender");
    }

    // 3. Round trip 12 -> 0 -> 12 wins for attackers, and Linya pips stay 3/3 on return
    {
        kanto::PatinteroRules r;
        r.reset(kanto::PatinteroRole::Attacker, true, 3);
        // Move defenders away from col 0 so player attacker (index 1) can make the round trip.
        r.set_defender_pos(0, 3, 6);
        r.set_defender_pos(1, 6, 6);
        r.set_defender_pos(2, 9, 6);
        r.set_defender_pos(3, 6, 3);
        r.set_attacker_state(0, 12, 1, false, false);
        r.set_attacker_state(2, 12, 5, false, false);
        r.set_attacker_state(1, 12, 0, false, true);

        for (int step = 0; step < 12; ++step) {
            // Keep defenders pinned at col 6 so the path on col 0 stays clear.
            r.set_defender_pos(0, 3, 6);
            r.set_defender_pos(1, 6, 6);
            r.set_defender_pos(2, 9, 6);
            r.step_tick(kanto::PatinteroDir::Up);
        }
        CHECK(r.attacker(1).row == 0 && r.attacker(1).reached_top && r.lines_crossed_pips() == 3,
              "Patintero attacker reaches row 0 with Linya 3/3");

        for (int step = 0; step < 12 && !r.is_over(); ++step) {
            r.set_defender_pos(0, 3, 6);
            r.set_defender_pos(1, 6, 6);
            r.set_defender_pos(2, 9, 6);
            r.step_tick(kanto::PatinteroDir::Down);
        }
        CHECK(r.outcome() == kanto::PatinteroOutcome::AttackersWin &&
                  r.player_won() && r.lines_crossed_pips() == 3,
              "Patintero round trip 12 -> 0 -> 12 wins for attackers and keeps 3/3 pips");
    }

    // 4. All attackers tagged wins for defenders
    {
        kanto::PatinteroRules r;
        r.reset(kanto::PatinteroRole::Defender, false, 2);  // player controls row-9 defender
        r.set_defender_pos(2, 9, 4);                        // starts at (9, 4), does not cover (9, 2) yet
        r.set_attacker_state(0, 12, 1, false, false);       // already tagged
        r.set_attacker_state(2, 12, 5, false, false);       // already tagged
        r.set_attacker_state(1, 10, 2, false, true);        // AI steps Up onto uncovered (9, 2)
        r.step_tick(kanto::PatinteroDir::Left);             // defender slides to (9, 3), tagging (9, 2)
        CHECK(r.alive_attacker_count() == 0 &&
                  r.tagged_attacker_count() == 3 &&
                  r.outcome() == kanto::PatinteroOutcome::DefendersWin &&
                  r.player_won(),
              "Patintero all attackers tagged wins for defenders");
    }

    // 5. 90 s timeout wins for defenders
    {
        kanto::PatinteroRules r;
        r.reset(kanto::PatinteroRole::Attacker, false, 3);
        r.set_elapsed_ms(kanto::kPatinteroDurationMs - kanto::kPatinteroTickMs);
        r.step_tick(kanto::PatinteroDir::None);
        CHECK(r.elapsed_ms() == kanto::kPatinteroDurationMs &&
                  r.remaining_seconds() == 0 &&
                  r.outcome() == kanto::PatinteroOutcome::DefendersWin &&
                  !r.player_won(),
              "Patintero 90 s timeout wins for defenders");
    }

    // 6. Crossing pause without Ice Candy vs skipped with Ice Candy
    {
        kanto::PatinteroRules no_buff;
        no_buff.reset(kanto::PatinteroRole::Attacker, false, 3);
        no_buff.set_defender_pos(2, 9, 6);
        no_buff.set_attacker_state(0, 12, 1, false, false);
        no_buff.set_attacker_state(2, 12, 5, false, false);
        no_buff.set_attacker_state(1, 10, 0, false, true);

        no_buff.step_tick(kanto::PatinteroDir::Up);  // 10 -> 9 (triggers 1-tick pause)
        int row_after_step_onto = no_buff.attacker(1).row;
        no_buff.set_defender_pos(2, 9, 6);
        no_buff.step_tick(kanto::PatinteroDir::Up);  // paused on row 9
        int row_during_pause = no_buff.attacker(1).row;
        no_buff.set_defender_pos(2, 9, 6);
        no_buff.step_tick(kanto::PatinteroDir::Up);  // resumes: 9 -> 8
        int row_after_pause = no_buff.attacker(1).row;
        CHECK(row_after_step_onto == 9 && row_during_pause == 9 && row_after_pause == 8,
              "Patintero crossing pause holds attacker 1 tick on line row without Ice Candy");

        kanto::PatinteroRules with_buff;
        with_buff.reset(kanto::PatinteroRole::Attacker, true, 3);
        with_buff.set_defender_pos(2, 9, 6);
        with_buff.set_attacker_state(0, 12, 1, false, false);
        with_buff.set_attacker_state(2, 12, 5, false, false);
        with_buff.set_attacker_state(1, 10, 0, false, true);

        with_buff.step_tick(kanto::PatinteroDir::Up);  // 10 -> 9 (no pause)
        with_buff.set_defender_pos(2, 9, 6);
        with_buff.step_tick(kanto::PatinteroDir::Up);  // 9 -> 8 immediately
        CHECK(with_buff.attacker(1).row == 8 && with_buff.lines_crossed_pips() == 1,
              "Patintero Ice Candy buff skips crossing pause");
    }

    // 7. No tile-swap phasing (attackers move -> check tags -> defenders move -> check tags)
    {
        kanto::PatinteroRules r;
        r.reset(kanto::PatinteroRole::Attacker, true, 3);
        r.set_defender_pos(0, 3, 6);
        r.set_defender_pos(1, 6, 6);
        r.set_defender_pos(2, 9, 6);
        // Center defender at (6, 3). Controlled attacker at (5, 3) moves Down to (6, 3)
        // while defender AI wants to move Up toward (1, 3). Pass 1 catches the tag before swap.
        r.set_defender_pos(3, 6, 3);
        r.set_attacker_state(0, 1, 3, false, true);
        r.set_attacker_state(1, 5, 3, false, true);
        r.set_attacker_state(2, 12, 5, false, false);
        r.step_tick(kanto::PatinteroDir::Down);
        CHECK(!r.attacker(1).alive,
              "Patintero two-pass tag check prevents tile-swap phasing");
    }

    // 8. Auto-switch control to next alive attacker when controlled attacker is tagged
    {
        kanto::PatinteroRules r;
        r.reset(kanto::PatinteroRole::Attacker, false, 3);
        r.set_defender_pos(2, 9, 3);
        r.set_attacker_state(0, 12, 1, false, true);
        r.set_attacker_state(1, 10, 3, false, true);  // controlled (ID 2)
        r.set_attacker_state(2, 12, 5, false, true);
        CHECK(r.controlled_actor_id() == 2, "Patintero starts controlling attacker ID 2");
        r.step_tick(kanto::PatinteroDir::Up);  // steps onto (9, 3) and gets tagged
        CHECK(!r.attacker(1).alive && r.controlled_actor_id() == 3,
              "Patintero auto-switches control to next alive attacker when tagged");
    }
}

static void test_patintero_payout() {
    kanto::GameState gs;
    kanto::PatinteroRules rules;
    const int starting_pesos = gs.pesos();

    // At timeout the defenders win, so changing the player's role gives a win or a loss.
    auto finish_at_timeout = [&](kanto::PatinteroRole role) {
        rules.reset(role, false);
        rules.set_elapsed_ms(kanto::kPatinteroDurationMs - kanto::kPatinteroTickMs);
        return rules.step_tick(kanto::PatinteroDir::None, gs);
    };

    auto tick = finish_at_timeout(kanto::PatinteroRole::Defender);
    CHECK(rules.player_won() && tick.paid_pesos == 20 && gs.pesos() == starting_pesos + 20,
          "Patintero first win pays P20 into the shared wallet");

    tick = rules.step_tick(kanto::PatinteroDir::None, gs);
    CHECK(!tick.match_ended_this_tick && tick.paid_pesos == 0 && gs.pesos() == starting_pesos + 20,
          "Patintero ticking a finished win again pays nothing");

    tick = finish_at_timeout(kanto::PatinteroRole::Attacker);
    CHECK(rules.is_over() && !rules.player_won() && tick.paid_pesos == 0 &&
              gs.pesos() == starting_pesos + 20,
          "Patintero loss between wins leaves the wallet unchanged");

    tick = finish_at_timeout(kanto::PatinteroRole::Defender);
    CHECK(rules.player_won() && tick.paid_pesos == 20 && gs.pesos() == starting_pesos + 40 &&
              gs.can_pay_patintero(),
          "Patintero second win pays P20 with one paid win still available");

    tick = finish_at_timeout(kanto::PatinteroRole::Defender);
    CHECK(rules.player_won() && tick.paid_pesos == 20 && gs.pesos() == starting_pesos + 60 &&
              !gs.can_pay_patintero(),
          "Patintero third win pays P20 and uses the last daily payout");

    tick = finish_at_timeout(kanto::PatinteroRole::Defender);
    CHECK(rules.player_won() && tick.paid_pesos == 0 && gs.pesos() == starting_pesos + 60,
          "Patintero fourth win pays nothing");
}

int main() {
    test_vector();
    test_stack();
    test_bst_and_avl();
    test_pogs_rules();
    test_game_state_integration();
    test_fixed_array();
    test_grid();
    test_patintero_rules();
    test_patintero_payout();

    std::printf("\nSummary: %d passed, %d failed\n", g_tests_passed, g_tests_failed);
    return g_tests_failed == 0 ? 0 : 1;
}
