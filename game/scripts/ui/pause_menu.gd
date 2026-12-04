extends Control
## Pause overlay. Pauses the whole tree; this node keeps running (PROCESS_MODE_ALWAYS).
## Views inside one panel: Main (Resume, Settings, Controls, Quit), Settings (4 volume sliders + "Show controls"),
## Controls. Esc goes back one view, then closes. Quit asks first. Settings live in user://settings.cfg (UiSettings).

enum View { MAIN, SETTINGS, CONTROLS }

const SLIDERS: Array = [
	[&"master", "Master"], [&"music", "Music"], [&"sfx", "SFX"], [&"ambient", "Ambient"],
]

@onready var _dim: ColorRect = %Dim
@onready var _panel: PanelContainer = %Panel
@onready var _box: VBoxContainer = %Box

var _views: Array[Control] = []
var _view: int = View.MAIN
var _title: Label
var _first_focus: Array[Control] = []
var _main_items: Array[Control] = []
var _resume_btn: KitMenuButton
var _quit_dialog: KitDialog
var _value_labels: Dictionary = {}
var _sliders: Dictionary = {}
var _toggle: KitToggle
var _save_pending: bool = false
var _tw: Tween


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	KitTheme.apply(self)
	hide()
	UiSettings.load_and_apply()
	var bar: PanelContainer = PanelContainer.new()
	bar.theme_type_variation = &"Banner"
	_title = Label.new()
	_title.theme_type_variation = &"OnBar"
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	bar.add_child(_title)
	_box.add_child(bar)
	_views = [_build_main(), _build_settings(), _build_controls()]
	for v: Control in _views:
		_box.add_child(v)
	_quit_dialog = KitDialog.new()
	_quit_dialog.sfx.connect(_sfx)
	_quit_dialog.confirmed.connect(_on_quit_confirmed)
	_quit_dialog.closed.connect(func() -> void:
		if visible and _view == View.MAIN:
			_first_focus[View.MAIN].grab_focus())
	add_child(_quit_dialog)
	_set_view(View.MAIN, false)


func _sfx(id: StringName) -> void:
	SoundBank.play_sfx(id, self)


func _btn(text: String, tone: StringName, icon: String, on_press: Callable) -> KitMenuButton:
	var b: KitMenuButton = KitMenuButton.new()
	b.text = text
	b.tone = tone
	b.icon_name = icon
	b.custom_minimum_size = Vector2(360, 52)
	b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	b.sfx.connect(_sfx)
	b.pressed.connect(on_press)
	b.mouse_entered.connect(func() -> void:
		if not b.disabled:
			b.grab_focus())
	return b


## Up from the first control lands on the last and down from the last lands on the first.
func _wrap(items: Array[Control]) -> void:
	for i: int in range(items.size()):
		var prev: Control = items[(i - 1 + items.size()) % items.size()]
		var next: Control = items[(i + 1) % items.size()]
		items[i].focus_neighbor_top = items[i].get_path_to(prev)
		items[i].focus_neighbor_bottom = items[i].get_path_to(next)


func _build_main() -> Control:
	var v: VBoxContainer = VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	_resume_btn = _btn("Resume", &"orange", "resume", close)
	var settings: KitMenuButton = _btn("Settings", &"teal", "settings", func() -> void: _set_view(View.SETTINGS))
	var controls: KitMenuButton = _btn("Controls", &"teal", "controls", func() -> void: _set_view(View.CONTROLS))
	var quit: KitMenuButton = _btn("Quit", &"dark", "quit", func() -> void:
		_quit_dialog.open_dialog("Quit?", "Leave the game? Unsaved progress will be lost.", "Quit", "Back"))
	var items: Array[Control] = [_resume_btn, settings, controls, quit]
	for b: Control in items:
		v.add_child(b)
	_wrap(items)
	_main_items = items
	_first_focus.append(_resume_btn)
	return v


