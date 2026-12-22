class_name HowToPlayView
extends Control
## Sticker-style How to Play screen laid out at 1920x1080 over a dimmed backdrop.

signal sfx(id: StringName)
signal back_pressed

const ASSET_DIR := "res://ui/kanto_ui_1080p/how_to_play/"
const SHARED_DIR := "res://ui/kanto_ui_1080p/shared/"
const ALBUM_DIR := "res://ui/kanto_ui_1080p/pog_album/"
const ALBUM_TOTAL := 30

const COL_INK := Color("2b1d14")
const COL_BLUE := Color("2b3a67")
const COL_MUTED := Color("3a476e")
const COL_NUM := Color("7a5634")
const COL_DONE := Color("1f7a5c")

var _back_btn: TextureButton = null
var _goal_count_lbl: Label = null
var _goal_status_lbl: Label = null
var _goal_bar: ProgressBar = null
var _goal_fill_sb: StyleBoxTexture = null
var _goal_empty_sb: StyleBoxEmpty = null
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
	var f_semi: Font = KantoTheme.font_ui_semibold()
	var f_bold: Font = KantoTheme.font_ui()
	var f_atk: Font = KantoTheme.font_read()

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

	_make_label("Walk", 516, 363, 240, 39, f_bold, 33, COL_BLUE)
	_make_label("around the kanto", 516, 402, 280, 32, f_semi, 28, COL_MUTED)
	_make_label("Talk / enter", 510, 489, 260, 34, f_semi, 30, COL_BLUE)
	_make_label("Album · Bag · Map", 510, 555, 310, 34, f_semi, 30, COL_BLUE)
	_make_label("Confirm / press", 510, 621, 280, 34, f_semi, 30, COL_BLUE)
	_make_label("Pick a pog or option", 510, 687, 340, 34, f_semi, 30, COL_BLUE)
	_make_label("Pause / back", 510, 753, 260, 34, f_semi, 30, COL_BLUE)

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

	_make_label("Pogs", 993, 333, 120, 38, f_bold, 32, COL_INK)
	_make_desc("Place a bet, play rock-paper-scissors, and slam. Face-up pogs are yours.", 993, 374, 520, 68, f_atk)

	_make_label("Patintero", 993, 459, 200, 38, f_bold, 32, COL_INK)
	_make_desc("Cross the court and get back without getting tagged.", 993, 500, 489, 68, f_atk)

	_make_label("Sari-Sari Store", 993, 585, 280, 38, f_bold, 32, COL_INK)
	_make_desc("Wait in line to buy snacks, blind packs, and slammers.", 993, 626, 560, 68, f_atk)

	_make_label("Bunot-Bunot", 993, 711, 240, 38, f_bold, 32, COL_INK)
	var bunot_desc := RichTextLabel.new()
	bunot_desc.bbcode_enabled = true
	bunot_desc.scroll_active = false
	bunot_desc.fit_content = false
	bunot_desc.position = Vector2(993, 752)
	bunot_desc.size = Vector2(462, 100)
	bunot_desc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bunot_desc.add_theme_font_override("normal_font", f_atk)
	bunot_desc.add_theme_font_size_override("normal_font_size", 30)
	bunot_desc.add_theme_color_override("default_color", COL_BLUE)
	bunot_desc.text = "[img]res://ui/kanto_ui_1080p/shared/coin_inline.png[/img]5 per draw. The only place to find the 2 legendary pogs."
	add_child(bunot_desc)

	# Goal row (x = 446..1310 leaves generous gap before Back button at x = 1351)
	_add_tex("label_goal.png", 295, 878)
	_make_label("Collect all 30 pogs!", 446, 876, 360, 38, f_bold, 30, COL_INK)

	var goal_meta := HBoxContainer.new()
	goal_meta.position = Vector2(780, 874)
	goal_meta.size = Vector2(530, 40)
	goal_meta.alignment = BoxContainer.ALIGNMENT_END
	goal_meta.add_theme_constant_override("separation", 10)
	goal_meta.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(goal_meta)

	var goal_icon := TextureRect.new()
	goal_icon.texture = load(ALBUM_DIR + "album_count_icon.png") as Texture2D
	goal_icon.custom_minimum_size = Vector2(36, 39)
	goal_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	goal_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	goal_icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	goal_icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	goal_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	goal_meta.add_child(goal_icon)

	var count_pair := HBoxContainer.new()
	count_pair.add_theme_constant_override("separation", 2)
	count_pair.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	count_pair.mouse_filter = Control.MOUSE_FILTER_IGNORE
	goal_meta.add_child(count_pair)

	_goal_count_lbl = _make_inline_label("0", f_bold, 32, COL_INK)
	_goal_count_lbl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	count_pair.add_child(_goal_count_lbl)

	var goal_total_lbl := _make_inline_label("/ %d" % ALBUM_TOTAL, f_bold, 28, COL_NUM)
	goal_total_lbl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	count_pair.add_child(goal_total_lbl)

	var goal_sep := _make_inline_label("·", f_semi, 26, COL_NUM)
	goal_sep.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	goal_meta.add_child(goal_sep)

	_goal_status_lbl = _make_inline_label("%d more to go!" % ALBUM_TOTAL, f_semi, 26, COL_MUTED)
	_goal_status_lbl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	goal_meta.add_child(_goal_status_lbl)

	var track_sb := StyleBoxTexture.new()
	track_sb.texture = load(SHARED_DIR + "part_slider_track.png") as Texture2D
	track_sb.texture_margin_left = 6.0
	track_sb.texture_margin_top = 6.0
	track_sb.texture_margin_right = 6.0
	track_sb.texture_margin_bottom = 6.0

	_goal_fill_sb = StyleBoxTexture.new()
	_goal_fill_sb.texture = load(SHARED_DIR + "part_slider_fill.png") as Texture2D
	_goal_fill_sb.texture_margin_left = 6.0
	_goal_fill_sb.texture_margin_top = 6.0
	_goal_fill_sb.texture_margin_right = 6.0
	_goal_fill_sb.texture_margin_bottom = 6.0
	_goal_empty_sb = StyleBoxEmpty.new()

	_goal_bar = ProgressBar.new()
	_goal_bar.position = Vector2(446, 922)
	_goal_bar.size = Vector2(864, 27)
	_goal_bar.min_value = 0.0
	_goal_bar.max_value = float(ALBUM_TOTAL)
	_goal_bar.value = 0.0
	_goal_bar.show_percentage = false
	_goal_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_goal_bar.add_theme_stylebox_override("background", track_sb)
	_goal_bar.add_theme_stylebox_override("fill", _goal_empty_sb)
	add_child(_goal_bar)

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
	sync_progress()
	visibility_changed.connect(_on_visibility_changed)
	_on_visibility_changed()


