extends Control
## Full-screen HUD overlay: floating top-left stats, translucent top-right clock,
## bottom-left icon buttons, and bottom-right reactive key caps.

signal album_pressed
signal settings_pressed
signal bag_pressed
signal map_pressed

const COUNT_TIME: float = 0.45
const SUNSET_AT: float = 0.55
const NIGHT_AT: float = 0.85
const WARN_NIGHT_AT: float = 0.72
const DAY_COL: Color = Color("f2c14e")
const SUNSET_COL: Color = Color("f08a4b")
const NIGHT_COL: Color = Color("6e5eb8")
const DAY_TEXT: Color = Color("fff6e0")
const SUNSET_TEXT: Color = Color("ffb370")
const NIGHT_TEXT: Color = Color("b7c4ff")

@onready var _pesos: Label = %PesosLabel
@onready var _pogs: Label = %PogsLabel
@onready var _album: Label = %AlbumLabel
@onready var _day: Label = %DayLabel
@onready var _clock: Label = %ClockLabel
@onready var _day_row: HBoxContainer = %DayRow
@onready var _top_left_pill: PanelContainer = %TopLeftPill
@onready var _clock_panel: PanelContainer = %ClockPanel
@onready var _clock_box: VBoxContainer = %ClockBox
@onready var _album_row: HBoxContainer = %AlbumRow
@onready var _buttons: HudButtons = %HudButtons

var _analog_clock: _AnalogClock
var _day_bar: _DayBar
var _album_bar: KitProgress
var _toast: KitToast
var _primed: bool = false
var _shown: Dictionary = {}
var _targets: Dictionary = {}
var _tweens: Dictionary = {}
var _fade_tween: Tween = null
var _hud_wanted: bool = true


class _AnalogClock extends Control:
	var minutes: int = 15 * 60
	var night: bool = false
	var sunset: bool = false

	func _init() -> void:
		custom_minimum_size = Vector2(40, 40)
		size_flags_vertical = Control.SIZE_SHRINK_CENTER
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var c: Vector2 = size * 0.5
		var r: float = minf(size.x, size.y) * 0.5 - 2.0
		var rim_col: Color = NIGHT_COL if night else (SUNSET_COL if sunset else DAY_COL)
		var face_col: Color = Color("dbe2ff") if night else (Color("ffe4c4") if sunset else KantoTheme.CREAM)
		draw_circle(c, r + 2.0, KantoTheme.INK)
		draw_circle(c, r, rim_col)
		draw_circle(c, r - 3.0, face_col)
		# Cardinal hour ticks (12, 3, 6, 9)
		for i: int in range(4):
			var a: float = float(i) * PI * 0.5
			var p0: Vector2 = c + Vector2(cos(a), sin(a)) * (r - 6.0)
			var p1: Vector2 = c + Vector2(cos(a), sin(a)) * (r - 3.5)
			draw_line(p0, p1, KantoTheme.INK.lightened(0.25), 2.0)
		var hour_f: float = fmod(float(minutes) / 60.0, 12.0)
		var min_f: float = float(minutes % 60)
		var hour_a: float = -PI * 0.5 + (hour_f / 12.0) * TAU
		var min_a: float = -PI * 0.5 + (min_f / 60.0) * TAU
		var hour_end: Vector2 = c + Vector2(roundf(cos(hour_a) * (r * 0.48)), roundf(sin(hour_a) * (r * 0.48)))
		var min_end: Vector2 = c + Vector2(roundf(cos(min_a) * (r * 0.72)), roundf(sin(min_a) * (r * 0.72)))
		draw_line(c, hour_end, KantoTheme.INK, 3.0)
		draw_line(c, min_end, Color("b8442a") if not night else Color("3b4990"), 2.0)
		draw_circle(c, 2.5, KantoTheme.INK)


