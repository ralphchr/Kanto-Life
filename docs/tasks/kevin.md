# Kevin: two data structures, the Sari-Sari Store rules, and the documents

**Tools:** Gemini (web), ChatGPT (free), maybe Codex later. **Branches:** `kevin/<topic>` (for example `kevin/deque`). **Your OS:** write it in `docs/TEAM.md`.

## In one paragraph

Your tasks are written so that a **chat AI that cannot see the repo** can do them well: each one is a small, self-contained C++ file with a clear interface and tests.
You paste the right context into the chat, get a complete file back, then **you** put it in the repo, build it, and run the tests. That is how we know it works, and it is also
how you learn it well enough to explain it. If you get Codex later, the same tasks get faster, and you also take the last task of this file (connecting the store to its screen).

## Words you will see

- **Deque ("deck"):** a line where you can add or remove people at the **front or the back**. In the store, people join the back, and one kid cuts to the front ("singit").
- **Circular linked list:** a ring of items where "next" after the last item goes back to the first. In the store, it is the shelf you flip through with the left and right arrows.
- **Template:** C++ code that works for any type (`Deque<int>`, `Deque<Customer>`). Our structures are header-only templates in `src/adt/`.
- **Complexity:** how the work grows as the data grows, written like `O(1)`. Every public method has a one-line comment with it.

## How to work with a chat AI (the 5 steps)

1. **Open a new chat for each task.** Free chats forget long conversations and run out of space.
2. **Paste the context pack** for the task (listed under each task): usually `src/adt/stack.h` as the style example, the interface from `docs/TEAM.md`, and the task text.
3. **Ask for the complete file**, not pieces: "Give me the complete file, then a short explanation."
4. **Put it in the repo, build, and run the tests** yourself: `scons tests -j8`, then `./bin/tests` (Windows: `.\bin\tests.exe`). Paste any compiler error back into the same chat and ask for the full fixed file.
5. **Check the AI's work** (checklist at the bottom), then open a pull request.

Details for each tool are in `docs/guides/WORKING-WITH-AI.md` ("Chat AIs").

## What is already done

- The store **screen** is built and has a demo: `game/scenes/store/store_view.tscn`. Its API is in `docs/assets/store.md`. It shows what you give it and has **no rules**.
- `GameState` (`src/rules/game_state.h`) already has the wallet (`pesos`, `spend`, `earn`), items (`add_item`), pogs (`add_pog`) and buffs (`set_buff`).
- `Stack` (`src/adt/stack.h`, for the cart undo) and `Vector` (for the history) are done.

## Round 1: your two data structures (start now, no waiting on anyone)

### Task 1. Deque: `src/adt/deque.h`
- **Interface (exact):** the `Deque` block in `docs/TEAM.md` ("Frozen interfaces").
- **How:** a ring buffer in a dynamic array that doubles when full. `push_front` and `pop_back` move the start and end markers around the ring.
- **Context pack:** `src/adt/stack.h` (style example), the `Deque` interface from `docs/TEAM.md`, and one test function from `tests/tests.cpp` (for example `test_stack`).
- **Prompt to paste:**

```text
I am writing a header-only C++17 class template Deque<T> in namespace kanto for a school project. No standard library containers are allowed (no std::vector, std::deque, std::list).
Use a growing ring buffer made with new[] and delete[]. Follow the style of the Stack class I pasted: include guard KANTO_ADT_DEQUE_H, rule of three (destructor, copy constructor, copy assignment),
assert() for preconditions, and a one-line comment with the time complexity above every public method.
The public interface must be exactly this (pasted below). Then write a test function test_deque() in the same style as the test function I pasted (using the CHECK macro) that tests:
push_back and pop_front order, push_front and pop_back order, mixing both ends, wrap-around (add and remove so the start marker passes the end of the array), growing past the first capacity,
front/back/at(i), clear, and copying giving an independent copy. Give me the complete deque.h and the complete test function, then a short explanation of how wrap-around works.
[paste stack.h, the Deque interface from docs/TEAM.md, and one test function]
```

- **Put it in:** `src/adt/deque.h`; add `#include "../src/adt/deque.h"` at the top of `tests/tests.cpp`, add the test function, and call it in `main`.
- **Done when:** [ ] it compiles with no warnings [ ] all the tests above print PASS [ ] you can explain what the "start marker" and "size" do when the ring wraps around.

### Task 2. Circular linked list: `src/adt/dll.h`
- **Interface (exact):** the `CircularDll` block in `docs/TEAM.md`.
- **How:** nodes with `next` and `prev` pointers (allocated with `new`, freed with `delete`), the last node points back to the first, and a `current` pointer. `next()` and `prev()` just move `current`.
- **Context pack:** `src/adt/stack.h`, the `CircularDll` interface, one test function.
- **Prompt to paste:** the same text as Task 1, with: "class template CircularDll<T>, a circular doubly linked list with a current pointer, include guard KANTO_ADT_DLL_H, written with node structs and new/delete (no arrays). The test function is test_circular_dll() and tests: insert_back order and the first insert becoming current, next and prev wrapping around both ends, at_offset(k) wrapping, remove_current in the middle, at the end and removing the last item, current after a removal, a single-item list, clear, and copying giving an independent copy."
- **Done when:** [ ] compiles with no warnings [ ] all tests print PASS [ ] no memory leak (ask the AI how to check, or run a test that creates and destroys a list with 1000 items) [ ] you can explain how removing the current node fixes the neighbours' pointers.

> **Gate 1:** your two structures, Alyanna's Array and Yesha's Hash Table and Heap are merged and the tests pass. Then start Round 2.

## Round 2: the Sari-Sari Store rules

