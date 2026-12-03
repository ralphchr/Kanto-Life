class_name KitMenuButton
extends Button
## Big title/menu button. A little pointer arrow slides in on hover or focus. Tone: &"orange", &"teal", &"dark".
## Emits `sfx` with ui_hover / ui_click so the audio agent can listen without touching this file.

signal sfx(id: StringName)

@export var tone: StringName = &"orange":
	set(v):
		tone = v
		_apply_tone()
@export var icon_name: String = "":
	set(v):
		icon_name = v
		icon = PixelIcons.icon(v, 2) if v != "" else null

## Gallery only: draw the hover arrows without a mouse.
var forced_hot: bool = false
var _nudge: float = 0.0


func _init() -> void:
	custom_minimum_size = Vector2(320, 64)
	alignment = HORIZONTAL_ALIGNMENT_CENTER
	focus_mode = Control.FOCUS_ALL
	_apply_tone()


func _ready() -> void:
	mouse_entered.connect(_hot)
	focus_entered.connect(_hot)
	mouse_exited.connect(queue_redraw)
	focus_exited.connect(queue_redraw)
	pressed.connect(func() -> void: sfx.emit(&"ui_click"))


func _hot() -> void:
	sfx.emit(&"ui_hover")
	var tw: Tween = create_tween()
	tw.tween_method(func(v: float) -> void:
		_nudge = v
		queue_redraw(), 0.0, 1.0, 0.18)


func _apply_tone() -> void:
	match tone:
		&"teal":
			theme_type_variation = &"BigTeal"
		&"dark":
			theme_type_variation = &"BigDark"
		_:
			theme_type_variation = &"BigButton"


static var _arrows: Dictionary = {}


## Cached: a texture made inside _draw() is freed before the frame renders.
static func _arrow(dir: String, col: Color) -> Texture2D:
	var key: String = dir + col.to_html()
	if not _arrows.has(key):
		_arrows[key] = PixelIcons.icon_tinted(dir, col, 3)
	return _arrows[key]


func _draw() -> void:
	if disabled or not (forced_hot or is_hovered() or has_focus()):
		return
	var nudge: float = 1.0 if forced_hot else _nudge
	var col: Color = get_theme_color("font_color")
	var tex: Texture2D = _arrow("right", col)
	var off: float = (1.0 - nudge) * 10.0
	var y: float = (size.y - tex.get_height()) * 0.5 - 2.0
	draw_texture(tex, Vector2(14.0 - off, y))
	draw_texture(_arrow("left", col), Vector2(size.x - 14.0 - tex.get_width() + off, y))
