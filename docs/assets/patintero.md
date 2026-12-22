# Patintero assets (visual only)

Files: `game/scripts/art/patintero_art.gd` (`PatinteroArt`), `game/scenes/patintero/patintero_view.tscn` + `game/scripts/patintero/patintero_view.gd`,
review screen `game/scenes/assets/patintero_gallery.tscn`. No game rules live here.

## Grid to pixels
- Tile = 32x32 px. Court 7 cols x 13 rows = 224x416 px. Tile (col,row) top-left = (col*32, row*32); center = (col*32+16, row*32+16).
- Row 0 = far end (finish checker), last row (12) = attackers' start zone (chalk chevrons). Left/right edge columns have a curb strip.
- Lines: `line_rows` are full-width chalk lines; `center_col` gets a vertical line from the first to the last line row (T pieces at the ends, cross in the middle).
- In the view, the court is scaled 1.25x to 1.5x depending on window height. Player sprites (24x24) are placed so the team ring sits on the tile (`_cell_pos`: col*32+16, row*32+11).

## Court players
- Sheets in `game/characters/patintero/`: `blue_01..14` (runners), `red_01..14` (guards), 40x52 frames, feet on the bottom row, drawn 1 sprite pixel per court unit. `ring_blue/ring_red` sit under the feet; `dust.png` is 4 frames of 16x8.
- `patintero_frames.gd` cuts the sheets; `patintero_animator.gd` picks the move (runner: ready, sprint, skid; guard: guard, shuffle, tag) from what the sprite does on screen. A guard's direction is where they look. The lunge never decides a tag.
- The screen's intro chips and role cards still use the older `character_frames` art below.

## PatinteroArt (static, all deterministic)
- `tile_names()`, `tile(kind, on_road=false) -> ImageTexture` 32x32. Kinds: road_a/b/c, line_h, line_v, corner_tl/tr/bl/br, t_up/t_down/t_left/t_right, cross, start_zone, end_zone, curb_l, curb_r (overlay), detail_pebbles, detail_cap, detail_dust (overlays).
- `court_texture(cols, rows, line_rows: Array, center_col) -> ImageTexture` (cols*32 x rows*32). `backdrop_tile() -> ImageTexture` 32x32 tileable.
- `character_frames(team: StringName, variation: int) -> SpriteFrames`, 24x24 frames. team `&"attacker"` (3 variations, blue) or `&"defender"` (4 variations, red).
  Animations: `idle_<dir>` (2 frames, 2 fps), `walk_<dir>` (4, 8 fps), `crossing_<dir>` (2, 10 fps) with dir = down/up/left/right; `tagged` (2), `cheer` (2). `variation_count(team)`, `team_color(team)`.
- Effects: `tag_slap_frames()` 40x40 x4, `dust_puff_frames()` 24x24 x4, `finish_flash_frames(width)` width x 32 x4 (all animation `default`, not looping), `safe_zone_frames()` 32x32 x4 looping, `cursor_texture(valid: bool)` 32x32, `player_arrow()` 14x16.
- HUD: `clock_icon(scale)`, `whistle_icon(scale)`, `check_icon(scale)`, `role_badge(attacker: bool)` 40x40, `team_pips(alive, tagged, team, scale=2)`, `line_pips(crossed, total, scale=2)`, `result_banner(won: bool)` 240x72 (YOU WIN! / YOU LOSE).
- `role_card(attacker: bool)` 208x232 (title band + scene).

## PatinteroView (extends Control)
Signals: `role_chosen(is_attacker: bool)`, `leave_pressed`, `again_pressed`.
Display methods (plain values only):
- `build_court(cols, rows, line_rows: Array, center_col)` (clears players)
- `place_player(id: int, team: StringName, col, row, facing: StringName, state: StringName, offset := Vector2.ZERO, direct := false)`; `offset` is in tiles, and `direct` (the player's own character) draws there with no tween; facing up/down/left/right; state idle/walk/tagged/crossing/cheer. Moves with a 0.14 s tween; `walk` falls back to `idle` when the move ends. A new id creates the sprite, an existing id moves it.
- `remove_player(id)`, `set_timer(seconds)` (red + bounce at 10 or less), `set_reward(pesos, wins_left)`, `set_pips(alive, tagged, lines_crossed, lines_total)` (alive/tagged are the attacker team), `show_tag_fx(col,row)`, `show_role_select()`, `show_result(won, reward_text)`, `demo()`.
- Extras (not in the original list, one hook each for the finished assets): `set_my_player(id)` (gold arrow), `show_dust(col,row)`, `show_finish_flash(row)`, `show_cursor(col,row,valid)`, `hide_cursor()`.
- The view hides the role overlay itself on choose, then emits `role_chosen`. `again_pressed` hides the result overlay.

## Sound ids
| id | when |
|---|---|
| `pat_whistle_start` | match begins |
| `pat_countdown` | 3-2-1 before start |
| `pat_step` | a character moves a tile |
| `pat_dash` | attacker crossing pose / dash |
| `pat_cross_line` | attacker crosses a chalk line (also the finish) |
| `pat_tag` | defender tags an attacker (`show_tag_fx`) |
| `pat_tick` | each second of the last 10 seconds |
| `pat_whistle_end` | match over, before the result overlay |
| `pat_win` | result overlay, won |
| `pat_lose` | result overlay, lost |
