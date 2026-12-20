extends Control
## Pause overlay at 1920x1080: pad-paper + stickers style for Main, Settings, and How to Play (Controls).
## Esc goes back one view, then closes. Quit asks first via KitDialog.

enum View { MAIN, SETTINGS, CONTROLS }

signal leave_to_street_requested

const ScreenFlow = preload("res://scripts/flow/screen_flow.gd")
const TITLE_PATH := "res://scenes/flow/title_flow.tscn"
const SLIDERS: Array = SettingsView.SLIDERS
const PAUSE_DIR := "res://ui/kanto_ui_1080p/pause/"
## Five menu buttons (117 px tall art) stacked from BTN_Y0 every BTN_STEP px, above the hint line.
const BTN_Y0 := 287
const BTN_STEP := 102
const BTN_Y0_6 := 254
const BTN_STEP_6 := 92

@onready var _dim: ColorRect = %Dim
@onready var _panel: PanelContainer = %Panel

var _views: Array[Control] = []
var _view: int = View.MAIN
var _first_focus: Array[Control] = []
var _main_items: Array[Control] = []
var _all_main_items: Array[TextureButton] = []
var _vbox: VBoxContainer
var _hint: Label
var _resume_btn: TextureButton
var _street_btn: TextureButton
var _activity_active: bool = false
var _activity_in_progress: bool = false
var _close_on_back: bool = false
var _cursor_pog: TextureRect
var _cursor_base_y: float = 349.0
var _bob_t: float = 0.0
var _quit_dialog: KitDialog
var _pending: StringName = &"quit"
var _settings_view: SettingsView
var _how_view: HowToPlayView
var _tw: Tween


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	KitTheme.apply(self)
	hide()
	UiSettings.load_and_apply()
	if _panel != null:
		_panel.hide()

	_views = [_build_main(), _build_settings(), _build_controls()]
	for v: Control in _views:
		add_child(v)

	_quit_dialog = KitDialog.new()
	_quit_dialog.sfx.connect(_sfx)
	_quit_dialog.confirmed.connect(_on_quit_confirmed)
	_quit_dialog.closed.connect(func() -> void:
		if visible and _view == View.MAIN:
			_first_focus[View.MAIN].grab_focus())
	add_child(_quit_dialog)
	_set_view(View.MAIN, false)


func _process(delta: float) -> void:
	if visible and _view == View.MAIN and _cursor_pog != null and _cursor_pog.visible:
		_bob_t += delta
		_cursor_pog.position.y = _cursor_base_y + sin(_bob_t * 5.0) * 2.0


func _sfx(id: StringName) -> void:
	SoundBank.play_sfx(id, self)


func _make_pause_btn(stem: String, y_pos: int, on_press: Callable) -> TextureButton:
	var b := TextureButton.new()
	b.texture_normal = load(PAUSE_DIR + "btn_%s_normal.png" % stem) as Texture2D
	b.texture_hover = XmasUiArt.glow_texture(load(PAUSE_DIR + "btn_%s_hover.png" % stem) as Texture2D)
	b.texture_focused = XmasUiArt.glow_texture(load(PAUSE_DIR + "btn_%s_hover.png" % stem) as Texture2D)
	b.texture_pressed = XmasUiArt.glow_texture(load(PAUSE_DIR + "btn_%s_pressed.png" % stem) as Texture2D, XmasArt.DEEP_GOLD)
	b.stretch_mode = TextureButton.STRETCH_KEEP
	b.focus_mode = Control.FOCUS_ALL
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.pressed.connect(func() -> void:
		_sfx(&"ui_click")
		on_press.call())
	b.mouse_entered.connect(func() -> void:
		if not b.disabled:
			_sfx(&"ui_hover")
			b.grab_focus())
	b.focus_entered.connect(func() -> void:
		_cursor_base_y = float(b.get_meta(&"cursor_y", y_pos + 30))
		if _cursor_pog != null:
			_cursor_pog.position = Vector2(679.0, _cursor_base_y)
			_cursor_pog.visible = true)
	return b


func _wrap(items: Array[Control]) -> void:
	for i: int in range(items.size()):
		var prev: Control = items[(i - 1 + items.size()) % items.size()]
		var next: Control = items[(i + 1) % items.size()]
		items[i].focus_neighbor_top = items[i].get_path_to(prev)
		items[i].focus_neighbor_bottom = items[i].get_path_to(next)