You build `src/rules/store_rules.h` and `.cpp` in **pure C++** (no Godot): the shop's brain. The design is in `docs/BRIEF.md` section 8. Do it in small steps,
**one chat per step**, and run the tests after each step.

**Items** (a `HashTable<std::string, StoreItem>`, from Yesha's `src/adt/hash_table.h`):

| id | name | price | stock per day | note |
|---|---|---|---|---|
| `candy` | Candy | P1 | 30 | sold by the piece |
| `chichirya` | Chichirya | P7 | 10 | filler |
| `ice_candy` | Ice candy | P5 | 6 | buff: Patintero (`Buff::IceCandy`) |
| `softdrinks` | Softdrinks | P12 | 6 | buff: Pogs (`Buff::Softdrinks`) |
| `blind_pack` | Blind pack | P10 | 5 | gives 3 pogs (Ralph's `roll_blind_pack`) |
| `slammer_bigat` | Bigat slammer | P25 | 1, ever | one-time |
| `slammer_gilid` | Gilid slammer | P25 | 1, ever | one-time |

| Step | What to build | Data structure | Context pack |
|---|---|---|---|
| **2a** | `StoreItem`, the catalog, current stock, `restock()` (back to the "stock per day" numbers, except one-time slammers that are already bought) | Hash Table | `hash_table.h` interface, `game_state.h` |
| **2b** | The **shelf**: `shelf_next()`, `shelf_prev()` (wrap around), `visible_items()` (up to 4 items from the current one) | Circular linked list | your `dll.h` |
| **2c** | The **cart**: `add_to_cart(id)`, `undo_last()` (removes the last added item), `cart_total()`; blocks out-of-stock and an already-bought slammer, with a reason | Stack | `stack.h` |
| **2d** | **Checkout**: `checkout()` checks pesos and stock, then `GameState::spend`, adds items or pogs or buffs, lowers the stock, writes the history. If it cannot, it changes **nothing** and says why. | Vector (history) | `game_state.h`, `pogs_loot.h` (Ralph) |
| **2e** | The **line** ("pila"): `customer_arrives()` (a new kid joins the back; 20% of the time he cuts to the front and says "Hey, I'm cutting in line!"), `serve_next_customer()` (the front kid buys one item from the **same stock**) and `line_size()` | Deque | your `deque.h` |
| **2f** | Hook the line to the clock: `customer_arrives` is called when the scheduler's `CustomerArrives` event fires (Yesha's `GameState::drain_events()`) | Heap (through the scheduler) | `game_state.h` |

**Rules to remember:** blocked purchases give a short English reason ("Not enough pesos.", "Sold out.", "Already bought."). The player cannot cut in line, and may leave at any time. Blind packs and slammers change `GameState`, not the store.

**Done when** (tests in `tests/tests.cpp`):
- [ ] you cannot buy without enough pesos, and nothing changes when it fails
- [ ] out-of-stock items and an already-bought slammer are blocked with a reason
- [ ] `undo_last` removes the last cart item and the total follows
- [ ] a kid served from the line can take the last ice candy, so the player then finds it sold out
- [ ] the shelf wraps from the last item to the first and back
- [ ] a cutter ends up at the front of the line (use a fixed seed to make the 20% repeatable)
- [ ] `restock()` refills the stock, but never a slammer that was already bought
- [ ] the history lists every purchase in order

### Task 3 (last). Connect the store to its screen  (needs a tool that sees the repo)
- Add `src/bind/store_session.cpp/.h` (a class `StoreSession` that calls your rules and returns plain numbers, text and lists), and
  `game/scripts/store/store_screen.gd` (a controller: it listens to the screen's signals `prev_pressed`, `next_pressed`, `item_selected`, `add_pressed`, `undo_pressed`, `buy_pressed`,
  `leave_pressed`, calls the session, and pushes the results back with `set_items`, `set_cart`, `set_pila`, `show_bubble`, `show_error`, `set_pesos`). Details: `docs/assets/store.md`.
- **Who does it:** you, if you have **Codex** by then (it can build and run the game). If not, tell Ralph at Gate 1 and he will decide who does it. Your rules and tests are what they will connect, so make the API easy to read.

## Round 2 and 3: the documents (`docs/ADT.md`)

This is good chat-AI work. For each data structure write: what it is in one sentence, a table of the operations with their complexity, **where the game uses it**, and **why it fits** (compare with one alternative).
`docs/ADT.md` already has Stack, BST and AVL (copy that style). Write Deque and the Circular linked list as soon as you finish them. When the others merge their code, read their header and write Vector, Hash Table, Heap and Fixed Array / Grid
(ask each owner to check it, and to read it back to you).
Also keep `README.md` correct: how to build, how to run, what each person made. A short presentation outline (who explains which structure) is a nice extra: `docs/PRESENTATION.md`.

## Check the AI's code (do this every time)

- [ ] It compiles with **no warnings**, and the tests print PASS.
- [ ] There are **no** `std::vector`, `std::list`, `std::deque`, `std::map`, `std::queue`, `std::stack` or similar. (Search the file for `std::`; only `std::string` and `<cassert>` are fine.)
- [ ] Every public method has the one-line complexity comment, and it is correct.
- [ ] There is a destructor, a copy constructor and a copy assignment (no memory leaks, no double delete).
- [ ] You can explain every line. If you can't, ask the AI to explain it, or to write it more simply.
- [ ] Your commit messages are yours, with no AI attribution lines.

## Before you open a pull request

- [ ] `scons tests -j8` builds and the tests print no FAIL (on your computer)
- [ ] only your own files changed (`git status`)
- [ ] the pull request description has the checklist from `docs/guides/WORKING-WITH-AI.md`
