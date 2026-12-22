class_name SettingsView
extends Control
## Sticker-style Settings screen laid out at 1920x1080 over a dimmed backdrop.
## Preserves all UiSettings audio, display, quality, resolution, and reset logic.

signal sfx(id: StringName)
signal back_pressed

const ASSET_DIR := "res://ui/kanto_ui_1080p/settings/"
const SHARED_DIR := "res://ui/kanto_ui_1080p/shared/"

const COL_INK := Color("2b1d14")
const COL_BLUE := Color("2b3a67")
const COL_MUTED := Color("3a476e")
const COL_OFF := Color("6b5f48")
const COL_RESET := Color("5a4d3a")

const OPEN_PAGE_TIME: float = 0.24
const OPEN_TITLE_DELAY: float = 0.04
const OPEN_TITLE_TIME: float = 0.28
const WAVE_BASE_DELAY: float = 0.08
const WAVE_STEP: float = 0.04
const WAVE_TIME: float = 0.22
const WAVE_OFFSET_Y: float = 14.0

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
	[&"screen_shake", "Motion effects", 201, 740, 724],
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
var _eraser_icon: TextureRect = null
var _reset_lbl: Label = null
var _page_tex: TextureRect = null
var _xmas_frame: XmasFrame = null
var _title_tex: TextureRect = null
var _audio_chip: TextureRect = null
var _display_chip: TextureRect = null
var _focus_items: Array[Control] = []
var _focus_row_pos: Dictionary = {}
var _save_pending: bool = false

var _anim_nodes: Array[Control] = []
var _anim_waves: Array[Array] = []
var _pop_nodes: Dictionary = {}
var _rest_pos: Dictionary = {}
var _open_tween: Tween = null
var _fx_tweens: Dictionary = {}

var _font_semibold: Font
var _font_bold: Font


func _init() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP


func _ready() -> void:
	_font_semibold = KantoTheme.font_ui_semibold()
	_font_bold = KantoTheme.font_ui()

	_page_tex = _add_tex("settings_page.png", 294, 28)
	_register_anim(_page_tex)
	_xmas_frame = XmasFrame.attach(self, Rect2(345.0, 81.0, 1230.0, 933.0))
	_xmas_frame.fade_in_delay = OPEN_PAGE_TIME
	_title_tex = _add_tex("settings_title.png", 773, 16)
	_register_anim(_title_tex)
	_audio_chip = _add_tex("label_audio.png", 472, 220)
	_display_chip = _add_tex("label_display.png", 1090, 220)
	_pop_nodes[_audio_chip] = true
	_pop_nodes[_display_chip] = true

	_focus_highlight = _add_tex("focus_highlight.png", 456, 403)
	_focus_highlight.visible = false

	var slider_rows: Array[Array] = _build_audio_sliders()
	var quality_wave: Array[Control] = _build_quality_buttons()
	var res_wave: Array[Control] = _build_resolution_selector()
	var check_rows: Array[Array] = _build_checkboxes()
	var bottom_wave: Array[Control] = _build_bottom_buttons()

	_register_wave([_audio_chip, _display_chip])
	_register_wave(_concat_controls([slider_rows[0], quality_wave]))
	_register_wave(_concat_controls([slider_rows[1], res_wave]))
	_register_wave(_concat_controls([slider_rows[2], check_rows[0], check_rows[1]]))
	_register_wave(_concat_controls([slider_rows[3], check_rows[2], check_rows[3]]))
	_register_wave(_concat_controls([check_rows[4], bottom_wave]))

	_wrap(_focus_items)
	sync_from_settings()
	visibility_changed.connect(_on_visibility_changed)
	_on_visibility_changed()


func _concat_controls(lists: Array) -> Array[Control]:
	var out: Array[Control] = []
	for list_val: Variant in lists:
		for item: Variant in (list_val as Array):
			var ctrl: Control = item as Control
			if ctrl != null:
				out.append(ctrl)
	return out


func _register_anim(ctrl: Control) -> void:
	if ctrl == null or _rest_pos.has(ctrl):
		return
	_rest_pos[ctrl] = ctrl.position
	_anim_nodes.append(ctrl)


func _register_wave(nodes: Array) -> void:
	var wave: Array[Control] = []
	for item: Variant in nodes:
		var ctrl: Control = item as Control
		if ctrl == null:
			continue
		_register_anim(ctrl)
		wave.append(ctrl)
	if not wave.is_empty():
		_anim_waves.append(wave)


