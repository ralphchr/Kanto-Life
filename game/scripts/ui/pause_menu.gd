extends Control
## Pause overlay. Pauses the whole tree; this node keeps running (PROCESS_MODE_ALWAYS).
## Views inside one panel: Main (Resume, Settings, Controls, Quit), Settings (4 volume sliders + "Show controls"),
## Controls. Esc goes back one view, then closes. Quit asks first. Settings live in user://settings.cfg (UiSettings).

enum View { MAIN, SETTINGS, CONTROLS }

const SLIDERS: Array = SettingsView.SLIDERS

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
var _settings_view: SettingsView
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
	for i: int in range(_views.size()):
		if i == View.SETTINGS:
			add_child(_views[i])
		else:
			_box.add_child(_views[i])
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
	_settings_view = SettingsView.new()
	_settings_view.sfx.connect(_sfx)
	_settings_view.back_pressed.connect(func() -> void: _set_view(View.MAIN))
	_first_focus.append(_settings_view.first_focus_control())
	return _settings_view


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


func _set_view(v: int, sound: bool = true) -> void:
	var from: int = _view
	_view = v
	for i: int in range(_views.size()):
		_views[i].visible = i == v
	_panel.visible = (v != View.SETTINGS)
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
	if v == View.SETTINGS and _settings_view != null:
		_settings_view.sync_from_settings()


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
	if _settings_view != null:
		_settings_view.flush_save()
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