func _build_settings() -> Control:
	var v: VBoxContainer = VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	var items: Array[Control] = []
	for pair: Array in SLIDERS:
		var key: StringName = pair[0]
		var row: HBoxContainer = HBoxContainer.new()
		row.add_theme_constant_override("separation", 12)
		var name_label: Label = Label.new()
		name_label.text = String(pair[1])
		name_label.custom_minimum_size = Vector2(96, 0)
		row.add_child(name_label)
		var s: KitSlider = KitSlider.new()
		s.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		s.custom_minimum_size = Vector2(200, 36)
		s.value = UiSettings.get_volume(key)
		s.sfx.connect(_sfx)
		s.value_changed.connect(func(x: float) -> void: _on_slider(key, x))
		s.drag_ended.connect(func(_changed: bool) -> void:
			_save_now()
			if key == &"sfx":
				_sfx(&"ui_click"))
		row.add_child(s)
		var pct: Label = Label.new()
		pct.custom_minimum_size = Vector2(56, 0)
		pct.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		pct.text = "%d%%" % roundi(s.value * 100.0)
		row.add_child(pct)
		_value_labels[key] = pct
		_sliders[key] = s
		v.add_child(row)
		items.append(s)
	_toggle = KitToggle.new()
	_toggle.label = "Show controls"
	_toggle.button_pressed = UiSettings.show_controls
	_toggle.sfx.connect(_sfx)
	_toggle.toggled.connect(func(on: bool) -> void:
		UiSettings.show_controls = on
		_save_now())
	v.add_child(_toggle)
	items.append(_toggle)
	var gap: Control = Control.new()
	gap.custom_minimum_size = Vector2(0, 4)
	v.add_child(gap)
	var back: KitMenuButton = _btn("Back", &"teal", "left", func() -> void: _set_view(View.MAIN))
	v.add_child(back)
	items.append(back)
	_wrap(items)
	_first_focus.append(items[0])
	return v


func _build_controls() -> Control:
	var v: VBoxContainer = VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	var help: KitControlsHelp = KitControlsHelp.new()
	help.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_child(help)
	var back: KitMenuButton = _btn("Back", &"teal", "left", func() -> void: _set_view(View.MAIN))
	v.add_child(back)
	var items: Array[Control] = [back]
	_wrap(items)
	_first_focus.append(back)
	return v


func _on_slider(key: StringName, v: float) -> void:
	UiSettings.set_volume(key, v)
	(_value_labels[key] as Label).text = "%d%%" % roundi(v * 100.0)
	_queue_save()


func _queue_save() -> void:
	if _save_pending:
		return
	_save_pending = true
	await get_tree().create_timer(0.5, true).timeout
	_save_now()


func _save_now() -> void:
	_save_pending = false
	UiSettings.save()


func _exit_tree() -> void:
	if _save_pending:
		UiSettings.save()


func _set_view(v: int, sound: bool = true) -> void:
	var from: int = _view
	_view = v
	for i: int in range(_views.size()):
		_views[i].visible = i == v
	_title.text = ["PAUSED", "SETTINGS", "CONTROLS"][v]
	_panel.reset_size()
	if sound and v != View.MAIN:
		_sfx(&"ui_page")
	elif sound:
		_sfx(&"ui_cancel")
	if visible:
		# coming back to the main list, focus lands on the button that opened the view
		var target: Control = _main_items[from] if v == View.MAIN and from != View.MAIN else _first_focus[v]
		target.grab_focus.call_deferred()
	if v == View.SETTINGS:  # re-read, in case the file was loaded after the sliders were built
		for pair: Array in SLIDERS:
			(_sliders[pair[0]] as KitSlider).set_value_no_signal(UiSettings.get_volume(pair[0]))
			(_value_labels[pair[0]] as Label).text = "%d%%" % roundi(UiSettings.get_volume(pair[0]) * 100.0)
		_toggle.set_pressed_no_signal(UiSettings.show_controls)


func _on_quit_confirmed() -> void:
	UiSettings.save()
	get_tree().quit()


func is_open() -> bool:
	return visible


func open(initial_view: int = View.MAIN) -> void:
	_set_view(initial_view, false)
	show()
	get_tree().paused = true
	_sfx(&"ui_open")
	_dim.modulate.a = 0.0
	_panel.modulate.a = 0.0
	_panel.pivot_offset = _panel.size * 0.5
	_panel.scale = Vector2(0.9, 0.9)
	if _tw != null:
		_tw.kill()
	_tw = create_tween().set_parallel(true)
	_tw.tween_property(_dim, "modulate:a", 1.0, 0.15)
	_tw.tween_property(_panel, "modulate:a", 1.0, 0.12)
	_tw.tween_property(_panel, "scale", Vector2.ONE, 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	(_resume_btn if initial_view == View.MAIN else _first_focus[initial_view]).grab_focus()


func open_settings() -> void:
	open(View.SETTINGS)


func close() -> void:
	if _save_pending:
		_save_now()
	hide()
	get_tree().paused = false
	_sfx(&"ui_close")


# Only runs while open; when closed, hub.gd (not paused) decides whether Esc opens us.
# Esc inside Settings or Controls goes back to the main list first.
func _unhandled_input(event: InputEvent) -> void:
	if visible and not _quit_dialog.visible and event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		if _view != View.MAIN:
			_set_view(View.MAIN)
		else:
			close()
