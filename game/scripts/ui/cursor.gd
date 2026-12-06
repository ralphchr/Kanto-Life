extends Node

const DIR := "res://ui/cursors/"
var hot: Dictionary = {}
var tag := "3x"
var held := false
var busy := false
var busy_frame := 0
var busy_timer := 0.0


func _ready() -> void:
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(DIR + "cursors.json"))
	if parsed is Dictionary:
		hot = parsed
	get_window().size_changed.connect(_pick_size)
	_pick_size()
	get_tree().node_added.connect(_on_node_added)
	_apply_pointing_hand_recursive(get_tree().root)


func _apply_pointing_hand_recursive(node: Node) -> void:
	_on_node_added(node)
	for child: Node in node.get_children():
		_apply_pointing_hand_recursive(child)


func _on_node_added(node: Node) -> void:
	if node is BaseButton or node is Slider:
		var ctrl := node as Control
		if ctrl.mouse_default_cursor_shape == Control.CURSOR_ARROW:
			ctrl.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND


func _pick_size() -> void:
	var h := DisplayServer.window_get_size().y
	tag = "2x" if h < 900 else ("3x" if h < 1400 else "4x")
	_apply()


func _set_cursor(cursor_name: String, shape: Input.CursorShape) -> void:
	if not hot.has(cursor_name):
		return
	var hs: Array = hot[cursor_name][tag]["hotspot"]
	Input.set_custom_mouse_cursor(load(DIR + tag + "/" + cursor_name + ".png"), shape, Vector2(hs[0], hs[1]))


func _apply() -> void:
	_set_cursor("cursor_arrow_press" if held else "cursor_arrow", Input.CURSOR_ARROW)
	_set_cursor("cursor_hand_press" if held else "cursor_hand", Input.CURSOR_POINTING_HAND)
	_set_cursor("cursor_busy_%d" % busy_frame, Input.CURSOR_BUSY)


func _input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		held = event.pressed
		_apply()


func set_busy(on: bool) -> void:
	busy = on
	Input.set_default_cursor_shape(Input.CURSOR_BUSY if on else Input.CURSOR_ARROW)


func _process(delta: float) -> void:
	if not busy:
		return
	busy_timer += delta
	if busy_timer >= 0.09:
		busy_timer = 0.0
		busy_frame = (busy_frame + 1) % 6
		_set_cursor("cursor_busy_%d" % busy_frame, Input.CURSOR_BUSY)
