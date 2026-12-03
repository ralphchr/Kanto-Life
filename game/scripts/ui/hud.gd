extends PanelContainer
## Top-left HUD. Pure display: hub.gd pushes the C++ summary in via update_summary().
## Numbers count to their new value with a colored pulse and a floating "+P5" / "-P12"; the clock is a day bar with
## a sun or moon marker tinted by phase; the album has a gold progress bar and a star. show_toast() queues a toast.

signal album_pressed

const COUNT_TIME: float = 0.45
const SUNSET_AT: float = 0.55
const NIGHT_AT: float = 0.85
const DAY_COL: Color = Color("f2c14e")
const SUNSET_COL: Color = Color("f08a4b")
const NIGHT_COL: Color = Color("5b4c9a")
const SUNSET_TEXT: Color = Color("b8501a")
const NIGHT_TEXT: Color = Color("4a3f8c")

@onready var _pesos: Label = %PesosLabel
@onready var _pogs: Label = %PogsLabel
@onready var _album: Label = %AlbumLabel
@onready var _day: Label = %DayLabel
@onready var _clock: Label = %ClockLabel
@onready var _time_icon: TextureRect = %TimeIcon

var _day_bar: _DayBar
var _album_bar: KitProgress
var _toast: KitToast
var _primed: bool = false
var _shown: Dictionary = {}    # label name -> number currently on screen (float, mid-count)
var _targets: Dictionary = {}  # label name -> number it is counting to
var _tweens: Dictionary = {}
var _last_night: bool = false


## The day progress strip: three phase zones, the part already lived is bright, a sun or moon sits on "now".
class _DayBar extends Control:
	var t: float = 0.0
	var night: bool = false
	var sun: Texture2D
	var moon: Texture2D

	func _init() -> void:
		custom_minimum_size = Vector2(0, 32)
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		sun = PixelIcons.icon("sun", 2)
		moon = PixelIcons.icon("moon", 2)

	func _draw() -> void:
		var full: Rect2 = Rect2(Vector2(0, 10), Vector2(size.x, 14))
		draw_style_box(KitArt.box(KantoTheme.PAPER_DARK, 0, true), full)
		var inner: Rect2 = full.grow(-4)
		var zones: Array = [[0.0, SUNSET_AT, DAY_COL], [SUNSET_AT, NIGHT_AT, SUNSET_COL], [NIGHT_AT, 1.0, NIGHT_COL]]
		var x_now: float = inner.position.x + inner.size.x * t
		for z: Array in zones:
			var x0: float = inner.position.x + inner.size.x * float(z[0])
			var x1: float = inner.position.x + inner.size.x * float(z[1])
			var col: Color = z[2]
			var lived: float = clampf(x_now, x0, x1)
			if lived > x0:
				draw_rect(Rect2(x0, inner.position.y, lived - x0, inner.size.y), col)
				draw_rect(Rect2(x0, inner.position.y, lived - x0, 2), col.lightened(0.4))
			if x1 > lived:
				draw_rect(Rect2(lived, inner.position.y, x1 - lived, inner.size.y), Color(col, 0.28))
		var icon: Texture2D = moon if night else sun
		var ix: float = clampf(roundf(x_now - icon.get_width() * 0.5), 3.0, size.x - icon.get_width() - 3.0)
		var plate: Rect2 = Rect2(ix - 3.0, 17.0 - icon.get_height() * 0.5 - 3.0, icon.get_width() + 6.0, icon.get_height() + 6.0)
		draw_rect(plate, KantoTheme.INK)  # a small plate so the marker reads on any zone color
		draw_rect(plate.grow(-2.0), KantoTheme.PAPER)
		draw_texture(icon, Vector2(ix, 17.0 - icon.get_height() * 0.5))


