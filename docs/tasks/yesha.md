# Yesha: the brain of the game, and Bunot-Bunot

**Tool:** Codex. **Branches:** `yesha/<topic>` (for example `yesha/hash-table`). **Your OS:** write it in `docs/TEAM.md`.

## In one paragraph

You write two data structures (Hash Table and Heap), upgrade the shared game state that every activity uses (wallet, items, clock, events, saving),
and build the whole **Bunot-Bunot** activity: the rules, the connection to its screen, and the tests. This is mostly C++ with tests, which is
what Codex is good at: it can edit files, build, run the tests and fix what fails, all in your repo.

## Words you will see

- **Hash Table:** a "dictionary" that finds a value by its key very fast (for example item name to how many you own).
- **Heap:** a pile where the smallest item is always on top (for example the event that happens soonest).
- **Event scheduler:** a to-do list ordered by time ("at dawn, restock the store"), built on the Heap.
- **GameState:** the one object that stores the wallet, bag, items, day and time. Every activity reads and writes it.
- **Bind:** the thin file in `src/bind/` that lets GDScript call C++ code.

## What is already done

- `GameState` exists in `src/rules/game_state.h` (wallet, items, bag, album, clock, buffs, Patintero pay limit). Its items use a plain `Vector` for now.
- The Bunot-Bunot **screen** is built and has a demo: `game/scenes/bunot/bunot_view.tscn`. Its API is in `docs/assets/bunot.md`. It shows what you give it and has no rules.
- Style to copy: `src/adt/stack.h` and `src/adt/vector.h`. Tests live in `tests/tests.cpp`.

## Round 1: your two data structures (no waiting on anyone)

### Task 1. Hash Table: `src/adt/hash_table.h`
- **What:** a hash table with **separate chaining** (each bucket is a small linked chain) and **your own hash function** for `int` and `std::string` keys.
- **Exact interface:** the `HashTable` block in `docs/TEAM.md` ("Frozen interfaces"). Do not rename methods.
- **Rules:** start with 16 buckets, double the buckets and re-insert everything when the load factor goes above 0.75. No `std::unordered_map`.
- **Why it is here (for the presentation):** the store catalog, the inventory and the Bunot-Bunot prize table all look things up by a key.
- **Done when** (tests in `tests/tests.cpp`, a function `test_hash_table`, called from `main`):
  - [ ] put and get with `int` keys and with `std::string` keys
  - [ ] putting the same key twice overwrites, and `size()` does not grow
  - [ ] `remove` works, and `get` on a missing key returns false
  - [ ] a test with many keys (1000) that forces several resizes and still finds every key
  - [ ] a test with keys that collide (same bucket) still works
  - [ ] `for_each` visits every pair exactly once
  - [ ] copying a table gives an independent copy

### Task 2. Heap: `src/adt/heap.h`
- **What:** a binary min-heap stored in a dynamic array (`push` moves up, `pop_min` moves down). Interface in `docs/TEAM.md`.
- **Why it is here:** the event scheduler always needs "what happens next".
- **Done when** (`test_heap`):
  - [ ] items come out in sorted order after pushing in random order
  - [ ] duplicates work, `peek_min` does not remove, `size` is right
  - [ ] 1000 random items come out sorted
  - [ ] copying a heap gives an independent copy

### Task 3. Game state items on the Hash Table
- **What:** change `GameState`'s inventory from `Vector<ItemEntry>` to `HashTable<std::string, int>`. Keep `item_count`, `add_item` and `use_item` exactly as they are.
- **Done when:** all existing tests still pass, plus a new test that adds, uses and counts items.

> **Gate 1:** Tasks 1 to 3 are merged and the tests pass on Windows and macOS.

## Round 2: game state, saving, then Bunot-Bunot

### Task 4. Event scheduler: `src/rules/event_scheduler.h` and `.cpp`
- **What:** an `EventScheduler` built on your `Heap`. An event has a time (seconds), a kind (`Dawn`, `CustomerArrives`, `NightFalls`) and an optional number. Events with the same time come out in the order they were added (give each event a counter number to break ties).
- **Connect it:** `GameState` owns one scheduler. `advance_time(dt)` pops every event that is due. `Dawn` keeps doing what `sleep_to_dawn` does today (new day, broke NPC kids get +3 commons, Patintero pay counter resets). Other events are put in a list that other activities read with `drain_events()` (the store uses `CustomerArrives`; Kevin needs it, see `docs/tasks/kevin.md`).
- **Also add:** `schedule(kind, seconds_from_now, number)` on `GameState`.
- **Done when:** [ ] events fire in time order [ ] ties keep insertion order [ ] nothing fires early [ ] `drain_events` returns each event once [ ] the old day and dawn tests still pass.

### Task 5. Saving: C++ side and the file helper
- **C++:** add `SaveData` (a plain struct of numbers, lists and item names) in `src/rules/save_state.h`. `GameState::export_state()` fills it and `GameState::import_state(const SaveData&)` restores it and returns false if the data is invalid (wrong version, negative pesos, bad design id). Save: pesos, day, time of day, Patintero wins today, bag, the album's design ids, items, the three NPC bags, buffs.
- **Bind:** in `src/bind/kanto_game_state.cpp` add `export_save() -> Dictionary` and `import_save(Dictionary) -> bool`. This is the only place where Godot types appear.
- **GDScript helper:** `game/scripts/flow/save_store.gd` with `save(gs)`, `load_into(gs) -> bool`, `exists() -> bool`. It writes `user://save.json` (with a `"version": 1` field). If the file is broken, `load_into` returns false and keeps a backup copy.
- **Done when:** [ ] a C++ test saves a busy game state, loads it into a fresh one, and every value matches [ ] bad data is rejected [ ] a short Godot check script saves and loads through the file.
- Ralph then wires **Continue** and autosave (tasks/ralph.md, task 6). You do not touch the menu.

