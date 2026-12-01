# Member A: Core & Hub

Read [BRIEF.md](../BRIEF.md) §1–5 and §10 and [TEAM.md](../TEAM.md) first.
You unblock everyone in Session 0, then you build the world the four activities live in.

## Data structures you own

| Structure | File | Game use | Must support |
|---|---|---|---|
| Vector | `src/adt/vector.h` | playing bag, betting history, transaction history | push_back, pop_back, index, remove_at, size, clear. Capacity doubles |
| Hash Table | `src/adt/hash_table.h` | store catalog, inventory, Bunot-Bunot prize table | put, get, contains, remove, for_each. Separate chaining, your own hash for `int` and `std::string`, rehash when load factor > 0.75 |
| Heap (min-heap) | `src/adt/heap.h` | event scheduler | push, pop_min, peek_min, size. Ordered by trigger time |

## Session 0 (blocking: do this first)

- [ ] Repo skeleton: add `godot-cpp` as a submodule at tag `10.0.0-stable`.
      Start from <https://github.com/godotengine/godot-cpp-template> and pass `{"api_version": "4.6"}` to godot-cpp's SConstruct.
- [ ] `SConstruct`:
  - builds the extension into `game/bin/`, using `arch=universal` on macOS
  - adds a `tests` target that compiles `tests/tests.cpp` + `src/adt` + `src/rules` **without godot-cpp** into `bin/tests(.exe)`
- [ ] `game/bin/kanto_life.gdextension` with `windows.*.x86_64` and `macos.*` library entries, `compatibility_minimum = "4.6"`
- [ ] `KantoHello` class registered in `src/bind/register_types.cpp`, printing on `_ready`
- [ ] `tests/tests.cpp` with a tiny `CHECK(name, condition)` macro that prints PASS/FAIL and returns a non-zero exit code on any FAIL
- [ ] Get a macOS member and a Windows member to build it before merging
- [ ] Commit the stub headers the team agrees on (`vector.h`, `hash_table.h`, `stack.h`, `game_state.h`)

## Gate 3: your systems working alone

- [ ] `Vector`, `HashTable`, `Heap`, with tests (include growth/rehash and an empty-pop edge case)
- [ ] `GameState` (`src/rules/game_state.*`): wallet, inventory, bag, album stamping
      (via B's AVL), day/time, Patintero pay limit, buffs
- [ ] `EventScheduler` (`src/rules/event_scheduler.*`) on your Heap. Events:
  - dawn restock
  - NPC kids +3 commons
  - Patintero counter reset
  - NPC customer joins pila (D calls this)
  - night closes activities
- [ ] Clock: 10 real min = 1 day, runs only in the hub, sleep at Bahay → dawn
- [ ] Save/load: `src/bind/` turns GameState into a `Dictionary`, and GDScript writes `user://save.json`.
      Autosave on sleep and on leaving an activity
- [ ] `src/bind/` wrapper (e.g. `KantoGame` singleton or autoload) exposing GameState to GDScript
- [ ] Tests: spend fails with no change when broke, Patintero pays only 3 times a day,
      scheduler pops events in time order, save → load round-trip gives the same state

## Gate 4: hub and integration

- [ ] 2.5D street diorama (fixed camera, `Sprite3D` billboards) with the spots and set dressing in BRIEF §3
      (port Laro, Pogs! builders **after** instructor approval)
- [ ] Variant seeding: house colors, laundry, lit windows
- [ ] Player walking (WASD/arrows), **E** to enter a spot, **Esc** to pause
- [ ] HUD: ₱, Pogs count, clock, album x/30
- [ ] Pokémon-style transition (flash + splash text) into and out of each activity scene
- [ ] Sunset lighting, poste light on at night, videoke at night
- [ ] Wire B/C/D scenes into the hub once each is playable alone

## Interfaces others depend on

- B, C and D use your `Vector`, `HashTable` and `GameState`. **Don't change their public signatures after Gate 2** without telling everyone.
- D needs a call to schedule "NPC customer arrives" events.
