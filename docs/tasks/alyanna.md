# Alyanna: Patintero, start to finish

**Tools:** Codex and Antigravity. **Branches:** `alyanna/<topic>` (for example `alyanna/fixed-array`). **Computer:** Windows.

## My remaining work on `alyanna/patintero`

Task 5 is the last numbered assignment. The rules tests and the Godot session check passed. I played 15 complete matches across both sides. My role-by-role results are at the [bottom of this page](#alyannas-human-playtest).

- [ ] Collect the four Task 5 screenshots showing role selection, mid-game, a visible tag and the result. Review the defender balance with the team. I won 7 of 8 on defense and 4 of 7 on attack.
- [ ] Finish the Task 4 street check with Ralph's hub integration. Start from the street, note the wallet balance, enter the court, win while eligible for a payout, then select **Leave Court**. Confirm that control returns to the street, the HUD shows exactly ₱20 more, and Godot reports no script errors. F6 on the standalone scene exercises the court. F5 from the full project exercises the shared wallet and return to the street.
- [ ] Complete the [pre-PR checks](#before-you-open-a-pull-request), push the intended files, and open `alyanna/patintero` into `main` for Ralph to review.

## My ADTs and what to explain

An abstract data type (ADT) describes the operations the caller can rely on. My two C++ templates give callers indexed access to a fixed number of elements. Both own a contiguous array allocated when their dimensions are set. The court and team sizes are known at the start of a match.

| Structure | Use in Patintero | Costs for court tiles and player records |
|---|---|---|
| `FixedArray<T>` | Two rosters hold three attackers and four defenders. A tag updates the attacker's state in its existing slot, so its ID and position remain available to the view. | Index, bounds check, read, write and size take O(1). Initializing, filling or copying n elements takes O(n). Storage is O(n). |
| `Grid<T>` | `Grid<PatinteroTile>` holds the 91 court tiles. The rules can read the kind of tile at a row and column in one lookup. | Dimensions, bounds check, read and write take O(1). Initializing, filling or copying r × c cells takes O(r × c). Storage is O(r × c). |

**Example for the presentation.** The Patotot starts at row 6, column 3, where two chalk lines meet. With seven columns per row, six complete rows occupy 42 slots. That intersection is at zero-based index `6 * 7 + 3 = 45`. The grid holds the tile type there. The defender's roster entry holds ID 14 and its current coordinates.

**Operations.** Both types expose `size`, `get`, `set`, `at` and `fill`. The array also offers `operator[]`, `in_range` and `in_bounds`. The grid exposes `rows`, `cols` and `in_bounds(row, col)`.

**Bounds and ownership.** Checked `get` and `set` return `false` for invalid coordinates. `at` returns a reference and requires a valid index. Each class implements a destructor, copy constructor and copy assignment operator because it owns its allocation. A copy gets its own storage, so editing it leaves the original intact. The tests write different values to all 91 cells, exercise the edges and modify copies to demonstrate independence. [Implementation](../../src/adt/fixed_array.h)

## From a key press to a tag

The screen controller buffers a direction from WASD or an arrow key. Every 150 ms it calls `PatinteroSession.step_tick`. The binding passes the input to `PatinteroRules`. The rules move attackers, check tags, move defenders, then check tags again. The binding returns the positions, events and result in a snapshot. The controller uses it to place sprites, show a tag and update the timer. The same C++ rules run in the test executable without starting Godot. [Controller](../../game/scripts/patintero/patintero_screen.gd) · [Binding](../../src/bind/patintero_session.cpp) · [Rules](../../src/rules/patintero_rules.cpp)

| Players | Starting tiles as (row, column) |
|---|---|
| Attackers 1, 2, 3 | (12, 1), (12, 3), (12, 5), respectively. Control starts on ID 2 and switches to a surviving runner when the controlled runner is tagged. |
| Back 11, middle 12, front 13 | (3, 1), (6, 5), (9, 3), respectively. Each stays on its own row. |
| Center / Patotot 14 | (6, 3). It follows the white chalk line in column 3 from rows 1 through 11. Rows 0 and 12 are safe. |

To demonstrate repeatability, start two matches with identical setup, seed and inputs. The replay test compares their states and events after every tick. A separate check follows a tagged runner for eight more live ticks, and an all-AI test checks that three seeded matches finish within the 600-tick limit. [Tests](../../tests/tests.cpp) · [Locked gameplay decisions](#locked-patintero-decisions)

## Locked Patintero decisions

These decisions apply to Alyanna's activity and to sections 7, 10 and 12 of the [project brief](../BRIEF.md).

| Topic | Decision |
|---|---|
| Court and teams | The court has 13 rows and 7 columns. Three attackers (IDs 1 through 3) start on row 12. Four defenders (IDs 11 through 14) guard rows 3, 6 and 9 and the center line in column 3. The center line covers rows 1 through 11. The finish row (0) and start row (12) are safe. |
| Clock and win conditions | Each tick lasts 150 ms. Each character moves at most one tile per tick. Any attacker who reaches row 0 and returns to row 12 wins for the attackers. Defenders win when all attackers are tagged or 90 seconds expire. |
| Choosing a defender | Before a match, the picker shows a one-line description for each position. The C++ `controlled_defender_index` values are 0 for back, 1 for middle, 2 for front and 3 for center. |
| Switching attackers | When the controlled runner is tagged, control and the gold `set_my_player` arrow move to the next surviving runner. |
| Tagging | A horizontal defender tags on its own row, on the same tile or one column away. The Patotot tags on column 3, on the same tile or one row away, within the playable line. Tiles off the defender lines are safe. Each tick moves attackers, checks tags, moves defenders, then checks tags again. |
| Crossing and Ice Candy | Stepping onto row 3, 6 or 9 costs the runner one tick of waiting. At match start, read and clear the Ice Candy buff. If active, it skips this wait for the entire match. |
| Progress display | `Linya X / 3` shows the furthest surviving runner's progress across rows 9, 6 and 3 on the way up. After reaching row 0, it stays at `3 / 3` on the return trip. |
| Input and AI | Keep the latest movement key pressed between ticks. A blocked AI runner sidesteps away from the defender while staying in bounds. |
| Payout and result text | The first three eligible player wins per day pay 20 pesos each. Check `can_pay_patintero()`, credit `earn(20)` and record the paid win with `record_patintero_win()`. The locked message for a win after the cap is **Pagod na kami, bukas ulit!** The current English binding text is recorded under Task 3. |

## In one paragraph

You build the **Patintero** activity from the data structure to the game you can play on the street. First the small Fixed Array and Grid (Yesha needs
the Array for Bunot-Bunot, so this comes first), then the Patintero rules and the computer players in C++, then the connection to the screen that is already built.
You use **two tools, each for what it is best at**:

| Use this tool | For | Tasks |
|---|---|---|
| **Codex** | C++: the data structure, the rules, the tests, the bind file | 1, 2, 3 |
| **Antigravity** | the Godot side: the screen controller, running the game, screenshots, how it feels | 4, 5 |

Do not run both tools on the same files at the same time. Finish a task in one tool, **commit**, then open the next task in the other.

## Words you will see

- **Array / Grid:** a fixed-size list (Array) or a table of rows and columns (Grid). Patintero's court is a Grid.
- **Tick:** one step of the game clock. Patintero runs 1 tick every 0.15 seconds; everyone moves at most one tile per tick.
- **Tag:** when a defender touches an attacker, that attacker is out.
- **Bind:** the thin file in `src/bind/` that lets GDScript call your C++ code.

## What is already done

- The **screen** exists and has a demo: `game/scenes/patintero/patintero_view.tscn`, with the court art, player sprites, timer, role select and result overlay.
  Read its API in `docs/assets/patintero.md` (signals like `role_chosen`, and methods like `place_player` and `set_timer`). It shows what you give it and has **no rules**.
- `GameState` already has `can_pay_patintero()`, `record_patintero_win()`, `earn(n)` and the ice candy buff.

## Round 1

### Task 1. Fixed Array and Grid: `src/adt/fixed_array.h`   (Codex)
- **What:** two small templates: `FixedArray<T>` (1D, size set when created) and `Grid<T>` (2D, rows by columns, stored in one array).
- **Exact interface:** the `FixedArray` and `Grid` block in `docs/TEAM.md` ("Frozen interfaces"). Do not rename methods.
- **Why it is here (for the presentation):** the court is a Grid because "which tile is this?" needs fast access by row and column.
- **Done when** (`test_fixed_array` and `test_grid` in `tests/tests.cpp`, called from `main`):
  - [x] create, `fill`, read and write by index and by (row, col)
  - [x] `in_range` and `in_bounds` are correct at the edges (first, last, one past the end)
  - [x] copying gives an independent copy
  - [x] a `Grid<int>` of 13 by 7 (the court size) can hold and return a different number in every cell
- **Do this first and open the pull request quickly.** Yesha's Bunot-Bunot board needs it.

## Round 2

### Task 2. Patintero rules: `src/rules/patintero_rules.h` and `.cpp`   (Codex)
Game design is in `docs/BRIEF.md` section 7. In short:

- **Court:** a Grid, 13 rows by 7 columns. Row 0 is the far end, row 12 is where attackers start. Full-width lines on rows **3, 6 and 9** meet the center line in column **3**, which runs from row **1** to row **11**.
- **Teams:** 3 **attackers** (they start on row 12) and 4 **defenders**: one on each of the three horizontal lines, and one on the middle vertical line.
- **Moving:** every tick each character moves at most one tile. Attackers can move up, down, left and right. A defender can only stay on its own line (the vertical-line defender moves up and down the middle column).
- **Crossing:** when an attacker steps onto a line row, it must wait one tick before moving on. The **ice candy buff** (`Buff::IceCandy`) removes this wait for one match.
- **Tag:** a defender can tag a runner on the same tile or one tile away along that defender's own line. A tagged runner stays in place. At an intersection, either defender can tag along their own line.
- **Winning:** attackers win if one attacker reaches row 0 **and** comes back to row 12. Defenders win if all attackers are out or **90 seconds** pass.
- **The player** chooses a side (Attacker or Defender) and controls one character of that side. The computer controls everyone else:
  - defenders slide along their line toward the nearest attacker (the vertical-line defender moves toward the nearest attacker's row)
  - attackers step forward if the next tile on a line is not covered by a defender, otherwise they sidestep
- **Money:** when the player's side wins and `can_pay_patintero()` is true, the player gets **P20** and `record_patintero_win()` is called. After 3 paid wins in a day, no money ("We're tired, come back tomorrow!").
- **Random:** use a seeded `std::mt19937` so a game can be repeated exactly.

**Suggested shape** (change it if you have a better idea, but keep it simple):
`PatinteroGame(GameState& gs, unsigned seed)`, `start(bool player_is_attacker)`, `set_player_move(int dx, int dy)`, `tick()` (returns what happened this tick: moves, tags, a line crossed, finished),
and read-only getters for each character (`id`, team, `col`, `row`, facing, state), the seconds left, `is_over()` and `player_won()`.

**Done when** (tests in `tests/tests.cpp`):
- [x] the court has the right lines and starting positions
- [x] a defender can never leave its line
- [x] nobody moves more than one tile per tick
- [x] crossing a line costs one tick, and the ice candy buff removes it
- [x] tagging works for the same tile and for neighbouring tiles, and a tagged attacker stops
- [x] a round trip to row 0 and back makes the attackers win
- [x] all attackers out makes the defenders win, and the 90 second timer ends the game for the defenders
- [x] money: P20 for the first 3 paid wins in a day, nothing after that, nothing for a loss
- [x] the same seed plays the same game
- [x] a game with both sides on computer control always finishes (no endless game)

### Task 3. The bind file: `src/bind/patintero_session.cpp` and `.h`   (Codex)
- A class `PatinteroSession` that GDScript can use. Suggested methods: `setup(gs, seed)`, `start(is_attacker)`, `set_player_move(dx, dy)`, `tick() -> Dictionary` (what happened),
  `get_players() -> Array` (each `{id, team, col, row, facing, state}`), `get_court() -> Dictionary` (`cols`, `rows`, `line_rows`, `center_col`), `get_seconds_left()`, `is_over()`, `get_result()` (`won`, `reward`, `reward_text`).
- Add **one line** to `src/bind/register_types.cpp` to register it (if it conflicts with someone else's line, keep both lines).
- `reward_text` is English: "You win! +P20", "You win! We're tired, come back tomorrow!", "You lose.".
- The current binding follows this English wording. The locked decisions give “Pagod na kami, bukas ulit!” for a win after the payout limit. Confirm the team's preferred wording when reviewing the result screen.
- **Done when:** `scons -j8` builds, and a tiny Godot check script can create the session, start a game and call `tick()` 100 times with no errors.

### Task 4. The screen controller   (Antigravity)
- **File:** `game/scripts/patintero/patintero_screen.gd` (+ a scene that holds the existing view and this controller).
- **Does:**
  - creates a `PatinteroSession`, and has `set_game_state(gs)` and `signal closed`
  - shows the role select (`view.show_role_select()`); on `role_chosen(is_attacker)` it builds the court (`view.build_court(...)`) and starts the game
  - a `Timer` every **0.15 seconds** calls `tick()`, then updates the view from the session: `place_player`, `set_timer`, `set_pips`, `show_tag_fx` when someone is tagged, `show_finish_flash` and `show_dust` where it fits
  - reads WASD and the arrow keys and calls `set_player_move`
  - when the game is over: `view.show_result(won, reward_text)`; `again_pressed` starts a new game; `leave_pressed` emits `closed`
- **Rules for the controller:** it stores **no game state** of its own; everything it shows comes from the session each tick. It must not decide who is tagged or who wins.
- **Done when:** [ ] you can open Patintero from the street at the court (Ralph's plug-in, see `docs/TEAM.md`) [x] you can play a full game as attacker and as defender [ ] the reward shows in the HUD [ ] no script errors.

### Task 5. Playtest and tune   (Antigravity)
- Play at least 10 games. A good target: the player wins about half of the games on either side. If not, tune the computer players (not the rules in the brief) and note what you changed at the bottom of this file.
- Take screenshots of: role select, mid-game, a tag, and the result screen (see "Screenshots" in `docs/guides/WORKING-WITH-AI.md`).

## Kickoff prompts

**Codex, for Task 1** (copy this):

```text
Read AGENTS.md, docs/TEAM.md and docs/tasks/alyanna.md. I am Alyanna. Start with Round 1 Task 1: FixedArray and Grid in src/adt/fixed_array.h,
with exactly the interface from the "Frozen interfaces" section of docs/TEAM.md. Write the tests first in tests/tests.cpp (test_fixed_array and test_grid, called from main),
then the code, then run scons tests -j8 and the test program until everything prints PASS. Work on a branch named alyanna/fixed-array. Do not push or merge.
Tell me what you changed and which lines I should be ready to explain.
```

**Antigravity, for Task 4** (copy this, after Tasks 2 and 3 are merged):

```text
Read AGENTS.md, docs/TEAM.md, docs/tasks/alyanna.md and docs/assets/patintero.md. I am Alyanna. Do Round 2 Task 4: write game/scripts/patintero/patintero_screen.gd (and its scene)
that connects the C++ PatinteroSession to the existing patintero_view screen, exactly as described in the task. Keep no game state in GDScript. Work on a branch named alyanna/patintero-screen.
Run the Godot checks from AGENTS.md, play a full game as attacker and as defender, and show me screenshots of the role select, a game in progress, and the result. Do not push or merge.
```

## Before you open a pull request

- [ ] `scons tests -j8` builds and the tests print no FAIL
- [ ] no standard containers and no Godot headers in `src/adt/` or `src/rules/`
- [ ] every public method of your data structure has a one-line complexity comment
- [ ] if you touched the game: `scons -j8` builds and the court opens in Godot
- [ ] your commit messages are yours, with no AI attribution lines

## Patintero playtest tuning

Defenders react when runners approach their line. The Patotot patrols the center lane between encounters.
After a tag, that defender needs eight ticks (1.2 seconds) to tag again. Other guards can still tag.
AI runners start at different times and look for enough space to clear a crossing before a guard reaches it.

In 100 seeded matches without Ice Candy, a scripted attacker that switched outside lanes when a guard blocked
the next crossing won 60 matches, up from 27 before tuning. Losses in the first ten seconds fell from 59 to 14.

### Alyanna's human playtest

| Role | Games | Wins | Losses |
| --- | ---: | ---: | ---: |
| Attacker | 7 | 4 | 3 |
| Front defender | 2 | 2 | 0 |
| Middle defender | 2 | 2 | 0 |
| Back defender | 2 | 2 | 0 |
| Center defender (Patotot) | 2 | 1 | 1 |
| **Total** | **15** | **11** | **4** |

Attacking was close to the balance target at 4 wins in 7 games (57%).
Defending was easier in this playtest at 7 wins in 8 games (88%).
