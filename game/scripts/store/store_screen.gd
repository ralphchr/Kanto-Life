extends Control
## Store UI controller. The hub supplies a persistent C++ StoreSession.
signal closed

const VIEW_SCENE: PackedScene = preload("res://scenes/store/store_view.tscn")
var _session: Object = null
var _view: Control = null
var _pila_names: Dictionary = {}  # kid id -> name

func set_store_session(session: Object) -> void:
	_session = session
	if is_node_ready():
		_refresh_all()

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_view = VIEW_SCENE.instantiate() as Control
	_view.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_view)
	_view.prev_pressed.connect(_on_prev)
	_view.next_pressed.connect(_on_next)
	_view.add_pressed.connect(_on_add)
	_view.undo_pressed.connect(_on_undo)
	_view.buy_pressed.connect(_on_buy)
	_view.leave_pressed.connect(close)
	_refresh_all()
	TutorialOverlay.attach(self, &"store", 234.0, 22.0)  # "? How to use" button beside Leave
	# Keys drive the shelf here, so Enter must not press the help button again after closing it.
	for child: Node in get_children():
		if child is Button:
			(child as Button).focus_mode = Control.FOCUS_NONE

## "?" / H (left-stick click on a gamepad) presses How to use; a tutorial or pause menu pauses this away.
func _unhandled_input(event: InputEvent) -> void:
	var k: InputEventKey = event as InputEventKey
	if k != null and k.pressed and not k.echo and k.keycode in [KEY_QUESTION, KEY_SLASH, KEY_H]:
		get_viewport().set_input_as_handled()
		TutorialOverlay.open_for(self, &"store")


func _refresh_all() -> void:
	if _session == null or _view == null:
		return
	_session.call("sync_day")
	_view.set_pesos(int(_session.call("get_pesos")))
	_view.set_items(_session.call("get_visible_items"))
	_view.set_cart(_session.call("get_cart_lines"), int(_session.call("get_cart_total")))
	_view.set_pila(_named_pila(_session.call("get_pila")))


## Each kid keeps the name given on arrival, looked up by the number the C++ line gives them.
func _named_pila(line: Array) -> Array:
	var kept: Dictionary = {}
	var used: Array[String] = []
	for entry: Dictionary in line:
		var id: int = int(entry["id"])
		kept[id] = _pila_names[id] if _pila_names.has(id) else NamePool.pick_one(used)
		used.append(str(kept[id]))
		entry["name"] = kept[id]
	_pila_names = kept
	return line


## The pila moves while you shop: kids arrive (some singit), get served, and buy from the same stock.
func _process(delta: float) -> void:
	if _session == null or _view == null:
		return
	var pila: Dictionary = _session.call("step_pila", delta)
	if not bool(pila.get("changed", false)):
		return
	var did_cut: bool = bool(pila.get("cut", false))
	_refresh_all()
	if did_cut:
		var front: Dictionary = (_session.call("get_pila") as Array)[0]
		_view.show_bubble(0, "%s: Singit ako ha!" % _pila_names[int(front["id"])])

func _on_prev() -> void:
	_session.call("shelf_prev")
	_refresh_all()

func _on_next() -> void:
	_session.call("shelf_next")
	_refresh_all()

func _on_add(id: StringName) -> void:
	var error_text: String = str(_session.call("add_to_cart", str(id)))
	if not error_text.is_empty():
		_view.show_error(error_text)
		if error_text == "Sold out.":
			_view.show_sold_out(id)
	else:
		_view.clear_message()
		_view.show_pickup(id)
	_refresh_all()

func _on_undo() -> void:
	if not bool(_session.call("undo_last")):
		_view.show_error("Cart is empty.")
	_refresh_all()

func _on_buy() -> void:
	var error_text: String = str(_session.call("checkout"))
	if not error_text.is_empty():
		_view.show_error(error_text)
	else:
		var pack_names: Array = _session.call("get_last_pack_names")
		if not pack_names.is_empty():
			_view.show_error("Blind pack: " + ", ".join(pack_names) + "!")
		else:
			_view.show_error("Bought! Thank you!")
	_refresh_all()

func is_round_in_progress() -> bool:
	return false


func leave_immediately() -> void:
	close()


func close() -> void:
	closed.emit()