func _build_main() -> Control:
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)

	var page := TextureRect.new()
	page.texture = load(PAUSE_DIR + "pause_page.png") as Texture2D
	page.stretch_mode = TextureRect.STRETCH_KEEP
	page.position = Vector2(619, 159)
	page.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(page)
	XmasFrame.attach(root, Rect2(666.0, 204.0, 588.0, 696.0))

	var title := TextureRect.new()
	title.texture = load(PAUSE_DIR + "pause_title.png") as Texture2D
	title.stretch_mode = TextureRect.STRETCH_KEEP
	title.position = Vector2(798, 139)
	title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(title)

	_vbox = VBoxContainer.new()
	_vbox.position = Vector2(730, BTN_Y0)
	_vbox.add_theme_constant_override("separation", BTN_STEP - 117)
	root.add_child(_vbox)

	_resume_btn = _make_pause_btn("resume", BTN_Y0, func() -> void: close())
	var settings := _make_pause_btn("settings", BTN_Y0 + BTN_STEP, func() -> void: _set_view(View.SETTINGS))
	var controls := _make_pause_btn("controls", BTN_Y0 + BTN_STEP * 2, func() -> void: _set_view(View.CONTROLS))
	_street_btn = _make_pause_btn("street", BTN_Y0_6 + BTN_STEP_6 * 3, func() -> void:
		if _activity_in_progress:
			_ask(&"street", LeaveConfirm.TITLE, LeaveConfirm.BODY, "Leave")
		else:
			_leave_to_street_now())
	var to_title := _make_pause_btn("title", BTN_Y0 + BTN_STEP * 3, func() -> void:
		_ask(&"title", "Back to title?", "Leave this game and go to the title screen?", "Back to Title"))
	var quit := _make_pause_btn("quitdesk", BTN_Y0 + BTN_STEP * 4, func() -> void:
		_ask(&"quit", "Quit to desktop?", "Close the game? Unsaved progress will be lost.", "Quit"))

	_all_main_items = [_resume_btn, settings, controls, _street_btn, to_title, quit]
	for b: TextureButton in _all_main_items:
		_vbox.add_child(b)
	_first_focus.append(_resume_btn)

	_cursor_pog = TextureRect.new()
	_cursor_pog.texture = load(PAUSE_DIR + "focus_cursor_pog.png") as Texture2D
	_cursor_pog.stretch_mode = TextureRect.STRETCH_KEEP
	_cursor_pog.position = Vector2(679, 349)
	_cursor_pog.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(_cursor_pog)

	_hint = Label.new()
	_hint.text = "press Esc to resume"
	_hint.position = Vector2(666, 832)
	_hint.size = Vector2(588, 40)
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hint.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hint.add_theme_font_override("font", KantoTheme.font_ui_semibold())
	_hint.add_theme_font_size_override("font_size", 30)
	_hint.add_theme_color_override("font_color", Color("3a476e"))
	_hint.add_theme_constant_override("outline_size", 0)
	_hint.add_theme_constant_override("shadow_offset_x", 0)
	_hint.add_theme_constant_override("shadow_offset_y", 0)
	_hint.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0))
	root.add_child(_hint)

	_layout_main_buttons()
	return root


func _layout_main_buttons() -> void:
	if _vbox == null:
		return
	var show_street: bool = _activity_active
	_street_btn.visible = show_street
	var y0: int = BTN_Y0_6 if show_street else BTN_Y0
	var step: int = BTN_STEP_6 if show_street else BTN_STEP
	_vbox.position = Vector2(730, y0)
	_vbox.add_theme_constant_override("separation", step - 117)
	if _hint != null:
		_hint.position.y = 838.0 if show_street else 832.0
	var visible_items: Array[Control] = []
	var idx: int = 0
	for b: TextureButton in _all_main_items:
		if not b.visible:
			continue
		b.set_meta(&"cursor_y", y0 + step * idx + 30)
		visible_items.append(b)
		idx += 1
	_wrap(visible_items)
	_main_items = visible_items
	_cursor_base_y = float(y0 + 30)
	if _cursor_pog != null:
		_cursor_pog.position = Vector2(679.0, _cursor_base_y)


func _build_settings() -> Control:
	_settings_view = SettingsView.new()
	_settings_view.sfx.connect(_sfx)
	_settings_view.back_pressed.connect(func() -> void: _go_back(false))
	_first_focus.append(_settings_view.first_focus_control())
	return _settings_view


func _build_controls() -> Control:
	_how_view = HowToPlayView.new()
	_how_view.sfx.connect(_sfx)
	_how_view.back_pressed.connect(func() -> void: _go_back(false))
	_first_focus.append(_how_view.first_focus_control())
	return _how_view


func _first_focus_for(v: int) -> Control:
	if v == View.MAIN:
		return _resume_btn
	if v == View.SETTINGS and _settings_view != null:
		return _settings_view.first_focus_control()
	if v == View.CONTROLS and _how_view != null:
		return _how_view.first_focus_control()
	return _first_focus[v] if v >= 0 and v < _first_focus.size() else null


func _go_back(play_sound: bool = true) -> void:
	if _close_on_back or _view == View.MAIN:
		close(play_sound)
	else:
		_set_view(View.MAIN, play_sound)


