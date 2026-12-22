#include "../src/adt/avl.h"
#include "../src/adt/hash_table.h"
#include "../src/adt/heap.h"
#include "../src/adt/bst.h"
#include "../src/adt/fixed_array.h"
#include "../src/adt/stack.h"
#include "../src/adt/vector.h"
#include "../src/rules/game_state.h"
#include "../src/rules/store_rules.h"
#include "../src/rules/bunot_rules.h"
#include "../src/rules/patintero_rules.h"
#include "../src/rules/pogs_loot.h"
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

#include "deque_dll_tests.h"
static bool approx_eq(double a, double b, double eps = 1e-6) {
    return std::fabs(a - b) <= eps;
}

static void test_hash_table() {
    kanto::HashTable<int, std::string> table;
    CHECK(table.empty() && table.size() == 0, "HashTable starts empty");
    table.put(7, "first");
    table.put(7, "second");
    std::string value;
    CHECK(table.get(7, value) && value == "second" && table.size() == 1,
          "HashTable overwrites without adding another key");
    CHECK(table.contains(7) && !table.contains(8), "HashTable contains finds existing keys");
    value = "unchanged";
    CHECK(!table.get(8, value) && value == "unchanged", "HashTable missing get leaves output alone");
    CHECK(table.remove(7) && !table.remove(7) && table.empty(), "HashTable removes once");

    kanto::HashTable<std::string, int> names;
    names.put("candy", 8);
    names.put("", 2);
    int qty = 0;
    CHECK(names.get("candy", qty) && qty == 8 && names.get("", qty) && qty == 2,
          "HashTable supports string keys including empty strings");
    for (int i = -500; i < 500; ++i) table.put(i, std::to_string(i));
    bool all_found = table.size() == 1000;
    for (int i = -500; i < 500; ++i) {
        if (!table.get(i, value) || value != std::to_string(i)) all_found = false;
    }
    CHECK(all_found, "HashTable keeps 1000 signed integer keys through resizes");
    for (int i = 0; i < 1000; ++i) names.put(std::to_string(i), i);
    bool strings_found = true;
    for (int i = 0; i < 1000; ++i) {
        if (!names.get(std::to_string(i), qty) || qty != i) strings_found = false;
    }
    CHECK(strings_found, "HashTable keeps 1000 string keys through resizes");
    bool visited[1000]{};
    int visits = 0;
    bool pairs_match = true;
    table.for_each([&](const int& key, const std::string& text) {
        if (key < -500 || key >= 500 || visited[key + 500] || text != std::to_string(key)) {
            pairs_match = false;
        } else {
            visited[key + 500] = true;
        }
        ++visits;
    });
    CHECK(pairs_match && visits == 1000, "HashTable for_each visits each pair exactly once");
    kanto::HashTable<int, std::string> copied(table);
    kanto::HashTable<int, std::string> assigned;
    assigned.put(9999, "old");
    assigned = table;
    auto* self = &assigned;
    assigned = *self;
    table.clear();
    copied.put(0, "changed");
    CHECK(table.empty() && copied.get(0, value) && value == "changed" &&
          assigned.get(0, value) && value == "0" && !assigned.contains(9999),
          "HashTable copies and assignment own independent chains");
    table.put(42, "reused");
    CHECK(table.get(42, value) && value == "reused", "HashTable can be reused after clear");

    kanto::HashTable<int, int> collisions;
    int keys[4]{};
    int count = 0;
    const unsigned bucket = kanto::hash_of(0) % 16;
    for (int key = 0; count < 4; ++key) {
        if (kanto::hash_of(key) % 16 == bucket) keys[count++] = key;
    }
    for (int i = 0; i < 4; ++i) collisions.put(keys[i], i);
    CHECK(collisions.remove(keys[2]) && collisions.remove(keys[3]) &&
          collisions.get(keys[1], qty) && qty == 1 && collisions.get(keys[0], qty) && qty == 0,
          "HashTable handles colliding keys and removes middle and head nodes");
    CHECK(collisions.remove(keys[0]) && collisions.remove(keys[1]) && collisions.empty(),
          "HashTable removes tail and final collision nodes");
}

static void test_heap() {
    kanto::Heap<int> heap;
    CHECK(heap.empty() && heap.size() == 0, "Heap starts empty");
    const int input[] = {9, 2, -3, 2, 7, 0};
    const int expected[] = {-3, 0, 2, 2, 7, 9};
    for (int value : input) heap.push(value);
    CHECK(heap.peek_min() == -3 && heap.peek_min() == -3 && heap.size() == 6,
          "Heap peek does not remove the minimum");
    bool sorted = true;
    for (int value : expected) if (heap.pop_min() != value) sorted = false;
    CHECK(sorted && heap.empty(), "Heap returns sorted values including duplicates");
    std::mt19937 rng(123u);
    std::uniform_int_distribution<int> random(-10000, 10000);
    for (int i = 0; i < 1000; ++i) heap.push(random(rng));
    kanto::Heap<int> copied(heap);
    kanto::Heap<int> assigned;
    assigned.push(-99999);
    assigned = heap;
    auto* self = &assigned;
    assigned = *self;
    int previous = -10001;
    sorted = true;
    while (!heap.empty()) {
        int current = heap.pop_min();
        if (current < previous) sorted = false;
        previous = current;
    }
    CHECK(sorted, "Heap returns 1000 random items in sorted order");
    copied.pop_min();
    CHECK(copied.size() == 999 && assigned.size() == 1000,
          "Heap copies and assignment have independent storage");
    assigned.clear();
    assigned.push(42);
    CHECK(assigned.size() == 1 && assigned.pop_min() == 42 && assigned.empty(),
          "Heap can be reused after clear");
}

static void test_inventory() {
    kanto::GameState state;
    CHECK(state.item_count("missing") == 0 && !state.use_item("missing"),
          "Inventory missing item cannot be used");
    state.add_item("candy", 3);
    state.add_item("candy", 2);
    state.add_item("softdrinks", 1);
    state.add_item("candy", 0);
    state.add_item("candy", -1);
    CHECK(state.item_count("candy") == 5 && state.item_count("softdrinks") == 1,
          "Inventory accumulates by key and ignores nonpositive quantities");
    for (int i = 0; i < 5; ++i) state.use_item("candy");
    CHECK(state.item_count("candy") == 0 && !state.use_item("candy") &&
          state.item_count("softdrinks") == 1, "Inventory consumes exactly the available items");
    state.add_item("candy", 1);
    kanto::GameState copy(state);
    state.use_item("candy");
    CHECK(copy.item_count("candy") == 1 && state.item_count("candy") == 0,
          "Copied game states keep independent inventories");
}

static void test_event_scheduler() {
    kanto::EventScheduler scheduler;
    scheduler.schedule(kanto::EventKind::CustomerArrives, 4.0, 1);
    scheduler.schedule(kanto::EventKind::NightFalls, 2.0, 2);
    scheduler.schedule(kanto::EventKind::CustomerArrives, 4.0, 3);
    kanto::Event event;
    CHECK(!scheduler.pop_due(1.99, event), "Scheduler never fires early");
    CHECK(scheduler.pop_due(2.0, event) && event.number == 2,
          "Scheduler fires the earliest event first");
    CHECK(scheduler.pop_due(4.0, event) && event.number == 1 &&
          scheduler.pop_due(4.0, event) && event.number == 3 && !scheduler.pop_due(4.0, event),
          "Scheduler breaks time ties by insertion order and removes each event once");
    kanto::GameState state;
    state.schedule(kanto::EventKind::CustomerArrives, 2.0, 7);
    state.advance_time(1.0f);
    CHECK(state.drain_events().empty(), "GameState does not publish future events");
    state.advance_time(1.0f);
    auto fired = state.drain_events();
    CHECK(fired.size() == 1 && fired[0].number == 7 && state.drain_events().empty(),
          "GameState drains due events exactly once");
    state.opponent_bag(kanto::OpponentId::Buboy).clear();
    CHECK(state.patintero_wins_left() == 3, "Patintero shows 3 paid wins left before any win");
    for (int i = 0; i < 3; ++i) state.record_patintero_win();
    CHECK(state.patintero_wins_left() == 0 && !state.can_pay_patintero(),
          "Patintero shows 0 paid wins left after 3 wins");
    state.schedule(kanto::EventKind::Dawn, 1.0);
    state.advance_time(2.0f);
    CHECK(state.day() == 2 && state.opponent_bag(kanto::OpponentId::Buboy).size() == 3 &&
          state.can_pay_patintero() && state.minute_of_day() == 541,
          "Scheduled dawn resets daily state at its trigger time, then advances remaining time");
    fired = state.drain_events();
    CHECK(fired.size() == 1 && fired[0].kind == kanto::EventKind::Dawn,
          "Dawn is available to activities for restocking");
    state.schedule(kanto::EventKind::CustomerArrives, 1.0, 8);
    state.advance_time(-1.0f);
    CHECK(state.drain_events().empty(), "Negative time does not run events");
    state.advance_time(1.0f);
    CHECK(state.drain_events().size() == 1, "Events remain scheduled after invalid time input");
}

