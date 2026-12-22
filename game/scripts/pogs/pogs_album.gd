extends Control
## Pad-paper + stickers Pog Album screen at 1920x1080: 6 slots per page, 5 pages, 30 pogs.
## Every value comes from C++ PogsAlbumView (backed by AVL<int>).

signal closed

const PAGE_SIZE: int = 6
const TOTAL_PAGES: int = 5
const FADE_SECONDS: float = 0.12
const ALBUM_DIR := "res://ui/kanto_ui_1080p/pog_album/"
const SHARED_DIR := "res://ui/kanto_ui_1080p/shared/"

const COL_INK := Color("2b1d14")
const COL_NUM := Color("7a5634")
const COL_LOCKED := Color("7d8fb3")
const COL_BLUE := Color("2b3a67")

var _album: Object = null
var _game_state: Object = null
var _page_index: int = 0
var _highlight_id: int = 0
var _tween: Tween = null

var _collected_num_lbl: Label = null
var _progress: ProgressBar = null
var _page_label: Label = null
var _slots_root: Control = null
var _prev_btn: TextureButton = null
var _next_btn: TextureButton = null
var _back_btn: TextureButton = null
var _dots: Array[TextureRect] = []

var _font_bold: Font
var _font_semibold: Font
var _dot_on_tex: Texture2D
var _dot_off_tex: Texture2D
var _slot_frame_tex: Texture2D
var _backing_tex: Texture2D
var _locked_tex: Texture2D
var _lock_icon_tex: Texture2D
var _chip_common_tex: Texture2D


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP

	_font_bold = KantoTheme.font_ui()
	_font_semibold = KantoTheme.font_ui_semibold()
	_dot_on_tex = load(ALBUM_DIR + "page_dot_on.png") as Texture2D
	_dot_off_tex = load(ALBUM_DIR + "page_dot_off.png") as Texture2D
	_slot_frame_tex = load(ALBUM_DIR + "slot_frame.png") as Texture2D
	_backing_tex = load(ALBUM_DIR + "pog_sticker_backing.png") as Texture2D
	_locked_tex = load(ALBUM_DIR + "pog_locked.png") as Texture2D
	_lock_icon_tex = load(ALBUM_DIR + "icon_lock.png") as Texture2D
	_chip_common_tex = load(ALBUM_DIR + "chip_common.png") as Texture2D

	var dim := ColorRect.new()
	dim.color = Color(0.08, 0.03, 0.1, 0.6)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	PanelAnim.pop_in(self)

	# Draw order: page first, then frame, then title, then everything else
	_add_tex(ALBUM_DIR + "album_page.png", 75, 48)
	XmasFrame.attach(self, Rect2(126.0, 99.0, 1668.0, 903.0))
	_add_tex(ALBUM_DIR + "album_title.png", 763, 34)
	_add_tex(ALBUM_DIR + "album_count_icon.png", 1252, 150)

	# Collected count (39px #2b1d14 + 27px #7a5634 "/30")
	var count_box := HBoxContainer.new()
	count_box.position = Vector2(1308, 159)
	count_box.size = Vector2(70, 46)
	count_box.add_theme_constant_override("separation", 0)
	count_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(count_box)

	_collected_num_lbl = _make_plain_label("0", _font_bold, 39, COL_INK)
	_collected_num_lbl.size_flags_vertical = Control.SIZE_SHRINK_END
	count_box.add_child(_collected_num_lbl)

	var total_lbl := _make_plain_label("/30", _font_bold, 30, COL_NUM)
	total_lbl.size_flags_vertical = Control.SIZE_SHRINK_END
	count_box.add_child(total_lbl)

	# Progress bar
	var track_sb := StyleBoxTexture.new()
	track_sb.texture = load(SHARED_DIR + "part_slider_track.png") as Texture2D
	track_sb.texture_margin_left = 6.0
	track_sb.texture_margin_top = 6.0
	track_sb.texture_margin_right = 6.0
	track_sb.texture_margin_bottom = 6.0

	var fill_sb := StyleBoxTexture.new()
	fill_sb.texture = load(SHARED_DIR + "part_slider_fill.png") as Texture2D
	fill_sb.texture_margin_left = 6.0
	fill_sb.texture_margin_top = 6.0
	fill_sb.texture_margin_right = 6.0
	fill_sb.texture_margin_bottom = 6.0

	_progress = ProgressBar.new()
	_progress.position = Vector2(1440, 168)
	_progress.size = Vector2(270, 27)
	_progress.show_percentage = false
	_progress.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_progress.add_theme_stylebox_override("background", track_sb)
	_progress.add_theme_stylebox_override("fill", fill_sb)
	add_child(_progress)

	_slots_root = Control.new()
	_slots_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_slots_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_slots_root)

	# Prev / Dots / Page text / Next / Back
	_prev_btn = _make_nav_btn("prev", 244, 871, 202, 105, func() -> void: _change_page(-1))
	_next_btn = _make_nav_btn("next", 860, 871, 203, 105, func() -> void: _change_page(1))

	var pager_box := HBoxContainer.new()
	pager_box.position = Vector2(446, 898)
	pager_box.size = Vector2(414, 44)
	pager_box.alignment = BoxContainer.ALIGNMENT_CENTER
	pager_box.add_theme_constant_override("separation", 30)
	pager_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(pager_box)

	var dots_box := HBoxContainer.new()
	dots_box.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	dots_box.add_theme_constant_override("separation", 12)
	dots_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pager_box.add_child(dots_box)
	for _i: int in range(TOTAL_PAGES):
		var d := TextureRect.new()
		d.texture = _dot_off_tex
		d.stretch_mode = TextureRect.STRETCH_KEEP
		dots_box.add_child(d)
		_dots.append(d)

	_page_label = _make_plain_label("Page 1 / 5", _font_semibold, 30, COL_BLUE)
	_page_label.custom_minimum_size = Vector2(156, 38)
	_page_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_page_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_page_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	pager_box.add_child(_page_label)

	# Back button (rect 1395, 879 -> texture at rect - (11, 12))
	_back_btn = TextureButton.new()
	_back_btn.name = "BackBtn"
	_back_btn.position = Vector2(1395 - 11, 879 - 12)
	_back_btn.size = Vector2(337, 112)
	_back_btn.texture_normal = load(SHARED_DIR + "btn_back_normal.png") as Texture2D
	_back_btn.texture_hover = XmasUiArt.glow_texture(load(SHARED_DIR + "btn_back_hover.png") as Texture2D)
	_back_btn.texture_focused = XmasUiArt.glow_texture(load(SHARED_DIR + "btn_back_hover.png") as Texture2D)
	_back_btn.texture_pressed = XmasUiArt.glow_texture(load(SHARED_DIR + "btn_back_pressed.png") as Texture2D, XmasArt.DEEP_GOLD)
	_back_btn.stretch_mode = TextureButton.STRETCH_KEEP
	_back_btn.focus_mode = Control.FOCUS_ALL
	_back_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_back_btn.pressed.connect(close)
	add_child(_back_btn)

	if not ClassDB.class_exists(&"PogsAlbumView"):
		_prev_btn.disabled = true
		_next_btn.disabled = true
		return

	_album = ClassDB.instantiate(&"PogsAlbumView")
	if _game_state != null:
		_album.call("bind_game_state", _game_state)
	else:
		_album.call("seed_demo_unlocked")
	_render_page()
	_back_btn.grab_focus.call_deferred()


