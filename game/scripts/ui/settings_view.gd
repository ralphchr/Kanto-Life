class_name SettingsView
extends Control
## Sticker-style Settings screen laid out at 1920x1080 over a dimmed backdrop.
## Preserves all UiSettings audio, display, quality, resolution, and reset logic.

signal sfx(id: StringName)
signal back_pressed

const ASSET_DIR := "res://ui/kanto_ui_1080p/settings/"
const SHARED_DIR := "res://ui/kanto_ui_1080p/shared/"
const FONT_SEMIBOLD := "res://fonts/pixelify_kanto/PixelifyKanto-SemiBold.ttf"
const FONT_BOLD := "res://fonts/pixelify_kanto/PixelifyKanto-Bold.ttf"
const FONT_JERSEY := "res://assets/fonts/Jersey10.ttf"

const COL_INK := Color("2b1d14")
const COL_BLUE := Color("2b3a67")
const COL_MUTED := Color("3a476e")
const COL_OFF := Color("6b5f48")
const COL_RESET := Color("5a4d3a")

const SLIDERS: Array = [
	[&"master", "Master", 334, 333, 340],
	[&"music", "Music", 418, 417, 424],
	[&"sfx", "SFX", 502, 501, 508],
	[&"ambient", "Ambient", 586, 585, 592],
]

const CHECKBOXES: Array = [
	[&"fullscreen", "Fullscreen", 154, 560, 544],
	[&"vsync", "VSync", 88, 620, 604],
	[&"shadows", "Shadows", 130, 680, 664],
	[&"screen_shake", "Screen shake", 201, 740, 724],
	[&"show_controls", "Show controls", 214, 800, 784],
]

var _value_labels: Dictionary = {}
var _sliders: Dictionary = {}
var _quality_btns: Array[Button] = []
var _res_left_btn: TextureButton = null
var _res_right_btn: TextureButton = null
var _res_val_lbl: Label = null
var _res_options: Array[Vector2i] = []
var _res_idx: int = 0
var _checks: Dictionary = {}
var _on_off_labels: Dictionary = {}
var _cb_on_tex: Texture2D
var _cb_off_tex: Texture2D
var _focus_highlight: TextureRect = null
var _back_btn: TextureButton = null
var _reset_btn: Button = null
var _focus_items: Array[Control] = []
var _focus_row_pos: Dictionary = {}
var _save_pending: bool = false

var _font_semibold: FontFile
var _font_bold: FontFile
var _font_jersey: FontFile


func _init() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP


func _ready() -> void:
	_font_semibold = load(FONT_SEMIBOLD) as FontFile
	_font_bold = load(FONT_BOLD) as FontFile
	_font_jersey = load(FONT_JERSEY) as FontFile

	_add_tex("settings_page.png", 294, 28)
	_add_tex("settings_title.png", 773, 16)
	XmasFrame.attach(self, Rect2(295.0, 29.0, 1331.0, 991.0))
	_add_tex("label_audio.png", 472, 220)
	_add_tex("label_display.png", 1090, 220)

	_focus_highlight = _add_tex("focus_highlight.png", 456, 403)
	_focus_highlight.visible = false

	_build_audio_sliders()
	_build_quality_buttons()
	_build_resolution_selector()
	_build_checkboxes()
	_build_bottom_buttons()

	_wrap(_focus_items)
	sync_from_settings()


func _add_tex(png_name: String, x: int, y: int) -> TextureRect:
	var tr: TextureRect = TextureRect.new()
	tr.texture = load(ASSET_DIR + png_name) as Texture2D
	tr.stretch_mode = TextureRect.STRETCH_KEEP
	tr.position = Vector2(x, y)
	tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(tr)
	return tr


