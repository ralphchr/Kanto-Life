class_name AdtLabView
extends Control
## The ADT lab: opens when A, D, T are typed in order on the title screen.
## Every button sends one operation to the C++ AdtLab class (which runs the real structures from src/adt/)
## and this screen only draws the snapshot that comes back. It keeps no data of its own.

signal sfx(id: StringName)
signal back_pressed

const BOARD_SIZE: Vector2 = Vector2(1170, 300)
const CELL: float = 64.0
const GAP: float = 12.0
const FS_VALUE: int = 28
const FS_LABEL: int = 24
## Control text: the readable font, not the pixel font (the pixel font stays on the big title only).
const FS_UI: int = 26
const INK: Color = Color("2b1d14")
const PAPER: Color = Color("f6e7c8")
const BOARD_BG: Color = Color("33231a")
const MUTED: Color = Color("b9a98a")

## id: the AdtLab kind. ops: [operation, button text, which input it reads (none, value, index)].
const KINDS: Array[Dictionary] = [
	{"id": "vector", "name": "Vector", "info": "A growing array. Index access is O(1), push_back is O(1) amortized, remove_at shifts the rest left in O(n).",
		"ops": [["push_back", "push_back", "value"], ["pop_back", "pop_back", ""], ["remove_at", "remove_at (index)", "value"], ["clear", "clear", ""]]},
	{"id": "stack", "name": "Stack", "info": "Last in, first out. push, pop and top are all O(1). The Pogs pile and the store cart undo use it.",
		"ops": [["push", "push", "value"], ["pop", "pop", ""], ["top", "top", ""], ["clear", "clear", ""]]},
	{"id": "deque", "name": "Deque", "info": "Add or remove at both ends in O(1) amortized. The store pila uses it so a kid can singit at the front.",
		"ops": [["push_front", "push_front", "value"], ["push_back", "push_back", "value"], ["pop_front", "pop_front", ""], ["pop_back", "pop_back", ""]]},
	{"id": "heap", "name": "Min-Heap", "info": "push and pop_min are O(log n), peek_min is O(1). The row shows the order pop_min() would hand values out. The event scheduler uses it.",
		"ops": [["push", "push", "value"], ["pop_min", "pop_min", ""], ["peek_min", "peek_min", ""], ["clear", "clear", ""]]},
	{"id": "hash", "name": "Hash Table", "info": "Keys hash into 16 buckets, and each bucket is a chain. put, get and remove are O(1) on average. Each key stores key x 10.",
		"ops": [["put", "put", "value"], ["get", "get", "value"], ["remove", "remove", "value"], ["clear", "clear", ""]]},
	{"id": "bst", "name": "BST", "info": "A plain binary search tree. insert and contains are O(height), and that height grows to n when keys arrive in order.",
		"ops": [["insert", "insert", "value"], ["contains", "contains", "value"], ["clear", "clear", ""]]},
	{"id": "avl", "name": "AVL Tree", "info": "A BST that rotates to stay balanced. insert and contains stay O(log n). The Pog album is one.",
		"ops": [["insert", "insert", "value"], ["contains", "contains", "value"], ["clear", "clear", ""]]},
	{"id": "dll", "name": "Circular DLL", "info": "A ring of nodes linked both ways. next, prev, insert_back and remove_current are O(1). Store shelves use it.",
		"ops": [["insert_back", "insert_back", "value"], ["next", "next", ""], ["prev", "prev", ""], ["remove_current", "remove_current", ""]]},
	{"id": "array", "name": "Fixed Array", "info": "A block of 8 slots that never grows. get and set are O(1). Out-of-range indexes are refused, not crashed on. The Patintero court grid is built on it.",
		"ops": [["set", "set", "index+value"], ["get", "get", "index"], ["clear", "fill empty", ""]]},
]

var _lab: AdtLab = AdtLab.new()
var _kind_index: int = 0
var _tabs: KitTabBar
var _info: Label
var _board: Control
var _op_row: HFlowContainer
var _index_label: Label
var _index_box: SpinBox
var _value_box: SpinBox
var _status: Label
var _back_btn: Button
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()
var _op_buttons: Array[Button] = []


func _init() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP


