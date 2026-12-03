# UI kit, transitions, title and story: API

Visual only: no game logic, no save/load, no state. All art is generated in code; there are no image files.
Design size 1280x720, checked at 1152x648. Galleries (run the scene):
`scenes/assets/ui_kit_gallery.tscn`, `transition_gallery.tscn`, `story_gallery.tscn`.

## Theme

`KitTheme.apply(root: Control)` = `KantoTheme` plus the variations below, with nearest filtering.
Call it on a screen's root before using `KitMenuButton`, `KitIconButton`, `KitTabBar`, `KitListRow` or `KitSlider`.

| Control | Variations |
|---|---|
| Button | `BigButton`, `BigTeal`, `BigDark`, `IconButton`, `Tab`, `Row` |
| HSlider | `KitSlider` |
| PanelContainer | `Toast`, `Tooltip`, `Dialog`, `Bubble` |
| Label | `Splash` (88), `Caption` (32), `Dim` |

## Components (`scripts/ui/kit/`)

Every `sfx(id: StringName)` signal carries one of the sound ids in the last section.
Scenes in `scenes/ui/kit/`: dialog, toast, controls_help, interact_prompt, tooltip, spinner, transition_fx.
The rest are created with `.new()`.

| Class | API | Min size |
|---|---|---|
| `KitMenuButton` (Button) | `tone` (&"orange", &"teal", &"dark"), `icon_name`; `pressed`, `sfx`. Hover sound only when it first becomes hot (mouse or focus); focus ring + arrows + sparkle; Enter, Space and E press it | 320x64 |
| `KitIconButton` (Button) | `icon_name` (a `PixelIcons` name); `sfx` | 56x56 |
| `KitTabBar` (HBox) | `set_tabs(names: PackedStringArray, selected := 0)`, `select(i)`, `current`; `tab_changed(index)`, `sfx` | tabs 120x48 |
| `KitToggle` (Button) | `label`, `button_pressed`, `disabled`; `toggled(on)`, `sfx` | 72x40 + label |
| `KitSlider` (HSlider) | 0..1, step 0.05; `value_changed`, `sfx` | 240x36 |
| `KitProgress` (Control) | `kind` ("teal", "gold", "red", "green", "striped", "segments"), `value` 0..1, `segments`, `text`; `set_value_animated(v, time := 0.4)` | 260x28 |
| `KitDialog` (Control, starts hidden) | `open_dialog(title, text, ok_text := "OK", cancel_text := "")`; `confirmed`, `cancelled`, `closed`, `sfx`. Esc cancels. Runs while paused. | panel 480 wide |
| `KitToast` (full-rect host) | `push(text, icon_name := "", seconds := 2.6, tone := &"normal")`; tones &"good", &"bad"; `sfx`. Queued: one toast at a time, never overlapping; a repeat of the last queued text is dropped; while others wait the hold is 1.4 s | top right |
| `KitTooltip` (PanelContainer) | `show_tip(title, body, screen_pos)`, `hide_tip()`, `KitTooltip.attach(tip, target, title, body)` (shows after the pointer or focus rests 0.4 s) | body 180 wide |
| `KitListRow` (toggle Button) | `setup(icon_name, title, subtitle := "", value := "")` returns itself; `button_pressed` = selected; `sfx` | 300x56 |
| `KitInteractPrompt` (PanelContainer) | `set_prompt(key, text)` (empty key = text only), `show_prompt()` / `hide_prompt()` pop in and out | fits text |
| `KitPromptProxy` (Label) | `set_script` onto the hub's `$UI/Prompt` label, then `setup()`; the HUD does this by itself. The label stays the state holder and a bobbing key-cap pill is drawn bottom center | |
| `KitSpeechBubble` (SubViewport) | add to the tree, `set_text(line)`, await `texture_ready`, use `get_texture()` on a `Sprite3D` (nearest filter) | text wraps at 260 |
| `KitCursor` | static `install()`, `uninstall()` (nothing installs it for you) | 22x32 |
| `KitSpinner` (Control) | `radius` | 64x64 |
| `KitControlsHelp` (PanelContainer) | key caps for WASD, E, Esc, Space, 1 2 3 | about 420x300 |
| `KitArt` | static `bitmap`, `texture`, `box`, `bubble_style`, `bubble_tail` | |

## Transitions: `TransitionFx` (CanvasLayer, layer 100)

Kinds: `&"flash"`, `&"iris"`, `&"stripes"`, `&"fade"`.

```gdscript
fx.midpoint.connect(swap_scene, CONNECT_ONE_SHOT)  # screen is fully covered
await fx.play_in(&"flash", "Hinamon ka ni Buboy!")  # returns after the splash
await fx.play_out(&"flash")
```

- `midpoint`: fully covered. `finished`: end of `play_in` (after the splash) and end of `play_out`.
- `play_full(kind, splash := "")`, `is_busy()`, `covered`, `splash_hold` (0.9 s), `iris_center` (-1,-1 = center).
- `preview(kind, p, splash := "")`: one still frame, for tests.
- `play_in`/`play_out` do not queue; check `is_busy()` first.
- Timing: in-game kinds (flash, iris, stripes) cover in 0.15 s and uncover in 0.14 s (flash adds a 60 ms flicker);
  `&"fade"`, used by `ScreenFlow.change_scene`, is 0.3 s in plus 0.3 s out (0.6 s). The splash ribbon slides in from the left
  with a cubic ease-out (0.26 s).
