# Kanto Life cursors

Pixel-art cursors in the sticker style: orange arrow, pointing hand (morena skin, teal cuff like the UI), pressed versions of both, and a busy cursor with a 6-frame spinning pog.

Three sizes, because a custom mouse cursor is drawn at real screen pixels and does **not** scale with the game's stretch mode:

| Folder | Use when the window height is | Arrow size |
|---|---|---|
| `2x/` | under 900 (720p, 900p) | 26x38 |
| `3x/` | 900 to 1399 (1080p) | 39x57 |
| `4x/` | 1400 and up (1440p, 4K) | 52x76 |

## Files and hotspots

The hotspot is the pixel that actually clicks (arrow tip, fingertip). Pass it as the third argument to `Input.set_custom_mouse_cursor`. All values are also in `cursors.json`.

| File | Shape | 2x hotspot | 3x hotspot | 4x hotspot |
|---|---|---|---|---|
| `cursor_arrow.png` | Arrow (default) | (4, 4) | (6, 6) | (8, 8) |
| `cursor_arrow_press.png` | Arrow while the left button is held | (4, 4) | (6, 6) | (8, 8) |
| `cursor_hand.png` | Pointing hand (anything clickable) | (10, 2) | (15, 3) | (20, 4) |
| `cursor_hand_press.png` | Pointing hand while held | (18, 10) | (27, 15) | (36, 20) |
| `cursor_busy_0.png` | Busy, frame 1 of 6 | (4, 4) | (6, 6) | (8, 8) |
| `cursor_busy_1.png` | Busy, frame 2 of 6 | (4, 4) | (6, 6) | (8, 8) |
| `cursor_busy_2.png` | Busy, frame 3 of 6 | (4, 4) | (6, 6) | (8, 8) |
| `cursor_busy_3.png` | Busy, frame 4 of 6 | (4, 4) | (6, 6) | (8, 8) |
| `cursor_busy_4.png` | Busy, frame 5 of 6 | (4, 4) | (6, 6) | (8, 8) |
| `cursor_busy_5.png` | Busy, frame 6 of 6 | (4, 4) | (6, 6) | (8, 8) |

## Godot setup

Import every PNG with Compress **Lossless** and Mipmaps **off**. Put the files in `res://ui/cursors/`, keeping the folders as they are (`2x/`, `3x/`, `4x/`, `cursors.json`). Then add this as an Autoload named `Cursor`:

```gdscript
extends Node

const DIR := "res://ui/cursors/"
var hot: Dictionary = {}
var tag := "3x"
var held := false
var busy := false
var busy_frame := 0
var busy_timer := 0.0

func _ready() -> void:
	hot = JSON.parse_string(FileAccess.get_file_as_string(DIR + "cursors.json"))
	get_window().size_changed.connect(_pick_size)
	_pick_size()

func _pick_size() -> void:
	var h := DisplayServer.window_get_size().y
	tag = "2x" if h < 900 else ("3x" if h < 1400 else "4x")
	_apply()

func _set_cursor(name: String, shape: Input.CursorShape) -> void:
	var hs: Array = hot[name][tag]["hotspot"]
	Input.set_custom_mouse_cursor(load(DIR + tag + "/" + name + ".png"), shape, Vector2(hs[0], hs[1]))

func _apply() -> void:
	_set_cursor("cursor_arrow_press" if held else "cursor_arrow", Input.CURSOR_ARROW)
	_set_cursor("cursor_hand_press" if held else "cursor_hand", Input.CURSOR_POINTING_HAND)
	_set_cursor("cursor_busy_%d" % busy_frame, Input.CURSOR_BUSY)

func _input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		held = event.pressed
		_apply()

func set_busy(on: bool) -> void:
	busy = on
	Input.set_default_cursor_shape(Input.CURSOR_BUSY if on else Input.CURSOR_ARROW)

func _process(delta: float) -> void:
	if not busy:
		return
	busy_timer += delta
	if busy_timer >= 0.09:
		busy_timer = 0.0
		busy_frame = (busy_frame + 1) % 6
		_set_cursor("cursor_busy_%d" % busy_frame, Input.CURSOR_BUSY)
```

- On every clickable Control set **Mouse > Default Cursor Shape = Pointing Hand**: buttons, hand cards, checkboxes, sliders, the resolution arrows, hotbar buttons, album slots, map pins. Everything else keeps the arrow.
- Call `Cursor.set_busy(true)` while a scene loads and `Cursor.set_busy(false)` when it's done.
- When the Resolution setting changes the window size, `size_changed` fires and the cursor size follows automatically.
- Optional: hide the cursor while a gamepad is in use (`Input.mouse_mode = Input.MOUSE_MODE_HIDDEN`) and show it again on mouse motion.
