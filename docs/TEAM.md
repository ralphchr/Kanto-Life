# Kanto Life: Team Plan

Four people build this game **at the same time**. Everybody owns one part of the game and the
data structures that part uses, so everyone can explain their own code in the presentation.

**Start here:** find your name below, open your task file, and follow it from top to bottom.
New to working with an AI tool on this repo? Read [guides/WORKING-WITH-AI.md](guides/WORKING-WITH-AI.md) first.

## Who does what

| Person | AI tools | What you own, in plain words | Your task file |
|---|---|---|---|
| **Ralph** | Claude Code, Antigravity | Everything you see and hear: all UI, the main menu, sounds and music, Pogs, the street. Ralph also reviews and merges pull requests. | [tasks/ralph.md](tasks/ralph.md) |
| **Yesha** | Codex | The "brain" of the game: Hash Table, Heap, the event scheduler, game state, saving, and the whole Bunot-Bunot activity. | [tasks/yesha.md](tasks/yesha.md) |
| **Alyanna** | Codex + Antigravity | Patintero from start to finish, and the fixed Array and Grid it needs. | [tasks/alyanna.md](tasks/alyanna.md) |
| **Kevin** | Gemini (web), ChatGPT (free), maybe Codex later | Two data structures (Deque and the circular linked list), the Sari-Sari Store rules, and the written documents (ADT.md). | [tasks/kevin.md](tasks/kevin.md) |

Computers: Ralph is on Windows and Alyanna is on Windows. Yesha and Kevin: write your OS next to your name here when you set up
(`Yesha: macOS`, `Kevin: ___`). Every pull request must build on **Windows and macOS**. If nobody on the team has a Mac, say so in the pull request.

## The game in one minute

You walk one street (the "kanto"). Four places on it open four activities:

| Activity | The screen | The rules and the code behind it |
|---|---|---|
| **Pogs** | done | done (C++ rules, 3D stack, album). Ralph polishes it. |
| **Patintero** | done (view only, no rules) | **Alyanna** |
| **Sari-Sari Store** | done (view only, no rules) | **Kevin** writes the rules, then connects them (see tasks/kevin.md) |
| **Bunot-Bunot** | done (view only, no rules) | **Yesha** |

All four share one wallet, one bag of pogs and one clock. That shared state is `GameState` (C++).
The full game design is in [BRIEF.md](BRIEF.md). If a feature is not in the brief, it is not in the game.

## The 8 data structures and who writes them

The class project requires real data structures, written by us, each doing a real job.
Nobody may use the C++ standard containers for these jobs (see "Rules" below).

| Structure | File | Status | Written by | What the game uses it for |
|---|---|---|---|---|
| Vector | `src/adt/vector.h` | done | Ralph | the Pogs bag, histories |
| Stack | `src/adt/stack.h` | done | Ralph | the Pogs pile (pop, roll, restack), the store cart undo |
| BST, then AVL | `src/adt/bst.h`, `avl.h` | done | Ralph | the Pog album, sorted by design number |
| Fixed Array and Grid | `src/adt/fixed_array.h` | **to do** | Alyanna | the Patintero court grid, the Bunot-Bunot board |
| Hash Table | `src/adt/hash_table.h` | **to do** | Yesha | store catalog, inventory, Bunot-Bunot prizes |
| Heap | `src/adt/heap.h` | **to do** | Yesha | the event scheduler (what happens at dawn, who joins the line) |
| Deque | `src/adt/deque.h` | **to do** | Kevin | the store line (people join the back, a cutter goes to the front) |
| Circular linked list | `src/adt/dll.h` | **to do** | Kevin | flipping through the store shelves left and right |

## Order of work

Some pieces need other pieces, so we go in three rounds. Inside a round everybody works at the same time.

**Round 1: the building blocks (no waiting on anyone).** Each person writes small, self-contained data structures with tests.

| Who | Round 1 |
|---|---|
| Alyanna | Fixed Array and Grid |
| Yesha | Hash Table, then Heap |
| Kevin | Deque, then the circular linked list |
| Ralph | the "loot" helper for pogs, the activity plug-in in the hub, the readability pass (fonts, English text, walking sounds, icons) |

> **Gate 1:** all the structures above are merged into `main`, their tests print PASS, and `scons tests` works on both Windows and macOS.

**Round 2: the rules and the connection to the screens.** Each person builds the rules of an activity using the Round 1 pieces.

| Who | Round 2 |
|---|---|
| Alyanna | Patintero rules and AI, then connect them to the Patintero screen |
| Yesha | event scheduler, game state upgrade, saving, then Bunot-Bunot rules and connection |
| Kevin | Store rules, then the connection to the store screen (Kevin if he has Codex by then, otherwise Ralph decides who at Gate 1) |
| Ralph | Pogs polish, the menu at the store spot, hooking sounds to every activity, Continue and the ending scene |

> **Gate 2:** each activity can be played from the street, start to finish, on the real C++ code.