func _make_label(text: String, x: int, y: int, w: int, h: int, font: Font, sz: int, col: Color, align: HorizontalAlignment = HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	var lbl: Label = Label.new()
	lbl.text = text
	lbl.position = Vector2(x, y)
	lbl.size = Vector2(w, h)
	lbl.horizontal_alignment = align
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


func _build_audio_sliders() -> void:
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

	var grabber_tex: Texture2D = load(ASSET_DIR + "slider_grabber_pog.png") as Texture2D

	for entry: Array in SLIDERS:
		var key: StringName = entry[0]
		var title: String = entry[1]
		var lbl_y: int = entry[2]
		var val_y: int = entry[3]
		var sld_y: int = entry[4]

		_make_label(title, 477, lbl_y, 150, 38, _font_semibold, 32, COL_BLUE)

		var s := HSlider.new()
		s.position = Vector2(648, sld_y)
		s.size = Vector2(294, 24)
		s.custom_minimum_size = Vector2(294, 24)
		s.min_value = 0.0
		s.max_value = 1.0
		s.step = 0.01
		s.focus_mode = Control.FOCUS_ALL
		s.add_theme_stylebox_override("slider", track_sb)
		s.add_theme_stylebox_override("grabber_area", fill_sb)
		s.add_theme_stylebox_override("grabber_area_highlight", fill_sb)
		s.add_theme_icon_override("grabber", grabber_tex)
		s.add_theme_icon_override("grabber_highlight", grabber_tex)
		s.value_changed.connect(func(x: float) -> void: _on_slider(key, x))
		s.drag_ended.connect(func(_changed: bool) -> void:
			flush_save()
			if key == &"sfx":
				sfx.emit(&"ui_click"))
		_attach_focus_highlight(s, Vector2(456, sld_y - 21))
		add_child(s)

		var pct: Label = _make_label("100%", 963, val_y, 90, 39, _font_bold, 33, COL_BLUE, HORIZONTAL_ALIGNMENT_RIGHT)
		_value_labels[key] = pct
		_sliders[key] = s
		_focus_items.append(s)


func _build_quality_buttons() -> void:
	_make_label("Quality", 1095, 302, 408, 33, _font_semibold, 30, COL_MUTED)

	var normal_sb := StyleBoxTexture.new()
	normal_sb.texture = load(ASSET_DIR + "part_quality_normal.png") as Texture2D
	normal_sb.texture_margin_left = 11.0
	normal_sb.texture_margin_top = 11.0
	normal_sb.texture_margin_right = 11.0
	normal_sb.texture_margin_bottom = 18.0
	normal_sb.content_margin_left = 21.0
	normal_sb.content_margin_right = 21.0
	normal_sb.content_margin_top = 11.0
	normal_sb.content_margin_bottom = 17.0

	var selected_sb := StyleBoxTexture.new()
	selected_sb.texture = load(ASSET_DIR + "part_quality_selected.png") as Texture2D
	selected_sb.texture_margin_left = 11.0
	selected_sb.texture_margin_top = 11.0
	selected_sb.texture_margin_right = 11.0
	selected_sb.texture_margin_bottom = 18.0
	selected_sb.content_margin_left = 21.0
	selected_sb.content_margin_right = 21.0
	selected_sb.content_margin_top = 11.0
	selected_sb.content_margin_bottom = 17.0

	var row := HBoxContainer.new()
	row.position = Vector2(1095, 346)
	row.size = Vector2(408, 63)
	row.add_theme_constant_override("separation", 12)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(row)

	var bg := ButtonGroup.new()
	var specs: Array = [
		["Low", 104, 0],
		["Medium", 148, 1],
		["High", 105, 2],
	]
	for spec: Array in specs:
		var b := Button.new()
		b.text = spec[0]
		b.custom_minimum_size = Vector2(spec[1], 63)
		b.toggle_mode = true
		b.button_group = bg
		b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		b.add_theme_stylebox_override("normal", normal_sb)
		b.add_theme_stylebox_override("hover", normal_sb)
		b.add_theme_stylebox_override("focus", normal_sb)
		b.add_theme_stylebox_override("pressed", selected_sb)
		b.add_theme_stylebox_override("hover_pressed", selected_sb)
		b.add_theme_font_override("font", _font_bold)
		b.add_theme_font_size_override("font_size", 30)
		var q_idx: int = spec[2]
		b.pressed.connect(func() -> void:
			sfx.emit(&"ui_click")
			_on_quality_selected(q_idx))
		_attach_focus_highlight(b, Vector2(-1, -1))
		row.add_child(b)
		_quality_btns.append(b)
		_focus_items.append(b)


func _build_resolution_selector() -> void:
	_make_label("Resolution", 1095, 430, 408, 33, _font_semibold, 30, COL_MUTED)

	_res_left_btn = TextureButton.new()
	_res_left_btn.position = Vector2(1090, 470)
	_res_left_btn.size = Vector2(61, 68)
	_res_left_btn.texture_normal = load(ASSET_DIR + "res_arrow_left.png") as Texture2D
	_res_left_btn.texture_hover = load(ASSET_DIR + "res_arrow_left_hover.png") as Texture2D
	_res_left_btn.texture_focused = load(ASSET_DIR + "res_arrow_left_hover.png") as Texture2D
	_res_left_btn.texture_pressed = load(ASSET_DIR + "res_arrow_left_hover.png") as Texture2D
	_res_left_btn.stretch_mode = TextureButton.STRETCH_KEEP
	_res_left_btn.focus_mode = Control.FOCUS_ALL
	_res_left_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_res_left_btn.pressed.connect(func() -> void:
		sfx.emit(&"ui_click")
		_cycle_resolution(-1))
	_attach_focus_highlight(_res_left_btn, Vector2(-1, -1))
	add_child(_res_left_btn)
	_focus_items.append(_res_left_btn)

	_res_val_lbl = _make_label("1920 x 1080", 1158, 476, 252, 51, _font_bold, 30, COL_BLUE, HORIZONTAL_ALIGNMENT_CENTER)

	_res_right_btn = TextureButton.new()
	_res_right_btn.position = Vector2(1417, 470)
	_res_right_btn.size = Vector2(61, 68)
	_res_right_btn.texture_normal = load(ASSET_DIR + "res_arrow_right.png") as Texture2D
	_res_right_btn.texture_hover = load(ASSET_DIR + "res_arrow_right_hover.png") as Texture2D
	_res_right_btn.texture_focused = load(ASSET_DIR + "res_arrow_right_hover.png") as Texture2D
	_res_right_btn.texture_pressed = load(ASSET_DIR + "res_arrow_right_hover.png") as Texture2D
	_res_right_btn.stretch_mode = TextureButton.STRETCH_KEEP
	_res_right_btn.focus_mode = Control.FOCUS_ALL
	_res_right_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_res_right_btn.pressed.connect(func() -> void:
		sfx.emit(&"ui_click")
		_cycle_resolution(1))
	_attach_focus_highlight(_res_right_btn, Vector2(-1, -1))
	add_child(_res_right_btn)
	_focus_items.append(_res_right_btn)


func _unhandled_input(event: InputEvent) -> void:
	if not is_visible_in_tree():
		return
	var owner: Control = get_viewport().gui_get_focus_owner()
	if owner == _res_left_btn or owner == _res_right_btn:
		if event.is_action_pressed("ui_left"):
			sfx.emit(&"ui_click")
			_cycle_resolution(-1)
			get_viewport().set_input_as_handled()
		elif event.is_action_pressed("ui_right"):
			sfx.emit(&"ui_click")
			_cycle_resolution(1)
			get_viewport().set_input_as_handled()


func _build_checkboxes() -> void:
	_cb_on_tex = load(ASSET_DIR + "checkbox_on.png") as Texture2D
	_cb_off_tex = load(ASSET_DIR + "checkbox_off.png") as Texture2D
	var blank_img := Image.create(1, 1, false, Image.FORMAT_RGBA8)
	var blank_tex := ImageTexture.create_from_image(blank_img)
	var empty := StyleBoxEmpty.new()

	for entry: Array in CHECKBOXES:
		var key: StringName = entry[0]
		var title: String = entry[1]
		var lbl_w: int = entry[2]
		var lbl_y: int = entry[3]
		var cb_y: int = entry[4]

		_make_label(title, 1095, lbl_y, lbl_w, 36, _font_semibold, 30, COL_BLUE)
		var status_lbl: Label = _make_label("OFF", 1377, lbl_y, 45, 36, _font_jersey, 33, COL_OFF, HORIZONTAL_ALIGNMENT_RIGHT)
		_on_off_labels[key] = status_lbl

		var cb := CheckBox.new()
		cb.text = ""
		cb.position = Vector2(1437, cb_y)
		cb.size = Vector2(66, 66)
		cb.custom_minimum_size = Vector2(66, 66)
		cb.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		cb.add_theme_stylebox_override("normal", empty)
		cb.add_theme_stylebox_override("hover", empty)
		cb.add_theme_stylebox_override("pressed", empty)
		cb.add_theme_stylebox_override("hover_pressed", empty)
		cb.add_theme_stylebox_override("focus", empty)
		cb.add_theme_stylebox_override("disabled", empty)
		cb.add_theme_icon_override("checked", blank_tex)
		cb.add_theme_icon_override("unchecked", blank_tex)
		cb.add_theme_icon_override("checked_disabled", blank_tex)
		cb.add_theme_icon_override("unchecked_disabled", blank_tex)

		var icon := TextureRect.new()
		icon.name = "Icon"
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		cb.add_child(icon)
		cb.toggled.connect(func(on: bool) -> void:
			sfx.emit(&"ui_click")
			_on_checkbox_toggled(key, on))
		_attach_focus_highlight(cb, Vector2(-1, -1))
		add_child(cb)
		_checks[key] = cb
		_focus_items.append(cb)


func _build_bottom_buttons() -> void:
	var empty := StyleBoxEmpty.new()

	_add_tex("icon_eraser.png", 478, 918)
	_make_label("Reset to defaults", 537, 920, 234, 32, _font_bold, 30, COL_RESET)
	_reset_btn = Button.new()
	_reset_btn.flat = true
	_reset_btn.text = ""
	_reset_btn.position = Vector2(480, 918)
	_reset_btn.size = Vector2(291, 34)
	_reset_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_reset_btn.add_theme_stylebox_override("normal", empty)
	_reset_btn.add_theme_stylebox_override("hover", empty)
	_reset_btn.add_theme_stylebox_override("pressed", empty)
	_reset_btn.add_theme_stylebox_override("focus", empty)
	_reset_btn.pressed.connect(func() -> void:
		sfx.emit(&"ui_click")
		_on_reset_pressed())
	_attach_focus_highlight(_reset_btn, Vector2(-1, -1))
	add_child(_reset_btn)
	_focus_items.append(_reset_btn)

	_back_btn = TextureButton.new()
	_back_btn.name = "BackBtn"
	_back_btn.position = Vector2(1174, 882)
	_back_btn.size = Vector2(337, 112)
	_back_btn.texture_normal = load(SHARED_DIR + "btn_back_normal.png") as Texture2D
	_back_btn.texture_hover = XmasUiArt.glow_texture(load(SHARED_DIR + "btn_back_hover.png") as Texture2D)
	_back_btn.texture_focused = XmasUiArt.glow_texture(load(SHARED_DIR + "btn_back_hover.png") as Texture2D)
	_back_btn.texture_pressed = XmasUiArt.glow_texture(load(SHARED_DIR + "btn_back_pressed.png") as Texture2D, XmasArt.DEEP_GOLD)
	_back_btn.stretch_mode = TextureButton.STRETCH_KEEP
	_back_btn.focus_mode = Control.FOCUS_ALL
	_back_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_back_btn.pressed.connect(func() -> void:
		sfx.emit(&"ui_close")
		back_pressed.emit())
	_attach_focus_highlight(_back_btn, Vector2(-1, -1))
	add_child(_back_btn)
	_focus_items.append(_back_btn)


func _attach_focus_highlight(ctrl: Control, pos: Vector2) -> void:
	_focus_row_pos[ctrl] = pos
	ctrl.focus_entered.connect(func() -> void:
		var p: Vector2 = _focus_row_pos.get(ctrl, Vector2(-1, -1))
		if p.x >= 0.0:
			_focus_highlight.position = p
			_focus_highlight.visible = true
		else:
			_focus_highlight.visible = false)
	ctrl.focus_exited.connect(func() -> void:
		_focus_highlight.visible = false)


func _wrap(items: Array[Control]) -> void:
	for i: int in range(items.size()):
		var prev: Control = items[(i - 1 + items.size()) % items.size()]
		var next: Control = items[(i + 1) % items.size()]
		items[i].focus_neighbor_top = items[i].get_path_to(prev)
		items[i].focus_neighbor_bottom = items[i].get_path_to(next)


func first_focus_control() -> Control:
	return _focus_items[0] if not _focus_items.is_empty() else self


func focus_slider(key: StringName) -> void:
	var s: Control = _sliders.get(key) as Control
	if s != null:
		s.grab_focus()


func sync_from_settings() -> void:
	for entry: Array in SLIDERS:
		var key: StringName = entry[0]
		var val: float = UiSettings.get_volume(key)
		(_sliders[key] as HSlider).set_value_no_signal(val)
		(_value_labels[key] as Label).text = "%d%%" % roundi(val * 100.0)
	_refresh_quality_buttons()
	_res_options = UiSettings.available_resolutions()
	_res_idx = _res_options.find(UiSettings.resolution)
	if _res_idx < 0:
		_res_idx = _res_options.size() - 1
	_update_resolution_label()
	_sync_check(&"fullscreen", UiSettings.fullscreen)
	_sync_check(&"vsync", UiSettings.vsync)
	_sync_check(&"shadows", UiSettings.shadows)
	_sync_check(&"screen_shake", UiSettings.screen_shake)
	_sync_check(&"show_controls", UiSettings.show_controls)


func _update_resolution_label() -> void:
	if _res_val_lbl != null and _res_idx >= 0 and _res_idx < _res_options.size():
		var r: Vector2i = _res_options[_res_idx]
		_res_val_lbl.text = "%d x %d" % [r.x, r.y]


func _cycle_resolution(delta: int) -> void:
	if _res_options.is_empty():
		return
	_res_idx = (_res_idx + delta + _res_options.size()) % _res_options.size()
	UiSettings.resolution = _res_options[_res_idx]
	_update_resolution_label()
	_apply_and_save()


func _sync_check(key: StringName, on: bool) -> void:
	var cb: CheckBox = _checks.get(key) as CheckBox
	if cb != null:
		cb.set_pressed_no_signal(on)
	_update_on_off_label(key, on)


func _update_on_off_label(key: StringName, on: bool) -> void:
	var lbl: Label = _on_off_labels.get(key) as Label
	if lbl != null:
		lbl.text = "ON" if on else "OFF"
		lbl.add_theme_color_override("font_color", COL_BLUE if on else COL_OFF)
	var cb: CheckBox = _checks.get(key) as CheckBox
	if cb != null:
		var icon: TextureRect = cb.get_node_or_null("Icon") as TextureRect
		var tex: Texture2D = _cb_on_tex if on else _cb_off_tex
		if icon != null and tex != null:
			var sz: Vector2 = tex.get_size() * 0.85
			icon.texture = tex
			icon.size = sz
			icon.position = (cb.size - sz) * 0.5


func _refresh_quality_buttons() -> void:
	for i: int in range(_quality_btns.size()):
		var b: Button = _quality_btns[i]
		var sel: bool = i == UiSettings.graphics_quality
		b.set_pressed_no_signal(sel)
		if sel:
			b.add_theme_color_override("font_color", Color.WHITE)
			b.add_theme_color_override("font_hover_color", Color.WHITE)
			b.add_theme_color_override("font_focus_color", Color.WHITE)
			b.add_theme_color_override("font_pressed_color", Color.WHITE)
			b.add_theme_color_override("font_hover_pressed_color", Color.WHITE)
			b.add_theme_color_override("font_shadow_color", COL_INK)
			b.add_theme_constant_override("shadow_offset_x", 0)
			b.add_theme_constant_override("shadow_offset_y", 2)
		else:
			b.add_theme_color_override("font_color", COL_INK)
			b.add_theme_color_override("font_hover_color", COL_INK)
			b.add_theme_color_override("font_focus_color", COL_INK)
			b.add_theme_color_override("font_pressed_color", COL_INK)
			b.add_theme_color_override("font_hover_pressed_color", COL_INK)
			b.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0))
			b.add_theme_constant_override("shadow_offset_x", 0)
			b.add_theme_constant_override("shadow_offset_y", 0)