func set_game_state(gs: Object) -> void:
	_game_state = gs
	if _album != null:
		_album.call("bind_game_state", _game_state)
		_render_page()


func highlight_design(design_id: int) -> void:
	if design_id <= 0:
		return
	_highlight_id = design_id
	@warning_ignore("integer_division")
	_page_index = clampi((design_id - 1) / PAGE_SIZE, 0, TOTAL_PAGES - 1)
	if _album != null:
		_render_page()


func _input(event: InputEvent) -> void:
	if not visible or not (event is InputEventKey):
		return
	var key_event: InputEventKey = event as InputEventKey
	if not key_event.pressed or key_event.echo:
		return
	if key_event.keycode == KEY_LEFT or key_event.keycode == KEY_A or key_event.keycode == KEY_Q:
		_change_page(-1)
		get_viewport().set_input_as_handled()
	elif key_event.keycode == KEY_RIGHT or key_event.keycode == KEY_D or key_event.keycode == KEY_E:
		_change_page(1)
		get_viewport().set_input_as_handled()


func _change_page(delta: int) -> void:
	var target: int = clampi(_page_index + delta, 0, TOTAL_PAGES - 1)
	if target == _page_index or _album == null:
		return
	SoundBank.play_sfx(&"ui_page", self)
	_page_index = target
	_render_page()
	if _tween != null:
		_tween.kill()
	_slots_root.modulate.a = 0.0
	_slots_root.position.x = 0.0 if PanelAnim.reduced_motion() else 36.0 * signf(float(delta))
	_tween = create_tween().set_parallel(true)
	_tween.tween_property(_slots_root, "modulate:a", 1.0, FADE_SECONDS)
	_tween.tween_property(_slots_root, "position:x", 0.0, 0.18).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


