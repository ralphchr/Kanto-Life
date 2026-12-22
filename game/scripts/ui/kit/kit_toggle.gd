class_name KitToggle
extends Button
## Pixel on/off switch with a label to its right. `toggled(on)` comes from Button.

signal sfx(id: StringName)

const TRACK: Vector2i = Vector2i(64, 32)

@export var label: String = "":
	set(v):
		label = v
		update_minimum_size()
		queue_redraw()

var _knob: float = 0.0  # 0 off .. 1 on


func _init() -> void:
	toggle_mode = true
	flat = true
	focus_mode = Control.FOCUS_ALL
	add_theme_stylebox_override("focus", StyleBoxEmpty.new())


func _ready() -> void:
	_knob = 1.0 if button_pressed else 0.0
	toggled.connect(_on_toggled)
	mouse_entered.connect(queue_redraw)
	mouse_exited.connect(queue_redraw)
	focus_entered.connect(queue_redraw)
	focus_exited.connect(queue_redraw)


func _on_toggled(on: bool) -> void:
	sfx.emit(&"ui_confirm" if on else &"ui_cancel")
	if PanelAnim.reduced_motion():
		_knob = 1.0 if on else 0.0
		queue_redraw()
		return
	var tw: Tween = create_tween()
	tw.tween_method(func(v: float) -> void:
		_knob = v
		queue_redraw(), _knob, 1.0 if on else 0.0, 0.12)


static var _tick_tex: Texture2D = null


static func _tick() -> Texture2D:
	if _tick_tex == null:
		_tick_tex = PixelIcons.icon_tinted("check", Color(1, 1, 1, 0.95), 1)
	return _tick_tex


func _get_minimum_size() -> Vector2:
	var w: float = TRACK.x + 8.0
	if label != "":
		w += KantoTheme.font_read().get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, KantoTheme.FS_BODY).x + 8.0
	return Vector2(w, TRACK.y + 8.0)


func _draw() -> void:
	var ink: Color = KantoTheme.INK
	var top: float = (size.y - TRACK.y) * 0.5
	var on_col: Color = KantoTheme.TEAL
	var off_col: Color = KantoTheme.PAPER_DARK.darkened(0.12)
	var col: Color = on_col if _knob > 0.5 else off_col
	if disabled:
		col = Color("b9a98a")
	elif is_hovered():
		col = col.lightened(0.12)
	var track: Rect2 = Rect2(4, top, TRACK.x, TRACK.y)
	draw_style_box(KitArt.box(col, 0, true), track)
	# knob
	var kx: float = lerpf(track.position.x + 5.0, track.end.x - 5.0 - 22.0, _knob)
	var knob: Rect2 = Rect2(roundf(kx), top + 5.0, 22.0, 22.0)
	draw_rect(Rect2(knob.position + Vector2(2, 2), knob.size), Color(ink, 0.35))
	draw_rect(knob, ink)
	draw_rect(knob.grow(-2), KantoTheme.CREAM if not disabled else Color("d9ccb0"))
	draw_rect(Rect2(knob.position + Vector2(2, 2), Vector2(knob.size.x - 6, 2)), Color.WHITE)
	draw_rect(Rect2(knob.position + Vector2(2, knob.size.y - 6), Vector2(knob.size.x - 4, 4)), Color("e8d5aa") if not disabled else Color("c0b394"))
	# ON / OFF mark
	var tick: Texture2D = _tick()
	if _knob > 0.5:
		draw_texture(tick, Vector2(track.position.x + 10.0, top + 8.0))
	if has_focus():
		draw_style_box(KitArt.box(Color(0, 0, 0, 0), 0, false, true), Rect2(0, top - 4, TRACK.x + 8, TRACK.y + 8))
	if label != "":
		var f: Font = KantoTheme.font_read()
		var y: float = size.y * 0.5 + f.get_ascent(KantoTheme.FS_BODY) * 0.5 - 2.0
		draw_string(f, Vector2(TRACK.x + 16.0, y), label, HORIZONTAL_ALIGNMENT_LEFT, -1, KantoTheme.FS_BODY,
			Color("a08a6c") if disabled else ink)