static bool same_ints(const kanto::Vector<int>& a, const kanto::Vector<int>& b) {
    if (a.size() != b.size()) return false;
    for (int i = 0; i < a.size(); ++i) if (a[i] != b[i]) return false;
    return true;
}

static void test_save_state() {
    kanto::GameState original;
    original.sleep_to_dawn();
    original.spend(17);
    original.add_item("candy", 7);
    original.add_item("ice_candy", 2);
    original.add_pog(30);
    original.remove_pog(30);
    original.add_pog(28);
    original.record_patintero_win();
    original.record_bet(3);
    original.set_buff(kanto::Buff::IceCandy, true);
    original.set_buff(kanto::Buff::Softdrinks, true);
    original.opponent_bag(kanto::OpponentId::Tisoy).clear();
    original.opponent_bag(kanto::OpponentId::Ineng).push_back(29);
    original.advance_time(17.25f);
    original.schedule(kanto::EventKind::CustomerArrives, 3.0, 12);
    original.schedule(kanto::EventKind::NightFalls, 3.0, 13);
    auto saved = original.export_state();
    kanto::GameState restored;
    CHECK(restored.import_state(saved), "Save restores a busy state into a fresh game");
    auto loaded = restored.export_state();
    bool all_match = saved.pesos == loaded.pesos && saved.day == loaded.day &&
        saved.time_of_day == loaded.time_of_day && saved.patintero_wins_today == loaded.patintero_wins_today &&
        same_ints(saved.bag, loaded.bag) && same_ints(saved.album, loaded.album) &&
        same_ints(saved.betting_history, loaded.betting_history) &&
        saved.buffs[0] == loaded.buffs[0] && saved.buffs[1] == loaded.buffs[1] &&
        saved.elapsed_seconds == loaded.elapsed_seconds;
    for (int i = 0; i < kanto::kOpponentCount; ++i) {
        all_match = all_match && same_ints(saved.opponent_bags[i], loaded.opponent_bags[i]);
    }
    CHECK(all_match && restored.item_count("candy") == 7 && restored.item_count("ice_candy") == 2 &&
          restored.album_has(30), "Save preserves wallet, day, clock, wins, bags, album, items, history and buffs");
    restored.drain_events();
    restored.advance_time(3.0f);
    auto fired = restored.drain_events();
    CHECK(fired.size() == 2 && fired[0].number == 12 && fired[1].number == 13,
          "Save preserves future events and their stable tie order");
    kanto::SaveData bad = saved;
    bad.version = 2;
    CHECK(!original.import_state(bad), "Save rejects unknown versions");
    bad = saved; bad.pesos = -1;
    CHECK(!original.import_state(bad), "Save rejects negative pesos");
    bad = saved; bad.bag.push_back(31);
    CHECK(!original.import_state(bad), "Save rejects invalid pog design ids");
    bad = saved; bad.album.clear();
    CHECK(!original.import_state(bad), "Save rejects bags whose designs are missing from the album");
    bad = saved; bad.items.push_back({"candy", 1});
    CHECK(!original.import_state(bad), "Save rejects duplicate item entries");
    bad = saved; bad.items[0].qty = -2;
    CHECK(!original.import_state(bad), "Save rejects negative item counts");
    bad = saved; bad.day = 0;
    CHECK(!original.import_state(bad), "Save rejects invalid days");
    bad = saved; bad.time_of_day = std::nanf("");
    CHECK(!original.import_state(bad), "Save rejects nonfinite clock values");
    bad = saved; bad.opponent_bags[0].push_back(0);
    CHECK(!original.import_state(bad), "Save rejects invalid NPC collections");
    bad = saved; bad.scheduled_events[0].time = -1.0;
    CHECK(!original.import_state(bad), "Save rejects invalid event times");
    CHECK(original.pesos() == saved.pesos && original.day() == saved.day &&
          original.item_count("candy") == 7 && same_ints(original.bag(), saved.bag),
          "Rejected saves leave the live state unchanged");
    original.set_minute_of_day(1320);
    saved = original.export_state();
    CHECK(restored.import_state(saved) && restored.consume_curfew_reached() &&
          !restored.consume_curfew_reached(), "Save restores pending curfew exactly once");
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

    // for_each_node reports each key with its complete-tree slot (root 1, children 2s and 2s + 1)
    long long slot_of_10 = 0, slot_of_20 = 0, slot_of_30 = 0;
    int visited = 0;
    lr.for_each_node([&](int key, long long slot) {
        ++visited;
        if (key == 10) slot_of_10 = slot;
        if (key == 20) slot_of_20 = slot;
        if (key == 30) slot_of_30 = slot;
    });
    CHECK(visited == 3 && slot_of_20 == 1 && slot_of_10 == 2 && slot_of_30 == 3,
          "AVL for_each_node gives the rotated tree 20 (root), 10 (left), 30 (right)");

    long long deepest = 0;
    int chain_nodes = 0;
    kanto::BST<int> chain;
    chain.insert(1);
    chain.insert(2);
    chain.insert(3);
    chain.for_each_node([&](int, long long slot) {
        ++chain_nodes;
        if (slot > deepest) deepest = slot;
    });
    CHECK(chain_nodes == 3 && deepest == 7, "BST for_each_node shows a sorted insert leaning right (slots 1, 3, 7)");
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
    CHECK(approx_eq(kanto::sweet_spot_width(none, false), 0.12),
          "Default sweet spot base width is 0.12");
    CHECK(kanto::sweet_spot_width(bigat, false) < kanto::sweet_spot_width(none, false) &&
          kanto::sweet_spot_width(none, false) < kanto::sweet_spot_width(gilid, false),
          "Sweet spot width orders bigat < none < gilid");
    CHECK(approx_eq(kanto::sweet_spot_width(none, true), 0.18),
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

    // Strict turn alternation tests (never grants extra turn on flips)
    int p_pogs5[5] = {1, 2, 3, 4, 5};
    int o_pogs5[5] = {6, 7, 8, 9, 10};
    std::mt19937 rng_alt(42u);
    kanto::PogsMatchState turn_state;
    turn_state.turn = kanto::MatchSide::Player;
    turn_state.stack = kanto::build_stack(p_pogs5, 5, o_pogs5, 5, rng_alt);
    bool always_alternated = true;
    bool saw_multi_flip_switch = false;
    bool saw_zero_flip_switch = false;
    for (int i = 0; i < 60 && !turn_state.is_over(); ++i) {
        kanto::MatchSide before = turn_state.turn;
        kanto::SlamAttempt att = (i == 0) ? kanto::SlamAttempt{1.0, 1.0} : kanto::SlamAttempt{0.0, 0.0};
        kanto::SlamOutcome step = kanto::resolve_slam(turn_state, att, rng_alt);
        kanto::MatchSide expected_next = (before == kanto::MatchSide::Player)
                                             ? kanto::MatchSide::Opponent
                                             : kanto::MatchSide::Player;
        if (turn_state.turn != expected_next) {
            always_alternated = false;
        }
        if (step.flipped_count >= 3 && turn_state.turn == expected_next) {
            saw_multi_flip_switch = true;
        }
        if (step.flipped_count == 0 && turn_state.turn == expected_next) {
            saw_zero_flip_switch = true;
        }
    }
    CHECK(always_alternated && turn_state.is_over(),
          "Turns strictly alternate on every slam through the last slam of the match");
    CHECK(saw_multi_flip_switch, "Turn passes even after flipping 3+ pogs");
    CHECK(saw_zero_flip_switch, "Turn passes after flipping 0 pogs");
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

    CHECK(gs.time_of_day() == kanto::GameState::kStartOfDay && gs.minute_of_day() == 540,
          "GameState starts at 9:00 AM (540 minutes)");

    CHECK(kanto::minutes_for_hits(0) == 10, "minutes_for_hits(0) == 10");
    CHECK(kanto::minutes_for_hits(9) == 10, "minutes_for_hits(9) == 10");
    CHECK(kanto::minutes_for_hits(10) == 20, "minutes_for_hits(10) == 20");
    CHECK(kanto::minutes_for_hits(19) == 20, "minutes_for_hits(19) == 20");
    CHECK(kanto::minutes_for_hits(20) == 30, "minutes_for_hits(20) == 30");
    CHECK(kanto::minutes_for_hits(29) == 30, "minutes_for_hits(29) == 30");
    CHECK(kanto::minutes_for_hits(30) == 30, "minutes_for_hits(30) == 30");
    CHECK(kanto::minutes_for_hits(50) == 30, "minutes_for_hits(50) == 30");

    gs.apply_activity_time(20);
    CHECK(gs.minute_of_day() == 560, "apply_activity_time(20) advances 9:00 AM to 9:20 AM");
    gs.apply_activity_time(0);
    CHECK(gs.minute_of_day() == 560, "apply_activity_time(0) makes no change");
    gs.apply_activity_time(10000);
    CHECK(gs.minute_of_day() == kanto::GameState::kDayEndMinutes, "apply_activity_time clamps at 10:00 PM");
    CHECK(gs.curfew_reached() && gs.consume_curfew_reached(),
          "Curfew triggers once when apply_activity_time crosses 10:00 PM");
    CHECK(!gs.curfew_reached() && !gs.consume_curfew_reached(),
          "Curfew does not fire twice on the same day");
    gs.advance_time(60.0f);
    CHECK(!gs.curfew_reached(), "Further advance_time on same day does not retrigger curfew");

    gs.opponent_bag(kanto::OpponentId::Buboy).clear();
    gs.sleep_to_dawn();
    CHECK(gs.day() == 2 && gs.opponent_bag(kanto::OpponentId::Buboy).size() == 3,
          "sleep_to_dawn advances day and gives broke NPC +3 commons");
    CHECK(gs.time_of_day() == kanto::GameState::kStartOfDay && gs.minute_of_day() == 540,
          "sleep_to_dawn resets next day to 9:00 AM");
    CHECK(!gs.curfew_reached(), "sleep_to_dawn clears curfew for next day");
    gs.advance_time(600.0f);
    CHECK(gs.curfew_reached() && gs.consume_curfew_reached(),
          "Curfew triggers again on day 2 when advance_time reaches 10:00 PM");
    gs.set_minute_of_day(1310);  // 9:50 PM
    gs.apply_activity_time(20);
    CHECK(!gs.curfew_reached(), "Curfew still cannot fire twice on day 2");

    kanto::GameState gs_jump;
    gs_jump.set_minute_of_day(1310);  // 9:50 PM
    CHECK(!gs_jump.curfew_reached(), "9:50 PM is before curfew");
    gs_jump.apply_activity_time(20);
    CHECK(gs_jump.curfew_reached() && gs_jump.consume_curfew_reached(),
          "9:50 PM + 20 min jump triggers curfew");

    // Per-NPC availability schedule tests
    CHECK(kanto::npc_available("buboy", 9 * 60) && kanto::npc_available("court", 9 * 60) &&
          kanto::npc_available("bench", 9 * 60) && kanto::npc_available("aling_nena", 9 * 60),
          "All activity NPCs available at 9:00 AM");
    CHECK(!kanto::npc_available("court", 18 * 60) && kanto::npc_available("bench", 18 * 60),
          "At 6:00 PM Patintero court closes while bench stays open");
    CHECK(!kanto::npc_available("bench", 19 * 60) && kanto::npc_available("shed", 19 * 60) &&
          kanto::npc_available("store", 19 * 60),
          "At 7:00 PM bench closes while Buboy (shed) and Aling Nena (store) stay open");
    CHECK(!kanto::npc_available("shed", 20 * 60) && kanto::npc_available("store", 20 * 60),
          "At 8:00 PM Buboy goes home while Aling Nena stays open");
    CHECK(!kanto::npc_available("store", 21 * 60) && !kanto::any_activity_available(21 * 60),
          "At 9:00 PM Aling Nena closes and no activities remain available");
    CHECK(kanto::npc_available("bahay", 21 * 60), "Bahay is always available");
    CHECK(kanto::npc_closed_hint("shed", 20 * 60) == "Buboy went home. Come back tomorrow.",
          "Closed hint names Buboy while store is still open");
    CHECK(kanto::npc_closed_hint("shed", 21 * 60) == "It is too late to play. Head home and get some sleep.",
          "Closed hint falls back to too-late line when nobody is available");
}

static void test_clock_and_night() {
    auto near_eq = [](float a, float b) -> bool {
        float d = a - b;
        return d < 0.0005f && d > -0.0005f;
    };
    kanto::GameState gs;
    struct Case {
        int minute;
        float expected_tod;
        bool expected_night;
        const char* label;
    };
    const Case cases[] = {
        {4 * 60 + 59, 299.0f / 1440.0f, true, "4:59 is night"},
        {5 * 60, 300.0f / 1440.0f, false, "5:00 is dawn (not night)"},
        {6 * 60, 0.25f, false, "6:00 maps to 0.25"},
        {9 * 60, 0.375f, false, "9:00 maps to 0.375"},
        {12 * 60, 0.5f, false, "12:00 maps to 0.5"},
        {16 * 60, 960.0f / 1440.0f, false, "16:00 maps to 2/3 (not night)"},
        {18 * 60, 0.75f, false, "18:00 maps to 0.75 (not night)"},
        {19 * 60 + 59, 1199.0f / 1440.0f, false, "19:59 is dusk (not night)"},
        {20 * 60, 1200.0f / 1440.0f, true, "20:00 is night"},
        {22 * 60, 1320.0f / 1440.0f, true, "22:00 is night"},
    };
    for (const auto& c : cases) {
        gs.set_minute_of_day(c.minute);
        CHECK(gs.minute_of_day() == c.minute && near_eq(gs.time_of_day(), c.expected_tod), c.label);
        CHECK(gs.is_night() == c.expected_night, c.label);
    }
}

static void test_december_calendar() {
    CHECK(kanto::date_label_for_day(1) == "Dec 18", "day 1 is Dec 18");
    CHECK(kanto::date_label_for_day(2) == "Dec 19", "day 2 is Dec 19");
    CHECK(kanto::date_label_for_day(7) == "Dec 24", "day 7 is Dec 24");
    CHECK(kanto::date_label_for_day(14) == "Dec 31", "day 14 is Dec 31");
    CHECK(kanto::date_label_for_day(15) == "Dec 31", "after Dec 31 it stays Dec 31");
    CHECK(kanto::date_label_for_day(500) == "Dec 31", "far past the end it stays Dec 31");
    CHECK(kanto::date_label_for_day(0) == "Dec 18", "a bad day number does not go before Dec 18");
    kanto::GameState gs;
    CHECK(gs.date_label() == "Dec 18", "a new game starts on Dec 18");
    gs.sleep_to_dawn();
    CHECK(gs.day() == 2 && gs.date_label() == "Dec 19", "sleeping moves the date forward by one");
}

static void test_rain_schedule() {
    const kanto::DayWeather day1 = kanto::weather_for_day(1);
    CHECK(!day1.has_rain, "Day 1 is always sunny");

    int rainy_days = 0;
    bool prev_rainy = false;
    bool all_non_adjacent = true;
    bool all_windows_valid = true;
    bool all_single_shower = true;

    for (int d = 1; d <= 28; ++d) {
        const kanto::DayWeather w = kanto::weather_for_day(d);
        const kanto::DayWeather w_repeat = kanto::weather_for_day(d);
        if (w.has_rain != w_repeat.has_rain || w.start_minute != w_repeat.start_minute ||
            w.end_minute != w_repeat.end_minute) {
            all_single_shower = false;
        }
        if (w.has_rain) {
            ++rainy_days;
            if (prev_rainy) {
                all_non_adjacent = false;
            }
            const int dur = w.end_minute - w.start_minute;
            if (w.start_minute < 11 * 60 || w.start_minute > 16 * 60 ||
                dur < 60 || dur > 120 || w.end_minute > 17 * 60 + 30) {
                all_windows_valid = false;
            }
            int transitions = 0;
            bool was_rain = false;
            for (int m = 0; m < kanto::GameState::kMinutesPerDay; ++m) {
                const bool r = kanto::is_raining_at(d, m);
                if (r && !was_rain) {
                    ++transitions;
                }
                was_rain = r;
            }
            if (transitions != 1) {
                all_single_shower = false;
            }
        }
        prev_rainy = w.has_rain;
    }

    CHECK(rainy_days >= 4 && rainy_days <= 8, "28 days have 4..8 rainy days");
    CHECK(all_non_adjacent, "No two rainy days are adjacent across 28 days");
    CHECK(all_windows_valid, "All showers start 11:00..16:00, last 60..120m, end before golden hour");
    CHECK(all_single_shower, "Every rainy day has exactly one deterministic shower");
}

static void test_pogs_loot() {
    std::mt19937 rng(2026);
    const kanto::PogRarity rarities[] = {
        kanto::PogRarity::Common,
        kanto::PogRarity::Uncommon,
        kanto::PogRarity::Rare,
        kanto::PogRarity::Legendary,
    };
    bool rarity_ok = true;
    for (kanto::PogRarity r : rarities) {
        for (int i = 0; i < 40; ++i) {
            const int id = kanto::roll_design(r, rng);
            if (!kanto::is_valid_pog_id(id) || kanto::get_pog_design(id).rarity != r) {
                rarity_ok = false;
            }
        }
    }
    CHECK(rarity_ok, "roll_design always returns a valid pog id of the requested rarity");

    bool pack_ok = true;
    for (int i = 0; i < 50; ++i) {
        int pack[3]{};
        kanto::roll_blind_pack(rng, pack);
        for (int j = 0; j < 3; ++j) {
            if (!kanto::is_valid_pog_id(pack[j])) {
                pack_ok = false;
            }
        }
    }
    CHECK(pack_ok, "roll_blind_pack always produces 3 valid pog ids");

    bool no_legendary = true;
    for (int i = 0; i < 5000; ++i) {
        int pack[3]{};
        kanto::roll_blind_pack(rng, pack);
        for (int j = 0; j < 3; ++j) {
            if (kanto::get_pog_design(pack[j]).rarity == kanto::PogRarity::Legendary) no_legendary = false;
        }
    }
    CHECK(no_legendary, "roll_blind_pack never gives a legendary (Bunot-Bunot is the only source)");

    std::mt19937 rng_a(42);
    std::mt19937 rng_b(42);
    int pack_a[3]{};
    int pack_b[3]{};
    kanto::roll_blind_pack(rng_a, pack_a);
    kanto::roll_blind_pack(rng_b, pack_b);
    CHECK(pack_a[0] == pack_b[0] && pack_a[1] == pack_b[1] && pack_a[2] == pack_b[2],
          "roll_blind_pack is deterministic for a fixed seed");
}

static void test_bunot_rules() {
    using namespace kanto;
    GameState state;
    state.earn(1000);
    BunotGame game(state, 123u);
    const int expected[6] = {10, 8, 5, 4, 2, 1};
    bool full_board = game.board_number() == 1;
    for (int i = 0; i < 6; ++i) {
        full_board = full_board && game.prizes_left(static_cast<PrizeKind>(i)) == expected[i];
    }
    CHECK(full_board, "Bunot starts with the exact 30-paper prize distribution");
    const int start_money = state.pesos();
    CHECK(game.draw(-1).error == DrawError::InvalidSlot && game.draw(30).error == DrawError::InvalidSlot &&
          state.pesos() == start_money, "Bunot invalid slots do not charge the player");
    bool seen[31]{};
    int counts[6]{};
    int legendary = 0;
    bool unique = true;
    bool rewards_match = true;
    bool counts_match = true;
    bool reset_at_end = true;
    for (int slot = 0; slot < 30; ++slot) {
        const int money = state.pesos();
        const int candy = state.item_count("candy");
        const int bag_size = state.bag().size();
        const DrawResult result = game.draw(slot);
        if (!result.ok || result.number < 1 || result.number > 30 || seen[result.number]) {
            unique = false;
            continue;
        }
        seen[result.number] = true;
        const int kind = static_cast<int>(result.prize.kind);
        ++counts[kind];
        const int cash_prize = result.prize.kind == PrizeKind::Peso5 ? 5 : 0;
        rewards_match = rewards_match && state.pesos() == money - 5 + cash_prize &&
            state.item_count("candy") == candy + (result.prize.kind == PrizeKind::Candy ? 1 : 0) &&
            state.bag().size() == bag_size + result.pog_count;
        const int expected_pogs = result.prize.kind == PrizeKind::BlindPack ? 3 :
            (result.prize.kind == PrizeKind::RarePog || result.prize.kind == PrizeKind::LegendaryPog ? 1 : 0);
        rewards_match = rewards_match && result.pog_count == expected_pogs;
        for (int i = 0; i < result.pog_count; ++i) {
            rewards_match = rewards_match && is_valid_pog_id(result.design_ids[i]) &&
                state.bag()[bag_size + i] == result.design_ids[i] && state.album_has(result.design_ids[i]);
            if (result.prize.kind == PrizeKind::RarePog) {
                rewards_match = rewards_match && get_pog_design(result.design_ids[i]).rarity == PogRarity::Rare;
            }
        }
        if (result.prize.kind == PrizeKind::LegendaryPog) legendary = result.design_ids[0];
        reset_at_end = reset_at_end && result.new_board == (slot == 29);
        if (slot < 29) {
            for (int i = 0; i < 6; ++i) {
                counts_match = counts_match && game.prizes_left(static_cast<PrizeKind>(i)) == expected[i] - counts[i];
            }
            const int after_money = state.pesos();
            CHECK(game.slot_removed(slot) && game.draw(slot).error == DrawError::SlotAlreadyOpen &&
                  state.pesos() == after_money, "Bunot already-open paper cannot be bought twice");
        }
    }
    CHECK(unique, "Bunot 30 draws reveal all 30 distinct numbers");
    bool exact_prizes = true;
    for (int i = 0; i < 6; ++i) exact_prizes = exact_prizes && counts[i] == expected[i];
    CHECK(exact_prizes && counts_match, "Bunot prize counts and remaining counts match every draw");
    CHECK(rewards_match, "Bunot charges P5 and awards candy, cash, pogs and album stamps correctly");
    CHECK(reset_at_end && game.board_number() == 2 && !game.slot_removed(0),
          "Bunot starts a fresh board exactly after the thirtieth draw");
    int next_legendary = 0;
    for (int slot = 0; slot < 30; ++slot) {
        const DrawResult result = game.draw(slot);
        if (result.prize.kind == PrizeKind::LegendaryPog) next_legendary = result.design_ids[0];
    }
    CHECK(legendary == 29 && next_legendary == 30 && game.board_number() == 3,
          "Bunot legendary designs alternate between boards");

    GameState poor;
    poor.spend(50);
    BunotGame poor_game(poor, 123u);
    CHECK(poor_game.draw(0).error == DrawError::NotEnoughPesos && !poor_game.slot_removed(0) &&
          poor_game.prizes_left(PrizeKind::Nothing) == 10 && poor.bag().size() == 10,
          "Bunot unaffordable draw leaves the board and rewards unchanged");
    poor.earn(5);
    GameState control;
    control.spend(45);
    BunotGame control_game(control, 123u);
    const DrawResult after_failure = poor_game.draw(0);
    const DrawResult clean = control_game.draw(0);
    CHECK(after_failure.ok && after_failure.number == clean.number && poor.pesos() == control.pesos(),
          "Bunot exact P5 balance works and failed draws do not consume randomness");

    GameState first, second;
    first.earn(1000); second.earn(1000);
    BunotGame a(first, 987u), b(second, 987u);
    bool same = true;
    for (int i = 0; i < 60; ++i) {
        const DrawResult left = a.draw(i % 30), right = b.draw(i % 30);
        same = same && left.number == right.number && left.prize.kind == right.prize.kind &&
            left.pog_count == right.pog_count;
        for (int j = 0; j < left.pog_count; ++j) same = same && left.design_ids[j] == right.design_ids[j];
    }
    CHECK(same, "Bunot same seed repeats boards and prizes across two boards");
    BunotGame reopened(poor, 999u);
    CHECK(reopened.slot_removed(0) && reopened.draw(0).error == DrawError::SlotAlreadyOpen,
          "Bunot reopening with the same GameState preserves removed papers");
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

static void test_patintero_court_and_starting_positions() {
    using Tile = kanto::PatinteroTile;
    const kanto::PatinteroRules match;
    const auto& court = match.court();
    CHECK(court.rows() == 13 && court.cols() == 7, "Patintero court has 13 rows and 7 columns");

    for (int row = 0; row < 13; ++row) {
        bool row_matches = true;
        for (int col = 0; col < 7; ++col) {
            Tile expected = Tile::Road;
            if (row == 0) {
                expected = Tile::FinishZone;
            } else if (row == 12) {
                expected = Tile::StartZone;
            } else if (row == 3 || row == 6 || row == 9) {
                expected = (col == 3) ? Tile::Intersection : Tile::HorizontalLine;
            } else if (col == 3) {
                expected = Tile::CenterLine;
            }

            Tile actual;
            if (!court.get(row, col, actual) || actual != expected) {
                row_matches = false;
            }
        }
        const std::string label = "Patintero court layout on row " + std::to_string(row);
        CHECK(row_matches, label.c_str());
    }

    struct StartTile {
        int id;
        int row;
        int col;
    };
    const StartTile attackers[] = {{1, 12, 1}, {2, 12, 3}, {3, 12, 5}};
    const StartTile defenders[] = {{11, 3, 1}, {12, 6, 5}, {13, 9, 3}, {14, 6, 3}};
    for (int i = 0; i < 3; ++i) {
        const auto& player = match.attacker(i);
        const auto& start = attackers[i];
        const std::string label = "Patintero starting tile for attacker " + std::to_string(start.id);
        CHECK(player.id == start.id && player.row == start.row && player.col == start.col, label.c_str());
    }
    for (int i = 0; i < 4; ++i) {
        const auto& player = match.defender(i);
        const auto& start = defenders[i];
        const std::string label = "Patintero starting tile for defender " + std::to_string(start.id);
        CHECK(player.id == start.id && player.row == start.row && player.col == start.col, label.c_str());
    }
}

static void test_patintero_movement_per_tick() {
    using Role = kanto::PatinteroRole;
    using Dir = kanto::PatinteroDir;
    const Role roles[] = {Role::Attacker, Role::Defender};
    const Dir inputs[] = {
        Dir::Up, Dir::Down, Dir::Left, Dir::Right,
        Dir::UpLeft, Dir::DownLeft, Dir::DownRight, Dir::UpRight,
        Dir::None,
    };

    auto check_step = [](const auto& previous, const auto& current) {
        int dr = std::abs(current.row - previous.row);
        int dc = std::abs(current.col - previous.col);
        int chebyshev = dr > dc ? dr : dc;
        const std::string label = "Patintero player " + std::to_string(current.id) +
                                  " moves at most one tile per tick";
        CHECK(chebyshev <= 1, label.c_str());
    };

    for (Role role : roles) {
        kanto::PatinteroRules match;
        match.reset(role, false);
        for (Dir input : inputs) {
            const kanto::PatinteroRules before = match;
            match.step_tick(input);
            for (int i = 0; i < kanto::kPatinteroAttackerCount; ++i) {
                check_step(before.attacker(i), match.attacker(i));
            }
            for (int i = 0; i < kanto::kPatinteroDefenderCount; ++i) {
                check_step(before.defender(i), match.defender(i));
            }
        }
    }
}

static void test_patintero_rules() {
    {
        using Dir = kanto::PatinteroDir;
        kanto::PatinteroRules match;
        match.set_attacker_state(0, 12, 0, false, false);
        match.set_attacker_state(1, 10, 0);
        match.set_attacker_state(2, 12, 5);
        match.set_defender_pos(2, 9, 0);
        CHECK(match.step_tick(Dir::Up).tagged_count == 1 && match.controlled_actor_id() == 3,
              "Patintero first tag hands control to the surviving runner");
        // Guard cannot tag again for 2 seconds (kPatinteroTagRecoveryTicks = 14 ticks = 2100 ms).
        match.set_attacker_state(2, 10, 0);
        match.step_tick(Dir::Up);  // Tick 1 after tag: runner steps onto (9, 0), guard is recovering.
        for (int tick = 2; tick < kanto::kPatinteroTagRecoveryTicks; ++tick) {
            match.step_tick(Dir::None);
        }
        CHECK(match.attacker(2).alive && match.attacker(2).row == 9 && match.attacker(2).col == 0,
              "Patintero guard cannot tag again during 2-second recovery cooldown");
        CHECK(match.step_tick(Dir::None).tagged_count == 1 && match.is_over(),
              "Patintero guard can tag again once 2-second cooldown finishes");
    }
    {
        using Dir = kanto::PatinteroDir;
        kanto::PatinteroRules match;
        match.step_tick(Dir::Up);
        CHECK(match.attacker(1).row == 11 && match.attacker(0).row == 11 && match.attacker(2).row == 12 &&
                  match.attacker(1).rest_ticks == kanto::kPlayerAttackerRestTicks,
              "Patintero responds on the first tick while AI runners start separately");
        match.step_tick(Dir::Left);
        CHECK(match.attacker(1).row == 11 && match.attacker(1).col == 3,
              "Patintero player rests on tick 1 after a step");
        match.step_tick(Dir::None);
        CHECK(match.attacker(1).row == 11 && match.attacker(1).col == 3,
              "Patintero player rests on tick 2 after a step");
        match.step_tick(Dir::None);
        CHECK(match.attacker(1).row == 11 && match.attacker(1).col == 2,
              "Patintero keeps a tap received during the player's rest");

        match.reset(kanto::PatinteroRole::Defender, false, 0);
        match.step_tick(Dir::Right);
        CHECK(match.defender(0).col == 2 && match.defender(0).rest_ticks == kanto::kPlayerDefenderRestTicks,
              "Patintero controlled defender moves on tick 1 and enters rest cooldown");
        match.step_tick(Dir::Right);
        match.step_tick(Dir::Right);
        CHECK(match.defender(0).col == 2, "Patintero controlled defender rests for 2 ticks between steps");
        match.step_tick(Dir::Left);
        CHECK(match.defender(0).col == 1, "Patintero latest direction replaces a waiting input");
    }
    {
        kanto::PatinteroRules match;
        match.reset(kanto::PatinteroRole::Defender, false, 0);
        match.set_attacker_state(0, 10, 0);
        match.set_defender_pos(2, 9, 0);
        match.step_tick(kanto::PatinteroDir::None);
        CHECK(match.attacker(0).row == 10 && match.attacker(0).col == 1,
              "Patintero runner leaves the edge toward an open crossing");
    }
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

    // 2. Tagging on same line AND same tile ONLY (adjacent tiles are safe)
    {
        kanto::PatinteroRules r;
        r.reset(kanto::PatinteroRole::Attacker, false, 3);
        r.set_defender_pos(2, 9, 3);  // row 9, col 3
        const auto& row_def = r.defender(2);
        CHECK(kanto::PatinteroRules::defender_tags_tile(row_def, 9, 3),
              "Patintero row defender tags attacker on same line and same tile");
        CHECK(!kanto::PatinteroRules::defender_tags_tile(row_def, 9, 2) &&
                  !kanto::PatinteroRules::defender_tags_tile(row_def, 9, 4),
              "Patintero row defender does not tag adjacent tiles along its line");
        CHECK(!kanto::PatinteroRules::defender_tags_tile(row_def, 8, 3) &&
                  !kanto::PatinteroRules::defender_tags_tile(row_def, 10, 3) &&
                  !kanto::PatinteroRules::defender_tags_tile(row_def, 9, 5),
              "Patintero row defender does not tag open space between lines or far tiles");

        r.set_defender_pos(3, 6, 3);  // center col 3, row 6
        const auto& center_def = r.defender(3);
        CHECK(kanto::PatinteroRules::defender_tags_tile(center_def, 6, 3),
              "Patintero center defender tags attacker on same line and same tile");
        CHECK(!kanto::PatinteroRules::defender_tags_tile(center_def, 5, 3) &&
                  !kanto::PatinteroRules::defender_tags_tile(center_def, 7, 3),
              "Patintero center defender does not tag vertical-adjacent tiles");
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

    // 2b. 8-way player movement (cardinal + all 4 diagonals) and guard diagonal line-sliding
    {
        using Dir = kanto::PatinteroDir;
        struct MoveCase {
            Dir dir;
            int expected_dr;
            int expected_dc;
            const char* name;
        };
        const MoveCase cases[] = {
            {Dir::Left,       0, -1, "W (screen up) moves col -1"},
            {Dir::Right,      0, +1, "S (screen down) moves col +1"},
            {Dir::Down,      +1,  0, "A (screen left) moves row +1"},
            {Dir::Up,        -1,  0, "D (screen right) moves row -1"},
            {Dir::UpLeft,    -1, -1, "W+D (top-right diagonal) moves row -1, col -1"},
            {Dir::DownLeft,  +1, -1, "W+A (top-left diagonal) moves row +1, col -1"},
            {Dir::DownRight, +1, +1, "S+A (bottom-left diagonal) moves row +1, col +1"},
            {Dir::UpRight,   -1, +1, "S+D (bottom-right diagonal) moves row -1, col +1"},
        };
        for (const auto& tc : cases) {
            kanto::PatinteroRules r;
            r.reset(kanto::PatinteroRole::Attacker, true, 3);
            r.set_defender_pos(0, 3, 6);
            r.set_defender_pos(1, 6, 6);
            r.set_defender_pos(2, 9, 6);
            r.set_defender_pos(3, 1, 3);
            r.set_attacker_state(0, 12, 1, false, false);
            r.set_attacker_state(2, 12, 5, false, false);
            r.set_attacker_state(1, 7, 2, false, true);
            r.step_tick(tc.dir);
            CHECK(r.attacker(1).row == 7 + tc.expected_dr &&
                      r.attacker(1).col == 2 + tc.expected_dc,
                  tc.name);
        }

        // Edge wall-slide: pressing W+D at top sideline (col 0) still glides right (row -1).
        kanto::PatinteroRules edge;
        edge.reset(kanto::PatinteroRole::Attacker, true, 3);
        edge.set_defender_pos(0, 3, 6);
        edge.set_defender_pos(1, 6, 6);
        edge.set_defender_pos(2, 9, 6);
        edge.set_defender_pos(3, 1, 3);
        edge.set_attacker_state(0, 12, 1, false, false);
        edge.set_attacker_state(2, 12, 5, false, false);
        edge.set_attacker_state(1, 7, 0, false, true);
        edge.step_tick(Dir::UpLeft);
        CHECK(edge.attacker(1).row == 6 && edge.attacker(1).col == 0,
              "Patintero diagonal input slides along top court edge");

        // Guard diagonal line-sliding: row guard responds to W+D (UpLeft -> Left) and center guard to W+D (UpLeft -> Up).
        kanto::PatinteroRules gr;
        gr.reset(kanto::PatinteroRole::Defender, false, 2);
        gr.set_defender_pos(2, 9, 3);
        CHECK(gr.try_move_defender(2, Dir::UpLeft) && gr.defender(2).row == 9 && gr.defender(2).col == 2,
              "Patintero row guard slides up along its line on W+D");
        gr.set_defender_pos(3, 6, 3);
        CHECK(gr.try_move_defender(3, Dir::UpLeft) && gr.defender(3).row == 5 && gr.defender(3).col == 3,
              "Patintero center guard slides right along its line on W+D");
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

        for (int tick = 0; tick < 40 && !r.attacker(1).reached_top; ++tick) {
            // Keep defenders pinned at col 6 so the path on col 0 stays clear.
            r.set_defender_pos(0, 3, 6);
            r.set_defender_pos(1, 6, 6);
            r.set_defender_pos(2, 9, 6);
            r.step_tick(kanto::PatinteroDir::Up);
        }
        CHECK(r.attacker(1).row == 0 && r.attacker(1).reached_top && r.lines_crossed_pips() == 3,
              "Patintero attacker reaches row 0 with Linya 3/3");

        for (int tick = 0; tick < 40 && !r.is_over(); ++tick) {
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
        r.set_defender_pos(2, 9, 3);                        // starts at (9, 3), does not cover (9, 2)
        r.set_attacker_state(0, 12, 1, false, false);       // already tagged
        r.set_attacker_state(2, 12, 5, false, false);       // already tagged
        r.set_attacker_state(1, 10, 2, false, true);        // AI steps Up onto uncovered (9, 2)
        r.step_tick(kanto::PatinteroDir::Left);             // defender slides onto (9, 2), tagging exact tile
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

        no_buff.step_tick(kanto::PatinteroDir::Up);  // 10 -> 9 (triggers 1-tick pause + 2 rest ticks)
        int row_after_step_onto = no_buff.attacker(1).row;
        no_buff.set_defender_pos(2, 9, 6);
        no_buff.step_tick(kanto::PatinteroDir::Up);  // paused on row 9
        int row_during_pause = no_buff.attacker(1).row;
        no_buff.set_defender_pos(2, 9, 6);
        no_buff.step_tick(kanto::PatinteroDir::Up);  // rest tick 1
        int row_rest_1 = no_buff.attacker(1).row;
        no_buff.set_defender_pos(2, 9, 6);
        no_buff.step_tick(kanto::PatinteroDir::Up);  // rest tick 2
        int row_rest_2 = no_buff.attacker(1).row;
        no_buff.step_tick(kanto::PatinteroDir::Up);  // resumes: 9 -> 8
        int row_after_pause = no_buff.attacker(1).row;
        CHECK(row_after_step_onto == 9 && row_during_pause == 9 && row_rest_1 == 9 &&
                  row_rest_2 == 9 && row_after_pause == 8,
              "Patintero crossing pause holds attacker 1 tick on line row without Ice Candy");

        kanto::PatinteroRules with_buff;
        with_buff.reset(kanto::PatinteroRole::Attacker, true, 3);
        with_buff.set_defender_pos(2, 9, 6);
        with_buff.set_attacker_state(0, 12, 1, false, false);
        with_buff.set_attacker_state(2, 12, 5, false, false);
        with_buff.set_attacker_state(1, 10, 0, false, true);

        with_buff.step_tick(kanto::PatinteroDir::Up);  // 10 -> 9 (no pause, 2 rest ticks)
        with_buff.set_defender_pos(2, 9, 6);
        with_buff.step_tick(kanto::PatinteroDir::Up);  // rest tick 1
        with_buff.set_defender_pos(2, 9, 6);
        with_buff.step_tick(kanto::PatinteroDir::Up);  // rest tick 2
        CHECK(with_buff.attacker(1).row == 9, "Patintero Ice Candy keeps the normal walking pace");
        with_buff.step_tick(kanto::PatinteroDir::Up);  // leaves one tick earlier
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
        const int tag_row = r.attacker(1).row;
        const int tag_col = r.attacker(1).col;
        const int tag_time = r.elapsed_ms();
        bool stayed_tagged = true;
        for (int tick = 0; tick < 8; ++tick) {
            r.step_tick(kanto::PatinteroDir::Down);  // The surviving player waits at the safe end.
            const auto& runner = r.attacker(1);
            if (runner.alive || runner.anim != kanto::PatinteroAnimState::Tagged ||
                runner.row != tag_row || runner.col != tag_col) {
                stayed_tagged = false;
            }
        }
        CHECK(stayed_tagged && r.elapsed_ms() == tag_time + 8 * kanto::kPatinteroTickMs,
              "Patintero tagged runner stays on its tag tile for eight more live ticks");
    }
}

static bool same_patintero_players(const kanto::PatinteroRules& first, const kanto::PatinteroRules& second) {
    for (int i = 0; i < kanto::kPatinteroAttackerCount; ++i) {
        const auto& a = first.attacker(i);
        const auto& b = second.attacker(i);
        if (a.row != b.row || a.col != b.col || a.facing != b.facing || a.anim != b.anim ||
            a.alive != b.alive || a.reached_top != b.reached_top || a.finished != b.finished ||
            a.lines_crossed != b.lines_crossed || a.pause_ticks != b.pause_ticks || a.rest_ticks != b.rest_ticks) {
            return false;
        }
    }
    for (int i = 0; i < kanto::kPatinteroDefenderCount; ++i) {
        const auto& a = first.defender(i);
        const auto& b = second.defender(i);
        if (a.row != b.row || a.col != b.col || a.facing != b.facing || a.anim != b.anim ||
            a.rest_ticks != b.rest_ticks || a.tag_recovery_ticks != b.tag_recovery_ticks) {
            return false;
        }
    }
    return true;
}

static bool same_patintero_events(const kanto::PatinteroTickEvents& a, const kanto::PatinteroTickEvents& b) {
    if (a.any_moved != b.any_moved || a.any_crossed_line != b.any_crossed_line ||
        a.any_reached_top != b.any_reached_top || a.match_ended_this_tick != b.match_ended_this_tick ||
        a.tagged_count != b.tagged_count || a.dust_count != b.dust_count || a.paid_pesos != b.paid_pesos) {
        return false;
    }
    for (int i = 0; i < a.tagged_count; ++i) {
        if (a.tagged_rows[i] != b.tagged_rows[i] || a.tagged_cols[i] != b.tagged_cols[i]) return false;
    }
    for (int i = 0; i < a.dust_count; ++i) {
        if (a.dust_rows[i] != b.dust_rows[i] || a.dust_cols[i] != b.dust_cols[i]) return false;
    }
    return true;
}

static void test_patintero_seeded_replay() {
    using Dir = kanto::PatinteroDir;
    kanto::PatinteroRules first;
    kanto::PatinteroRules replay;
    first.reset(kanto::PatinteroRole::Attacker, false, 3, 42);
    replay.reset(kanto::PatinteroRole::Attacker, false, 3, 42);
    const Dir inputs[] = {Dir::Up, Dir::Up, Dir::Right, Dir::None, Dir::Left};
    const int tick_limit = kanto::kPatinteroDurationMs / kanto::kPatinteroTickMs;
    bool identical = true;
    for (int tick = 0; tick < tick_limit && !first.is_over(); ++tick) {
        const Dir input = inputs[tick % 5];
        const auto a = first.step_tick(input);
        const auto b = replay.step_tick(input);
        if (!same_patintero_players(first, replay) || !same_patintero_events(a, b) ||
            first.elapsed_ms() != replay.elapsed_ms() || first.outcome() != replay.outcome() ||
            first.controlled_actor_id() != replay.controlled_actor_id()) {
            identical = false;
            break;
        }
    }
    CHECK(identical && first.is_over() && replay.is_over(),
          "Patintero same seed and inputs reproduce every tick through the final outcome");
}

static void test_patintero_all_ai_finishes() {
    const unsigned seeds[] = {1, 42, 2026};
    const int tick_limit = kanto::kPatinteroDurationMs / kanto::kPatinteroTickMs;
    for (unsigned seed : seeds) {
        kanto::PatinteroRules match;
        match.reset(kanto::PatinteroRole::ComputerOnly, false, 3, seed);
        int ticks = 0;
        bool ended_this_tick = false;
        const int starting_runner_row = match.attacker(1).row;
        const int starting_guard_row = match.defender(3).row;
        bool runner_moved = false;
        bool guard_moved = false;
        while (ticks < tick_limit && !match.is_over()) {
            ended_this_tick = match.step_tick(kanto::PatinteroDir::None).match_ended_this_tick;
            runner_moved = runner_moved || match.attacker(1).row != starting_runner_row;
            guard_moved = guard_moved || match.defender(3).row != starting_guard_row;
            ++ticks;
        }
        CHECK(runner_moved && guard_moved && match.controlled_actor_id() == 0,
              "Patintero AI moves the usual player characters without player input");
        bool runner_finished = false;
        for (int i = 0; i < kanto::kPatinteroAttackerCount; ++i) {
            if (match.attacker(i).finished) runner_finished = true;
        }
        const bool attackers_won = match.outcome() == kanto::PatinteroOutcome::AttackersWin && runner_finished;
        const bool defenders_won = match.outcome() == kanto::PatinteroOutcome::DefendersWin &&
                                   (match.alive_attacker_count() == 0 || ticks == tick_limit);
        const std::string label = "Patintero all-AI match finishes legally within 90 seconds, seed " + std::to_string(seed);
        CHECK(ended_this_tick && (attackers_won || defenders_won) &&
                  match.elapsed_ms() == ticks * kanto::kPatinteroTickMs, label.c_str());
    }
}

static void test_patintero_timer_and_speed() {
    using Dir = kanto::PatinteroDir;

    // 1. Exact elapsed_ms() progression and 90 s timeout (600 ticks * 150 ms = 90000 ms)
    {
        kanto::PatinteroRules r;
        r.reset(kanto::PatinteroRole::Attacker, false, 3, 7);
        r.set_attacker_state(0, 12, 1, false, false);
        r.set_attacker_state(2, 12, 5, false, false);
        r.set_attacker_state(1, 12, 0, false, true);  // safe start zone so match runs to timeout

        bool exact_every_tick = true;
        for (int tick = 1; tick <= 10; ++tick) {
            r.step_tick(Dir::None);
            if (r.elapsed_ms() != tick * kanto::kPatinteroTickMs) {
                exact_every_tick = false;
            }
        }
        CHECK(exact_every_tick && r.elapsed_ms() == 1500 && r.remaining_seconds() == 89,
              "Patintero elapsed_ms advances by exact kPatinteroTickMs (10 ticks = 1500 ms)");

        const int total_ticks = kanto::kPatinteroDurationMs / kanto::kPatinteroTickMs;  // 600
        for (int tick = 11; tick <= total_ticks; ++tick) {
            r.step_tick(Dir::None);
            if (r.elapsed_ms() != tick * kanto::kPatinteroTickMs) {
                exact_every_tick = false;
            }
        }
        CHECK(exact_every_tick && total_ticks == 600 &&
                  r.elapsed_ms() == kanto::kPatinteroDurationMs &&
                  r.remaining_seconds() == 0 &&
                  r.outcome() == kanto::PatinteroOutcome::DefendersWin,
              "Patintero reaches 90000 ms timeout in exactly 600 ticks");
    }

    // 2. Player attacker observes rest_ticks == 2 (moves at most once every 3 ticks)
    {
        kanto::PatinteroRules r;
        r.reset(kanto::PatinteroRole::Attacker, true, 3, 11);
        r.set_defender_pos(0, 3, 6);
        r.set_defender_pos(1, 6, 6);
        r.set_defender_pos(2, 9, 6);
        r.set_attacker_state(0, 12, 1, false, false);
        r.set_attacker_state(2, 12, 5, false, false);
        r.set_attacker_state(1, 12, 0, false, true);

        int steps_taken = 0;
        int prev_row = r.attacker(1).row;
        bool cooldown_respected = true;
        for (int tick = 0; tick < 12; ++tick) {
            r.set_defender_pos(0, 3, 6);
            r.set_defender_pos(1, 6, 6);
            r.set_defender_pos(2, 9, 6);
            r.step_tick(Dir::Up);
            const bool moved = (r.attacker(1).row != prev_row);
            const bool expected_move = (tick % (kanto::kPlayerAttackerRestTicks + 1) == 0);
            if (moved != expected_move) {
                cooldown_respected = false;
            }
            if (moved) {
                ++steps_taken;
                if (r.attacker(1).rest_ticks != kanto::kPlayerAttackerRestTicks) {
                    cooldown_respected = false;
                }
            }
            prev_row = r.attacker(1).row;
        }
        CHECK(cooldown_respected && steps_taken == 4 && kanto::kPlayerAttackerRestTicks == 2,
              "Patintero player attacker observes rest_ticks == 2 (1 step every 3 ticks)");
    }

    // 3. Player defender observes rest_ticks == 2 (moves at most once every 3 ticks)
    {
        kanto::PatinteroRules r;
        r.reset(kanto::PatinteroRole::Defender, false, 0, 13);  // row 3 defender
        r.set_defender_pos(0, 3, 0);
        r.set_attacker_state(0, 12, 1, false, true);
        r.set_attacker_state(1, 12, 3, false, false);
        r.set_attacker_state(2, 12, 5, false, false);

        int steps_taken = 0;
        int prev_col = r.defender(0).col;
        bool cooldown_respected = true;
        for (int tick = 0; tick < 12; ++tick) {
            r.step_tick(Dir::Right);
            const bool moved = (r.defender(0).col != prev_col);
            const bool expected_move = (tick % (kanto::kPlayerDefenderRestTicks + 1) == 0);
            if (moved != expected_move) {
                cooldown_respected = false;
            }
            if (moved) {
                ++steps_taken;
                if (r.defender(0).rest_ticks != kanto::kPlayerDefenderRestTicks) {
                    cooldown_respected = false;
                }
            }
            prev_col = r.defender(0).col;
        }
        CHECK(cooldown_respected && steps_taken == 4 && kanto::kPlayerDefenderRestTicks == 2,
              "Patintero player defender observes rest_ticks == 2 (1 step every 3 ticks)");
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

static void test_finalization_invariants() {
    kanto::GameState gs;
    CHECK(gs.pesos() == 50, "New game starts with P50");
    CHECK(gs.bag().size() == 10, "New game starts with 10 pogs in bag");
    CHECK(gs.album().count() == 6, "New game starts with 6 album designs");
    CHECK(gs.minute_of_day() == 9 * 60, "New game starts at 9:00 AM");
    CHECK(gs.day() == 1, "New game starts on day 1");

    kanto::PogsMatchState reset_state{};
    CHECK(reset_state.slam_count == 0, "Reset Pogs match has zero slams");
    CHECK(reset_state.player_won_count == 0 && reset_state.opponent_won_count == 0,
          "Reset Pogs match awards no pogs");
}

void test_store_rules();  // tests/store_tests.cpp (assert-based; aborts on failure)

static void test_bunot_save() {
    using namespace kanto;
    GameState state;
    state.earn(1000);
    BunotGame game(state, 55u);
    for (int slot : {3, 7, 29, 0}) game.draw(slot);
    GameState loaded;
    CHECK(loaded.import_state(state.export_state()), "A saved game with a half-drawn Bunot board loads");
    BunotGame after(loaded, 99u);
    bool same = after.board_number() == game.board_number();
    for (int i = 0; i < BunotGame::kSlotCount; ++i) same = same && after.slot_removed(i) == game.slot_removed(i);
    for (int k = 0; k < 6; ++k) same = same && after.prizes_left(static_cast<PrizeKind>(k)) == game.prizes_left(static_cast<PrizeKind>(k));
    CHECK(same, "A loaded game keeps the Bunot board: same papers, same drawn slots");
    CHECK(after.draw(3).error == DrawError::SlotAlreadyOpen && after.draw(5).ok,
          "A loaded Bunot board keeps drawn papers closed and unopened ones playable");

    SaveData bad = state.export_state();
    bad.bunot_numbers[0] = bad.bunot_numbers[1];
    GameState untouched;
    CHECK(!untouched.import_state(bad) && untouched.pesos() == 50, "A Bunot board with repeated papers is rejected");
    SaveData old_save = state.export_state();
    old_save.bunot_board_number = 0;
    old_save.bunot_numbers.clear();
    old_save.bunot_removed.clear();
    GameState fresh;
    CHECK(fresh.import_state(old_save) && BunotGame(fresh, 1u).board_number() == 1,
          "A save without a Bunot board loads and starts board 1");
}

static void test_self_push() {
    using namespace kanto;
    // Pushing a reference to an own element must survive the reallocation it triggers.
    const std::string text(64, 'x');
    Vector<std::string> v;
    Stack<std::string> s;
    Deque<std::string> front, back;
    for (int i = 0; i < 8; ++i) { v.push_back(text); s.push(text); front.push_back(text); back.push_back(text); }
    v.push_back(v[0]);
    s.push(s.top());
    front.push_front(front.front());
    back.push_back(back.back());
    CHECK(v[8] == text, "Vector push_back of its own element survives growth");
    CHECK(s.top() == text, "Stack push of its own top survives growth");
    CHECK(front.front() == text && back.back() == text, "Deque push of its own element survives growth");
}

static void test_clock_round_trip() {
    using namespace kanto;
    bool same = true;
    for (int minute = GameState::kDayStartMinutes; minute <= GameState::kDayEndMinutes; ++minute) {
        GameState before;
        before.set_minute_of_day(minute);
        GameState after;
        same = same && after.import_state(before.export_state()) && after.minute_of_day() == minute;
    }
    CHECK(same, "Saving and loading keeps the clock on the same minute");
}

static void test_damaged_day() {
    using namespace kanto;
    GameState state;
    SaveData data = state.export_state();
    data.day = 2000000000;
    CHECK(!state.import_state(data) && state.day() == 1, "A save with an impossible day number is rejected");
    data.day = 100000;
    CHECK(state.import_state(data) && state.rain_amount() >= 0.0f, "A very late day still has weather");
}

static void test_slam_on_empty_stack() {
    using namespace kanto;
    PogsMatchState state;
    std::mt19937 rng(3u);
    resolve_slam(state, {0.9, 0.9}, rng);
    CHECK(state.slam_count == 0 && state.turn == MatchSide::Player,
          "Slamming a finished stack counts no slam and keeps the turn");
}

static void test_store_catalog() {
    using namespace kanto;
    GameState state;
    StoreRules store(state, 1u);
    bool every_id = true;
    for (int i = 0; i < kStoreProductCount; ++i) {
        const StoreItem expected = make_store_item(static_cast<StoreProduct>(i));
        StoreItem found;
        every_id = every_id && store.get_item(expected.id, found) && found.name == expected.name;
    }
    StoreItem none;
    CHECK(every_id && !store.get_item("halo_halo", none) && !store.get_item("", none),
          "The catalog's hash table finds every item by id and nothing else");
}

static void test_store_line() {
    using namespace kanto;
    GameState state;
    StoreRules store(state, 1u);
    bool lone_cut = false;
    for (int i = 0; i < 400; ++i) {
        const PilaEvents events = store.step_pila(1.7);
        if (events.cut && store.line_size() < 2) lone_cut = true;
    }
    CHECK(!lone_cut, "Nobody announces a singit into an empty line");

    StoreRules fresh(state, 2u);
    fresh.customer_arrives(0, false);
    fresh.customer_arrives(0, false);
    fresh.customer_arrives(0, true);
    CHECK(fresh.customer_at(0).id == 3 && fresh.customer_at(1).id == 1 && fresh.customer_at(2).id == 2,
          "Each kid keeps an own number, so the screen can follow them through a singit");
}

int main() {
    test_hash_table();
    test_heap();
    test_inventory();
    test_event_scheduler();
    test_save_state();
    test_vector();
    test_stack();
    test_deque();
    test_circular_dll();
    test_bst_and_avl();
    test_pogs_rules();
    test_game_state_integration();
    test_fixed_array();
    test_grid();
    test_patintero_court_and_starting_positions();
    test_patintero_movement_per_tick();
    test_patintero_rules();
    test_patintero_seeded_replay();
    test_patintero_all_ai_finishes();
    test_patintero_timer_and_speed();
    test_patintero_payout();
    test_clock_and_night();
    test_december_calendar();
    test_rain_schedule();
    test_pogs_loot();
    test_bunot_rules();
    test_bunot_save();
    test_store_rules();
    CHECK(true, "Store rules tests pass (shelf, cart, blind packs, pila)");
    test_finalization_invariants();
    test_self_push();
    test_clock_round_trip();
    test_damaged_day();
    test_store_line();
    test_store_catalog();
    test_slam_on_empty_stack();

    std::printf("\nSummary: %d passed, %d failed\n",
                g_tests_passed, g_tests_failed);

    return g_tests_failed == 0 ? 0 : 1;
}
