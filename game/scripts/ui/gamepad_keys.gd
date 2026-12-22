class_name GamepadKeys
extends Node
## Plays each gamepad press as its keyboard key, so every screen needs only its keyboard rules.
## The built-in ui_* actions lose their own gamepad events here; otherwise one press would count twice.

const BUTTONS: Dictionary = {
	JOY_BUTTON_A: KEY_ENTER,
	JOY_BUTTON_B: KEY_ESCAPE,
	JOY_BUTTON_START: KEY_ESCAPE,
	JOY_BUTTON_DPAD_UP: KEY_UP,
	JOY_BUTTON_DPAD_DOWN: KEY_DOWN,
	JOY_BUTTON_DPAD_LEFT: KEY_LEFT,
	JOY_BUTTON_DPAD_RIGHT: KEY_RIGHT,
	JOY_BUTTON_LEFT_SHOULDER: KEY_Q,
	JOY_BUTTON_RIGHT_SHOULDER: KEY_E,
	JOY_BUTTON_X: KEY_I,  # bag
	JOY_BUTTON_Y: KEY_J,  # album
	JOY_BUTTON_BACK: KEY_M,  # map
	JOY_BUTTON_LEFT_STICK: KEY_H,  # how to play
}
## Left stick: the key for the negative and the positive side of each axis.
const STICK: Dictionary = {
	JOY_AXIS_LEFT_X: [KEY_LEFT, KEY_RIGHT],
	JOY_AXIS_LEFT_Y: [KEY_UP, KEY_DOWN],
}
## The stick lets go at a lower value than it presses, so a stick resting on the edge does not flicker.
const STICK_PRESS: float = 0.5
const STICK_RELEASE: float = 0.35
## A held direction repeats like a held keyboard key, so long lists and sliders do not need one press per step.
const REPEATING: Array[Key] = [KEY_UP, KEY_DOWN, KEY_LEFT, KEY_RIGHT]
const REPEAT_DELAY: float = 0.45
const REPEAT_STEP: float = 0.09

var _down: Dictionary = {}  # key -> seconds until it repeats


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS  # menus and tutorials pause the game
	for action: StringName in InputMap.get_actions():
		for event: InputEvent in InputMap.action_get_events(action):
			if event is InputEventJoypadButton or event is InputEventJoypadMotion:
				InputMap.action_erase_event(action, event)
	Input.joy_connection_changed.connect(_on_joy_connection_changed)


func _process(delta: float) -> void:
	for key: Key in REPEATING:
		if _down.has(key):
			_down[key] -= delta
			if _down[key] <= 0.0:
				_down[key] = REPEAT_STEP
				_parse(key, true, true)


func _input(event: InputEvent) -> void:
	if event is InputEventJoypadButton:
		var button: InputEventJoypadButton = event as InputEventJoypadButton
		if BUTTONS.has(button.button_index):
			_send(BUTTONS[button.button_index], button.pressed)
	elif event is InputEventJoypadMotion:
		var motion: InputEventJoypadMotion = event as InputEventJoypadMotion
		if STICK.has(motion.axis):
			var keys: Array = STICK[motion.axis]
			_push(keys[0], -motion.axis_value)
			_push(keys[1], motion.axis_value)


func _push(key: Key, amount: float) -> void:
	var held: bool = _down.has(key)
	if not held and amount >= STICK_PRESS:
		_send(key, true)
	elif held and amount < STICK_RELEASE:
		_send(key, false)


func _send(key: Key, pressed: bool) -> void:
	if pressed == _down.has(key):
		return
	if pressed:
		_down[key] = REPEAT_DELAY
	else:
		_down.erase(key)
	_parse(key, pressed, false)


func _parse(key: Key, pressed: bool, echo: bool) -> void:
	var event: InputEventKey = InputEventKey.new()
	event.keycode = key
	event.physical_keycode = key
	event.pressed = pressed
	event.echo = echo
	Input.parse_input_event(event)


## A gamepad unplugged while walking must not leave the player walking.
func _on_joy_connection_changed(_device: int, connected: bool) -> void:
	if connected:
		return
	for key: Key in _down.keys():
		_send(key, false)