class _DayBar extends Control:
	var t: float = 0.0
	var night: bool = false
	var sun: Texture2D
	var moon: Texture2D
	var _pulse_t: float = 0.0

	func _init() -> void:
		custom_minimum_size = Vector2(220, 26)
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		sun = PixelIcons.icon("sun", 1)
		moon = PixelIcons.icon("moon", 1)

	func _process(delta: float) -> void:
		if not night and t >= WARN_NIGHT_AT and is_visible_in_tree():
			_pulse_t += delta
			queue_redraw()
		elif _pulse_t != 0.0:
			_pulse_t = 0.0

	func _draw() -> void:
		var track: Rect2 = Rect2(Vector2(0.0, 8.0), Vector2(size.x, 12.0))
		draw_rect(track, KantoTheme.INK)
		var inner: Rect2 = track.grow(-2.0)
		draw_rect(inner, Color(0.18, 0.13, 0.10, 0.9))
		var zones: Array = [[0.0, SUNSET_AT, DAY_COL], [SUNSET_AT, NIGHT_AT, SUNSET_COL], [NIGHT_AT, 1.0, NIGHT_COL]]
		var x_now: float = inner.position.x + inner.size.x * t
		for z: Array in zones:
			var x0: float = inner.position.x + inner.size.x * float(z[0])
			var x1: float = inner.position.x + inner.size.x * float(z[1])
			var col: Color = z[2]
			var lived: float = clampf(x_now, x0, x1)
			if lived > x0:
				draw_rect(Rect2(x0, inner.position.y, lived - x0, inner.size.y), col)
				draw_rect(Rect2(x0, inner.position.y, lived - x0, 2.0), col.lightened(0.35))
			if x1 > lived:
				draw_rect(Rect2(lived, inner.position.y, x1 - lived, inner.size.y), Color(col, 0.22))
		var icon: Texture2D = moon if night else sun
		var cx: float = clampf(x_now, 11.0, size.x - 11.0)
		var cy: float = 14.0
		var r: float = 10.0
		if not night and t >= WARN_NIGHT_AT:
			r += sin(_pulse_t * 6.0) * 1.5
		draw_circle(Vector2(cx, cy), r + 2.0, KantoTheme.INK)
		draw_circle(Vector2(cx, cy), r, Color("fbe58a") if not night else Color("b7c4ff"))
		draw_texture(icon, Vector2(roundf(cx - icon.get_width() * 0.5), roundf(cy - icon.get_height() * 0.5)))


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	KantoTheme.apply(self)
	_style_panels()
	_style_top_left_labels()
	(%PesoIcon as TextureRect).texture = PixelIcons.icon_24("peso")
	(%PogIcon as TextureRect).texture = PixelIcons.icon_24("pog")
	(%AlbumIcon as TextureRect).texture = PixelIcons.icon_24("star")

	_analog_clock = _AnalogClock.new()
	_day_row.add_child(_analog_clock)
	_day_row.move_child(_analog_clock, 0)

	_day_bar = _DayBar.new()
	_clock_box.add_child(_day_bar)

	_album_bar = KitProgress.new()
	_album_bar.kind = "gold"
	_album_bar.value = 0.0
	_album_bar.custom_minimum_size = Vector2(136, 18)
	_album_bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_album_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_album_row.add_child(_album_bar)
	_album_row.move_child(_album_bar, 0)

	_buttons.album_pressed.connect(func() -> void: album_pressed.emit())
	_buttons.settings_pressed.connect(func() -> void: settings_pressed.emit())
	_buttons.bag_pressed.connect(func() -> void: bag_pressed.emit())
	_buttons.map_pressed.connect(func() -> void: map_pressed.emit())

	_toast = KitToast.new()
	_toast.sfx.connect(func(id: StringName) -> void: SoundBank.play_sfx(id, self))
	get_parent().add_child.call_deferred(_toast)
	_toast.set_deferred("offset_top", 84.0)

	UiSettings.load_and_apply()
	_restyle_prompt.call_deferred()


func _style_panels() -> void:
	# Top-left floats directly over the world with no dark overlay box.
	_top_left_pill.add_theme_stylebox_override("panel", StyleBoxEmpty.new())

	var clock_sb: StyleBoxFlat = StyleBoxFlat.new()
	clock_sb.bg_color = Color(0.12, 0.08, 0.06, 0.78)
	clock_sb.border_width_left = 2
	clock_sb.border_width_top = 2
	clock_sb.border_width_right = 2
	clock_sb.border_width_bottom = 2
	clock_sb.border_color = KantoTheme.INK
	clock_sb.content_margin_left = 10
	clock_sb.content_margin_top = 6
	clock_sb.content_margin_right = 10
	clock_sb.content_margin_bottom = 6
	_clock_panel.add_theme_stylebox_override("panel", clock_sb)


func _style_top_left_labels() -> void:
	for lbl: Label in [_pesos, _pogs, _album]:
		_apply_outline_label(lbl, 28, KantoTheme.CREAM, 4)
	_apply_outline_label(_clock, 24, DAY_TEXT, 2)
	_day.add_theme_font_override("font", KantoTheme.font_read())
	_apply_outline_label(_day, 17, KantoTheme.CREAM, 2)


func _apply_outline_label(lbl: Label, sz: int, col: Color, outline_px: int = 2) -> void:
	lbl.add_theme_font_size_override("font_size", sz)
	lbl.add_theme_color_override("font_color", col)
	lbl.add_theme_color_override("font_outline_color", KantoTheme.INK)
	lbl.add_theme_constant_override("outline_size", outline_px)
	lbl.add_theme_color_override("font_shadow_color", Color(0.06, 0.03, 0.02, 0.85))
	lbl.add_theme_constant_override("shadow_offset_x", 1)
	lbl.add_theme_constant_override("shadow_offset_y", 1)


## Fades the whole HUD out/in (0.2 s) when overlays, intros, or transitions take over.
func set_hud_visible(show_hud: bool, immediate: bool = false) -> void:
	_hud_wanted = show_hud
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	if _buttons != null:
		for id: StringName in [&"album", &"settings", &"bag", &"map"]:
			var b: Button = _buttons.get_button(id)
			if b != null:
				b.disabled = not show_hud
	if _fade_tween != null:
		_fade_tween.kill()
	var target: float = 1.0 if show_hud else 0.0
	if immediate:
		modulate.a = target
		visible = show_hud
		return
	if show_hud:
		visible = true
	_fade_tween = create_tween()
	_fade_tween.tween_property(self, "modulate:a", target, 0.2)
	if not show_hud:
		_fade_tween.tween_callback(func() -> void:
			if not _hud_wanted:
				visible = false)


