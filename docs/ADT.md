# Kanto Life: Data Structures (`docs/ADT.md`)

> Written so far: Ralph's structures (`Stack`, `BST`, `AVL`). Everyone adds a section for each structure they write (Vector, Fixed Array and Grid, Hash Table, Heap, Deque, Circular linked list); Kevin collects and proofreads them (see `docs/tasks/kevin.md`).

---

## Stack (`src/adt/stack.h` — Owner: Ralph)

Dynamic-array LIFO stack (`new[]` / `delete[]`, doubles capacity on overflow).

| Operation | Time Complexity | Notes |
|---|---|---|
| `push(value)` | `O(1)` amortized | Doubles capacity when `size_ == capacity_` |
| `pop()` | `O(1)` | Precondition: `!empty()` |
| `top()` | `O(1)` | Precondition: `!empty()` |
| `empty()` | `O(1)` | |
| `size()` | `O(1)` | |
| `clear()` | `O(1)` | Resets `size_` to `0` |

**Where used:**
- **Pogs pop–roll–restack (`src/rules/pogs_rules.cpp`):** Every pog is popped top-down (`depth = 0, 1, ...`), rolled against `flip_probability`, and face-down survivors are pushed onto a temporary `Stack<int>` and popped back onto the main stack so their original top-to-bottom order is preserved.
- **Store cart undo (Member D):** Pops the last item added to the cart.

---

## BST → AVL (`src/adt/bst.h`, `src/adt/avl.h` — Owner: Ralph)

### Why AVL is needed instead of a plain BST

Pog design IDs (`1..30`) often arrive in mostly sorted order (for example, starter commons `1..6` and sequential unlocks). Inserting `1..30` in order into an unbalanced `BST` produces a right-skewed chain of height **30** (`O(n)` lookup), whereas the self-balancing `AVL` tree performs LL/RR/LR/RL rotations to keep height **5** (`O(log n)` lookup).

### `BST<K>` Operations

| Operation | Average | Worst (sorted insert) |
|---|---|---|
| `insert(key)` | `O(log n)` | `O(n)` |
| `contains(key)` | `O(log n)` | `O(n)` |
| `height()` | `O(n)` | `O(n)` |
| `in_order(fn)` | `O(n)` | `O(n)` |

### `AVL<K>` Operations

| Operation | Time Complexity | Notes |
|---|---|---|
| `insert(key)` | `O(log n)` | Rebalances via LL, RR, LR, RL rotations |
| `contains(key)` | `O(log n)` | |
| `height()` | `O(1)` | Cached per node (`1`-based leaf height) |
| `count()` | `O(1)` | Distinct keys stored |
| `in_order(fn)` | `O(n)` | Visits all unlocked designs in ascending order |
| `range(lo, hi, fn)` | `O(log n + k)` | Queries one album page (e.g. `#7..12`) |

**Where used:**
- **Pog Album (`src/rules/pogs_album.h`):** Stores every design ID (`1..30`) ever owned by the player. Losing a physical pog never un-stamps the album.