func _ready() -> void:
	_rng.randomize()
	var center: CenterContainer = CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var panel: PanelContainer = PanelContainer.new()
	panel.theme_type_variation = &"Dialog"
	center.add_child(panel)
	var box: VBoxContainer = VBoxContainer.new()
	box.add_theme_constant_override("separation", 12)
	panel.add_child(box)

	var banner: PanelContainer = PanelContainer.new()
	banner.theme_type_variation = &"Banner"
	var head: Label = Label.new()
	head.text = "ADT Lab"
	head.theme_type_variation = &"OnBar"
	head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	banner.add_child(head)
	box.add_child(banner)

	_tabs = KitTabBar.new()
	var names: PackedStringArray = PackedStringArray()
	for k: Dictionary in KINDS:
		names.append(k["name"])
	_tabs.set_tabs(names, 0)
	_tabs.sfx.connect(func(id: StringName) -> void: sfx.emit(id))
	_tabs.tab_changed.connect(_show_kind)
	for tab: Node in _tabs.get_children():
		_readable(tab as Button, 22)
		(tab as Button).custom_minimum_size.x = 0
	box.add_child(_tabs)

	_info = Label.new()
	_info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_info.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_info.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_info.add_theme_font_override("font", KantoTheme.font_read())
	_info.add_theme_font_size_override("font_size", FS_UI)
	_info.custom_minimum_size = Vector2(BOARD_SIZE.x, 76) # room for two lines, so the panel never resizes
	box.add_child(_info)

	var board_panel: PanelContainer = PanelContainer.new()
	board_panel.theme_type_variation = &"Dark"
	_board = Control.new()
	_board.custom_minimum_size = BOARD_SIZE
	_board.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_board.resized.connect(_board.queue_redraw)
	_board.draw.connect(_draw_board)
	board_panel.add_child(_board)
	box.add_child(board_panel)

	var inputs: HBoxContainer = HBoxContainer.new()
	inputs.add_theme_constant_override("separation", 10)
	inputs.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_child(inputs)
	_index_label = Label.new()
	_index_label.text = "Index"
	_index_box = _spin()
	_value_box = _spin()
	_value_box.value = 7
	var value_label: Label = Label.new()
	value_label.text = "Value"
	for lbl: Label in [_index_label, value_label]:
		lbl.add_theme_font_override("font", KantoTheme.font_read_bold())
		lbl.add_theme_font_size_override("font_size", FS_UI)
	for node: Control in [_index_label, _index_box, value_label, _value_box]:
		inputs.add_child(node)
	inputs.add_child(_button("Random value", func() -> void:
		_value_box.value = _rng.randi_range(1, 99)))
	inputs.add_child(_button("Reset all", func() -> void:
		_lab.reset()
		_say("Every structure is empty again.")
		_board.queue_redraw()))

	_op_row = HFlowContainer.new()
	_op_row.add_theme_constant_override("h_separation", 8)
	_op_row.add_theme_constant_override("v_separation", 8)
	_op_row.alignment = FlowContainer.ALIGNMENT_CENTER
	_op_row.custom_minimum_size = Vector2(BOARD_SIZE.x, 52)
	box.add_child(_op_row)

	_status = Label.new()
	_status.theme_type_variation = &"Hint"
	_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_status.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_status.custom_minimum_size = Vector2(BOARD_SIZE.x, 76) # two lines reserved
	box.add_child(_status)

	_back_btn = _button("Back", func() -> void:
		sfx.emit(&"ui_close")
		back_pressed.emit())
	_back_btn.custom_minimum_size = Vector2(220, 52)
	_back_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	box.add_child(_back_btn)

	_show_kind(0)


## The control that should hold keyboard focus when the lab opens.
func first_focus_control() -> Control:
	return _op_buttons[0] if not _op_buttons.is_empty() else _back_btn


func _spin() -> SpinBox:
	var s: SpinBox = SpinBox.new()
	s.min_value = 0
	s.max_value = 99
	s.step = 1
	s.custom_minimum_size = Vector2(110, 44)
	var edit: LineEdit = s.get_line_edit()
	edit.add_theme_font_override("font", KantoTheme.font_read_bold())
	edit.add_theme_font_size_override("font_size", FS_UI)
	return s


func _button(text: String, on_press: Callable) -> Button:
	var b: Button = Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(150, 46)
	_readable(b, FS_UI)
	b.pressed.connect(func() -> void:
		sfx.emit(&"ui_click")
		on_press.call())
	return b


func _readable(b: Button, size: int) -> void:
	b.add_theme_font_override("font", KantoTheme.font_read_bold())
	b.add_theme_font_size_override("font_size", size)


