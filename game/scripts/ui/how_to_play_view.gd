class_name HowToPlayView
extends Control
## Sticker-style How to Play screen laid out at 1920x1080 over a dimmed backdrop.

signal sfx(id: StringName)
signal back_pressed

const ASSET_DIR := "res://ui/kanto_ui_1080p/how_to_play/"
const SHARED_DIR := "res://ui/kanto_ui_1080p/shared/"
const FONT_SEMIBOLD := "res://fonts/pixelify_kanto/PixelifyKanto-SemiBold.ttf"
const FONT_BOLD := "res://fonts/pixelify_kanto/PixelifyKanto-Bold.ttf"
const FONT_ATKINSON := "res://assets/fonts/AtkinsonHyperlegible-Regular.ttf"

const COL_INK := Color("2b1d14")
const COL_BLUE := Color("2b3a67")
const COL_MUTED := Color("3a476e")

var _back_btn: TextureButton = null
## Animation: every direct child, its resting position, and the key caps that idle-bounce.
var _items: Array[Control] = []
var _rest: Array[Vector2] = []
var _keys: Array[Control] = []
var _tween: Tween = null
var _closing: bool = false


func _init() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP


func _ready() -> void:
	var f_semi: FontFile = load(FONT_SEMIBOLD) as FontFile
	var f_bold: FontFile = load(FONT_BOLD) as FontFile
	var f_atk: FontFile = load(FONT_ATKINSON) as FontFile

	# Background & title
	_add_tex("howto_page.png", 120, 58)
	_add_tex("howto_title.png", 739, 46)

	# Controls column
	_add_tex("label_controls.png", 295, 238)
	_add_tex("keys_wasd.png", 295, 329)
	_add_tex("key_e.png", 295, 475)
	_add_tex("keys_jim.png", 295, 541)
	_add_tex("key_space.png", 295, 607)
	_add_tex("keys_123.png", 295, 673)
	_add_tex("key_esc.png", 295, 739)

	_make_label("Walk", 516, 363, 200, 39, f_bold, 33, COL_BLUE)
	_make_label("around the kanto", 516, 402, 200, 27, f_semi, 28, COL_MUTED)
	_make_label("Talk / enter", 510, 489, 168, 33, f_semi, 30, COL_BLUE)
	_make_label("Album · Bag · Map", 510, 555, 226, 33, f_semi, 30, COL_BLUE)
	_make_label("Confirm / press", 510, 621, 224, 33, f_semi, 30, COL_BLUE)
	_make_label("Pick a pog or option", 510, 687, 278, 33, f_semi, 30, COL_BLUE)
	_make_label("Pause / back", 510, 753, 180, 33, f_semi, 30, COL_BLUE)

	# Around the Kanto column
	_add_tex("label_around_the_kanto.png", 871, 238)
	_add_tex("badge_pogs.png", 871, 334)
	_add_tex("tag_waiting_shed.png", 1078, 326)
	_add_tex("chip_win_pogs.png", 1532, 350)
	_add_tex("badge_patintero.png", 871, 460)
	_add_tex("tag_chalk_court.png", 1163, 452)
	_add_tex("chip_20_per_win.png", 1501, 475)
	_add_tex("badge_sari_sari.png", 871, 586)
	_add_tex("chip_shop.png", 1577, 602)
	_add_tex("badge_bunot_bunot.png", 871, 712)
	_add_tex("chip_legendary.png", 1469, 728)

	_make_label("Pogs", 993, 333, 75, 38, f_bold, 32, COL_INK)
	_make_desc("Place a bet, play rock-paper-scissors, and slam. Face-up pogs are yours.", 993, 374, 520, 60, f_atk)

	_make_label("Patintero", 993, 459, 160, 38, f_bold, 32, COL_INK)
	_make_desc("Cross the court and get back without getting tagged.", 993, 500, 489, 60, f_atk)

	_make_label("Sari-Sari Store", 993, 600, 246, 38, f_bold, 32, COL_INK)
	_make_desc("Wait in line to buy snacks, blind packs, and slammers.", 993, 640, 566, 30, f_atk)

	_make_label("Bunot-Bunot", 993, 711, 206, 38, f_bold, 32, COL_INK)
	var bunot_desc := RichTextLabel.new()
	bunot_desc.bbcode_enabled = true
	bunot_desc.scroll_active = false
	bunot_desc.fit_content = false
	bunot_desc.position = Vector2(993, 752)
	bunot_desc.size = Vector2(500, 100)
	bunot_desc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bunot_desc.add_theme_font_override("normal_font", f_atk)
	bunot_desc.add_theme_font_size_override("normal_font_size", 30)
	bunot_desc.add_theme_color_override("default_color", COL_BLUE)
	bunot_desc.text = "[img]res://ui/kanto_ui_1080p/shared/coin_inline.png[/img]5 per draw. The only place to find the 2 legendary pogs."
	add_child(bunot_desc)

	# Goal row
	_add_tex("label_goal.png", 295, 878)
	_make_label("Collect all 30 pogs for your album!", 446, 880, 892, 36, f_bold, 30, COL_INK)

	var slots := HBoxContainer.new()
	slots.position = Vector2(446, 926)
	slots.size = Vector2(892, 23)
	slots.add_theme_constant_override("separation", 7)
	slots.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var slot_tex: Texture2D = load(ASSET_DIR + "pog_slot_empty.png") as Texture2D
	for _i: int in range(30):
		var st := TextureRect.new()
		st.texture = slot_tex
		st.stretch_mode = TextureRect.STRETCH_KEEP
		st.mouse_filter = Control.MOUSE_FILTER_IGNORE
		slots.add_child(st)
	add_child(slots)

	# Back button (rect 1362, 873 -> texture at rect - (11, 12))
	_back_btn = TextureButton.new()
	_back_btn.name = "BackBtn"
	_back_btn.position = Vector2(1362 - 11, 873 - 12)
	_back_btn.size = Vector2(337, 112)
	_back_btn.stretch_mode = TextureButton.STRETCH_KEEP
	_back_btn.texture_normal = load(SHARED_DIR + "btn_back_normal.png") as Texture2D
	_back_btn.texture_hover = XmasUiArt.glow_texture(load(SHARED_DIR + "btn_back_hover.png") as Texture2D)
	_back_btn.texture_focused = XmasUiArt.glow_texture(load(SHARED_DIR + "btn_back_hover.png") as Texture2D)
	_back_btn.texture_pressed = XmasUiArt.glow_texture(load(SHARED_DIR + "btn_back_pressed.png") as Texture2D, XmasArt.DEEP_GOLD)
	_back_btn.focus_mode = Control.FOCUS_ALL
	_back_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_back_btn.pressed.connect(func() -> void:
		if _closing:
			return
		sfx.emit(&"ui_close")
		_play_close())
	add_child(_back_btn)

	for c: Node in get_children():
		if c is Control:
			_items.append(c as Control)
			_rest.append((c as Control).position)
	visibility_changed.connect(_on_visibility_changed)
	_on_visibility_changed()


