extends Control
## Controller for the existing view. C++ owns money, rewards and board contents.

signal closed
signal progress_changed(summary: Dictionary)
signal draw_finished(result: Dictionary)

## 0 = a different board every game; set a number only for a repeatable test board.
@export var seed: int = 0

@onready var _view: Control = $BunotView
var _game_state: Object
var _input_blocker: Control
var _session: RefCounted
var _busy: bool = false
var _closing: bool = false
var _show_board_after_card: bool = false


func set_game_state(gs: Object) -> void:
	_game_state = gs
	if is_node_ready():
		_setup_session()


func _ready() -> void:
	# F6 can run this scene alone; the hub supplies its shared state on entry.
	if _game_state == null:
		_game_state = ClassDB.instantiate(&"KantoGameState")
	_view.connect("slot_pressed", _on_slot_pressed)
	_view.connect("again_pressed", _on_again_pressed)
	_view.connect("leave_pressed", _on_leave_pressed)
	_view.connect("help_pressed", _on_help_pressed)
	_input_blocker = Control.new()
	_input_blocker.set_anchors_preset(Control.PRESET_FULL_RECT)
	_input_blocker.mouse_filter = Control.MOUSE_FILTER_STOP
	_input_blocker.visible = false
	add_child(_input_blocker)
	_setup_session()
	if TutorialTexts.has_game(&"bunot") and not UiSettings.tutorial_seen(&"bunot"):
		TutorialOverlay.open_for(self, &"bunot")


func _set_busy(value: bool) -> void:
	_busy = value
	_input_blocker.visible = value


func _setup_session() -> void:
	if _game_state == null or not ClassDB.class_exists(&"BunotSession"):
		_view.call("show_error", "Bunot-Bunot extension unavailable.")
		return
	_session = ClassDB.instantiate(&"BunotSession") as RefCounted
	_session.call("setup", _game_state, seed if seed != 0 else randi())
	_refresh_view()


func _refresh_view() -> void:
	_view.call("set_pesos", int(_game_state.call("get_pesos")))
	_view.call("set_slots", _session.call("get_removed_slots"))
	_view.call("set_prize_list", _session.call("get_prize_list"))


func _on_slot_pressed(index: int) -> void:
	if _busy or _closing or _session == null:
		return
	var result: Dictionary = _session.call("draw", index)
	if not bool(result["ok"]):
		_view.call("show_error", String(result["reason"]))
		draw_finished.emit(result)
		return
	_set_busy(true)
	progress_changed.emit(_game_state.call("get_hud_summary"))
	await _view.call("play_reveal", index, int(result["number"]),
		StringName(result["prize_id"]), String(result["prize_name"]))
	_show_board_after_card = bool(result["new_board"])
	_refresh_view()
	_set_busy(false)
	draw_finished.emit(result)


func _on_again_pressed() -> void:
	if _busy or _closing:
		return
	# Keep the thirtieth prize visible until the player dismisses its card.
	if _show_board_after_card:
		_show_board_after_card = false
		_set_busy(true)
		await _view.call("show_new_board")
		_refresh_view()
		_set_busy(false)


func is_round_in_progress() -> bool:
	return false


func leave_immediately() -> void:
	if _closing:
		return
	_closing = true
	closed.emit()
	if get_tree().current_scene == self:
		get_tree().quit()


func _on_leave_pressed() -> void:
	if _busy or _closing:
		return
	leave_immediately()


func _on_help_pressed() -> void:
	if _busy or _closing:
		return
	if not TutorialTexts.has_game(&"bunot"):
		return
	if not get_tree().get_nodes_in_group(TutorialOverlay.GROUP).is_empty():
		return
	TutorialOverlay.open_for(self, &"bunot")