### Task 6. Bunot-Bunot rules: `src/rules/bunot_rules.h` and `.cpp`
- **Needs:** Alyanna's `FixedArray` (Round 1) and your `HashTable`. Do this after Gate 1.
- **The game (BRIEF section 9):** a board of 30 papers holding the numbers 1 to 30, shuffled with a seeded random generator (`std::mt19937`). A ticket costs P5. The player picks a paper, it is opened and **removed** (no repeats). When all 30 are gone, a new board is made. Each number has one prize, kept in a `HashTable<int, Prize>`:

  | Count on a board | Prize |
  |---|---|
  | 10 | nothing ("Too bad!") |
  | 8 | candy (adds 1 `candy` item) |
  | 5 | P5 (adds 5 pesos) |
  | 4 | blind pack (3 pogs, use Ralph's `roll_blind_pack`) |
  | 2 | a rare pog (use Ralph's `roll_design(PogRarity::Rare, rng)`) |
  | 1 | a legendary pog; the two legendary designs take turns, one per board |

- **Board storage:** a `FixedArray<int>` of 30 slots and a `FixedArray<bool>` for "removed".
- **API (suggestion):** `BunotGame(GameState& gs, unsigned seed)`, `DrawResult draw(int slot_index)`, `int prizes_left(PrizeKind)`, `bool slot_removed(int i)`, `int board_number()`.
  `DrawResult` says: ok or the reason it failed (`NotEnoughPesos`, `SlotAlreadyOpen`), the number, the prize kind, the design ids if pogs, and whether a new board started.
- **Done when:** [ ] 30 draws give 30 different numbers [ ] the prize counts on one board match the table exactly [ ] a draw costs P5 and a failed draw changes nothing [ ] the prizes really reach `GameState` (pesos, items, bag, album) [ ] a new board starts after 30 and the legendary design alternates [ ] the same seed gives the same board.

### Task 7. Connect Bunot-Bunot to its screen
- **Bind:** `src/bind/bunot_session.cpp/.h`, a class `BunotSession` with `setup(gs, seed)`, `get_prize_list()` (each `{prize_id, name, remaining}`), `get_removed_slots()`, `draw(index)` (returns a Dictionary: `ok`, `reason`, `number`, `prize_id`, `prize_name`, `new_board`), and `ticket_price()`. Add its registration line to `src/bind/register_types.cpp` (one line; Ralph will fix any merge conflict).
- **Controller:** `game/scripts/bunot/bunot_screen.gd` (+ scene). It makes the `BunotSession`, then:
  - `slot_pressed(index)` calls `draw(index)`. If `ok`, it calls `view.play_reveal(index, number, prize_id, prize_name)` (wait for it), then `view.set_slots(...)`, `view.set_pesos(...)` and `view.set_prize_list(...)`. If not ok, `view.show_error(reason)`.
  - a new board calls `view.show_new_board()` and refreshes the list.
  - `leave_pressed` emits `closed`. It also has `set_game_state(gs)`.
- **Text:** all words the player reads are English ("Not enough pesos.", "Too bad!").
- **Done when:** [ ] you can open the screen from the street at the store spot (Ralph's menu, "Bunot-Bunot") [ ] drawing all 30 papers works, including the new board [ ] pesos and items change in the HUD [ ] no script errors.

## How to work (Codex)

1. Open a terminal in the repo folder and start Codex. It reads `AGENTS.md` by itself. Give it **one task at a time**.
2. Ask it to write the tests first, then the code, then run `scons tests -j8` and the tests until they pass.
3. Read what it wrote. If you cannot explain a line, ask it to explain or simplify that line. You must explain it in the presentation.
4. For the GDScript and Godot parts (Task 5 helper, Task 7), ask it to run the checks in `AGENTS.md` ("Godot checks"). If it cannot see the screen, take a screenshot with the helper in `docs/guides/WORKING-WITH-AI.md` and ask Ralph to look.
5. Branch, commit, open a pull request, fill in the checklist. Do not merge yourself.

## Kickoff prompt (copy into Codex)

```text
Read AGENTS.md, docs/TEAM.md and docs/tasks/yesha.md. I am Yesha. Start with Round 1 Task 1: the Hash Table in src/adt/hash_table.h,
with exactly the interface from the "Frozen interfaces" section of docs/TEAM.md. Write the tests first in tests/tests.cpp (a function test_hash_table, called from main),
then the code, then run scons tests -j8 and the test program until everything prints PASS. Use my own hash function (no std::unordered_map).
Work on a branch named yesha/hash-table. Do not push or merge. Tell me what you changed and which lines I should be ready to explain.
```

## Before you open a pull request

- [ ] `scons tests -j8` builds and the tests print no FAIL
- [ ] no standard containers and no Godot headers in `src/adt/` or `src/rules/`
- [ ] every public method has a one-line complexity comment
- [ ] the game still opens (`scons -j8`, then Godot) if you touched `src/bind/` or `game/`
- [ ] your commit messages are yours, with no AI attribution lines
