# Kanto Life: Game Brief

The design reference for the game: its scope, rules and numbers.

A 2.5D pixel-art Filipino neighborhood sandbox. Walk one kanto street during the
Christmas break (Pasko), play four activities that share one wallet and one Pogs collection, and
complete a 30-design Pog album.

---

## 1. Tech

- **Engine:** Godot **4.6.2** (standard build, not .NET).
- **Language:** C++ through **GDExtension**, using **godot-cpp `10.0.0-stable`** built with `api_version=4.6`. Build tool: **SCons**.
- **Compilers:** Windows uses **MSVC** (Visual Studio 2022 Build Tools). macOS uses **Apple clang** (Xcode Command Line Tools).
  Setup: [SETUP.md](SETUP.md).
- **C++ owns every data structure and the game state stored in them.** GDScript does
  UI, input, animation and glue only, and asks C++ for data when it needs to draw.
- **No STL containers** (`vector`, `map`, `unordered_map`, `set`, `queue`, `stack`,
  `priority_queue`, `list`, `deque`) and **no Godot `Array`/`Dictionary`** in data-structure
  or rules code. Godot types appear only in the binding layer (`src/bind/`).
  Allowed: raw arrays, `new[]`/`delete[]`, `std::string`, `<random>`, `<cmath>`.
- **Code under `src/adt/` and `src/rules/` includes no Godot headers.** This keeps the
  boundary enforceable and lets the test runner build without Godot.
- **Save:** C++ converts state to a `Dictionary` in `src/bind/`, and GDScript writes
  `user://save.json`. One slot, autosave on sleep and on leaving an activity. No manual save.

## 2. Look and feel

- **Setting:** Christmas break in a Filipino neighborhood: parols, string lights, carolers, Noche Buena.
  Warm and cozy, no snow. Art direction: [docs/assets/christmas.md](assets/christmas.md).
- **Hub:** 3D diorama, fixed camera, code-generated pixel textures, `Sprite3D`
  billboard characters (ported from Laro, Pogs!).
- **Activities:** each opens as a **2D pixel screen** behind a Pokémon-style transition
  (screen flash, then a splash such as "Hinamon ka ni Buboy!").
- **Story:** three 2D *Until Then*-style scenes only: **intro** (Christmas break starts, you get
  ₱50 and 10 Pogs), **ending** (album 30/30) and **champion** (deadline missed, section 4). All other talk is one-line speech bubbles.
  No dialogue system.
- **Reuse:** art and SFX generators from Laro, Pogs! (`pog_faces`, `pixel_sprites`,
  `pixel_textures`, `sfx_synth`, `ambient_games`), disclosed in the README.
  **Blocked until the instructor approves.**
- **Text:** English only for now (Taglish planned later).

## 3. The kanto (one street)

- **Spots:**
  - **Bahay:** sleep
  - **Sari-sari store:** the Bunot-Bunot board hangs on its window
  - **Waiting shed:** Pogs, where the 3 kids hang out
  - **Chalk court on the road:** Patintero
  - **Tambayan bench:** atmosphere only
- **Set dressing:**
  - 4–5 houses (yero roofs, hollow-block walls, capiz windows, sampayan)
  - Tangled wires, and a poste light that turns on at sunset
  - Poso, basketball ring nailed to a post
  - Parked tricycle and jeepney
  - Karinderya stall
  - Videoke house (loud only at night)
  - Banderitas
  - Aso and pusa
  - Ambient kids playing piko and teks
- **Hand-placed with randomized variants:** house paint colors, sampayan laundry, and which
  windows are lit at night. Variants use a fixed seed so every load looks the same.
- NPCs walk fixed back-and-forth routes. No pathfinding.
- **HUD:** ₱, Pogs count, clock, album x/30.
- **Controls:** WASD or arrow keys to walk, **E** to interact or enter, **Esc** to back out or pause.
  A gamepad works too: its buttons act as these keys (`game/scripts/ui/gamepad_keys.gd`).

## 4. Clock

- **10 real minutes = 1 day.** Afternoon → sunset → night.
- **Date:** day 1 is Dec 18 and each day adds one. The HUD shows it next to the day (for example "Dec 18").
  After Dec 31 it stays at "Dec 31" (no new year).