func _add_tex(png_name: String, x: int, y: int) -> TextureRect:
	var tr: TextureRect = TextureRect.new()
	var tex: Texture2D = load(ASSET_DIR + png_name) as Texture2D
	tr.texture = tex
	tr.stretch_mode = TextureRect.STRETCH_KEEP
	tr.position = Vector2(x, y)
	if tex != null:
		tr.size = tex.get_size()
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


func _build_audio_sliders() -> Array[Array]:
	var rows: Array[Array] = []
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

		var title_lbl: Label = _make_label(title, 477, lbl_y - 1, 160, 40, _font_semibold, 32, COL_BLUE)

		var s := HSlider.new()
		s.position = Vector2(648, sld_y)
		s.size = Vector2(294, 24)
		s.custom_minimum_size = Vector2(294, 24)
		s.min_value = 0.0
		s.max_value = 1.0
		s.step = 0.01
		s.focus_mode = Control.FOCUS_ALL
		s.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		s.add_theme_stylebox_override("slider", track_sb)
		s.add_theme_stylebox_override("grabber_area", fill_sb)
		s.add_theme_stylebox_override("grabber_area_highlight", fill_sb)
		s.add_theme_icon_override("grabber", grabber_tex)
		s.add_theme_icon_override("grabber_highlight", grabber_tex)
		s.value_changed.connect(func(x: float) -> void: _on_slider(key, x))
		# arrows move 5% a press (1% is 100 presses on a gamepad); the mouse keeps the fine step
		s.gui_input.connect(func(e: InputEvent) -> void:
			var dir: int = int(e.is_action_pressed("ui_right", true)) - int(e.is_action_pressed("ui_left", true))
			if dir != 0:
				s.value += 0.05 * dir
				s.accept_event())
		s.drag_ended.connect(func(_changed: bool) -> void:
			flush_save()
			if key == &"sfx":
				sfx.emit(&"ui_click"))
		_attach_focus_highlight(s, Vector2(456, sld_y - 21))
		add_child(s)

		var pct: Label = _make_label("100%", 952, val_y - 1, 104, 42, _font_bold, 33, COL_BLUE, HORIZONTAL_ALIGNMENT_RIGHT)
		pct.pivot_offset = pct.size * 0.5
		var highlight_pct := func(active: bool) -> void:
			_tween_label_emphasis(pct, StringName("pct_" + String(key)), 1.06 if active else 1.0)
		s.mouse_entered.connect(func() -> void: highlight_pct.call(true))
		s.mouse_exited.connect(func() -> void:
			if not s.has_focus():
				highlight_pct.call(false))
		s.focus_entered.connect(func() -> void: highlight_pct.call(true))
		s.focus_exited.connect(func() -> void:
			if not s.get_global_rect().has_point(get_viewport().get_mouse_position()):
				highlight_pct.call(false))

		_value_labels[key] = pct
		_sliders[key] = s
		_focus_items.append(s)
		rows.append([title_lbl, s, pct])

	return rows


func _build_quality_buttons() -> Array[Control]:
	var hdr: Label = _make_label("Quality", 1095, 300, 408, 38, _font_semibold, 30, COL_MUTED)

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
		["Medium", 156, 1],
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
		PanelAnim.bind_press_feedback(b)
		_quality_btns.append(b)
		_focus_items.append(b)

	return [hdr, row]


func _build_resolution_selector() -> Array[Control]:
	var hdr: Label = _make_label("Resolution", 1095, 428, 408, 38, _font_semibold, 30, COL_MUTED)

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
	PanelAnim.bind_press_feedback(_res_left_btn)
	_focus_items.append(_res_left_btn)

	_res_val_lbl = _make_label("1920 x 1080", 1155, 476, 258, 51, _font_bold, 30, COL_BLUE, HORIZONTAL_ALIGNMENT_CENTER)
	_res_val_lbl.pivot_offset = _res_val_lbl.size * 0.5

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
	PanelAnim.bind_press_feedback(_res_right_btn)
	_focus_items.append(_res_right_btn)
	for arrow: TextureButton in [_res_left_btn, _res_right_btn]:
		arrow.gui_input.connect(_on_resolution_key.bind(arrow))

	return [hdr, _res_left_btn, _res_val_lbl, _res_right_btn]


## Left / Right on an arrow button change the resolution. This runs from gui_input, before the
## focus navigation that would otherwise jump to another control.
func _on_resolution_key(event: InputEvent, button: TextureButton) -> void:
	var delta: int = 0
	if event.is_action_pressed("ui_left"):
		delta = -1
	elif event.is_action_pressed("ui_right"):
		delta = 1
	if delta == 0:
		return
	button.accept_event()
	sfx.emit(&"ui_click")
	_cycle_resolution(delta)