func _on_slider(key: StringName, v: float) -> void:
	UiSettings.set_volume(key, v)
	(_value_labels[key] as Label).text = "%d%%" % roundi(v * 100.0)
	_queue_save()


func _on_quality_selected(q_idx: int) -> void:
	UiSettings.graphics_quality = q_idx
	_refresh_quality_buttons()
	_apply_and_save()


func _on_checkbox_toggled(key: StringName, on: bool) -> void:
	match key:
		&"fullscreen":
			UiSettings.fullscreen = on
		&"vsync":
			UiSettings.vsync = on
		&"shadows":
			UiSettings.shadows = on
		&"screen_shake":
			UiSettings.screen_shake = on
		&"show_controls":
			UiSettings.show_controls = on
	_update_on_off_label(key, on)
	_apply_and_save()


func _on_reset_pressed() -> void:
	UiSettings.reset_defaults(get_tree() if is_inside_tree() else null)
	sync_from_settings()


func _apply_and_save() -> void:
	UiSettings.apply_graphics(get_tree() if is_inside_tree() else null)
	UiSettings.save()
	_save_pending = false


func _queue_save() -> void:
	if _save_pending or not is_inside_tree():
		return
	_save_pending = true
	await get_tree().create_timer(0.5, true).timeout
	flush_save()


func flush_save() -> void:
	if _save_pending:
		_save_pending = false
		UiSettings.save()


func _exit_tree() -> void:
	flush_save()
