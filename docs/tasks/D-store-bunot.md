# Member D: Sari-Sari Store & Bunot-Bunot

Read [BRIEF.md](../BRIEF.md) §5, §8–10 and [TEAM.md](../TEAM.md) first.

## Data structures you own

| Structure | File | Game use | Must support |
|---|---|---|---|
| Circular DLL | `src/adt/dll.h` | store shelf browsing ◀ ▶ (wraps around) | insert, remove, current, next, prev |
| Deque | `src/adt/deque.h` | the pila: join at the back, singit at the front | push_front, push_back, pop_front, pop_back, front, back, size |

You also use A's `HashTable` and `Vector`, B's `Stack` and C's `FixedArray`.

## Gate 3: Store and Bunot-Bunot working alone (against a fake GameState)

- [ ] `DLL`, `Deque`, with tests (include wrap-around and empty cases)
- [ ] `src/rules/store_*`:
  - catalog from BRIEF §8 in a `HashTable<std::string, Item>` (price, stock, buff, one-time flag)
  - shelf DLL built from the catalog, grouped by category
  - cart on a `Stack` (undo = pop)
  - checkout validation: not enough pesos / out of stock / slammer already bought → blocked, with the reason
  - pila on a `Deque`: NPCs push_back, a singit kid push_fronts (20%), each served NPC buys from the **same stock**, 2 s per customer
  - restock at dawn (A's scheduler calls it)
  - transaction history in a `Vector`
- [ ] `src/rules/bunot_*`:
  - board = 30-slot `FixedArray` of numbers 1–30, shuffled (seeded Fisher-Yates)
  - prize table = `HashTable<int, Prize>` holding the BRIEF §9 counts
  - draw: costs ₱5, reveals and removes the slot (no repeats), new board when empty
  - the legendary alternates between the 2 designs on each new board
- [ ] Tests:
  - can't buy when broke or out of stock, and nothing changes
  - undo removes the last cart item
  - singit puts the kid at the front
  - an NPC buying the last item makes it out of stock for the player
  - 30 draws give 30 different numbers and match the prize counts exactly
- [ ] 2D store window screen: shelf ◀ ▶, cart, pila with speech bubbles, checkout, leave-line button
- [ ] 2D Bunot-Bunot screen: board of folded papers, prize list, reveal animation

## Gate 4: integration

- [ ] Wallet, inventory, buffs and pogs (blind packs, Bunot-Bunot pogs) go through A's `GameState`. Blind packs roll rarity-weighted designs
- [ ] Ask A's scheduler for "NPC customer arrives" and "dawn restock" events
- [ ] The Bunot-Bunot board hangs on the store window in the hub: entry is from the same spot, with a menu choice

## Interfaces others depend on

- None. You consume the most shared code, so pull `main` often.