func _build_checkboxes() -> Array[Array]:
	var rows: Array[Array] = []
	_cb_on_tex = load(ASSET_DIR + "checkbox_on.png") as Texture2D
	_cb_off_tex = load(ASSET_DIR + "checkbox_off.png") as Texture2D
	var blank_img := Image.create(1, 1, false, Image.FORMAT_RGBA8)
	var blank_tex := ImageTexture.create_from_image(blank_img)
	var empty := StyleBoxEmpty.new()

	for entry: Array in CHECKBOXES:
		var key: StringName = entry[0]
		var title: String = entry[1]
		var lbl_y: int = entry[3]
		var cb_y: int = entry[4]

		var title_lbl: Label = _make_label(title, 1095, lbl_y - 2, 252, 40, _font_semibold, 30, COL_BLUE)
		var status_lbl: Label = _make_label("OFF", 1352, lbl_y - 2, 74, 40, _font_bold, 33, COL_OFF, HORIZONTAL_ALIGNMENT_RIGHT)
		status_lbl.pivot_offset = status_lbl.size * 0.5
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
		PanelAnim.bind_press_feedback(cb)
		_checks[key] = cb
		_focus_items.append(cb)
		rows.append([title_lbl, status_lbl, cb])

	return rows


func _build_bottom_buttons() -> Array[Control]:
	var empty := StyleBoxEmpty.new()

	_eraser_icon = _add_tex("icon_eraser.png", 478, 918)
	_eraser_icon.pivot_offset = _eraser_icon.size * 0.5
	_pop_nodes[_eraser_icon] = true

	_reset_lbl = _make_label("Reset to defaults", 537, 916, 320, 40, _font_bold, 30, COL_RESET)
	_reset_lbl.pivot_offset = _reset_lbl.size * 0.5

	_reset_btn = Button.new()
	_reset_btn.flat = true
	_reset_btn.text = ""
	_reset_btn.position = Vector2(474, 912)
	_reset_btn.size = Vector2(360, 46)
	_reset_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_reset_btn.add_theme_stylebox_override("normal", empty)
	_reset_btn.add_theme_stylebox_override("hover", empty)
	_reset_btn.add_theme_stylebox_override("pressed", empty)
	_reset_btn.add_theme_stylebox_override("focus", empty)
	_reset_btn.pressed.connect(func() -> void:
		sfx.emit(&"ui_click")
		_on_reset_pressed())
	_reset_btn.mouse_entered.connect(func() -> void: _set_reset_visual(true, false))
	_reset_btn.mouse_exited.connect(func() -> void: _set_reset_visual(_reset_btn.has_focus(), false))
	_reset_btn.focus_entered.connect(func() -> void: _set_reset_visual(true, false))
	_reset_btn.focus_exited.connect(func() -> void: _set_reset_visual(_reset_btn.is_hovered(), false))
	_reset_btn.button_down.connect(func() -> void: _set_reset_visual(true, true))
	_reset_btn.button_up.connect(func() -> void: _set_reset_visual(_reset_btn.is_hovered() or _reset_btn.has_focus(), false))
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
	PanelAnim.bind_press_feedback(_back_btn)
	_focus_items.append(_back_btn)

	return [_eraser_icon, _reset_lbl, _reset_btn, _back_btn]


# ---------------------------------------------------------------- animations

func _new_tween(parallel: bool = true) -> Tween:
	var tw: Tween = create_tween()
	if parallel:
		tw.set_parallel(true)
	tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tw.set_ignore_time_scale(true)
	return tw


func _start_fx_tween(tag: StringName, parallel: bool = true) -> Tween:
	var prev: Tween = _fx_tweens.get(tag) as Tween
	if prev != null and prev.is_valid():
		prev.kill()
	var tw: Tween = _new_tween(parallel)
	_fx_tweens[tag] = tw
	return tw


func _on_visibility_changed() -> void:
	_snap_final()
	if is_visible_in_tree():
		_play_open()


func _snap_final() -> void:
	if _open_tween != null and _open_tween.is_valid():
		_open_tween.kill()
	_open_tween = null
	for tw_val: Variant in _fx_tweens.values():
		var tw: Tween = tw_val as Tween
		if tw != null and tw.is_valid():
			tw.kill()
	_fx_tweens.clear()
	_focus_highlight.modulate.a = 1.0
	for ctrl: Control in _anim_nodes:
		if not is_instance_valid(ctrl):
			continue
		ctrl.position = _rest_pos.get(ctrl, ctrl.position)
		ctrl.scale = Vector2.ONE
		ctrl.rotation = 0.0
		ctrl.modulate.a = 1.0
	for cb_val: Variant in _checks.values():
		var cb: CheckBox = cb_val as CheckBox
		if is_instance_valid(cb):
			cb.scale = Vector2.ONE
			var icon: TextureRect = cb.get_node_or_null("Icon") as TextureRect
			if is_instance_valid(icon):
				icon.scale = Vector2.ONE
	for b: Button in _quality_btns:
		if is_instance_valid(b):
			b.scale = Vector2.ONE
	if is_instance_valid(_reset_lbl):
		_reset_lbl.add_theme_color_override("font_color", COL_RESET)


