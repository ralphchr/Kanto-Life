# Kanto Life cursors

Four pixel-art cursors in the sticker style: orange arrow, pointing hand (morena skin, teal cuff like the UI), and a pressed version of each.

Three sizes, because a custom mouse cursor is drawn at real screen pixels and does **not** scale with the game's stretch mode:

| Folder | Use when the window height is | Arrow size | Hand size |
|---|---|---|---|
| `2x/` | under 900 (720p, 900p) | 26x38 | 36x44 |
| `3x/` | 900 to 1399 (1080p) | 39x57 | 54x66 |
| `4x/` | 1400 and up (1440p, 4K) | 52x76 | 72x88 |

## Files and hotspots

The hotspot is the pixel that actually clicks (arrow tip, fingertip). Pass it as the third argument to `Input.set_custom_mouse_cursor`. All values are also in `cursors.json`.

| File | Shape | 2x size | 2x hotspot | 3x hotspot | 4x hotspot |
|---|---|---|---|---|---|
| `cursor_arrow.png` | Arrow (default) | 26x38 | (4, 4) | (6, 6) | (8, 8) |
| `cursor_arrow_press.png` | Arrow while the left button is held | 26x38 | (4, 4) | (6, 6) | (8, 8) |
| `cursor_hand.png` | Pointing hand (anything clickable) | 36x44 | (10, 4) | (15, 6) | (20, 8) |
| `cursor_hand_press.png` | Pointing hand while held | 36x44 | (10, 8) | (15, 12) | (20, 16) |

The hand and pressed hand are the same size, so the hand doesn't jump when you click.

## Godot setup

Import every PNG with Compress **Lossless** and Mipmaps **off**. Put the files in `res://ui/cursors/`, keeping the folders as they are (`2x/`, `3x/`, `4x/`, `cursors.json`). If an older cursor set with `cursor_busy_*` files is in the project, delete those files. Then add this as an Autoload named `Cursor`:

```gdscript
extends Node

const DIR := "res://ui/cursors/"
var hot: Dictionary = {}
var tag := "3x"
var held := false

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

func _input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		held = event.pressed
		_apply()
```

- On every clickable Control set **Mouse > Default Cursor Shape = Pointing Hand**: buttons, hand cards, checkboxes, sliders, the resolution arrows, hotbar buttons, album slots, map pins. Everything else keeps the arrow.
- When the Resolution setting changes the window size, `size_changed` fires and the cursor size follows automatically.
- Optional: hide the cursor while a gamepad is in use (`Input.mouse_mode = Input.MOUSE_MODE_HIDDEN`) and show it again on mouse motion.
