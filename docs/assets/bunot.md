# Bunot-Bunot assets (visual only)

All art is code-generated, nearest-filtered, seeded (deterministic). Pure presentation: no rules or state.

## `BunotArt` (`game/scripts/art/bunot_art.gd`, `class_name BunotArt`), all static, return cached `ImageTexture`

| Function | Size | Notes |
|---|---|---|
| `board_background()` | 640x360 | store wall, awning, board, string frame, title strip. Show at 2x (1280x720) |
| `slot_origin(index) -> Vector2i` | | top-left of slot's 32x32 cell on the board art (6 cols x 5 rows, `GRID_ORIGIN`, `GRID_PITCH`) |
| `paper_folded(variant)` / `paper_selected(variant)` | 32x32 | variant 0..3 (wraps), selected = lifted + gold outline |
| `paper_removed()` | 32x32 | empty peg left behind |
| `paper_unfolded(number)` | 48x48 | open slip with hand-written number 1..30 (6/9 underlined) |
| `unfold_frames(variant) -> Array[Texture2D]` | 6 x 48x48 | tied paper -> blank open slip |
| `prize_icon(prize_id)` / `prize_icon_large(prize_id)` | 32x32 / 64x64 | ids: `nothing`, `candy`, `peso5`, `blind_pack`, `rare_pog`, `legendary_pog` |
| `sparkle_burst_frames()` | 6 x 64x64 | win |
| `confetti_burst_frames()` | 8 x 96x96 | rare / legendary |
| `sayang_puff_frames()` | 4 x 64x64 | nothing |
| `glow_ring_frames()` | 4 x 96x96 | legendary |
| `ticket_p5()` | 64x32 | "P5" ticket |
| `prize_row_bg(state)` | 48x24 | nine-patch, margin 8. 0 normal, 1 rare, 2 legendary, 3 sold out |
| `new_board_ribbon()` | 200x40 | "NEW BOARD" |
| `pointer_cursor()` | 32x32 | pointing hand, fingertip up |

`PRIZE_IDS` lists the six prize ids. Rare/legendary icons reuse `PogFaces` (design 26 rare, 29 legendary).

## Screen: `res://scenes/bunot/bunot_view.tscn` (`scripts/bunot/bunot_view.gd`)

Fixed 1280x720 stage scaled to fit the window (looks right at 1280x720 and 1152x648).

Signals: `slot_pressed(index: int)`, `leave_pressed`, `again_pressed`.

Methods (plain values only):
- `set_pesos(n: int)`
- `set_prize_list(entries: Array)`: each `{prize_id: StringName, name: String, remaining: int}`
- `set_slots(removed: Array)`: slot indexes 0..29 that are gone
- `play_reveal(index: int, number: int, prize_id: StringName, prize_name: String)`: fly, unfold, number, prize + effect, result card with Again / Leave. Awaitable (returns when the card is fully shown). Input is blocked while it plays; `again_pressed` closes it.
- `show_new_board()`: ribbon + papers pop in (awaitable)
- `show_error(text: String)`: red toast
- `demo()`: fake full sequence; `demo_fill()`: fills prize list and board only
- optional `sound_cue: Callable` (takes a sound id), called at the moments below

Gallery for review: `res://scenes/assets/bunot_gallery.tscn`.

## Sound ids

| Id | When |
|---|---|
| `bunot_shuffle` | new board (`show_new_board`) |
| `bunot_pick` | paper selected / leaves the board (start of `play_reveal`) |
| `bunot_unfold` | unfold animation starts |
| `bunot_drumroll` | suspense after the number shows, before the prize |
| `bunot_win_small` | candy, peso5, blind_pack |
| `bunot_win_big` | rare_pog |
| `bunot_win_legendary` | legendary_pog |
| `bunot_sayang` | nothing |