func _play_open() -> void:
	if not is_inside_tree():
		return
	var reduced: bool = PanelAnim.reduced_motion()
	if is_instance_valid(_xmas_frame):
		_xmas_frame.restart_fade_in(0.0 if reduced else OPEN_PAGE_TIME)
	_open_tween = _new_tween(true)
	_focus_highlight.modulate.a = 0.0  # it must not show before the row under it
	_open_tween.tween_property(_focus_highlight, "modulate:a", 1.0, 0.15).set_delay(0.0 if reduced else WAVE_BASE_DELAY + WAVE_STEP)

	if reduced:
		for ctrl: Control in _anim_nodes:
			if not is_instance_valid(ctrl):
				continue
			ctrl.position = _rest_pos.get(ctrl, ctrl.position)
			ctrl.scale = Vector2.ONE
			ctrl.rotation = 0.0
			ctrl.modulate.a = 0.0
			_open_tween.tween_property(ctrl, "modulate:a", 1.0, PanelAnim.REDUCED_TIME)
		return

	if is_instance_valid(_page_tex):
		var page_rest: Vector2 = _rest_pos[_page_tex]
		_page_tex.pivot_offset = Vector2(_page_tex.size.x * 0.5, 0.0)
		_page_tex.position = Vector2(page_rest.x, page_rest.y + 24.0)
		_page_tex.scale = Vector2(0.97, 0.94)
		_page_tex.modulate.a = 0.0
		_open_tween.tween_property(_page_tex, "position:y", page_rest.y, OPEN_PAGE_TIME).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		_open_tween.tween_property(_page_tex, "scale", Vector2.ONE, OPEN_PAGE_TIME).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		_open_tween.tween_property(_page_tex, "modulate:a", 1.0, 0.14)

	if is_instance_valid(_title_tex):
		var title_rest: Vector2 = _rest_pos[_title_tex]
		_title_tex.pivot_offset = _title_tex.size * 0.5
		_title_tex.position = Vector2(title_rest.x, title_rest.y - 36.0)
		_title_tex.scale = Vector2(0.9, 0.9)
		_title_tex.modulate.a = 0.0
		_open_tween.tween_property(_title_tex, "position:y", title_rest.y, OPEN_TITLE_TIME).set_delay(OPEN_TITLE_DELAY).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		_open_tween.tween_property(_title_tex, "scale", Vector2.ONE, OPEN_TITLE_TIME).set_delay(OPEN_TITLE_DELAY).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		_open_tween.tween_property(_title_tex, "modulate:a", 1.0, 0.12).set_delay(OPEN_TITLE_DELAY)

	for w_idx: int in range(_anim_waves.size()):
		var delay: float = WAVE_BASE_DELAY + float(w_idx) * WAVE_STEP
		for ctrl: Control in _anim_waves[w_idx]:
			if not is_instance_valid(ctrl):
				continue
			var rest: Vector2 = _rest_pos[ctrl]
			ctrl.position = Vector2(rest.x, rest.y + WAVE_OFFSET_Y)
			ctrl.modulate.a = 0.0
			_open_tween.tween_property(ctrl, "position:y", rest.y, WAVE_TIME).set_delay(delay).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			_open_tween.tween_property(ctrl, "modulate:a", 1.0, 0.15).set_delay(delay)
			if _pop_nodes.has(ctrl):
				ctrl.pivot_offset = ctrl.size * 0.5
				ctrl.scale = Vector2(0.88, 0.88)
				_open_tween.tween_property(ctrl, "scale", Vector2.ONE, WAVE_TIME).set_delay(delay).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _tween_label_emphasis(lbl: Label, tag: StringName, target_scale: float) -> void:
	if not is_instance_valid(lbl) or not is_inside_tree():
		return
	if PanelAnim.reduced_motion():
		lbl.scale = Vector2.ONE
		return
	lbl.pivot_offset = lbl.size * 0.5
	var tw: Tween = _start_fx_tween(tag, true)
	tw.tween_property(lbl, "scale", Vector2(target_scale, target_scale), PanelAnim.FEEDBACK_TIME).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


