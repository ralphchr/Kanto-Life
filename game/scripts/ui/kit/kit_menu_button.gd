class_name KitMenuButton
extends Button
## Big title/menu button. A pointer arrow slides in on hover or focus, a pulsing ring marks the focused one,
## and a pixel sparkle twinkles on it. Tone: &"orange", &"teal", &"dark".
## Emits `sfx` with ui_hover / ui_click so the audio agent can listen without touching this file.
## ui_hover fires only on the first frame a button becomes hot (mouse or focus), never twice for one button.
## Enter and Space come from the Button itself; E ("interact") also presses the focused button.

signal sfx(id: StringName)

@export var tone: StringName = &"orange":
	set(v):
		tone = v
		_apply_tone()
@export var icon_name: String = "":
	set(v):
		icon_name = v
		icon = PixelIcons.icon_24(v) if v != "" else null

## Gallery only: draw the hover arrows without a mouse.
var forced_hot: bool = false
## Title screen only: the old ink and pulsing ring around the focused button.
var classic_ring: bool = false
var _nudge: float = 0.0
var _mouse_in: bool = false
var _focus_in: bool = false
var _hot_now: bool = false
var _t: float = 0.0


func _init() -> void:
	custom_minimum_size = Vector2(320, 64)
	alignment = HORIZONTAL_ALIGNMENT_CENTER
	focus_mode = Control.FOCUS_ALL
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_apply_tone()


func _ready() -> void:
	mouse_entered.connect(func() -> void:
		_mouse_in = true
		_refresh_hot())
	mouse_exited.connect(func() -> void:
		_mouse_in = false
		_refresh_hot())
	focus_entered.connect(func() -> void:
		_focus_in = true
		_refresh_hot())
	focus_exited.connect(func() -> void:
		_focus_in = false
		_refresh_hot())
	pressed.connect(func() -> void: sfx.emit(&"ui_click"))
	set_process(false)


## Hot = hovered or focused. The hover sound and the arrow slide run only on the cold-to-hot change.
func _refresh_hot() -> void:
	var h: bool = (_mouse_in or _focus_in) and not disabled
	if h == _hot_now:
		queue_redraw()
		return
	_hot_now = h
	if h:
		sfx.emit(&"ui_hover")
	set_process(h)
	if PanelAnim.reduced_motion():
		_nudge = 1.0 if h else 0.0
		queue_redraw()
		return
	var tw: Tween = create_tween()
	tw.tween_method(func(v: float) -> void:
		_nudge = v
		queue_redraw(), _nudge, 1.0 if h else 0.0, 0.14).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


func _process(delta: float) -> void:
	_t = 0.0 if PanelAnim.reduced_motion() else _t + delta  # held: no pulse or blink
	if not (_hot_now or forced_hot):
		set_process(false)
	queue_redraw()


# E presses the focused button too (the "interact" action); Enter and Space already do.
func _gui_input(event: InputEvent) -> void:
	if has_focus() and not disabled and InputMap.has_action(&"interact") and event.is_action_pressed(&"interact"):
		accept_event()
		pressed.emit()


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
		_arrows[key] = PixelIcons.icon_tinted(dir, col, 1)
	return _arrows[key]


## A hollow pixel rectangle `w` thick, drawn from filled bars so the corners stay square.
func _ring(r: Rect2, w: float, col: Color) -> void:
	draw_rect(Rect2(r.position, Vector2(r.size.x, w)), col)
	draw_rect(Rect2(r.position.x, r.end.y - w, r.size.x, w), col)
	draw_rect(Rect2(r.position, Vector2(w, r.size.y)), col)
	draw_rect(Rect2(r.end.x - w, r.position.y, w, r.size.y), col)


func _draw() -> void:
	if disabled or not (forced_hot or _hot_now):
		return
	var nudge: float = 1.0 if forced_hot else _nudge
	var col: Color = get_theme_color("font_focus_color")  # arrows match the label on a focused button
	var tex: Texture2D = _arrow("right", col)
	var off: float = (1.0 - nudge) * 10.0
	var y: float = (size.y - tex.get_height()) * 0.5 - 2.0
	draw_texture(tex, Vector2(14.0 - off, y))
	draw_texture(_arrow("left", col), Vector2(size.x - 14.0 - tex.get_width() + off, y))
	if has_focus() or forced_hot:
		var pulse: Color = KantoTheme.CREAM.lerp(KantoTheme.GOLD, 0.5 + 0.5 * sin(_t * 6.0))
		if classic_ring:
			_ring(Rect2(Vector2(-6, -6), size + Vector2(12, 12)), 2.0, KantoTheme.INK)
			_ring(Rect2(Vector2(-4, -4), size + Vector2(8, 8)), 2.0, pulse)
		# pixel sparkle that blinks on the top-right corner
		if fmod(_t, 1.2) < 0.6:
			var c: Vector2 = Vector2(size.x - 2.0, -6.0)
			draw_rect(Rect2(c.x - 1, c.y - 5, 2, 10), pulse)
			draw_rect(Rect2(c.x - 5, c.y - 1, 10, 2), pulse)