- **Deadline:** the album must reach 30/30 before Dec 25. Waking on Dec 25 with fewer (sleeping or the
  curfew on Dec 24) is game over: the champion scene hails the rival kid with the most pogs (a tie goes
  to Ineng, then Tisoy), then the title screen. Continuing that save only replays the scene. A complete
  album is unaffected.
- The clock **runs only in the hub**. It pauses inside activities.
- At night all activities close, and sleeping at Bahay skips to dawn.
- **At dawn:**
  - The store restocks.
  - NPC kids below their minimum stake get +3 commons.
  - The Patintero win counter resets.

## 5. Economy

- **Start:** ₱50 and 10 commons across 6 designs, so the album opens at 6/30.
- **Album:** a record of every design you have ever owned. Losing a pog never un-stamps it.
- **Playing bag:** every physical pog you own, all of them stakeable.
- **30 designs:** 15 common, 8 uncommon, 5 rare, 2 legendary.
- **Pesos in:**
  - Patintero pays ₱20 for each of the first 3 wins per day. After that it pays nothing ("Pagod na kami, bukas ulit!").
  - Bunot-Bunot prizes.
- **Pesos out:** store purchases and Bunot-Bunot tickets.
- **Where designs come from:**
  - Store blind packs (₱10 for 3 pogs, weighted by rarity)
  - NPC kids' collections, won in matches
  - Bunot-Bunot, which is the **only** source of the 2 legendaries

## 6. Pogs (rules copied from Laro, Pogs!)

1. **Stake:** the player picks n (pogs per side). The opponent accepts or refuses based on its stake range, with a refusal line.
2. **Bato-bato-pik** decides who slams first. A tie replays.
3. **Stack:** both sides' pogs are shuffled (Fisher-Yates, seeded RNG) into one stack of 2n, picture side up.
4. **Slam:** two presses. First a drifting target locks `aim_accuracy` (0..1). Then a swinging power meter locks `power_accuracy` (0..1).
5. **Outcome:** each pog flips over with
   `p = clamp(base_p + aim·power·skill_weight + slammer_bonus + top_bonus(depth), min_p, max_p)`.
   - Defaults: `base_p 0.10`, `skill_weight 0.45`, `min_p 0.05`, `max_p 0.85`, `top_bonus 0.15` fading to 0 over `top_bonus_depth 3`.
   - `slammer_bonus = bigat·0.10 − gilid·0.05`.
   - Sweet-spot width = `0.20 · (1 + gilid·0.60 − bigat·0.40)`, clamped to 0.01–1.0.
6. **Pop–roll–restack:** pop every pog top-down (pop order = depth), roll it, and send each winner to the slammer. The unflipped survivors are pushed back in their original order.
7. The match ends when the stack is empty. Each side keeps what it won.

- **Opponents** (collections persist and are saved):

| Kid | Template | Accuracy mean / spread | Stake range | Starting collection | Slammer |
|---|---|---|---|---|---|
| Buboy | newbie | 0.35 / 0.20 | 1–3 | commons | none |
| Tisoy | steady | 0.55 / 0.15 | 2–5 | commons, uncommons, 1 rare | none |
| Ineng | sharp | 0.75 / 0.10 | 3–5 | uncommons, 2 rares | gilid |

  A kid below their minimum stake refuses to play ("Wala na akong pogs!").
- **Slammers:** **bigat** (stronger flip, narrower sweet spot) and **gilid** (wider sweet spot, weaker flip). Each is bought once at the store.
- **Softdrinks buff:** wider sweet spot (+50%) for the next match only.
- **Cut from Laro, Pogs!:** rivals, house rules, surfaces, tournament, magbobote, 3D stack.

## 7. Patintero (2D, tile-based, real-time ticks)

