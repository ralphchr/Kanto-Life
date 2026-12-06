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


---

## Deque (`src/adt/deque.h` — Owner: Kevin)

A Deque (Double-Ended Queue) is a linear data structure that allows insertion and removal at both the front and back.

Our implementation uses a dynamic circular array (ring buffer) with `new[]` and `delete[]`. The array starts with a capacity of 8 and doubles when full. The `start_` variable tracks the front position, while `size_` tracks the number of elements.

### Operations

| Operation | Time Complexity | Notes |
|---|---|---|
| `push_front(value)` | `O(1)` amortized | Inserts at the front |
| `push_back(value)` | `O(1)` amortized | Inserts at the back |
| `pop_front()` | `O(1)` | Removes and returns the front element |
| `pop_back()` | `O(1)` | Removes and returns the back element |
| `front()` | `O(1)` | Returns the first element |
| `back()` | `O(1)` | Returns the last element |
| `at(i)` | `O(1)` | Accesses an element by logical index |
| `size()` | `O(1)` | Returns the number of elements |
| `empty()` | `O(1)` | Checks whether the deque is empty |
| `clear()` | `O(1)` | Resets the logical size without deallocating the buffer |

### Where used

**Sari-Sari Store customer line (`src/rules/store_rules.cpp`):**

The Deque manages customers waiting in line.

- Normal customers join the back using `push_back()`.
- Customers who cut in line are inserted at the front using `push_front()`.
- The next customer is served using `pop_front()`.
- The store can display waiting customers using `at(i)`.

### Why Deque instead of Queue?

A regular queue follows FIFO (First In, First Out), which supports customers joining at the back and leaving from the front.

However, the Sari-Sari Store includes customers who cut in line. A Deque is more suitable because it supports insertion and removal at both ends efficiently.

The circular array also avoids shifting every element whenever a customer is added at the front.

---

## Circular Doubly Linked List (`src/adt/dll.h` — Owner: Kevin)

A Circular Doubly Linked List is a linked data structure where each node points to both its next and previous nodes. The last node connects to the first node, forming a circular sequence.

Our implementation uses dynamically allocated nodes with `new` and `delete`.

It maintains two pointers:

- `head_`: Points to the first item in the list.
- `current_`: Points to the currently selected item.

The separate head pointer preserves insertion order even when the current position changes.

### Operations

| Operation | Time Complexity | Notes |
|---|---|---|
| `insert_back(value)` | `O(1)` | Inserts at the end of the list |
| `remove_current()` | `O(1)` | Removes the selected node and moves to the next |
| `current()` | `O(1)` | Returns the selected item |
| `next()` | `O(1)` | Moves forward with wrap-around |
| `prev()` | `O(1)` | Moves backward with wrap-around |
| `at_offset(k)` | `O(min(n, |k|))` | Reads an item relative to current, with wrap-around |
| `size()` | `O(1)` | Returns the number of nodes |
| `empty()` | `O(1)` | Checks whether the list is empty |
| `clear()` | `O(n)` | Deletes all nodes |

### Where used

**Sari-Sari Store shelf (`src/rules/store_rules.cpp`):**

The Circular Doubly Linked List manages the order of products displayed on the store shelves.

- `insert_back()` adds products to the shelf.
- `next()` moves the selection to the next product.
- `prev()` moves the selection to the previous product.
- `at_offset(k)` allows the screen to display nearby products.

When the player reaches the final product and presses Next, navigation returns to the first product.

### Why Circular DLL instead of a Regular Linked List?

A regular linked list ends when it reaches the final node. Moving backward also requires a previous pointer, which a singly linked list does not provide.

A Circular Doubly Linked List supports forward and backward navigation in constant time, including wrap-around between the first and last items.

This makes it suitable for a continuously scrolling store shelf.

### Memory Management

Both structures follow the Rule of Three:

1. Destructor: Releases allocated memory.
2. Copy constructor: Creates an independent copy.
3. Copy assignment operator: Copies data without sharing ownership of allocated memory.

This prevents double deletion when copied structures are destroyed.
