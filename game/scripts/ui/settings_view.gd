class_name SettingsView
extends VBoxContainer
## Reusable Settings panel content shared by the Pause Menu and Title Screen.
## Manages Audio sliders, Display & Graphics toggles/quality, Show Controls, and Reset Defaults.

signal sfx(id: StringName)
signal back_pressed

const SLIDERS: Array = [
	[&"master", "Master"], [&"music", "Music"], [&"sfx", "SFX"], [&"ambient", "Ambient"],
]

var _value_labels: Dictionary = {}
var _sliders: Dictionary = {}
var _quality_btn: KitMenuButton
var _fullscreen_toggle: KitToggle
var _vsync_toggle: KitToggle
var _shadows_toggle: KitToggle
var _shake_toggle: KitToggle
var _controls_toggle: KitToggle
var _back_btn: KitMenuButton
var _focus_items: Array[Control] = []
var _save_pending: bool = false


func _init() -> void:
	add_theme_constant_override("separation", 14)


func _ready() -> void:
	var cols: HBoxContainer = HBoxContainer.new()
	cols.add_theme_constant_override("separation", 28)
	add_child(cols)

	# Left column: Audio
	var audio_col: VBoxContainer = VBoxContainer.new()
	audio_col.add_theme_constant_override("separation", 8)
	audio_col.custom_minimum_size = Vector2(330, 0)
	cols.add_child(audio_col)

	var audio_head: Label = Label.new()
	audio_head.text = "Audio"
	audio_head.theme_type_variation = &"Heading"
	audio_col.add_child(audio_head)

	for pair: Array in SLIDERS:
		var key: StringName = pair[0]
		var row: HBoxContainer = HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		var name_label: Label = Label.new()
		name_label.text = String(pair[1])
		name_label.custom_minimum_size = Vector2(88, 0)
		row.add_child(name_label)

		var s: KitSlider = KitSlider.new()
		s.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		s.custom_minimum_size = Vector2(160, 34)
		s.value = UiSettings.get_volume(key)
		s.sfx.connect(func(id: StringName) -> void: sfx.emit(id))
		s.value_changed.connect(func(x: float) -> void: _on_slider(key, x))
		s.drag_ended.connect(func(_changed: bool) -> void:
			flush_save()
			if key == &"sfx":
				sfx.emit(&"ui_click"))
		row.add_child(s)

		var pct: Label = Label.new()
		pct.custom_minimum_size = Vector2(52, 0)
		pct.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		pct.text = "%d%%" % roundi(s.value * 100.0)
		row.add_child(pct)

		_value_labels[key] = pct
		_sliders[key] = s
		audio_col.add_child(row)
		_focus_items.append(s)

	# Right column: Display & Graphics
	var gfx_col: VBoxContainer = VBoxContainer.new()
	gfx_col.add_theme_constant_override("separation", 8)
	gfx_col.custom_minimum_size = Vector2(300, 0)
	cols.add_child(gfx_col)

	var gfx_head: Label = Label.new()
	gfx_head.text = "Display & Graphics"
	gfx_head.theme_type_variation = &"Heading"
	gfx_col.add_child(gfx_head)

	var q_row: HBoxContainer = HBoxContainer.new()
	q_row.add_theme_constant_override("separation", 12)
	var q_label: Label = Label.new()
	q_label.text = "Quality"
	q_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	q_row.add_child(q_label)

	_quality_btn = KitMenuButton.new()
	_quality_btn.tone = &"teal"
	_quality_btn.custom_minimum_size = Vector2(140, 40)
	_quality_btn.sfx.connect(func(id: StringName) -> void: sfx.emit(id))
	_quality_btn.pressed.connect(_on_quality_pressed)
	q_row.add_child(_quality_btn)
	gfx_col.add_child(q_row)
	_focus_items.append(_quality_btn)

	_fullscreen_toggle = _make_toggle("Fullscreen", UiSettings.fullscreen, func(on: bool) -> void:
		UiSettings.fullscreen = on
		_apply_and_save())
	gfx_col.add_child(_fullscreen_toggle)
	_focus_items.append(_fullscreen_toggle)

	_vsync_toggle = _make_toggle("VSync", UiSettings.vsync, func(on: bool) -> void:
		UiSettings.vsync = on
		_apply_and_save())
	gfx_col.add_child(_vsync_toggle)
	_focus_items.append(_vsync_toggle)

	_shadows_toggle = _make_toggle("Shadows", UiSettings.shadows, func(on: bool) -> void:
		UiSettings.shadows = on
		_apply_and_save())
	gfx_col.add_child(_shadows_toggle)
	_focus_items.append(_shadows_toggle)

	_shake_toggle = _make_toggle("Screen shake", UiSettings.screen_shake, func(on: bool) -> void:
		UiSettings.screen_shake = on
		_apply_and_save())
	gfx_col.add_child(_shake_toggle)
	_focus_items.append(_shake_toggle)

	_controls_toggle = _make_toggle("Show controls", UiSettings.show_controls, func(on: bool) -> void:
		UiSettings.show_controls = on
		_apply_and_save())
	gfx_col.add_child(_controls_toggle)
	_focus_items.append(_controls_toggle)

	# Bottom buttons: Reset Defaults + Back
	var actions: HBoxContainer = HBoxContainer.new()
	actions.alignment = BoxContainer.ALIGNMENT_CENTER
	actions.add_theme_constant_override("separation", 16)
	add_child(actions)

	var reset_btn: KitMenuButton = KitMenuButton.new()
	reset_btn.text = "Reset Defaults"
	reset_btn.tone = &"dark"
	reset_btn.custom_minimum_size = Vector2(210, 48)
	reset_btn.sfx.connect(func(id: StringName) -> void: sfx.emit(id))
	reset_btn.pressed.connect(_on_reset_pressed)
	actions.add_child(reset_btn)
	_focus_items.append(reset_btn)

	_back_btn = KitMenuButton.new()
	_back_btn.name = "Close"
	_back_btn.text = "Back"
	_back_btn.tone = &"teal"
	_back_btn.icon_name = "left"
	_back_btn.custom_minimum_size = Vector2(210, 48)
	_back_btn.sfx.connect(func(id: StringName) -> void: sfx.emit(id))
	_back_btn.pressed.connect(func() -> void: back_pressed.emit())
	actions.add_child(_back_btn)
	_focus_items.append(_back_btn)

	_wrap(_focus_items)
	sync_from_settings()