func _render_page() -> void:
	if _album == null:
		return
	var unlocked_count: int = int(_album.call("get_count"))
	var total_count: int = int(_album.call("get_total"))
	_collected_num_lbl.text = str(unlocked_count)
	_progress.max_value = total_count
	_progress.value = unlocked_count
	_page_label.text = "Page %d / %d" % [_page_index + 1, TOTAL_PAGES]
	_prev_btn.disabled = _page_index == 0
	_next_btn.disabled = _page_index == TOTAL_PAGES - 1
	for i: int in range(_dots.size()):
		_dots[i].texture = _dot_on_tex if i == _page_index else _dot_off_tex

	for child: Node in _slots_root.get_children():
		_slots_root.remove_child(child)
		child.queue_free()

	var entries: Array = _album.call("get_page", _page_index, PAGE_SIZE)
	for idx: int in range(entries.size()):
		var col: int = idx % 3
		@warning_ignore("integer_division")
		var row: int = idx / 3
		var slot := _build_slot(entries[idx] as Dictionary)
		slot.position = Vector2(255 + col * 495, 243 + row * 327)
		_slots_root.add_child(slot)
		if _highlight_id > 0 and int((entries[idx] as Dictionary).get("id", 0)) == _highlight_id:
			_highlight_id = 0  # one time, on the pog just won
			if PanelAnim.reduced_motion():  # a still gold frame marks it instead of the pulse
				var mark := Panel.new()
				mark.size = slot.size
				mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
				var sb := KantoTheme.flat(Color.TRANSPARENT, KantoTheme.GOLD, 8, 0)
				mark.add_theme_stylebox_override("panel", sb)
				slot.add_child(mark)
				continue
			slot.pivot_offset = slot.size * 0.5
			var tw: Tween = slot.create_tween()
			tw.tween_interval(0.3)
			tw.tween_property(slot, "scale", Vector2(1.06, 1.06), 0.18).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
			tw.tween_property(slot, "scale", Vector2.ONE, 0.24).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)


