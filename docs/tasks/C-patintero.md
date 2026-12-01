# Member C: Patintero (+ intro and ending scenes)

Read [BRIEF.md](../BRIEF.md) §2, §7 and §10 and [TEAM.md](../TEAM.md) first.

## Data structures you own

| Structure | File | Game use | Must support |
|---|---|---|---|
| Fixed Array (1D and 2D) | `src/adt/fixed_array.h` | Patintero 7×13 court grid. D's Bunot-Bunot board uses the 1D version | fixed size set at construction, get/set by index or (row, col), bounds checking, fill |

## Gate 3: Patintero working alone (against a fake GameState)

- [ ] `FixedArray` (1D) and `Grid` (2D), with tests (include out-of-bounds checks)
- [ ] `src/rules/patintero_*`:
  - court: 7×13, line rows 3/6/9, center column
  - tick step: everyone moves at most 1 tile, defenders are locked to their line
  - crossing pause (skipped while the ice candy buff is on)
  - tagging: a defender and an attacker share or touch a tile
  - defender AI: slide toward the column of the nearest attacker
  - attacker AI: step forward if the next line tile is uncovered, else sidestep
  - win: any attacker makes the round trip (12 → 0 → 12), or all attackers tagged or the 90 s timer ends
- [ ] Tests:
  - a defender can't leave its line
  - a tag happens on the same or an adjacent tile
  - a round trip wins for the attackers
  - all attackers tagged wins for the defenders
  - the timeout wins for the defenders
  - the crossing pause is skipped with the buff
- [ ] 2D top-down court screen: role select (Attacker or Defender), player input on key press, 150 ms tick, timer, result

## Gate 4: integration

- [ ] On a player win: `GameState::can_pay_patintero()` → `earn(20)` + `record_patintero_win()`. Otherwise show "Pagod na kami, bukas ulit!"
- [ ] Ice candy buff: read it at match start, then clear it
- [ ] **Intro scene** (2D, *Until Then* style): bakasyon begins, player receives ₱50 + 10 Pogs
- [ ] **Ending scene** (2D): plays when the album hits 30/30. Free roam continues after it

## Interfaces others depend on

- D uses your 1D `FixedArray` for the Bunot-Bunot board. Freeze its header at Gate 2.