func _make_toggle(text: String, initial: bool, on_toggled: Callable) -> KitToggle:
	var t: KitToggle = KitToggle.new()
	t.label = text
	t.button_pressed = initial
	t.sfx.connect(func(id: StringName) -> void: sfx.emit(id))
	t.toggled.connect(on_toggled)
	return t


func _wrap(items: Array[Control]) -> void:
	for i: int in range(items.size()):
		var prev: Control = items[(i - 1 + items.size()) % items.size()]
		var next: Control = items[(i + 1) % items.size()]
		items[i].focus_neighbor_top = items[i].get_path_to(prev)
		items[i].focus_neighbor_bottom = items[i].get_path_to(next)


func first_focus_control() -> Control:
	return _focus_items[0] if not _focus_items.is_empty() else self


func sync_from_settings() -> void:
	for pair: Array in SLIDERS:
		var key: StringName = pair[0]
		var val: float = UiSettings.get_volume(key)
		(_sliders[key] as KitSlider).set_value_no_signal(val)
		(_value_labels[key] as Label).text = "%d%%" % roundi(val * 100.0)
	_quality_btn.text = UiSettings.QUALITY_NAMES[UiSettings.graphics_quality]
	_fullscreen_toggle.set_pressed_no_signal(UiSettings.fullscreen)
	_vsync_toggle.set_pressed_no_signal(UiSettings.vsync)
	_shadows_toggle.set_pressed_no_signal(UiSettings.shadows)
	_shake_toggle.set_pressed_no_signal(UiSettings.screen_shake)
	_controls_toggle.set_pressed_no_signal(UiSettings.show_controls)


func _on_slider(key: StringName, v: float) -> void:
	UiSettings.set_volume(key, v)
	(_value_labels[key] as Label).text = "%d%%" % roundi(v * 100.0)
	_queue_save()


func _on_quality_pressed() -> void:
	UiSettings.graphics_quality = (UiSettings.graphics_quality + 1) % UiSettings.QUALITY_NAMES.size()
	_quality_btn.text = UiSettings.QUALITY_NAMES[UiSettings.graphics_quality]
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