func first_focus_control() -> Control:
	return _back_btn if _back_btn != null else self


## Refreshes the Goal bar and counter from the live GameState or saved album.
func sync_progress() -> void:
	_apply_progress(_read_album_count())


func _apply_progress(collected: int) -> void:
	var count: int = clampi(collected, 0, ALBUM_TOTAL)
	if _goal_count_lbl != null:
		_goal_count_lbl.text = str(count)
	if _goal_bar != null:
		_goal_bar.max_value = float(ALBUM_TOTAL)
		_goal_bar.value = float(count)
		_goal_bar.add_theme_stylebox_override("fill", _goal_fill_sb if count > 0 else _goal_empty_sb)
	if _goal_status_lbl != null:
		if count >= ALBUM_TOTAL:
			_goal_status_lbl.text = "All %d collected!" % ALBUM_TOTAL
			_goal_status_lbl.add_theme_color_override("font_color", COL_DONE)
		else:
			_goal_status_lbl.text = "%d more to go!" % (ALBUM_TOTAL - count)
			_goal_status_lbl.add_theme_color_override("font_color", COL_MUTED)


func _read_album_count() -> int:
	var tree: SceneTree = get_tree()
	var scene: Node = tree.current_scene if tree != null else null
	if scene != null:
		var gs: Variant = scene.get("_game_state")
		if gs is Object and gs != null:
			var gs_obj: Object = gs as Object
			if gs_obj.has_method("get_hud_summary"):
				var summary: Variant = gs_obj.call("get_hud_summary")
				if summary is Dictionary and (summary as Dictionary).has("album_count"):
					return clampi(int((summary as Dictionary)["album_count"]), 0, ALBUM_TOTAL)
			if gs_obj.has_method("get_album_count"):
				return clampi(int(gs_obj.call("get_album_count")), 0, ALBUM_TOTAL)

	if not SaveStore.exists():
		return 0
	var file: FileAccess = FileAccess.open(SaveStore.SAVE_PATH, FileAccess.READ)
	if file == null:
		return 0
	var contents: String = file.get_as_text()
	var read_err: Error = file.get_error()
	file.close()
	if read_err != OK:
		return 0
	var parser := JSON.new()
	if parser.parse(contents) != OK or not (parser.data is Dictionary):
		return 0
	var album: Variant = (parser.data as Dictionary).get("album", null)
	if not (album is Array):
		return 0
	var seen: Dictionary = {}
	for entry: Variant in (album as Array):
		if entry is int or entry is float:
			seen[int(entry)] = true
	return clampi(seen.size(), 0, ALBUM_TOTAL)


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


func _make_inline_label(text: String, font: Font, sz: int, col: Color) -> Label:
	var lbl: Label = Label.new()
	lbl.text = text
	lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lbl.add_theme_font_override("font", font)
	lbl.add_theme_font_size_override("font_size", sz)
	lbl.add_theme_color_override("font_color", col)
	lbl.add_theme_constant_override("outline_size", 0)
	lbl.add_theme_constant_override("shadow_offset_x", 0)
	lbl.add_theme_constant_override("shadow_offset_y", 0)
	lbl.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0))
	return lbl


func _make_label(text: String, x: int, y: int, w: int, h: int, font: Font, sz: int, col: Color) -> Label:
	var lbl: Label = _make_inline_label(text, font, sz, col)
	lbl.position = Vector2(x, y)
	lbl.size = Vector2(w, h)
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


## Motion is skipped (final state shown at once) when the player turned motion effects off.
func _calm() -> bool:
	return not UiSettings.screen_shake


func _on_visibility_changed() -> void:
	_snap_final()
	if is_visible_in_tree():
		sync_progress()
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


func is_closing() -> bool:
	return _closing


## Quick reverse: everything fades and the page sinks, then back_pressed lets the owner hide us.
func _play_close() -> void:
	if _closing:
		return
	if _calm():
		back_pressed.emit()
		return
	if _tween != null:
		_tween.kill()
	_closing = true
	_tween = create_tween().set_parallel(true).set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	_tween.set_ignore_time_scale(true)
	for i: int in _items.size():
		if i == 0:
			_tween.tween_property(_items[0], "position:y", _rest[0].y + 24.0, 0.14).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		else:
			_items[i].position = _rest[i]
		_tween.tween_property(_items[i], "modulate:a", 0.0, 0.14)
	_tween.chain().tween_callback(back_pressed.emit)