func _show_kind(index: int) -> void:
	_kind_index = index
	var kind: Dictionary = KINDS[index]
	_info.text = kind["info"]
	for b: Button in _op_buttons:
		b.queue_free()
	_op_buttons.clear()
	for op: Array in kind["ops"]:
		var b: Button = _button(op[1], _run.bind(op[0], op[2]))
		_op_row.add_child(b)
		_op_buttons.append(b)
	if kind["id"] == "bst" or kind["id"] == "avl":
		var seven: Button = _button("insert 1 to 7", _insert_sorted_run)
		_op_row.add_child(seven)
		_op_buttons.append(seven)
	_index_label.visible = kind["id"] == "array"
	_index_box.visible = kind["id"] == "array"
	_say("Pick an operation. The number comes from the Value box.")
	_board.queue_redraw()


func _run(op: String, reads: String) -> void:
	var kind_id: String = KINDS[_kind_index]["id"]
	var a: int = int(_value_box.value)
	var b: int = 0
	if reads == "index+value":
		a = int(_index_box.value)
		b = int(_value_box.value)
	elif reads == "index":
		a = int(_index_box.value)
	_say(_lab.apply(kind_id, op, a, b))
	_board.queue_redraw()


## Feeds 1..7 in ascending order: the BST turns into a chain, the AVL tree rotates to stay short.
func _insert_sorted_run() -> void:
	var kind_id: String = KINDS[_kind_index]["id"]
	for v: int in range(1, 8):
		_lab.apply(kind_id, "insert", v, 0)
	var snap: Dictionary = _lab.snapshot(kind_id)
	_say("Inserted 1 to 7 in order. Height is now %d (a perfect tree of 7 would be 3)." % snap["height"])
	_board.queue_redraw()


func _say(text: String) -> void:
	_status.text = text


# ---------------------------------------------------------------- drawing

func _draw_board() -> void:
	var kind_id: String = KINDS[_kind_index]["id"]
	var snap: Dictionary = _lab.snapshot(kind_id)
	_board.draw_rect(Rect2(Vector2.ZERO, _board.size), BOARD_BG)
	match kind_id:
		"bst", "avl":
			_draw_tree(snap)
		"hash":
			_draw_hash(snap)
		_:
			_draw_row(kind_id, snap["items"])


func _text(pos: Vector2, text: String, size: int, color: Color, width: float = -1.0, bold: bool = false) -> void:
	var font: Font = KantoTheme.font_read_bold() if bold else KantoTheme.font_read()
	var align: HorizontalAlignment = HORIZONTAL_ALIGNMENT_CENTER if width > 0.0 else HORIZONTAL_ALIGNMENT_LEFT
	_board.draw_string(font, pos, text, align, width, size, color)


func _box(rect: Rect2, fill: Color, label: String) -> void:
	_board.draw_rect(Rect2(rect.position + Vector2(3, 3), rect.size), Color(0, 0, 0, 0.35))
	_board.draw_rect(rect, fill)
	_board.draw_rect(rect, INK, false, 3.0)
	if label != "":
		_text(Vector2(rect.position.x, rect.position.y + rect.size.y * 0.5 + 9.0), label, FS_VALUE, INK, rect.size.x, true)


func _draw_row(kind_id: String, items: PackedInt32Array) -> void:
	var n: int = items.size()
	if n == 0:
		_text(Vector2(0, _board.size.y * 0.5), "empty", FS_VALUE, MUTED, _board.size.x)
		return
	var total: float = n * (CELL + GAP) - GAP
	var x0: float = (_board.size.x - total) * 0.5
	var y0: float = (_board.size.y - CELL) * 0.5
	for i: int in range(n):
		var x: float = x0 + i * (CELL + GAP)
		var rect: Rect2 = Rect2(x, y0, CELL, CELL)
		var empty: bool = kind_id == "array" and items[i] == -1
		var fill: Color = PAPER
		if (kind_id == "heap" or kind_id == "dll") and i == 0:
			fill = KantoTheme.GOLD
		elif kind_id == "stack" and i == n - 1:
			fill = KantoTheme.GOLD
		if empty:
			_board.draw_rect(rect, MUTED, false, 2.0)
		else:
			_box(rect, fill, str(items[i]))
		if kind_id == "vector" or kind_id == "array":
			_text(Vector2(x, y0 + CELL + 30.0), str(i), FS_LABEL, MUTED, CELL)
		if kind_id == "dll" and i < n - 1:
			_text(Vector2(x + CELL, y0 + CELL * 0.5 + 8.0), "<>", FS_LABEL, MUTED, GAP)
	var first_x: float = x0
	var last_x: float = x0 + (n - 1) * (CELL + GAP)
	match kind_id:
		"stack":
			_text(Vector2(first_x, y0 - 14.0), "bottom", FS_LABEL, MUTED, CELL)
			_text(Vector2(last_x, y0 - 14.0), "top", FS_LABEL, KantoTheme.GOLD, CELL)
		"deque":
			_text(Vector2(first_x, y0 - 14.0), "front", FS_LABEL, KantoTheme.GOLD, CELL)
			_text(Vector2(last_x, y0 - 14.0), "back", FS_LABEL, MUTED, CELL)
		"heap":
			_text(Vector2(first_x - 10.0, y0 - 14.0), "out first", FS_LABEL, KantoTheme.GOLD, CELL + 20.0)
		"dll":
			_text(Vector2(first_x - 10.0, y0 - 14.0), "current", FS_LABEL, KantoTheme.GOLD, CELL + 20.0)
			if n > 1:
				_text(Vector2(0, y0 + CELL + 62.0), "the last one links back to the first", FS_LABEL, MUTED, _board.size.x)