func first_focus_control() -> Control:
	return _back_btn if _back_btn != null else self


func _add_tex(png_name: String, x: int, y: int) -> TextureRect:
	var tr: TextureRect = TextureRect.new()
	tr.texture = load(ASSET_DIR + png_name) as Texture2D
	tr.stretch_mode = TextureRect.STRETCH_KEEP
	tr.position = Vector2(x, y)
	tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if png_name.begins_with("key"):
		_keys.append(tr)
	add_child(tr)
	return tr


func _make_label(text: String, x: int, y: int, w: int, h: int, font: Font, sz: int, col: Color) -> Label:
	var lbl: Label = Label.new()
	lbl.text = text
	lbl.position = Vector2(x, y)
	lbl.size = Vector2(w, h)
	lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lbl.add_theme_font_override("font", font)
	lbl.add_theme_font_size_override("font_size", sz)
	lbl.add_theme_color_override("font_color", col)
	lbl.add_theme_constant_override("outline_size", 0)
	lbl.add_theme_constant_override("shadow_offset_x", 0)
	lbl.add_theme_constant_override("shadow_offset_y", 0)
	lbl.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0))
	add_child(lbl)
	return lbl


func _make_desc(text: String, x: int, y: int, w: int, h: int, font: Font) -> Label:
	var lbl: Label = _make_label(text, x, y, w, h, font, 30, COL_BLUE)
	lbl.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lbl.custom_minimum_size = Vector2(w, h)
	lbl.size = Vector2(w, h)
	lbl.add_theme_constant_override("line_spacing", -1)
	return lbl


