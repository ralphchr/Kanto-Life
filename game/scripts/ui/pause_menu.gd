extends Control
## Pause overlay. Pauses the whole tree; this node keeps running (PROCESS_MODE_ALWAYS).

@onready var _controls_text: Label = %ControlsText
@onready var _resume_btn: Button = %ResumeBtn


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	KantoTheme.apply(self)
	hide()
	_resume_btn.pressed.connect(close)
	(%ControlsBtn as Button).pressed.connect(func() -> void: _controls_text.visible = not _controls_text.visible)
	(%QuitBtn as Button).pressed.connect(func() -> void: get_tree().quit())


func is_open() -> bool:
	return visible


func open() -> void:
	_controls_text.hide()
	show()
	get_tree().paused = true
	_resume_btn.grab_focus()


func close() -> void:
	hide()
	get_tree().paused = false


# Only runs while open; when closed, hub.gd (not paused) decides whether Esc opens us.
func _unhandled_input(event: InputEvent) -> void:
	if visible and event.is_action_pressed("ui_cancel"):
		close()
		get_viewport().set_input_as_handled()