func _build_slot(entry: Dictionary) -> Control:
	var is_unlocked: bool = bool(entry.get("unlocked", false))
	var id_num: int = int(entry.get("id", 0))
	var rarity_str: String = String(entry.get("rarity", "Common"))
	var rarity_idx: int = _rarity_to_index(rarity_str)

	var slot := Control.new()
	slot.size = Vector2(450, 294)
	slot.mouse_filter = Control.MOUSE_FILTER_IGNORE

	var frame := TextureRect.new()
	frame.texture = _slot_frame_tex
	frame.stretch_mode = TextureRect.STRETCH_KEEP
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	slot.add_child(frame)
	var sash := TextureRect.new()
	sash.texture = XmasUiArt.card_ribbon()
	sash.stretch_mode = TextureRect.STRETCH_KEEP
	sash.position = Vector2(-2.0, -2.0)
	sash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	slot.add_child(sash)

	if is_unlocked:
		if rarity_idx >= 2:
			slot.add_child(_foil_frame(rarity_idx))

		var backing := TextureRect.new()
		backing.texture = _backing_tex
		backing.stretch_mode = TextureRect.STRETCH_KEEP
		backing.position = Vector2(33, 64)
		backing.mouse_filter = Control.MOUSE_FILTER_IGNORE
		slot.add_child(backing)

		var pog := TextureRect.new()
		pog.texture = PogFaces.texture_for(id_num, rarity_idx, PogStage.FACE_DETAIL)
		pog.position = Vector2(51, 83)  # backing (33, 64) + (18, 19)
		pog.size = Vector2(128, 128)
		pog.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		pog.stretch_mode = TextureRect.STRETCH_SCALE
		pog.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		pog.mouse_filter = Control.MOUSE_FILTER_IGNORE
		slot.add_child(pog)

		var num := _make_plain_label("#%02d" % id_num, _font_bold, 33, COL_NUM)
		num.position = Vector2(228, 79)
		num.size = Vector2(198, 39)
		slot.add_child(num)

		var nm := _make_plain_label(String(entry.get("name", "")), _font_bold, 33, COL_INK)
		nm.position = Vector2(228, 121)
		nm.size = Vector2(210, 39)
		if _font_bold.get_string_size(nm.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 33).x > nm.size.x:
			# long names take two lines, so the number moves up to make room
			num.position.y = 52.0
			nm.position.y = 90.0
			nm.size.y = 78.0
			nm.add_theme_font_size_override("font_size", 30)
			nm.add_theme_constant_override("line_spacing", -4)
			nm.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		slot.add_child(nm)

		if rarity_idx == 0:
			var chip := TextureRect.new()
			chip.texture = _chip_common_tex
			chip.stretch_mode = TextureRect.STRETCH_KEEP
			chip.position = Vector2(223, 167)
			chip.mouse_filter = Control.MOUSE_FILTER_IGNORE
			slot.add_child(chip)
		else:
			var chip_col: Color = KantoTheme.RARITY_COLORS[rarity_idx]
			var chip_panel := PanelContainer.new()
			chip_panel.position = Vector2(228, 172)
			chip_panel.custom_minimum_size = Vector2(125, 48)
			chip_panel.add_theme_stylebox_override("panel", KantoTheme.box(chip_col, 3, 6))
			chip_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
			var chip_lbl := _make_plain_label(rarity_str, KantoTheme.font_ui(), 28, COL_INK if rarity_idx != 2 else Color.WHITE)
			chip_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			chip_panel.add_child(chip_lbl)
			slot.add_child(chip_panel)
	else:
		var locked_art := TextureRect.new()
		locked_art.texture = _locked_tex
		locked_art.stretch_mode = TextureRect.STRETCH_KEEP
		locked_art.position = Vector2(41, 72)
		locked_art.mouse_filter = Control.MOUSE_FILTER_IGNORE
		slot.add_child(locked_art)

		var num := _make_plain_label("#%02d" % id_num, _font_bold, 33, COL_LOCKED)
		num.position = Vector2(228, 84)
		num.size = Vector2(120, 39)
		slot.add_child(num)

		var qm := _make_plain_label("???", _font_bold, 33, COL_LOCKED)
		qm.position = Vector2(228, 126)
		qm.size = Vector2(120, 39)
		slot.add_child(qm)

		var lock_ic := TextureRect.new()
		lock_ic.texture = _lock_icon_tex
		lock_ic.stretch_mode = TextureRect.STRETCH_KEEP
		lock_ic.position = Vector2(228, 177)
		lock_ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		slot.add_child(lock_ic)

	return slot


