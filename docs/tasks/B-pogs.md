# Member B: Pogs

Read [BRIEF.md](../BRIEF.md) §5–6 and §10 and [TEAM.md](../TEAM.md) first.
The rules come from Laro, Pogs!. Use its `match_rules.gd` and `match_tuning.gd` as the reference, ported to C++.

## Data structures you own

| Structure | File | Game use | Must support |
|---|---|---|---|
| Stack | `src/adt/stack.h` | the pog pile (pop–roll–restack), and D's cart undo | push, pop, top, empty, size |
| BST | `src/adt/bst.h` | base for the AVL | insert, contains, in-order traversal, height |
| AVL | `src/adt/avl.h` | Pog album keyed by design # | insert with rotations (LL, RR, LR, RL), contains, in-order traversal, range traversal (e.g. #10–20), count |

Show in the tests (and in `docs/ADT.md`) why the AVL is needed: insert designs 1..30 in
order into the plain BST and into the AVL, then compare their heights (30 vs about 5).

## Gate 3: Pogs working alone (against a fake GameState)

- [ ] `Stack`, `BST`, `AVL`, with tests (include the rotation cases and the sorted-insert height check)
- [ ] `src/rules/pogs_rules.*`:
  - `stake_ok(n, opponent)`: accept or refuse, with a refusal reason
  - `bato_bato_pik(a, b)`: returns 1, -1, or 0 (tie = replay)
  - `build_stack(player_pogs, opponent_pogs, rng)`: seeded Fisher-Yates
  - `flip_probability(aim, power, slammer, depth)`: formula and defaults from BRIEF §6
  - `resolve_slam(...)`: **pop–roll–restack**. Survivors go back in their original order
  - `sweet_spot_width(slammer, softdrinks_buff)`
- [ ] Opponent data: Buboy, Tisoy, Ineng (template, stake range, collection, slammer). AI samples aim and power from mean/spread
- [ ] Tests:
  - p is clamped to min_p..max_p
  - top_bonus fades over depth
  - with a fixed seed, the payout and the restack order are exactly as expected
  - the match ends when the stack is empty
  - a broke NPC refuses to play
- [ ] 2D match screen: stake picker, bato-bato-pik, drifting aim target, swinging power meter, flip animation (squash on the x-axis), results
- [ ] Album screen: browse the AVL in order, page through ranges, show x/30

## Gate 4: integration

- [ ] Read and write the bag, NPC collections and album through A's `GameState`
- [ ] Add each bet to the betting history (A's `Vector`)
- [ ] Softdrinks buff: read it at match start, then clear it
- [ ] Bigat and gilid slammers come from the inventory
- [ ] Splash text for the transition: "Hinamon ka ni Buboy!"

## Interfaces others depend on

- D uses your `Stack` for cart undo. Freeze its header at Gate 2.
- A's `GameState::add_pog` stamps the album through your AVL.
