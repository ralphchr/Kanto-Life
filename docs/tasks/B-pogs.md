# Member B: Pogs + Street & Art (Ralph)

Read [BRIEF.md](../BRIEF.md) §2–3, §5–6 and §10 and [TEAM.md](../TEAM.md) first.
You have two jobs: the Pogs game (below), and building the kanto street and its art (last section).
To have Claude Code do all of it, paste [../prompts/B-ralph.md](../prompts/B-ralph.md).
The first grey-box street scene already exists: `game/scenes/hub/hub.tscn`.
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

- [x] `Stack`, `BST`, `AVL`, with tests (include the rotation cases and the sorted-insert height check)
- [x] `src/rules/pogs_rules.*`:
  - `stake_ok(n, opponent)`: accept or refuse, with a refusal reason
  - `bato_bato_pik(a, b)`: returns 1, -1, or 0 (tie = replay)
  - `build_stack(player_pogs, opponent_pogs, rng)`: seeded Fisher-Yates
  - `flip_probability(aim, power, slammer, depth)`: formula and defaults from BRIEF §6
  - `resolve_slam(...)`: **pop–roll–restack**. Survivors go back in their original order
  - `sweet_spot_width(slammer, softdrinks_buff)`
- [x] Opponent data: Buboy, Tisoy, Ineng (template, stake range, collection, slammer). AI samples aim and power from mean/spread
- [x] Tests:
  - p is clamped to min_p..max_p
  - top_bonus fades over depth
  - with a fixed seed, the payout and the restack order are exactly as expected
  - the match ends when the stack is empty
  - a broke NPC refuses to play
- [x] 2D match screen: stake picker, bato-bato-pik, drifting aim target, swinging power meter, flip animation (squash on the x-axis), results
- [x] Album screen: browse the AVL in order, page through ranges, show x/30

## Gate 4: integration

- [x] Read and write the bag, NPC collections and album through A's `GameState`
- [x] Add each bet to the betting history (A's `Vector`)
- [x] Softdrinks buff: read it at match start, then clear it
- [x] Bigat and gilid slammers come from the inventory
- [x] Splash text for the transition: "Hinamon ka ni Buboy!"

## Street & art (the map)

Start this as soon as the Pogs rules and tests are in. The street can be built with grey boxes
first, so C and D can test the spots early.

- [x] Hub scene `game/scenes/hub/`: 2.5D diorama, fixed camera, `Sprite3D` billboard characters
- [x] The 5 spots from BRIEF §3 (Bahay, sari-sari store, waiting shed, chalk court, tambayan bench),
      each calling A's transition when the player presses **E**
- [x] Player walking (WASD / arrows) with simple collision
- [x] Set dressing: houses, wires, poste, poso, ring, tricycle, jeepney, karinderya, videoke house, banderitas, aso/pusa, ambient piko/teks kids
- [x] Randomized variants with a fixed seed: house colors, sampayan laundry, lit windows
- [x] NPC kids and tambay on fixed routes, with one-line speech bubbles
- [x] Sunset lighting, poste light on at night, videoke at night (driven by A's `time_of_day()`)
- [ ] Shared pixel art and SFX: pog faces for the 30 designs, character sprites, UI sounds
      (port the Laro, Pogs! generators **only after instructor approval**)
- [ ] Keep the art in one shared palette so all four activities look like the same game

## Interfaces others depend on

- D uses your `Stack` for cart undo. Freeze its header at Gate 2.
- A's `GameState::add_pog` stamps the album through your AVL.
- A, C and D ask you for art (pog faces, item icons, the court, the board). Agree the sizes early, e.g. pog 64×64, item icons 32×32.