## Rare and legendary cards get a tinted, bordered face with corner stars.
func _foil_frame(rarity_idx: int) -> Control:
	var col: Color = KantoTheme.RARITY_COLORS[rarity_idx]
	var panel := Panel.new()
	panel.position = Vector2(12, 12)
	panel.size = Vector2(426, 270)
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_theme_stylebox_override("panel", KantoTheme.flat(Color(col, 0.10 if rarity_idx == 2 else 0.18), col, 3 if rarity_idx == 2 else 6, 4))
	var spots: Array[Vector2] = [Vector2(396, 24), Vector2(372, 48)]
	if rarity_idx == 3:
		spots.append_array([Vector2(396, 228), Vector2(24, 234), Vector2(48, 210)])
	for at: Vector2 in spots:
		for bar: Rect2 in [Rect2(6, 0, 6, 18), Rect2(0, 6, 18, 6)]:
			var star := ColorRect.new()
			star.color = col.darkened(0.1)
			star.position = at + bar.position
			star.size = bar.size
			star.mouse_filter = Control.MOUSE_FILTER_IGNORE
			panel.add_child(star)
	return panel


func _make_nav_btn(stem: String, x: int, y: int, w: int, h: int, on_press: Callable) -> TextureButton:
	var b := TextureButton.new()
	b.position = Vector2(x, y)
	b.size = Vector2(w, h)
	b.texture_normal = load(ALBUM_DIR + "btn_%s_normal.png" % stem) as Texture2D
	b.texture_hover = XmasUiArt.glow_texture(load(ALBUM_DIR + "btn_%s_hover.png" % stem) as Texture2D)
	b.texture_focused = XmasUiArt.glow_texture(load(ALBUM_DIR + "btn_%s_hover.png" % stem) as Texture2D)
	b.texture_pressed = XmasUiArt.glow_texture(load(ALBUM_DIR + "btn_%s_pressed.png" % stem) as Texture2D, XmasArt.DEEP_GOLD)
	b.texture_disabled = load(ALBUM_DIR + "btn_%s_disabled.png" % stem) as Texture2D
	b.stretch_mode = TextureButton.STRETCH_KEEP
	b.focus_mode = Control.FOCUS_ALL
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.pressed.connect(on_press)
	add_child(b)
	return b


func _add_tex(path: String, x: int, y: int) -> TextureRect:
	var tr := TextureRect.new()
	tr.texture = load(path) as Texture2D
	tr.stretch_mode = TextureRect.STRETCH_KEEP
	tr.position = Vector2(x, y)
	tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(tr)
	return tr


func _make_plain_label(text: String, font: Font, sz: int, col: Color) -> Label:
	var lbl := Label.new()
	lbl.text = text
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lbl.add_theme_font_override("font", font)
	lbl.add_theme_font_size_override("font_size", sz)
	lbl.add_theme_color_override("font_color", col)
	lbl.add_theme_constant_override("outline_size", 0)
	lbl.add_theme_constant_override("shadow_offset_x", 0)
	lbl.add_theme_constant_override("shadow_offset_y", 0)
	lbl.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0))
	return lbl


func _rarity_to_index(rarity: String) -> int:
	match rarity:
		"Uncommon":
			return 1
		"Rare":
			return 2
		"Legendary":
			return 3
		_:
			return 0


func close() -> void:
	if has_meta(&"closing"):
		return
	SoundBank.play_sfx(&"ui_close", get_tree().root)
	await PanelAnim.pop_out(self)
	closed.emit()
