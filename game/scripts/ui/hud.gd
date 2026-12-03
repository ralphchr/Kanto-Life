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
const WALK_FADE_AFTER: float = 20.0
const WAKE_HOLD: float = 4.0

@onready var _pesos: Label = %PesosLabel
@onready var _pogs: Label = %PogsLabel
@onready var _album: Label = %AlbumLabel
@onready var _day: Label = %DayLabel
@onready var _clock: Label = %ClockLabel
@onready var _time_icon: TextureRect = %TimeIcon
@onready var _top_left_pill: PanelContainer = %TopLeftPill
@onready var _clock_panel: PanelContainer = %ClockPanel
@onready var _clock_box: VBoxContainer = %ClockBox
@onready var _album_row: HBoxContainer = %AlbumRow
@onready var _buttons: HudButtons = %HudButtons
@onready var _key_hints: HBoxContainer = %KeyHints

var _day_bar: _DayBar
var _album_bar: KitProgress
var _toast: KitToast
var _primed: bool = false
var _shown: Dictionary = {}
var _targets: Dictionary = {}
var _tweens: Dictionary = {}
var _last_night: bool = false
var _last_paused: bool = false
var _walk_time: float = 0.0
var _wake_timer: float = 0.0
var _hints_faded: bool = false
var _hints_tween: Tween = null
var _fade_tween: Tween = null
var _hud_wanted: bool = true

var _e_cap: PanelContainer = null
var _e_label: Label = null
var _e_base_y: float = 0.0
var _e_lit: bool = false
var _e_bob_t: float = 0.0
var _prompt_node: Label = null


class _DayBar extends Control:
	var t: float = 0.0
	var night: bool = false
	var sun: Texture2D
	var moon: Texture2D
	var _pulse_t: float = 0.0

	func _init() -> void:
		custom_minimum_size = Vector2(220, 26)
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		sun = PixelIcons.icon("sun", 2)
		moon = PixelIcons.icon("moon", 2)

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
	(%PesoIcon as TextureRect).texture = PixelIcons.icon("coin", 3)
	(%PogIcon as TextureRect).texture = PixelIcons.icon("pog", 3)
	(%AlbumIcon as TextureRect).texture = PixelIcons.icon("star", 3)
	_time_icon.texture = PixelIcons.icon("sun", 3)

	_day_bar = _DayBar.new()
	_clock_box.add_child(_day_bar)

	_album_bar = KitProgress.new()
	_album_bar.kind = "gold"
	_album_bar.value = 0.0
	_album_bar.custom_minimum_size = Vector2(148, 20)
	_album_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_album_row.add_child(_album_bar)
	_album_row.move_child(_album_bar, 0)

	_buttons.album_pressed.connect(func() -> void: album_pressed.emit())
	_buttons.settings_pressed.connect(func() -> void: settings_pressed.emit())
	_buttons.bag_pressed.connect(func() -> void: bag_pressed.emit())
	_buttons.map_pressed.connect(func() -> void: map_pressed.emit())

	_build_key_hints()

	_toast = KitToast.new()
	_toast.sfx.connect(func(id: StringName) -> void: SoundBank.play_sfx(id, self))
	get_parent().add_child.call_deferred(_toast)
	_toast.set_deferred("offset_top", 84.0)

	UiSettings.load_and_apply()
	_restyle_prompt.call_deferred()