## Motion is skipped (final state shown at once) when the player turned screen shake off.
func _calm() -> bool:
	return not UiSettings.screen_shake


func _on_visibility_changed() -> void:
	_snap_final()
	if is_visible_in_tree():
		_play_open()


## Stops all motion and puts every piece in its resting, fully visible state.
func _snap_final() -> void:
	if _tween != null:
		_tween.kill()
		_tween = null
	_closing = false
	for i: int in _items.size():
		_items[i].position = _rest[i]
		_items[i].modulate.a = 1.0
		_items[i].scale = Vector2.ONE


## Paper unfolds, the title chip drops with a bounce, then the rest appears one after another.
func _play_open() -> void:
	if _calm() or _items.size() < 3:
		return
	_tween = create_tween().set_parallel(true).set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	var page: Control = _items[0]
	page.pivot_offset = Vector2(page.size.x * 0.5, 0.0)
	page.position.y = _rest[0].y + 40.0
	page.scale = Vector2(0.97, 0.9)
	page.modulate.a = 0.0
	_tween.tween_property(page, "position:y", _rest[0].y, 0.32).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_tween.tween_property(page, "scale", Vector2.ONE, 0.32).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_tween.tween_property(page, "modulate:a", 1.0, 0.15)
	var title: Control = _items[1]
	title.position.y = _rest[1].y - 90.0
	title.modulate.a = 0.0
	_tween.tween_property(title, "position:y", _rest[1].y, 0.38).set_delay(0.08).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	_tween.tween_property(title, "modulate:a", 1.0, 0.1).set_delay(0.08)
	for i: int in range(2, _items.size()):
		var delay: float = 0.14 + minf(float(i) * 0.004, 0.22)
		_items[i].position.y = _rest[i].y + 14.0
		_items[i].modulate.a = 0.0
		_tween.tween_property(_items[i], "position:y", _rest[i].y, 0.18).set_delay(delay).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		_tween.tween_property(_items[i], "modulate:a", 1.0, 0.14).set_delay(delay)
	_tween.finished.connect(_start_key_idle)


## Key caps hop a few pixels in turn, over and over, to say "press this".
func _start_key_idle() -> void:
	if _keys.is_empty() or not is_visible_in_tree():
		return
	_tween = create_tween().set_loops().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	for k: Control in _keys:
		var y: float = k.position.y
		_tween.tween_property(k, "position:y", y - 5.0, 0.1).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		_tween.tween_property(k, "position:y", y, 0.16).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
		_tween.tween_interval(0.5)


## Quick reverse: everything fades and the page sinks, then back_pressed lets the owner hide us.
func _play_close() -> void:
	if _calm():
		back_pressed.emit()
		return
	if _tween != null:
		_tween.kill()
	_closing = true
	_tween = create_tween().set_parallel(true).set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	for i: int in _items.size():
		if i == 0:
			_tween.tween_property(_items[0], "position:y", _rest[0].y + 24.0, 0.14).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		else:
			_items[i].position = _rest[i]
		_tween.tween_property(_items[i], "modulate:a", 0.0, 0.14)
	_tween.chain().tween_callback(back_pressed.emit)
