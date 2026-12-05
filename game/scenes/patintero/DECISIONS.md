# Patintero Locked Decisions (Member C)

These gameplay and UX decisions are locked against `docs/BRIEF.md` (§7, §10, §12) and `docs/tasks/C-patintero.md`.

## Core Locked Mechanics
- **Court:** `7 cols × 13 rows` `Grid`. Horizontal defender lines on rows `3`, `6`, `9`; center-column defender line on col `3`.
- **Teams & IDs:** 3 attackers (IDs `1–3`) starting on row `12` (`12 → 0 → 12`); 4 defenders (IDs `11–14`).
- **Tick:** `150 ms` per tick, max 1 tile movement per character per tick.
- **Win conditions:** Attackers win when any attacker completes the round trip (`12 → 0 → 12`). Defenders win when all attackers are tagged or the `90 s` timer expires.
- **Ice Candy buff:** Removes the 1-tick crossing pause for the whole match; read and cleared at match start.
- **Payout:** ₱20 per player win for the first 3 paid wins per day (`can_pay_patintero()`, `record_patintero_win()`, `earn(20)`).

## Locked Design Decisions

| # | Topic | Decision |
|---|---|---|
| 1 | **Controlled defender** | When playing Defender, the player picks which of the 4 defenders to control in a brief controller overlay (with a 1-line role description per position) before the match starts. C++ accepts `controlled_defender_index` (`0–3`). |
| 2 | **Attacker tagged while AI alive** | Auto-switch player control and the gold `set_my_player` arrow to the next alive attacker. |
| 3 | **Center-column defender range** | Col `3`, rows `1..11` (row `0` finish and row `12` start remain safe zones). |
| 4 | **Tagging, crossing & tick order** | **Line-only same-or-adjacent tag:** row defenders (rows `3`, `6`, `9`) tag attackers on the same row with `|dc| <= 1`; center defender (col `3`) tags attackers on col `3` with `|dr| <= 1`; spaces between lines are safe. **Crossing pause:** 1 tick when stepping onto row `3`, `6`, or `9` (skipped with Ice Candy). **Tick order:** move attackers → check tags → move defenders → check tags. |
| 5 | **`Linya X / 3` pips** | Counts the furthest alive attacker's lines crossed going up (`9 → 6 → 3`) and stays `3 / 3` on the return trip after reaching row `0`. |
| 6 | **Feel & text** | Input buffer keeps only the latest key press between ticks; AI sidesteps away from blocking defender while staying in bounds; no-payout message is `"Pagod na kami, bukas ulit!"`. |
