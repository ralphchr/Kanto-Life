extends Control
## Pause overlay. Pauses the whole tree; this node keeps running (PROCESS_MODE_ALWAYS).

@onready var _controls_text: Control = %ControlsText
@onready var _resume_btn: Button = %ResumeBtn


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	KantoTheme.apply(self)
	hide()
	(%ResumeBtn as Button).icon = PixelIcons.icon("right", 2)
	(%QuitBtn as Button).icon = PixelIcons.icon("left", 2)
	var keys: VBoxContainer = %Keys
	for pair: Array in [["WASD", "move"], ["E", "interact"], ["Esc", "pause / close"]]:
		var row: HBoxContainer = HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		row.add_child(PixelIcons.key_cap(String(pair[0])))
		var l: Label = Label.new()
		l.text = String(pair[1])
		row.add_child(l)
		keys.add_child(row)
	_resume_btn.pressed.connect(close)  # close() plays its own sound
	(%ControlsBtn as Button).pressed.connect(func() -> void:
		SoundBank.play_sfx(&"ui_click", self)
		_controls_text.visible = not _controls_text.visible)
	(%QuitBtn as Button).pressed.connect(func() -> void:
		SoundBank.play_sfx(&"ui_click", self)
		get_tree().quit())
	for b: Button in [_resume_btn, %ControlsBtn, %QuitBtn]:
		b.mouse_entered.connect(func() -> void: SoundBank.play_sfx(&"ui_hover", self))


func is_open() -> bool:
	return visible


func open() -> void:
	_controls_text.hide()
	show()
	get_tree().paused = true
	_resume_btn.grab_focus()
	SoundBank.play_sfx(&"ui_open", self)


func close() -> void:
	hide()
	get_tree().paused = false
	SoundBank.play_sfx(&"ui_close", self)


# Only runs while open; when closed, hub.gd (not paused) decides whether Esc opens us.
func _unhandled_input(event: InputEvent) -> void:
	if visible and event.is_action_pressed("ui_cancel"):
		close()
		get_viewport().set_input_as_handled()