func _style_panels() -> void:
	var pill_sb: StyleBoxFlat = StyleBoxFlat.new()
	pill_sb.bg_color = Color(0.10, 0.06, 0.04, 0.44)
	pill_sb.corner_radius_top_left = 4
	pill_sb.corner_radius_top_right = 4
	pill_sb.corner_radius_bottom_left = 4
	pill_sb.corner_radius_bottom_right = 4
	pill_sb.content_margin_left = 8
	pill_sb.content_margin_top = 6
	pill_sb.content_margin_right = 10
	pill_sb.content_margin_bottom = 6
	_top_left_pill.add_theme_stylebox_override("panel", pill_sb)

	var clock_sb: StyleBoxFlat = StyleBoxFlat.new()
	clock_sb.bg_color = Color(0.12, 0.08, 0.06, 0.80)
	clock_sb.border_width_left = 2
	clock_sb.border_width_top = 2
	clock_sb.border_width_right = 2
	clock_sb.border_width_bottom = 2
	clock_sb.border_color = KantoTheme.INK
	clock_sb.content_margin_left = 10
	clock_sb.content_margin_top = 8
	clock_sb.content_margin_right = 10
	clock_sb.content_margin_bottom = 8
	_clock_panel.add_theme_stylebox_override("panel", clock_sb)


func _style_top_left_labels() -> void:
	for lbl: Label in [_pesos, _pogs, _album]:
		_apply_outline_label(lbl, 28, KantoTheme.CREAM)
	_apply_outline_label(_day, 24, KantoTheme.CREAM)
	_apply_outline_label(_clock, 22, DAY_TEXT)


func _apply_outline_label(lbl: Label, sz: int, col: Color) -> void:
	lbl.add_theme_font_size_override("font_size", sz)
	lbl.add_theme_color_override("font_color", col)
	lbl.add_theme_color_override("font_outline_color", KantoTheme.INK)
	lbl.add_theme_constant_override("outline_size", 5)
	lbl.add_theme_color_override("font_shadow_color", Color(0.06, 0.03, 0.02, 0.78))
	lbl.add_theme_constant_override("shadow_offset_x", 1)
	lbl.add_theme_constant_override("shadow_offset_y", 2)


func _build_key_hints() -> void:
	_key_hints.add_theme_constant_override("separation", 12)

	# WASD cluster: W above A S D, "move" underneath
	var wasd_col: VBoxContainer = VBoxContainer.new()
	wasd_col.add_theme_constant_override("separation", 4)
	wasd_col.alignment = BoxContainer.ALIGNMENT_END
	wasd_col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var w_row: CenterContainer = CenterContainer.new()
	w_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	w_row.add_child(_make_cap("W", 30))
	wasd_col.add_child(w_row)
	var asd_row: HBoxContainer = HBoxContainer.new()
	asd_row.add_theme_constant_override("separation", 4)
	asd_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for k: String in ["A", "S", "D"]:
		asd_row.add_child(_make_cap(k, 30))
	wasd_col.add_child(asd_row)
	wasd_col.add_child(_make_hint_caption("move"))
	_key_hints.add_child(wasd_col)

	# E cap + "talk" (or current spot name)
	var e_col: VBoxContainer = VBoxContainer.new()
	e_col.custom_minimum_size = Vector2(68, 0)
	e_col.add_theme_constant_override("separation", 4)
	e_col.alignment = BoxContainer.ALIGNMENT_END
	e_col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_e_cap = _make_cap("E", 32)
	var e_center: CenterContainer = CenterContainer.new()
	e_center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	e_center.add_child(_e_cap)
	e_col.add_child(e_center)
	_e_label = _make_hint_caption("talk")
	e_col.add_child(_e_label)
	_key_hints.add_child(e_col)

	# Esc cap + "pause"
	var esc_col: VBoxContainer = VBoxContainer.new()
	esc_col.add_theme_constant_override("separation", 4)
	esc_col.alignment = BoxContainer.ALIGNMENT_END
	esc_col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var esc_cap: PanelContainer = _make_cap("Esc", 40)
	var esc_center: CenterContainer = CenterContainer.new()
	esc_center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	esc_center.add_child(esc_cap)
	esc_col.add_child(esc_center)
	esc_col.add_child(_make_hint_caption("pause"))
	_key_hints.add_child(esc_col)