**Round 3: put it together.** Play through to 30 out of 30 pogs, fix bugs, finish the documents (`docs/ADT.md`, README), practice the presentation.

## Who needs what

```
Alyanna: Fixed Array ──────┬──► Patintero rules ───────► Patintero screen
                           └──► Bunot-Bunot board (Yesha)
Yesha:   Hash Table ───────┬──► Bunot-Bunot prizes
                           ├──► Store catalog (Kevin)
                           └──► Game state inventory
         Heap ─────────────────► Event scheduler ──────► dawn restock, customers arriving (Kevin)
Kevin:   Deque ────────────────► Store line
         Circular list ────────► Store shelf
Ralph:   Pog loot helper ──────► Blind packs and rare prizes (Yesha, Kevin)
         Hub plug-in ──────────► Everyone's activity opens from the street
```

If you are waiting for someone's structure, code against the **frozen interface** below (it will not change) and use a tiny stand-in until the real one is merged.

## Frozen interfaces (what other people code against)

Every structure is a header-only template in `src/adt/`, in `namespace kanto`, with an include guard like `KANTO_ADT_HASH_TABLE_H`.
Style rules (copy the style of `src/adt/stack.h`): rule of three (destructor, copy constructor, copy assignment), `assert` for preconditions,
and a one-line comment on each public method that says its time complexity, for example `// O(1): ...`. Method names below are exact.

```cpp
// fixed_array.h  (Alyanna)
template <typename T> class FixedArray {          // 1D, size fixed when created
public:
    explicit FixedArray(int size);                // O(n)
    int size() const;                             // O(1)
    bool in_range(int i) const;                   // O(1)
    T& at(int i);  const T& at(int i) const;      // O(1), asserts in_range
    T& operator[](int i);  const T& operator[](int i) const;   // same as at
    void fill(const T& value);                    // O(n)
};
template <typename T> class Grid {                // 2D, rows x cols, one array inside
public:
    Grid(int rows, int cols);                     // O(rows*cols)
    int rows() const;  int cols() const;          // O(1)
    bool in_bounds(int row, int col) const;       // O(1)
    T& at(int row, int col);  const T& at(int row, int col) const;   // O(1), asserts in_bounds
    void fill(const T& value);                    // O(rows*cols)
};

// hash_table.h  (Yesha)  separate chaining, your own hash for int and std::string keys
template <typename K, typename V> class HashTable {
public:
    HashTable();                                  // starts with 16 buckets
    void put(const K& key, const V& value);       // O(1) average: insert, or overwrite
    bool get(const K& key, V& out) const;         // O(1) average: false if missing
    bool contains(const K& key) const;            // O(1) average
    bool remove(const K& key);                    // O(1) average: false if missing
    int size() const;  bool empty() const;  void clear();
    template <typename F> void for_each(F f) const;   // calls f(const K&, const V&), any order
};
unsigned hash_of(int key);                        // your own hash function
unsigned hash_of(const std::string& key);         // your own hash function (for example FNV-1a)

// heap.h  (Yesha)  smallest item on top; T must have operator<
template <typename T> class Heap {
public:
    Heap();
    void push(const T& value);                    // O(log n)
    T pop_min();                                  // O(log n), asserts !empty
    const T& peek_min() const;                    // O(1), asserts !empty
    int size() const;  bool empty() const;  void clear();
};

// deque.h  (Kevin)  growing ring buffer
template <typename T> class Deque {
public:
    Deque();
    void push_front(const T& value);              // O(1) amortized
    void push_back(const T& value);               // O(1) amortized
    T pop_front();  T pop_back();                 // O(1), assert !empty
    const T& front() const;  const T& back() const;   // O(1), assert !empty
    const T& at(int i) const;                     // O(1): i = 0 is the front. Lets the screen draw the line.
    int size() const;  bool empty() const;  void clear();
};

// dll.h  (Kevin)  circular doubly linked list with a "current" item
template <typename T> class CircularDll {
public:
    CircularDll();
    void insert_back(const T& value);             // O(1): becomes the last item (the first insert also becomes current)
    bool remove_current();                        // O(1): current moves to the next item; false if empty
    const T& current() const;                     // O(1), asserts !empty
    void next();  void prev();                    // O(1): wrap around at the ends
    const T& at_offset(int k) const;              // O(k): the item k steps after current (wraps). Lets the screen draw 4 cards.
    int size() const;  bool empty() const;  void clear();
};
```

## How a finished activity opens from the street (the "plug-in")

The street scene (`game/scripts/hub/hub.gd`) opens an activity when the player presses **E** at its spot. Ralph builds a small registry in
Round 1 so that adding an activity is **one new entry**, not a rewrite. Every activity provides the same two things:

1. A **screen controller** script, for example `game/scripts/patintero/patintero_screen.gd`. It creates the C++ session object, listens to the
   screen's signals (see `docs/assets/<activity>.md`), calls the session, and pushes the results back into the screen with its display methods.
   The screen itself (`*_view.gd`) stays display-only.
