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
| `KitMenuButton` (Button) | `tone` (&"orange", &"teal", &"dark"), `icon_name`; `pressed`, `sfx` | 320x64 |
| `KitIconButton` (Button) | `icon_name` (a `PixelIcons` name); `sfx` | 56x56 |
| `KitTabBar` (HBox) | `set_tabs(names: PackedStringArray, selected := 0)`, `select(i)`, `current`; `tab_changed(index)`, `sfx` | tabs 120x48 |
| `KitToggle` (Button) | `label`, `button_pressed`, `disabled`; `toggled(on)`, `sfx` | 72x40 + label |
| `KitSlider` (HSlider) | 0..1, step 0.05; `value_changed`, `sfx` | 240x36 |
| `KitProgress` (Control) | `kind` ("teal", "gold", "red", "green", "striped", "segments"), `value` 0..1, `segments`, `text`; `set_value_animated(v, time := 0.4)` | 260x28 |
| `KitDialog` (Control, starts hidden) | `open_dialog(title, text, ok_text := "OK", cancel_text := "")`; `confirmed`, `cancelled`, `closed`, `sfx`. Esc cancels. Runs while paused. | panel 480 wide |
| `KitToast` (full-rect host) | `push(text, icon_name := "", seconds := 2.6, tone := &"normal")`; tones &"good", &"bad"; `sfx` | slots 64 high, top right |
| `KitTooltip` (PanelContainer) | `show_tip(title, body, screen_pos)`, `hide_tip()`, `KitTooltip.attach(tip, target, title, body)` | body 180 wide |
| `KitListRow` (toggle Button) | `setup(icon_name, title, subtitle := "", value := "")` returns itself; `button_pressed` = selected; `sfx` | 300x56 |
| `KitInteractPrompt` (PanelContainer) | `set_prompt(key, text)`, `show_prompt()`, `hide_prompt()` | fits text |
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
- `play_full(kind, splash := "")`, `is_busy()`, `covered`, `splash_hold` (1.1 s), `iris_center` (-1,-1 = center).
- `preview(kind, p, splash := "")`: one still frame, for tests.
- `play_in`/`play_out` do not queue; check `is_busy()` first.
- Splash texts from the brief: "Hinamon ka ni Buboy!", "Gabi na!", "Bagong araw!".

## Title: `scenes/title/title.tscn`

- Signals: `start_pressed`, `continue_pressed`, `how_to_play_pressed`, `credits_pressed`, `quit_pressed`, `sfx`.
- `set_can_continue(can)` (Continue starts disabled), `show_how_to_play()`, `show_credits()`, `hide_panels()`.
- How to Play and Credits open their own panels and also emit their signals. Quit only emits.

## Story: `scenes/story/story_scene.tscn`

- `show_scene(&"intro" | &"ending")`: paints the layers in code (about 1 s, so call it under a transition).
- `show_caption(text, speaker := "")`, `finish_caption()`, `advance_hint(visible)`, `demo(kind := &"")`.
- Signals: `caption_finished`, `advance_pressed` (Space/Enter/click after the line is done; the first press
  only finishes the typing), `skip_pressed` (Skip button or Esc), `sfx`.
- Sample lines: intro "Bakasyon na! Isang buong tag-init sa kanto." and
  "May ₱50 at 10 pogs ako. Sapat na iyon... sa ngayon."; ending "Kumpleto na ang album!" and
  "Pinakamasayang bakasyon ng buhay ko."

## Art classes (`scripts/art/`)

`LogoArt.texture()` (logo, show at x3), `TitleArt` (title layers), `StoryArt.layers(kind)` (story layers),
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