func _make_cap(key_text: String, min_w: int) -> PanelContainer:
	var cap: PanelContainer = PixelIcons.key_cap(key_text)
	cap.custom_minimum_size = Vector2(min_w, 30)
	cap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return cap


func _make_hint_caption(txt: String) -> Label:
	var l: Label = Label.new()
	l.text = txt
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_apply_outline_label(l, 18, KantoTheme.CREAM)
	return l


func _process(delta: float) -> void:
	var paused: bool = get_tree().paused
	if paused != _last_paused:
		_last_paused = paused
		if not paused:
			_wake_key_hints()

	if not paused and _hud_wanted:
		var moving: bool = Input.is_action_pressed("move_left") or Input.is_action_pressed("move_right") \
			or Input.is_action_pressed("move_up") or Input.is_action_pressed("move_down") \
			or Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_A) \
			or Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_D)
		if moving:
			_walk_time += delta
		if _wake_timer > 0.0:
			_wake_timer = maxf(0.0, _wake_timer - delta)
			if _hints_faded:
				_set_hints_alpha(1.0)
				_hints_faded = false
		elif _walk_time >= WALK_FADE_AFTER and not _hints_faded:
			_hints_faded = true
			_set_hints_alpha(0.35)

	_update_e_cap(delta)


func _update_e_cap(delta: float) -> void:
	if _e_cap == null or _e_label == null:
		return
	if _prompt_node == null and get_parent() != null:
		_prompt_node = get_parent().get_node_or_null("Prompt") as Label
	var in_range: bool = _prompt_node != null and _prompt_node.visible
	if in_range != _e_lit:
		_e_lit = in_range
		if in_range:
			_e_cap.modulate = Color(1.25, 1.12, 0.72, 1.0)
			var raw: String = _prompt_node.text
			if raw.begins_with("[E]"):
				raw = raw.substr(3).strip_edges()
			var paren: int = raw.find(" (")
			_e_label.text = raw.substr(0, paren) if paren > 0 else raw
			_e_label.add_theme_color_override("font_color", KantoTheme.GOLD)
		else:
			_e_cap.modulate = Color.WHITE
			_e_cap.position.y = _e_base_y
			_e_label.text = "talk"
			_e_label.add_theme_color_override("font_color", KantoTheme.CREAM)
	if _e_lit:
		_e_bob_t += delta
		if _e_base_y == 0.0:
			_e_base_y = _e_cap.position.y
		_e_cap.position.y = _e_base_y + roundf(sin(_e_bob_t * 5.0) * 2.0)


func _wake_key_hints() -> void:
	_wake_timer = WAKE_HOLD
	if _hints_faded:
		_hints_faded = false
		_set_hints_alpha(1.0)


func _set_hints_alpha(target_a: float) -> void:
	if _hints_tween != null:
		_hints_tween.kill()
	_hints_tween = create_tween()
	_hints_tween.tween_property(_key_hints, "modulate:a", target_a, 0.35)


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
	if night != _last_night or _time_icon.texture == null or not _primed:
		_time_icon.texture = PixelIcons.icon("moon" if night else "sun", 3)
		if _primed and night and not _last_night:
			_wake_key_hints()
		_last_night = night
	_day.text = "Day %d" % int(s.get("day", 1))
	_clock.text = "%d:%02d %s  %s" % [h12, minutes % 60, "PM" if h24 >= 12 else "AM", phase]
	_clock.add_theme_color_override("font_color", NIGHT_TEXT if night else (SUNSET_TEXT if t >= SUNSET_AT else DAY_TEXT))
	_day_bar.t = clampf(t, 0.0, 1.0)
	_day_bar.night = night
	_day_bar.queue_redraw()
	_key_hints.visible = UiSettings.show_controls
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
		show_toast("Bagong pog sa album! %d/30" % n, "star", &"good")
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
		_prompt_node = p as Label
		p.set_script(KitPromptProxy)
		p.call("setup")
	elif p is Label:
		_prompt_node = p as Label