func _set_view(v: int, sound: bool = true) -> void:
	var from: int = _view
	_view = v
	if visible and _tw != null and _tw.is_valid():
		_tw.kill()
		if _dim != null:
			_dim.modulate.a = 1.0
	for i: int in range(_views.size()):
		_views[i].visible = i == v
		if i == v:
			_views[i].modulate.a = 1.0
			_views[i].scale = Vector2.ONE
	if sound and v != View.MAIN:
		_sfx(&"ui_page")
	elif sound:
		_sfx(&"ui_cancel")
	if visible:
		var target: Control = _main_items[from] if v == View.MAIN and from != View.MAIN else _first_focus_for(v)
		if target != null and target.focus_mode != Control.FOCUS_NONE:
			target.grab_focus.call_deferred()
	if v == View.SETTINGS and _settings_view != null:
		_settings_view.sync_from_settings()
	if v == View.CONTROLS and _how_view != null:
		_how_view.sync_progress()


func _ask(action: StringName, title: String, body: String, confirm_text: String) -> void:
	_pending = action
	_quit_dialog.open_dialog(title, body, confirm_text, "Back")


func _on_quit_confirmed() -> void:
	if _pending == &"street":
		_leave_to_street_now()
		return
	UiSettings.save()
	if _pending == &"title":
		_go_to_title()
	else:
		get_tree().quit()


func _leave_to_street_now() -> void:
	Engine.time_scale = 1.0
	hide()
	get_tree().paused = false
	leave_to_street_requested.emit()


## Leaves the game for the title screen. Unpauses first, because the loading screen must run.
func _go_to_title() -> void:
	var tree: SceneTree = get_tree()
	Engine.time_scale = 1.0  # never carry a slow-motion dip back to the title
	HubTime.speed = 1.0
	SoundBank.stop_music(0.5)
	hide()
	tree.paused = false
	ScreenFlow.change_scene(tree, TITLE_PATH)


func is_open() -> bool:
	return visible


func open(initial_view: int = View.MAIN, activity_active: bool = false, round_in_progress: bool = false) -> void:
	z_index = 1000
	remove_meta(&"closing")
	_activity_active = activity_active
	_activity_in_progress = round_in_progress
	_close_on_back = initial_view != View.MAIN
	if _tw != null:
		_tw.kill()
	for v: Control in _views:
		v.modulate.a = 1.0
		v.scale = Vector2.ONE
	_layout_main_buttons()
	_set_view(initial_view, false)
	show()
	get_tree().paused = true
	_sfx(&"ui_open")
	_dim.modulate.a = 0.0
	var active_v: Control = _views[_view]
	var reduced: bool = PanelAnim.reduced_motion()
	active_v.modulate.a = 0.0
	active_v.pivot_offset = get_viewport_rect().size * 0.5
	active_v.scale = Vector2.ONE if reduced else Vector2(PanelAnim.FROM_SCALE, PanelAnim.FROM_SCALE)
	if _tw != null:
		_tw.kill()
	_tw = create_tween().set_parallel(true)
	_tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	_tw.set_ignore_time_scale(true)
	_tw.tween_property(_dim, "modulate:a", 1.0, PanelAnim.REDUCED_TIME if reduced else 0.15)
	_tw.tween_property(active_v, "modulate:a", 1.0, PanelAnim.REDUCED_TIME if reduced else 0.12)
	if not reduced:
		_tw.tween_property(active_v, "scale", Vector2.ONE, PanelAnim.IN_TIME).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	var focus_target: Control = _first_focus_for(initial_view)
	if focus_target != null and focus_target.focus_mode != Control.FOCUS_NONE:
		focus_target.grab_focus()


func open_settings() -> void:
	open(View.SETTINGS)


func close(play_sound: bool = true) -> void:
	if has_meta(&"closing") or not visible:
		return
	set_meta(&"closing", true)
	if _settings_view != null:
		_settings_view.flush_save()
	if play_sound:
		_sfx(&"ui_close")
	var active_v: Control = _views[_view]
	var reduced: bool = PanelAnim.reduced_motion()
	var out_dur: float = PanelAnim.REDUCED_TIME if reduced else PanelAnim.OUT_TIME
	if _tw != null:
		_tw.kill()
	_tw = create_tween().set_parallel(true)  # this node always processes, so it plays while the game is paused
	_tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	_tw.set_ignore_time_scale(true)
	_tw.tween_property(_dim, "modulate:a", 0.0, out_dur)
	_tw.tween_property(active_v, "modulate:a", 0.0, out_dur)
	if not reduced:
		_tw.tween_property(active_v, "scale", Vector2(PanelAnim.OUT_SCALE, PanelAnim.OUT_SCALE), out_dur).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	_tw.chain().tween_callback(func() -> void:
		remove_meta(&"closing")
		hide()
		get_tree().paused = false
		active_v.modulate.a = 1.0
		active_v.scale = Vector2.ONE)


func _unhandled_input(event: InputEvent) -> void:
	if visible and not _quit_dialog.visible and event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		if _view == View.CONTROLS and _how_view != null and _how_view.is_closing():
			return
		_go_back(true)