- Splash texts from the brief: "Hinamon ka ni Buboy!", "Gabi na!", "Bagong araw!".

## Title: `scenes/title/title.tscn`

- Signals: `start_pressed`, `continue_pressed`, `how_to_play_pressed`, `credits_pressed`, `quit_pressed`, `sfx`.
- `set_can_continue(can)` (Continue starts disabled), `show_how_to_play()`, `show_credits()`, `hide_panels()`.
- How to Play and Credits open their own panels and also emit their signals. Quit only emits.
- Morning street with drifting clouds, walking neighbours, a jeepney, a tricycle and an aso; buttons left, logo right.

## Story: `scenes/story/story_scene.tscn`

- `show_scene(&"intro" | &"ending")`: paints the layers in code (about 1 s, so call it under a transition).
- `show_caption(text, speaker := "")`, `finish_caption()`, `advance_hint(visible)`, `demo(kind := &"")`.
- Signals: `caption_finished`, `advance_pressed` (Space/Enter/click after the line is done; the first press
  only finishes the typing), `skip_pressed` (Skip button or Esc), `sfx`.
- Sample lines: intro "Bakasyon na! Isang buong tag-init sa kanto." and
  "May ₱50 at 10 pogs ako. Sapat na iyon... sa ngayon."; ending "Kumpleto na ang album!" and
  "Pinakamasayang bakasyon ng buhay ko."

## Art classes (`scripts/art/`)

`LogoArt` (a SubViewport that renders the title logo, show at x2), `TitleArt` (title layers, tricycle, dog), `StoryArt.layers(kind)` (story layers),
`SceneKit` (houses, store, palms, trees, jeepney, poles, banderitas), `PixelPaint` (Image painting helpers).

## Sound ids

| Id | When |
|---|---|
| `ui_hover` | mouse or focus enters a button or row; slider moves |
| `ui_click` | button, tab, row press; caption advance |
| `ui_confirm` | dialog OK; toggle on |
| `ui_cancel` | dialog cancel; toggle off; story Skip |
| `ui_error` | toast with tone &"bad" |
| `ui_open` / `ui_close` | dialog or title panel opens / closes |
| `ui_toast` | other toasts |
| `transition_flash` | start of the `flash` transition |
| `transition_whoosh` | cover and uncover sweeps |
| `story_text_blip` | every third typed character |
| `story_sting_intro` / `story_sting_ending` | `show_scene` |


## HUD, pause menu, settings (polish pass)

- `scenes/ui/hud.tscn`: full-rect corner-anchored HUD (`update_summary(s)`, `show_toast(text, icon, tone)`, `set_hud_visible(show_hud)`). Top-left floats pesos, pogs-in-bag, and the gold album bar + `x / 30` counter over a light dark pill with outlined text; top-right shows a translucent clock panel + phase-tinted day bar; bottom-left hosts four 52x52 icon buttons (`HudButtons`: Album `J`, Settings, Bag `I`, Map `M`) with tooltips and a new-pog dot; bottom-right hosts WASD/E/Esc key caps that fade after 20 s of walking and wake on pause or nightfall, with the E cap lighting up and showing the spot name in range.
- `scenes/ui/map_overlay.tscn` (`M`) and `scenes/ui/bag_overlay.tscn` (`I`): lightweight overlays opened from `HudButtons` or hotkeys, closed with `Esc` or `Balik`.
- `scenes/ui/pause_menu.tscn`: `open()`, `open_settings()`, `close()`, `is_open()`. One panel with three views: Main (Resume, Settings, Controls, Quit with a confirm
  dialog), Settings (Master, Music, SFX, Ambient sliders and a "Show controls" toggle) and Controls. Esc goes back one view, then closes.
  Up/Down wrap, focus returns to the button that opened a view.
- `UiSettings` (`scripts/ui/ui_settings.gd`): `load_and_apply()`, `get_volume(key)`, `set_volume(key, v)`, `save()`, `show_controls`.
  Keys `&"master"`, `&"music"`, `&"sfx"` (also drives the UI bus), `&"ambient"`. Stored in `user://settings.cfg` (ConfigFile): the only
  persistence in the game, and it is settings, not game state. Loaded by the title flow, the title and the pause menu; applied through `AudioBuses`.
- Title: logo shine sweeps every 4.5 s, tagline bobs 2 px, backdrop parallax eases after the mouse, the focused button has a pulsing ring,
  Left/Right/Up/Down wrap (Continue is skipped while disabled), Enter, Space and E select, Esc closes a panel and focus returns to its opener.

## Display scaling

The project is designed at 1280x720 and checked at 1152x648. For clean scaling at 1920x1080 add to `project.godot` `[display]`
(not applied by this pass, `project.godot` is off limits): `window/stretch/mode="canvas_items"` and `window/stretch/aspect="keep"`.