func _set_reset_visual(active: bool, pressed: bool) -> void:
	if is_instance_valid(_reset_lbl):
		_reset_lbl.add_theme_color_override("font_color", COL_INK if active else COL_RESET)
	if not is_instance_valid(_eraser_icon) or not is_inside_tree():
		return
	if PanelAnim.reduced_motion():
		_eraser_icon.scale = Vector2.ONE
		_eraser_icon.rotation = 0.0
		return
	_eraser_icon.pivot_offset = _eraser_icon.size * 0.5
	var target_scale: float = 0.92 if pressed else (1.12 if active else 1.0)
	var target_rot: float = -0.18 if pressed else (-0.12 if active else 0.0)
	var tw: Tween = _start_fx_tween(&"reset_hover", true)
	tw.tween_property(_eraser_icon, "scale", Vector2(target_scale, target_scale), PanelAnim.FEEDBACK_TIME).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(_eraser_icon, "rotation", target_rot, PanelAnim.FEEDBACK_TIME).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


func _play_eraser_wiggle() -> void:
	if not is_instance_valid(_eraser_icon) or not is_inside_tree() or PanelAnim.reduced_motion():
		return
	_eraser_icon.pivot_offset = _eraser_icon.size * 0.5
	var tw: Tween = _start_fx_tween(&"reset_hover", false)
	tw.tween_property(_eraser_icon, "rotation", -0.24, 0.06).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(_eraser_icon, "rotation", 0.20, 0.07).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
	tw.tween_property(_eraser_icon, "rotation", -0.10, 0.06).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
	tw.tween_property(_eraser_icon, "rotation", 0.0, 0.07).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


func _play_resolution_pulse(delta: int) -> void:
	if not is_instance_valid(_res_val_lbl) or not is_inside_tree():
		return
	var rest: Vector2 = _rest_pos.get(_res_val_lbl, _res_val_lbl.position)
	var tw: Tween = _start_fx_tween(&"res_pulse", true)
	if PanelAnim.reduced_motion():
		_res_val_lbl.position = rest
		_res_val_lbl.modulate.a = 0.55
		tw.tween_property(_res_val_lbl, "modulate:a", 1.0, PanelAnim.REDUCED_TIME)
		return
	_res_val_lbl.position = Vector2(rest.x + float(delta) * 10.0, rest.y)
	_res_val_lbl.modulate.a = 0.45
	tw.tween_property(_res_val_lbl, "position:x", rest.x, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(_res_val_lbl, "modulate:a", 1.0, 0.12)


func _play_check_pop(key: StringName) -> void:
	if not is_inside_tree() or PanelAnim.reduced_motion():
		return
	var cb: CheckBox = _checks.get(key) as CheckBox
	if is_instance_valid(cb):
		var icon: TextureRect = cb.get_node_or_null("Icon") as TextureRect
		if is_instance_valid(icon):
			icon.pivot_offset = icon.size * 0.5
			icon.scale = Vector2(0.76, 0.76)
			var tw: Tween = _start_fx_tween(StringName("cb_" + String(key)), false)
			tw.tween_property(icon, "scale", Vector2(1.14, 1.14), 0.11).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			tw.tween_property(icon, "scale", Vector2.ONE, 0.09).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	var status_lbl: Label = _on_off_labels.get(key) as Label
	if is_instance_valid(status_lbl):
		status_lbl.pivot_offset = status_lbl.size * 0.5
		status_lbl.scale = Vector2(1.12, 1.12)
		var ltw: Tween = _start_fx_tween(StringName("cb_lbl_" + String(key)), true)
		ltw.tween_property(status_lbl, "scale", Vector2.ONE, 0.14).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


func _play_quality_pop(q_idx: int) -> void:
	if not is_inside_tree() or PanelAnim.reduced_motion():
		return
	if q_idx < 0 or q_idx >= _quality_btns.size():
		return
	var b: Button = _quality_btns[q_idx]
	if not is_instance_valid(b):
		return
	b.pivot_offset = b.size * 0.5
	var tw: Tween = _start_fx_tween(&"quality_pop", false)
	tw.tween_property(b, "scale", Vector2(1.08, 1.08), 0.09).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(b, "scale", Vector2.ONE, 0.09).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


# ---------------------------------------------------------------- focus & state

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
	_play_resolution_pulse(delta)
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
			icon.pivot_offset = sz * 0.5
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
	_play_quality_pop(q_idx)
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
	_play_check_pop(key)
	_apply_and_save()


func _on_reset_pressed() -> void:
	UiSettings.reset_defaults(get_tree() if is_inside_tree() else null)
	sync_from_settings()
	_play_eraser_wiggle()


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