func clear_album_badge() -> void:
	if _buttons != null:
		_buttons.set_album_badge(false)


func get_hud_buttons() -> HudButtons:
	return _buttons


func show_toast(text: String, icon_name: String = "", tone: StringName = &"normal") -> void:
	if _toast != null:
		_toast.push(text, icon_name, 2.4, tone)


func update_summary(s: Dictionary) -> void:
	var night: bool = bool(s.get("is_night", false))
	var t: float = float(s.get("time_of_day", 0.0))
	var phase: String = "Night" if night else ("Sunset" if t >= SUNSET_AT else "Afternoon")
	var minutes: int = 15 * 60 + int(clampf(t, 0.0, 1.0) * 360.0)
	var h24: int = minutes / 60
	var h12: int = (h24 - 1) % 12 + 1
	_analog_clock.minutes = minutes
	_analog_clock.night = night
	_analog_clock.sunset = (not night) and t >= SUNSET_AT
	_analog_clock.queue_redraw()
	_clock.text = "%d:%02d %s" % [h12, minutes % 60, "PM" if h24 >= 12 else "AM"]
	_clock.add_theme_color_override("font_color", NIGHT_TEXT if night else (SUNSET_TEXT if t >= SUNSET_AT else DAY_TEXT))
	_day.text = "DAY %d | %s" % [int(s.get("day", 1)), phase]
	_day_bar.t = clampf(t, 0.0, 1.0)
	_day_bar.night = night
	_day_bar.queue_redraw()
	var album_n: int = int(s.get("album_count", 0))
	_count(_pesos, int(s.get("pesos", 0)), "P", "")
	_count(_pogs, int(s.get("bag_count", 0)), "", " pog")
	_count(_album, album_n, "", "", " / 30")
	_primed = true


func _count(label: Label, n: int, prefix: String, suffix: String, tail: String = "") -> void:
	var key: String = String(label.name)
	if not _targets.has(key):
		_targets[key] = n
		_shown[key] = float(n)
		label.text = "%d%s" % [n, tail]
		if key == "AlbumLabel":
			_album_bar.value = n / 30.0
		return
	var old: int = int(_targets[key])
	if n == old:
		return
	_targets[key] = n
	if _tweens.has(key) and _tweens[key] is Tween:
		(_tweens[key] as Tween).kill()
	var good: bool = n > old
	var from: float = float(_shown[key])
	var tw: Tween = create_tween().set_parallel(true)
	tw.tween_method(func(v: float) -> void:
		_shown[key] = v
		label.text = "%d%s" % [roundi(v), tail], from, float(n), COUNT_TIME).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	var pulse: Color = KantoTheme.GOOD if good else KantoTheme.BAD
	tw.tween_method(func(k: float) -> void:
		label.add_theme_color_override("font_color", pulse.lerp(KantoTheme.CREAM, k)), 0.0, 1.0, 0.7)
	_tweens[key] = tw
	var d: int = n - old
	_float_text(label, ("%s%s%d%s" % ["+" if good else "-", prefix, absi(d), suffix]), pulse)
	if key == "AlbumLabel":
		_album_bar.set_value_animated(n / 30.0, 0.5)
	if key == "AlbumLabel" and good:
		show_toast("New pog in the album! %d/30" % n, "star", &"good")
		_pop(%AlbumIcon)
		_buttons.set_album_badge(true)


func _pop(icon: Control) -> void:
	icon.pivot_offset = icon.size * 0.5
	icon.scale = Vector2(1.4, 1.4)
	create_tween().tween_property(icon, "scale", Vector2.ONE, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _float_text(label: Label, text: String, col: Color) -> void:
	var f: Label = Label.new()
	f.text = text
	f.theme_type_variation = &"Heading"
	f.top_level = true
	f.mouse_filter = Control.MOUSE_FILTER_IGNORE
	f.add_theme_color_override("font_color", col)
	f.add_theme_color_override("font_outline_color", KantoTheme.INK)
	f.add_theme_constant_override("outline_size", 6)
	f.z_index = 10
	add_child(f)
	var rect: Rect2 = label.get_global_rect()
	var base: Vector2 = Vector2(rect.end.x + 4.0, rect.position.y - 2.0)
	f.global_position = base
	var tw: Tween = create_tween().set_parallel(true)
	tw.tween_property(f, "global_position:y", base.y + (-16.0 if text.begins_with("+") else 10.0), 0.9).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(f, "modulate:a", 0.0, 0.35).set_delay(0.55)
	tw.chain().tween_callback(f.queue_free)


func _restyle_prompt() -> void:
	var p: Node = get_parent().get_node_or_null("Prompt") if get_parent() != null else null
	if p is Label and not (p is KitPromptProxy):
		p.set_script(KitPromptProxy)
		p.call("setup")