- **Court:** a 7 × 13 grid. Defender lines on rows 3, 6 and 9, plus a center-column line.
- **Roles:** the player picks **Attacker** (team of 3) or **Defender** (team of 4). AI controls everyone else.
- **Movement:** one tick = 150 ms. The player moves only while a key is held, in 8 directions, at one tile per 450 ms, and can stand between tiles; lines and tags count the nearest tile. AI attackers step every 3 to 4 ticks and AI defenders every 5 to 8 ticks.
- **Attackers:** start on row 12, must reach row 0 and come back. An attacker pauses one tick when crossing a line (ice candy removes this pause for one match).
- **Defenders:** stay on their line. Sharing a tile with an attacker tags that attacker out, and the defender then cannot tag again for 2 seconds. When the player's attacker is tagged, control moves to the next one still in play.
- **Defender AI:** slide toward the nearest attacker that is within one tile of the line. The center defender patrols its column when nobody is near.
- **Attacker AI:** step forward if the next tile is uncovered, otherwise sidestep to the nearest opening, or wait if there is none.
- **Win:** attackers win if any attacker completes the round trip. Defenders win if every attacker is tagged or the 90 s timer runs out.
- **Pay:** ₱20 for a player win, first 3 wins per day only.

## 8. Sari-Sari Store (2D window view)

| Item | ₱ | Stock per day | Note |
|---|---|---|---|
| Candy | 1 | 30 | tingi (by the piece) |
| Chichirya | 7 | 10 | filler |
| Ice candy | 5 | 6 | Patintero buff |
| Softdrinks (plastic bag) | 12 | 6 | Pogs buff |
| Blind pack (3 pogs) | 10 | 5 | weighted by rarity |
| Bigat slammer | 25 | 1 ever | |
| Gilid slammer | 25 | 1 ever | |

- **Pila:**
  - 0–3 NPCs are ahead of you, and each takes 2 s to serve.
  - A newly arriving kid has a 20% chance to singit to the front ("Singit ako ha!").
  - The player can't singit and may leave the line at any time.
  - **NPCs buy from the same stock.**
- **Browsing:** ◀ ▶ through shelves, wrapping around at the ends.
- **Cart:** supports undo of the last item added.
- **Validation:** unaffordable or out-of-stock purchases are blocked, with the reason shown.
- **Records:** every purchase goes to the transaction history.

## 9. Bunot-Bunot (2D board close-up, ₱5 per ticket)

- **Board:** 30 paper slots hold the numbers 1–30, shuffled. Each number maps to a fixed prize.
- **Draws:** a drawn paper is removed, so there are no repeats. When the board is empty, a new one is generated.
- **Prizes per board:**

| Count | Prize |
|---|---|
| 10 | "Sayang!" (nothing) |
| 8 | Candy |
| 5 | ₱5 |
| 4 | Blind pack |
| 2 | Rare pog |
| 1 | Legendary pog (boards alternate between the 2 legendaries) |

- The full prize list is shown on the board. Each win plays a short reveal animation.

## 10. Data structures (8, each with one job)

| Structure | Used for |
|---|---|
| Array (fixed, 1D and 2D) | Patintero court grid, Bunot-Bunot board slots |
| Vector | Playing bag, betting history, transaction history |
| Hash Table (own hash function) | Store catalog, inventory (item → qty), Bunot-Bunot prize table |
| Heap (priority queue) | Event scheduler ordered by trigger time |
| Stack | Pogs pop–roll–restack, cart undo |
| BST → AVL | Pog album keyed by design #. IDs arrive mostly sorted, which degrades a plain BST |
| DLL (circular) | Store shelf browsing ◀ ▶ |
| Deque | Sari-sari pila with singit |

Operations and complexities are in [ADT.md](ADT.md).

## 11. Deliverables

1. A runnable Godot project, plus a README (build steps, controls, disclosure of Laro, Pogs! reuse).
2. `docs/ADT.md`: for each structure, its operations with time complexity, where the game uses it, and why it fits.
3. A **test runner** (`bin/tests` on macOS, `bin/tests.exe` on Windows). It is plain C++ with no Godot and prints PASS/FAIL for every structure and for core rules:
   - Pogs payout and restack order
   - Patintero tagging and win conditions
   - Store purchase validation
   - Bunot-Bunot no-repeat draws

## 12. Out of scope

The following are deliberately excluded:

- Multiplayer or online features
- Graph or pathfinding, and Map or Set ADTs
- More story scenes, or a dialogue system
- Rivals, house rules or a tournament
- A real physics simulation deciding outcomes
- A second street
- Manual saves or multiple save slots
- A language toggle
- Mobile or touch controls
