# Kanto Life: Team Plan

Four members work **at the same time**. Each member owns one part of the game and the
data structures that part uses, so everyone can defend their own structures in the presentation.

| Member | Machine | Task file |
|---|---|---|
| **A: Core & Systems** (state, clock, save, HUD, transitions) | _fill in_ | [tasks/A-core-hub.md](tasks/A-core-hub.md) |
| **B: Pogs + Street & Art** (Ralph) | Ralph, Windows | [tasks/B-pogs.md](tasks/B-pogs.md) |
| **C: Patintero** | Alyanna, Windows | [tasks/C-patintero.md](tasks/C-patintero.md) |
| **D: Store & Bunot-Bunot** | _fill in_ | [tasks/D-store-bunot.md](tasks/D-store-bunot.md) |

Two members are on macOS and two on Windows. Every change must build on **both**. If
you change `SConstruct` or the `.gdextension` file, ask a teammate on the other OS to
pull and build before merging.

---

## Repository layout

```
Kanto Life/
├─ SConstruct              builds the GDExtension library and the test runner
├─ godot-cpp/              git submodule, pinned to tag 10.0.0-stable
├─ src/
│  ├─ adt/                 data structures: header-only templates, NO Godot headers
│  ├─ rules/               game rules + GameState on top of adt/, NO Godot headers
│  └─ bind/                Godot-facing wrapper classes + register_types.cpp
├─ tests/
│  └─ tests.cpp            plain C++ test runner (no Godot)
├─ game/                   the Godot project (open game/project.godot)
│  ├─ bin/                 kanto_life.gdextension + built libraries (libraries are not committed)
│  ├─ scenes/  scripts/  assets/
└─ docs/
```

The Godot project lives in `game/` so the editor never scans `godot-cpp/`.

## Who owns what

| Path | Owner |
|---|---|
| `SConstruct`, `src/bind/register_types.cpp`, `game/bin/kanto_life.gdextension` | A |
| `src/adt/vector.h`, `hash_table.h`, `heap.h` | A |
| `src/adt/stack.h`, `bst.h`, `avl.h` | B |
| `src/adt/fixed_array.h` (1D and 2D) | C |
| `src/adt/dll.h`, `deque.h` | D |
| `src/rules/game_state.*`, `event_scheduler.*`, `save.*` | A |
| `src/rules/pogs_*`, `game/scenes/pogs/`, `game/scripts/pogs/`, album screen | B |
| `src/rules/patintero_*`, `game/scenes/patintero/`, intro and ending scenes | C |
| `src/rules/store_*`, `src/rules/bunot_*`, `game/scenes/store/`, `game/scenes/bunot/` | D |
| HUD, transitions, pause menu (`game/scenes/ui/`) | A |
| `game/scenes/hub/` (street, set dressing, player walking, lighting), `game/assets/`, pixel art and SFX generators | B |
| `tests/tests.cpp` | shared: each member adds a section for their own code |

Don't edit another member's files without asking them first. If you need a change in
someone else's header, open an issue or message them.

---

## Session 0: everyone together (the only blocking step)

1. **Everyone:** follow your setup guide ([Windows](SETUP-WINDOWS.md) / [macOS](SETUP-MACOS.md))
   up to "Verify your tools".
2. **A:** pushes the skeleton: `godot-cpp` submodule, `SConstruct`, a `KantoHello` C++ class
   registered in Godot, an empty `tests/tests.cpp` with the PASS/FAIL macro, and `game/project.godot`.
3. **Everyone:** pulls, builds, opens `game/project.godot`, and sees `KantoHello` print in the Output panel.
   **Gate 1 passes when all 4 machines (2 macOS, 2 Windows) can do this.**
4. **Together:** agree on and commit the **shared headers with stub bodies** (below).
   Stubs may return dummy values. They only need to compile so everyone can code against them.
   **Gate 2 passes when these are on `main`.**

After Session 0, nobody waits on anybody. Each member replaces their own stubs with real code.

### Shared headers to agree on in Session 0

Starting proposal. Adjust it together, then freeze it. Every structure is a header-only template in `src/adt/`.

```cpp
// vector.h (A): dynamic array, doubles capacity when full
template <typename T> class Vector {
public:
    void push_back(const T& value);
    void pop_back();
    T& operator[](int i);
    const T& operator[](int i) const;
    void remove_at(int i);            // shifts left
    int size() const;
    bool empty() const;
    void clear();
};

// hash_table.h (A): separate chaining, own hash for int and std::string keys
template <typename K, typename V> class HashTable {
public:
    void put(const K& key, const V& value);    // insert or overwrite
    bool get(const K& key, V& out) const;      // false if missing
    bool contains(const K& key) const;
    bool remove(const K& key);
    int size() const;
    template <typename F> void for_each(F f) const;  // f(key, value): for save and UI
};

// stack.h (B)
template <typename T> class Stack {
public:
    void push(const T& value);
    T pop();                          // precondition: !empty()
    const T& top() const;
    bool empty() const;
    int size() const;
};
```

```cpp
// src/rules/game_state.h (A): the one shared state every activity reads and writes
class GameState {
public:
    int pesos() const;
    bool spend(int amount);                 // false if not enough, nothing changes
    void earn(int amount);

    int item_count(const std::string& item_id) const;
    void add_item(const std::string& item_id, int qty);
    bool use_item(const std::string& item_id);   // false if none

    Vector<int>& bag();                     // design ids of every physical pog
    void add_pog(int design_id);            // also stamps the album
    bool remove_pog(int design_id);
    bool album_has(int design_id) const;
    int album_count() const;

    int day() const;
    float time_of_day() const;              // 0..1, afternoon -> night
    bool can_pay_patintero() const;         // fewer than 3 paid wins today
    void record_patintero_win();

    bool buff_active(Buff b) const;         // Buff::IceCandy, Buff::Softdrinks
    void set_buff(Buff b, bool on);
};
```

---

## Sync points (in order, no fixed dates)

| Gate | Passes when |
|---|---|
| 1. Toolchain | all 4 machines build and load `KantoHello` |
| 2. Headers frozen | shared headers and GameState are on `main` with stubs, and the test runner builds |
| 3. Playable alone | each activity runs as its own scene against a fake GameState, and its tests pass |
| 4. Integrated | hub, transitions, shared wallet and bag, clock, event scheduler and saving all connected |
| 5. Done | a full playthrough reaches 30/30 album with no blockers, and the README and `docs/ADT.md` are finished |

Gates 3 and 4 overlap: A starts wiring the hub as soon as the first activity is playable on its own.

---

## Git workflow

- `main` must always build and pass the tests on both OSes.
- One branch per task: `a/hub-clock`, `b/pogs-slam`, `c/patintero-ai`, `d/store-pila`, and so on.
- Merge through a **pull request**. Before opening it:
  1. `git pull origin main` and fix any conflicts
  2. `scons` builds with no errors
  3. The test runner prints no FAIL
  4. The game opens and your scene runs
- Another member reviews each PR. If it touches `SConstruct` or `.gdextension`, the reviewer must be on the other OS.
- Never commit built libraries (`.dll`, `.dylib`, `.framework`, `.lib`, `.exp`, `.obj`, `.o`), `.godot/`, or `.sconsign.dblite`. `.gitignore` already covers these.
- Line endings are normalized to LF by `.gitattributes`. Don't change that file.