2. `func set_game_state(gs: Object) -> void` and `signal closed`, so the hub can give it the shared game state and close it.

Spot ids already in the street: `bahay` (sleep), `store` (store and Bunot-Bunot), `shed` (Pogs), `court` (Patintero), `bench` (nothing).

## Repository layout

```
Kanto Life/
├─ AGENTS.md              rules every AI agent must follow (Codex, Antigravity, Claude Code)
├─ SConstruct             builds the game library and the test runner
├─ godot-cpp/             Godot's C++ bindings (a git submodule)
├─ src/
│  ├─ adt/                data structures: header-only templates, NO Godot headers
│  ├─ rules/              game rules and GameState built on adt/, NO Godot headers
│  └─ bind/               thin Godot classes that expose rules to GDScript
├─ tests/                 plain C++ test runner (no Godot needed)
├─ game/                  the Godot project (open game/project.godot)
│  ├─ scenes/  scripts/  assets/
└─ docs/
```

## Who owns which files

If you need a change in someone else's file, ask them (or open an issue). Do not edit it yourself.

| Files | Owner |
|---|---|
| `src/adt/vector.h`, `stack.h`, `bst.h`, `avl.h`; `src/rules/pogs_*`; `src/bind/pogs_*` | Ralph |
| `game/scripts/ui/`, `game/scenes/ui/`, `game/scripts/title/`, `game/scripts/flow/`, `game/scripts/story/`, `game/scripts/audio/`, `game/scripts/hub/`, `game/scripts/pogs/`, `game/scenes/pogs/`, `game/assets/` | Ralph |
| `SConstruct`, `src/bind/register_types.cpp`, `tests/tests.cpp` (the `main()` list only) | Ralph (others may add one line, see the guide) |
| `src/adt/hash_table.h`, `heap.h`; `src/rules/game_state.*`, `event_scheduler.*`, `save_*`, `bunot_*`; `src/bind/kanto_game_state.*`, `bunot_*`; `game/scripts/bunot/`, `game/scenes/bunot/` (the controller; the view is already built) | Yesha |
| `src/adt/fixed_array.h`; `src/rules/patintero_*`; `src/bind/patintero_*`; `game/scripts/patintero/`, `game/scenes/patintero/` (the controller) | Alyanna |
| `src/adt/deque.h`, `dll.h`; `src/rules/store_*`; `src/bind/store_*`; `game/scripts/store/`, `game/scenes/store/` (the controller); `docs/ADT.md` | Kevin |

The art for the three activity screens already exists (`game/scripts/art/*_art.gd`, `*_view.gd`). You use it; you do not redraw it.

## Rules (short, and every AI tool must follow them too)

- **No standard containers** (`std::vector`, `map`, `unordered_map`, `set`, `queue`, `stack`, `priority_queue`, `list`, `deque`) and no Godot
  `Array` or `Dictionary` inside `src/adt/` or `src/rules/`. Use our own structures. Allowed: raw arrays, `new[]`/`delete[]`, `std::string`, `<random>`, `<cmath>`.
- `src/adt/` and `src/rules/` never include Godot headers. Godot types appear only in `src/bind/`.
- All game state and rules live in C++. GDScript only draws things, takes input and plays animations.
- Every structure and every rule gets checks in `tests/tests.cpp`. Run the tests before every pull request.
- Plain, readable C++17. You must be able to explain every line in the presentation.
- Text the player reads is English for now.
- Nothing outside [BRIEF.md](BRIEF.md) section 12 ("out of scope"). Suggest it instead of building it.

## Git, branches and pull requests

- `main` must always build and pass the tests.
- One branch per task, named `yourname/topic`, for example `yesha/hash-table`, `alyanna/patintero-ai`, `kevin/deque`, `ralph/hub-plugin`.
- Open a **pull request** for every branch. Ralph reviews and merges. Before you open it:
  1. `git pull origin main` and fix conflicts.
  2. `scons tests -j8`, then run the tests: no FAIL.
  3. If you touched the game: `scons -j8` builds, and your scene runs in Godot.
  4. Fill in the checklist in the pull request description (see the guide).
- Commits are written by you. **No "Co-Authored-By" lines and no "generated with" lines from any AI tool.**
- Never commit built files (`.dll`, `.dylib`, `.lib`, `.obj`, `.o`), `.godot/`, or `.sconsign.dblite`. `.gitignore` already covers them.
- Line endings are LF. Do not change `.gitattributes`.

## Where to read next

- Your task file (table at the top).
- [guides/WORKING-WITH-AI.md](guides/WORKING-WITH-AI.md): how to work with Codex, Antigravity, and chat AIs on this repo.
- [BRIEF.md](BRIEF.md): the full game design. [ADT.md](ADT.md): the data structure write-up. [ASSETS.md](ASSETS.md): the art, sound and screen kits you can use.
- [SETUP-WINDOWS.md](SETUP-WINDOWS.md) or [SETUP-MACOS.md](SETUP-MACOS.md): installing the tools.
