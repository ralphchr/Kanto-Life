extends Control
## Store UI controller. The hub supplies a persistent C++ StoreSession.
signal closed

const VIEW_SCENE: PackedScene = preload("res://scenes/store/store_view.tscn")
var _session: Object = null
var _view: Control = null
var _pila_names: Array[String] = []
var _prev_pila_variants: Array[int] = []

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

func _refresh_all(did_cut: bool = false) -> void:
	if _session == null or _view == null:
		return
	_session.call("sync_day")
	_view.set_pesos(int(_session.call("get_pesos")))
	_view.set_items(_session.call("get_visible_items"))
	_view.set_cart(_session.call("get_cart_lines"), int(_session.call("get_cart_total")))
	_view.set_pila(_sync_pila_names(_session.call("get_pila"), did_cut))


func _sync_pila_names(raw_pila: Array, did_cut: bool) -> Array:
	var cur_variants: Array[int] = []
	for entry: Variant in raw_pila:
		var v: int = int(entry.get("variant", 0)) if entry is Dictionary else int(entry)
		cur_variants.append(v)
	if did_cut:
		if not _prev_pila_variants.is_empty() and cur_variants.size() == _prev_pila_variants.size() and not _pila_names.is_empty():
			_pila_names.pop_front()
		_pila_names.push_front(NamePool.pick_one(_pila_names))
	else:
		if not _prev_pila_variants.is_empty() and cur_variants.size() < _prev_pila_variants.size():
			while _pila_names.size() > cur_variants.size():
				_pila_names.pop_front()
		elif not _prev_pila_variants.is_empty() and cur_variants.size() == _prev_pila_variants.size() and cur_variants != _prev_pila_variants:
			if not _pila_names.is_empty():
				_pila_names.pop_front()
			_pila_names.append(NamePool.pick_one(_pila_names))
	while _pila_names.size() > cur_variants.size():
		_pila_names.pop_back()
	while _pila_names.size() < cur_variants.size():
		_pila_names.append(NamePool.pick_one(_pila_names))
	_prev_pila_variants = cur_variants
	var enriched: Array = []
	for i: int in range(cur_variants.size()):
		enriched.append({"variant": cur_variants[i], "name": _pila_names[i]})
	return enriched


## The pila moves while you shop: kids arrive (some singit), get served, and buy from the same stock.
func _process(delta: float) -> void:
	if _session == null or _view == null:
		return
	var pila: Dictionary = _session.call("step_pila", delta)
	if not bool(pila.get("changed", false)):
		return
	var did_cut: bool = bool(pila.get("cut", false))
	_refresh_all(did_cut)
	if did_cut and not _pila_names.is_empty():
		_view.show_bubble(0, "%s: Singit ako ha!" % _pila_names[0])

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