func _draw_hash(snap: Dictionary) -> void:
	var buckets: int = snap["buckets"]
	var slots: PackedInt32Array = snap["slots"]
	var cell_w: float = _board.size.x / buckets
	var chain_len: PackedInt32Array = PackedInt32Array()
	chain_len.resize(buckets)
	for i: int in range(buckets):
		var x: float = i * cell_w
		_board.draw_rect(Rect2(x + 3, 10, cell_w - 6, 30), Color("4a3326"))
		_text(Vector2(x, 32.0), str(i), FS_LABEL, MUTED, cell_w)
	for p: int in range(0, slots.size(), 3):
		var b: int = slots[p]
		var row: int = chain_len[b]
		chain_len[b] += 1
		_box(Rect2(b * cell_w + 5, 52.0 + row * 48.0, cell_w - 10, 40), PAPER, str(slots[p + 1]))
	if slots.is_empty():
		_text(Vector2(0, _board.size.y * 0.5 + 20.0), "empty: %d buckets, no pairs yet" % buckets, FS_VALUE, MUTED, _board.size.x)
	elif _longest(chain_len) > 1:
		_text(Vector2(0, _board.size.y - 12.0), "keys in the same bucket share a chain", FS_LABEL, MUTED, _board.size.x)


func _longest(lengths: PackedInt32Array) -> int:
	var best: int = 0
	for v: int in lengths:
		best = maxi(best, v)
	return best


func _draw_tree(snap: Dictionary) -> void:
	var slots: PackedInt32Array = snap["slots"]
	var sorted: PackedInt32Array = snap["items"]
	var n: int = sorted.size()
	if n == 0:
		_text(Vector2(0, _board.size.y * 0.5), "empty", FS_VALUE, MUTED, _board.size.x)
		return
	var height: int = snap["height"]
	var step_x: float = (_board.size.x - 80.0) / maxf(n, 1.0)
	var step_y: float = minf(66.0, (_board.size.y - 90.0) / maxf(height - 1, 1.0))
	var radius: float = minf(24.0, step_x * 0.48)
	var spots: Dictionary = {}  # slot -> Vector2
	for p: int in range(0, slots.size(), 2):
		var slot: int = slots[p]
		var depth: int = int(floor(log(float(slot)) / log(2.0)))
		var rank: int = sorted.find(slots[p + 1])
		spots[slot] = Vector2(40.0 + step_x * (rank + 0.5), 52.0 + depth * step_y)
	for slot: int in spots:
		if slot > 1 and spots.has(slot / 2):
			_board.draw_line(spots[slot], spots[slot / 2], MUTED, 3.0)
	for p: int in range(0, slots.size(), 2):
		var at: Vector2 = spots[slots[p]]
		_board.draw_circle(at + Vector2(2, 3), radius, Color(0, 0, 0, 0.35))
		_board.draw_circle(at, radius, KantoTheme.GOLD if slots[p] == 1 else PAPER)
		_board.draw_arc(at, radius, 0.0, TAU, 24, INK, 3.0)
		_text(Vector2(at.x - radius, at.y + 8.0), str(slots[p + 1]), FS_LABEL + 2, INK, radius * 2.0, true)
	_text(Vector2(16.0, 24.0), "height %d  |  %d keys" % [height, n], FS_LABEL, MUTED)