func _ready() -> void:
	KantoTheme.apply(self)
	(%PesoIcon as TextureRect).texture = PixelIcons.icon("coin", 3)
	(%PogIcon as TextureRect).texture = PixelIcons.icon("pog", 3)
	(%AlbumIcon as TextureRect).texture = PixelIcons.icon("star", 3)
	_time_icon.texture = PixelIcons.icon("sun", 3)
	var box: VBoxContainer = $Box
	_day_bar = _DayBar.new()
	box.add_child(_day_bar)
	box.move_child(_day_bar, 1)
	_album_bar = KitProgress.new()
	_album_bar.kind = "gold"
	_album_bar.value = 0.0
	_album_bar.custom_minimum_size = Vector2(120, 24)
	_album_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_album_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var row: HBoxContainer = %AlbumRow
	row.add_child(_album_bar)
	row.move_child(_album_bar, 0)
	var btn: Button = %AlbumBtn
	btn.icon = PixelIcons.icon("album", 2)
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	btn.mouse_entered.connect(func() -> void: SoundBank.play_sfx(&"ui_hover", self))
	btn.pressed.connect(func() -> void:
		SoundBank.play_sfx(&"ui_click", self)
		album_pressed.emit())
	var keys: HBoxContainer = %Keys
	for pair: Array in [["WASD", "move"], ["E", "talk"], ["Esc", "pause"]]:
		keys.add_child(PixelIcons.key_cap(String(pair[0])))
		var l: Label = Label.new()
		l.text = String(pair[1])
		l.theme_type_variation = &"Hint"
		keys.add_child(l)
		var gap: Control = Control.new()
		gap.custom_minimum_size = Vector2(4, 0)
		keys.add_child(gap)
	_toast = KitToast.new()
	_toast.sfx.connect(func(id: StringName) -> void: SoundBank.play_sfx(id, self))
	get_parent().add_child.call_deferred(_toast)  # a sibling: a PanelContainer would squash the full-rect host
	UiSettings.load_and_apply()
	_restyle_prompt.call_deferred()


## Queues a small toast at the top right, e.g. show_toast("Nakuha mo: Rare pog!", "pog", &"good").
func show_toast(text: String, icon_name: String = "", tone: StringName = &"normal") -> void:
	if _toast != null:
		_toast.push(text, icon_name, 2.4, tone)


func update_summary(s: Dictionary) -> void:
	var night: bool = bool(s.get("is_night", false))
	var t: float = float(s.get("time_of_day", 0.0))
	var phase: String = "Night" if night else ("Sunset" if t >= SUNSET_AT else "Afternoon")
	var minutes: int = 15 * 60 + int(clampf(t, 0.0, 1.0) * 360.0)  # 0..1 -> 3:00 PM..9:00 PM
	var h24: int = minutes / 60
	var h12: int = (h24 - 1) % 12 + 1
	if night != _last_night or _time_icon.texture == null or not _primed:
		_time_icon.texture = PixelIcons.icon("moon" if night else "sun", 3)
		_last_night = night
	_day.text = "Day %d" % int(s.get("day", 1))
	_clock.text = "%d:%02d %s  %s" % [h12, minutes % 60, "PM" if h24 >= 12 else "AM", phase]
	_clock.add_theme_color_override("font_color", NIGHT_TEXT if night else (SUNSET_TEXT if t >= SUNSET_AT else KantoTheme.INK))
	_day_bar.t = clampf(t, 0.0, 1.0)
	_day_bar.night = night
	_day_bar.queue_redraw()
	$Box/Keys.visible = UiSettings.show_controls
	var album_n: int = int(s.get("album_count", 0))
	_count(_pesos, int(s.get("pesos", 0)), "P", "")
	_count(_pogs, int(s.get("bag_count", 0)), "", " pog")
	_count(_album, album_n, "", "", "/30")
	_primed = true


## Counts `label` to `n`. A change tweens the number, pulses its color (green up, red down) and floats "+P5".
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
		label.add_theme_color_override("font_color", pulse.lerp(KantoTheme.INK, k)), 0.0, 1.0, 0.7)
	_tweens[key] = tw
	var d: int = n - old
	_float_text(label, ("%s%s%d%s" % ["+" if good else "-", prefix, absi(d), suffix]), pulse)
	if key == "AlbumLabel":
		_album_bar.set_value_animated(n / 30.0, 0.5)
	if key == "AlbumLabel" and good:
		show_toast("Bagong pog sa album! %d/30" % n, "star", &"good")
		_pop(%AlbumIcon)


func _pop(icon: Control) -> void:
	icon.pivot_offset = icon.size * 0.5
	icon.scale = Vector2(1.4, 1.4)
	create_tween().tween_property(icon, "scale", Vector2.ONE, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## A little "+P5" that rises from the number and fades, so a change is noticed even when the eye is elsewhere.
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
	var base: Vector2 = label.get_global_rect().position + Vector2(0, -12.0)  # starts just above the number
	f.global_position = base
	var tw: Tween = create_tween().set_parallel(true)
	tw.tween_property(f, "global_position:y", base.y + (-24.0 if text.begins_with("+") else 8.0), 0.9).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(f, "modulate:a", 0.0, 0.35).set_delay(0.55)
	tw.chain().tween_callback(f.queue_free)


## The hub keeps its own `Prompt` label next to this HUD. Give it the key-cap pill look without touching hub.gd:
## the label stays the state holder (text, show, hide) and KitPromptProxy draws the pill.
func _restyle_prompt() -> void:
	var p: Node = get_parent().get_node_or_null("Prompt") if get_parent() != null else null
	if p is Label and not (p is KitPromptProxy):
		p.set_script(KitPromptProxy)
		p.call("setup")
