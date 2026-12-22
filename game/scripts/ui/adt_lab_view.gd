class_name AdtLabView
extends Control
## The ADT lab: opens when A, D, T are typed in order on the title screen.
## Left: the 9 data structures. Right, tab "In the game": where the game uses the structure, with the real C++ code
## (text comes from AdtLabCatalog). Tab "Try it": a sandbox. Every sandbox button sends one operation to the C++
## AdtLab class (which runs the real structures from src/adt/) and this screen only draws the snapshot that comes back.
## Every box has a fixed size, so nothing grows or shrinks when the entry changes.

signal sfx(id: StringName)
signal back_pressed

const LIST_W: float = 330.0
const PAGE_W: float = 1280.0
const BODY_H: float = 860.0
const TAB_H: float = 60.0
const TEXT_H: float = 340.0 # fits the longest trigger + why of the 14 catalog entries
const STACK_H: float = BODY_H - TAB_H - 8.0
const BOARD_SIZE: Vector2 = Vector2(PAGE_W - 60.0, 400) # the Dark panel around it adds padding
const CELL: float = 64.0
const GAP: float = 12.0
const FS_VALUE: int = 30
const FS_LABEL: int = 26
## Control text: the readable font, not the pixel font.
const FS_UI: int = 28
const FS_BODY: int = 30
const FS_TITLE: int = 38
const FS_TITLE_SMALL: int = 32
const FS_CODE: int = 24
const INK: Color = Color("2b1d14")
const PAPER: Color = Color("f6e7c8")
const BOARD_BG: Color = Color("33231a")
const MUTED: Color = Color("b9a98a")

# Code colours: light on the dark board colour.
const CODE_TEXT: Color = Color("f3e6c4")
const CODE_KEYWORD: Color = Color("f0884a")
const CODE_TYPE: Color = Color("62d0c8")
const CODE_NUMBER: Color = Color("f6c445")
const CODE_STRING: Color = Color("9bd9a4")
const CODE_COMMENT: Color = Color("b3a283")
const CODE_CALL: Color = Color("8fc7ff")
const CODE_KEYWORDS: PackedStringArray = ["if", "else", "for", "while", "do", "return", "const", "new", "delete", "true", "false",
	"nullptr", "static", "break", "continue", "switch", "case", "struct", "class", "template", "typename", "namespace", "using"]
const CODE_TYPES: PackedStringArray = ["int", "bool", "double", "float", "char", "void", "auto", "size_t", "unsigned", "long",
	"Stack", "Deque", "MinHeap", "Heap", "HashTable", "Bst", "AvlTree", "CircularDll", "FixedArray", "Vector", "std", "string"]

## id: the AdtLab kind. ops: [operation, button text, which input it reads (none, value, index)].
const KINDS: Array[Dictionary] = [
	{"id": "vector", "name": "Vector", "info": "A growing array. Index access is O(1), push_back is O(1) amortized, remove_at shifts the rest left in O(n).",
		"ops": [["push_back", "push_back", "value"], ["pop_back", "pop_back", ""], ["remove_at", "remove_at (index)", "value"], ["clear", "clear", ""]]},
	{"id": "stack", "name": "Stack", "info": "Last in, first out. push is O(1) amortized, pop and top are O(1). The Pogs pile and the store cart undo use it.",
		"ops": [["push", "push", "value"], ["pop", "pop", ""], ["top", "top", ""], ["clear", "clear", ""]]},
	{"id": "deque", "name": "Deque", "info": "Add or remove at both ends: pushes are O(1) amortized, pops are O(1). The store's pila is built on it so a line cutter (singit) can join at the front, but the game does not add customers yet.",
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
	{"id": "array", "name": "Fixed Array", "info": "A block of 8 slots that never grows. get and set are O(1). Out-of-range indexes are refused, not crashed on. The game uses it for the 30 Bunot-Bunot papers and the Patintero players.",
		"ops": [["set", "set", "index+value"], ["get", "get", "index"], ["clear", "fill empty", ""]]},
]

var _lab: AdtLab = AdtLab.new()
var _kind_index: int = 0
var _entry_index: int = 0
var _mono: SystemFont
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()

var _list_buttons: Array[Button] = []
var _tabs: KitTabBar
var _game_page: Control
var _try_page: Control

# "In the game" page
var _title_lbl: Label
var _file_lbl: Label
var _prev_btn: Button
var _next_btn: Button
var _count_lbl: Label
var _trigger_lbl: Label
var _why_lbl: Label
var _ops_flow: HFlowContainer
var _code: CodeEdit

# "Try it" page
var _info: Label
var _board: Control
var _op_row: HFlowContainer
var _index_label: Label
var _index_box: SpinBox
var _value_box: SpinBox
var _status: Label
var _random_btn: Button
var _reset_btn: Button
var _op_buttons: Array[Button] = []


func _init() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP


func _ready() -> void:
	_rng.randomize()
	_mono = SystemFont.new()
	_mono.font_names = PackedStringArray(["Consolas", "Menlo", "Courier New", "monospace"])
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

	var body: HBoxContainer = HBoxContainer.new()
	body.add_theme_constant_override("separation", 20)
	body.custom_minimum_size = Vector2(LIST_W + 20.0 + PAGE_W, BODY_H)
	box.add_child(body)
	body.add_child(_build_list())
	body.add_child(_build_right_side())
	_select_kind(0)
	PanelAnim.pop_in(self)


## The control that should hold keyboard focus when the lab opens.
func first_focus_control() -> Control:
	return _list_buttons[_kind_index]


# ---------------------------------------------------------------- layout

func _build_list() -> Control:
	var col: VBoxContainer = VBoxContainer.new()
	col.add_theme_constant_override("separation", 8)
	col.custom_minimum_size = Vector2(LIST_W, BODY_H)
	var group: ButtonGroup = ButtonGroup.new()
	for i: int in range(KINDS.size()):
		var b: Button = Button.new()
		b.theme_type_variation = &"Tab"
		b.text = KINDS[i]["name"]
		b.toggle_mode = true
		b.button_group = group
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.custom_minimum_size = Vector2(LIST_W, 80)
		_readable(b, FS_BODY)
		b.pressed.connect(_on_list_pressed.bind(i))
		col.add_child(b)
		_list_buttons.append(b)
	var spacer: Control = Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_child(spacer)
	var back: Button = _button("Back", func() -> void:
		sfx.emit(&"ui_close")
		back_pressed.emit())
	back.custom_minimum_size = Vector2(LIST_W, 64)
	back.focus_mode = Control.FOCUS_NONE # keyboard users leave with Escape
	col.add_child(back)
	return col


func _build_right_side() -> Control:
	var col: VBoxContainer = VBoxContainer.new()
	col.add_theme_constant_override("separation", 8)
	_tabs = KitTabBar.new()
	_tabs.set_tabs(PackedStringArray(["In the game", "Try it"]), 0)
	_tabs.custom_minimum_size = Vector2(PAGE_W, TAB_H)
	_tabs.sfx.connect(func(id: StringName) -> void: sfx.emit(id))
	_tabs.tab_changed.connect(_show_tab)
	for tab: Node in _tabs.get_children():
		_readable(tab as Button, FS_BODY)
		(tab as Button).focus_mode = Control.FOCUS_NONE # Tab key switches tabs
	col.add_child(_tabs)
	# A plain Control of fixed size: whatever happens inside a page can never resize the lab.
	var stack: Control = Control.new()
	stack.custom_minimum_size = Vector2(PAGE_W, STACK_H)
	stack.clip_contents = true
	_game_page = _build_game_page()
	_try_page = _build_try_page()
	stack.add_child(_game_page)
	stack.add_child(_try_page)
	col.add_child(stack)
	_show_tab(0)
	return col


func _label(size: int, bold: bool) -> Label:
	var lbl: Label = Label.new()
	lbl.add_theme_font_override("font", KantoTheme.font_read_bold() if bold else KantoTheme.font_read())
	lbl.add_theme_font_size_override("font_size", size)
	lbl.add_theme_color_override("font_color", INK)
	return lbl


func _wrapped(size: int, bold: bool, width: float) -> Label:
	var lbl: Label = _label(size, bold)
	lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lbl.custom_minimum_size = Vector2(width, 0)
	return lbl


func _build_game_page() -> Control:
	var page: VBoxContainer = VBoxContainer.new()
	page.set_anchors_preset(Control.PRESET_FULL_RECT)
	page.add_theme_constant_override("separation", 8)
	_title_lbl = _label(FS_TITLE, true)
	_title_lbl.custom_minimum_size = Vector2(PAGE_W, 50)
	_title_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	page.add_child(_title_lbl)
	page.add_child(_build_file_row())

	var scroll: ScrollContainer = ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(PAGE_W, TEXT_H)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var text_col: VBoxContainer = VBoxContainer.new()
	text_col.add_theme_constant_override("separation", 6)
	_trigger_lbl = _wrapped(FS_BODY, true, PAGE_W - 30.0)
	_why_lbl = _wrapped(FS_BODY, false, PAGE_W - 30.0)
	for lbl: Label in [_trigger_lbl, _why_lbl]:
		text_col.add_child(lbl)
	scroll.add_child(text_col)
	page.add_child(scroll)

	_ops_flow = HFlowContainer.new()
	_ops_flow.add_theme_constant_override("h_separation", 10)
	_ops_flow.add_theme_constant_override("v_separation", 8)
	_ops_flow.custom_minimum_size = Vector2(PAGE_W, 52) # one row of chips; measured: every entry fits one row
	page.add_child(_ops_flow)

	_code = _build_code_edit()
	page.add_child(_code)
	return page


func _build_file_row() -> Control:
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	row.custom_minimum_size = Vector2(PAGE_W, 52)
	_file_lbl = _label(FS_CODE, false)
	_file_lbl.add_theme_font_override("font", _mono)
	_file_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_file_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_file_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_prev_btn = _button("< Prev", _step_entry.bind(-1))
	_count_lbl = _label(FS_UI, true)
	_count_lbl.custom_minimum_size = Vector2(130, 0)
	_count_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_count_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_next_btn = _button("Next >", _step_entry.bind(1))
	for b: Button in [_prev_btn, _next_btn]:
		b.focus_mode = Control.FOCUS_NONE # left and right keys do this
	for node: Control in [_file_lbl, _prev_btn, _count_lbl, _next_btn]:
		row.add_child(node)
	return row


func _build_code_edit() -> CodeEdit:
	var c: CodeEdit = CodeEdit.new()
	c.editable = false
	c.context_menu_enabled = false
	c.shortcut_keys_enabled = false
	c.selecting_enabled = false
	c.focus_mode = Control.FOCUS_NONE # the mouse wheel and Page Up/Down scroll it
	c.highlight_current_line = false
	c.minimap_draw = false
	c.gutters_draw_line_numbers = false
	c.wrap_mode = TextEdit.LINE_WRAPPING_NONE # long lines scroll sideways, so no statement breaks in two
	c.custom_minimum_size = Vector2(PAGE_W, 200)
	c.size_flags_vertical = Control.SIZE_EXPAND_FILL
	# gutter 0 shows the real file line numbers (the catalog gives first_line)
	c.add_gutter(0)
	c.set_gutter_type(0, TextEdit.GUTTER_TYPE_STRING)
	c.set_gutter_width(0, 80)
	c.add_theme_font_override("font", _mono)
	c.add_theme_font_size_override("font_size", FS_CODE)
	c.add_theme_constant_override("line_spacing", 4)
	c.add_theme_color_override("font_color", CODE_TEXT)
	c.add_theme_color_override("font_readonly_color", CODE_TEXT)
	var back: StyleBoxFlat = KantoTheme.flat(BOARD_BG, INK, 3, 12)
	c.add_theme_stylebox_override("normal", back)
	c.add_theme_stylebox_override("read_only", back)
	c.syntax_highlighter = _make_highlighter()
	return c


func _make_highlighter() -> CodeHighlighter:
	var h: CodeHighlighter = CodeHighlighter.new()
	h.number_color = CODE_NUMBER
	h.symbol_color = CODE_TEXT
	h.function_color = CODE_CALL
	h.member_variable_color = CODE_TEXT
	for word: String in CODE_KEYWORDS:
		h.add_keyword_color(word, CODE_KEYWORD)
	for word: String in CODE_TYPES:
		h.add_keyword_color(word, CODE_TYPE)
	h.add_color_region("//", "", CODE_COMMENT, true)
	h.add_color_region("/*", "*/", CODE_COMMENT)
	h.add_color_region("\"", "\"", CODE_STRING)
	return h


func _build_try_page() -> Control:
	var page: VBoxContainer = VBoxContainer.new()
	page.set_anchors_preset(Control.PRESET_FULL_RECT)
	page.add_theme_constant_override("separation", 10)

	_info = _wrapped(FS_UI, false, PAGE_W)
	_info.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_info.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_info.custom_minimum_size = Vector2(PAGE_W, 120) # room for three lines
	page.add_child(_info)

	var board_panel: PanelContainer = PanelContainer.new()
	board_panel.theme_type_variation = &"Dark"
	_board = Control.new()
	_board.custom_minimum_size = BOARD_SIZE
	_board.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_board.resized.connect(_board.queue_redraw)
	_board.draw.connect(_draw_board)
	board_panel.add_child(_board)
	page.add_child(board_panel)

	var inputs: HBoxContainer = HBoxContainer.new()
	inputs.add_theme_constant_override("separation", 10)
	inputs.alignment = BoxContainer.ALIGNMENT_CENTER
	page.add_child(inputs)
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
	_random_btn = _button("Random value", func() -> void:
		_value_box.value = _rng.randi_range(1, 99))
	_reset_btn = _button("Reset all", func() -> void:
		_lab.reset()
		_say("Every structure is empty again.")
		_board.queue_redraw())
	for node: Control in [_index_label, _index_box, value_label, _value_box, _random_btn, _reset_btn]:
		inputs.add_child(node)

	_op_row = HFlowContainer.new()
	_op_row.add_theme_constant_override("h_separation", 8)
	_op_row.add_theme_constant_override("v_separation", 8)
	_op_row.alignment = FlowContainer.ALIGNMENT_CENTER
	_op_row.custom_minimum_size = Vector2(PAGE_W, 60)
	page.add_child(_op_row)

	_status = Label.new()
	_status.theme_type_variation = &"Hint"
	_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_status.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_status.custom_minimum_size = Vector2(PAGE_W, 90) # two lines reserved
	page.add_child(_status)
	return page


func _spin() -> SpinBox:
	var s: SpinBox = SpinBox.new()
	s.min_value = 0
	s.max_value = 99
	s.step = 1
	s.custom_minimum_size = Vector2(120, 52)
	var edit: LineEdit = s.get_line_edit()
	edit.add_theme_font_override("font", KantoTheme.font_read_bold())
	edit.add_theme_font_size_override("font_size", FS_UI)
	return s


func _button(text: String, on_press: Callable) -> Button:
	var b: Button = Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(150, 52)
	_readable(b, FS_UI)
	for color_name: String in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		b.add_theme_color_override(color_name, INK) # ink on orange reads better than white
	b.pressed.connect(func() -> void:
		sfx.emit(&"ui_click")
		on_press.call())
	return b


func _readable(b: Button, size: int) -> void:
	b.add_theme_font_override("font", KantoTheme.font_read_bold())
	b.add_theme_font_size_override("font_size", size)


# ---------------------------------------------------------------- input

## Up/Down: choose the structure. Left/Right: previous/next entry ("Try it": move between the buttons).
## Tab: switch tab. Page Up/Down: scroll the code. Escape: back.
func _input(event: InputEvent) -> void:
	if not is_visible_in_tree() or not (event is InputEventKey):
		return
	var typing: bool = get_viewport().gui_get_focus_owner() is LineEdit
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		back_pressed.emit()
	elif typing:
		return # let the number box take the keys
	elif event.is_action_pressed("ui_up", true):
		_step_kind(-1)
	elif event.is_action_pressed("ui_down", true):
		_step_kind(1)
	elif event.is_action_pressed("ui_left", true):
		_step_sideways(-1)
	elif event.is_action_pressed("ui_right", true):
		_step_sideways(1)
	elif event.is_action_pressed("ui_focus_next"):
		_tabs.select(1 - _tabs.current)
	elif event.is_action_pressed("ui_page_down", true):
		_code.scroll_vertical += 5.0
	elif event.is_action_pressed("ui_page_up", true):
		_code.scroll_vertical = maxf(0.0, _code.scroll_vertical - 5.0)
	else:
		return
	get_viewport().set_input_as_handled()


func _step_kind(delta: int) -> void:
	var next: int = posmod(_kind_index + delta, KINDS.size())
	sfx.emit(&"ui_click")
	_select_kind(next)
	_list_buttons[next].grab_focus()


func _step_sideways(delta: int) -> void:
	if _tabs.current == 0:
		_step_entry(delta)
		return
	var nav: Array[Button] = _op_buttons.duplicate()
	nav.append(_random_btn)
	nav.append(_reset_btn)
	var at: int = nav.find(get_viewport().gui_get_focus_owner() as Button)
	var next: int = posmod(at + delta, nav.size()) if at >= 0 else (0 if delta > 0 else nav.size() - 1)
	nav[next].grab_focus()


func _on_list_pressed(index: int) -> void:
	sfx.emit(&"ui_click")
	_select_kind(index)


func _show_tab(index: int) -> void:
	_game_page.visible = index == 0
	_try_page.visible = index == 1
	if index == 1:
		_board.queue_redraw()


# ---------------------------------------------------------------- "In the game"

func _entries_for(kind_id: String) -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	for e: Dictionary in AdtLabCatalog.ENTRIES:
		if e["adt"] == kind_id:
			found.append(e)
	return found


func _select_kind(index: int) -> void:
	_kind_index = index
	_entry_index = 0
	_list_buttons[index].button_pressed = true
	_show_entry()
	_rebuild_sandbox()


func _step_entry(delta: int) -> void:
	var count: int = _entries_for(KINDS[_kind_index]["id"]).size()
	if count < 2:
		return
	sfx.emit(&"ui_click")
	_entry_index = posmod(_entry_index + delta, count)
	_show_entry()


func _show_entry() -> void:
	var kind_id: String = KINDS[_kind_index]["id"]
	var entries: Array[Dictionary] = _entries_for(kind_id)
	_prev_btn.disabled = entries.size() < 2
	_next_btn.disabled = entries.size() < 2
	if entries.is_empty():
		_count_lbl.text = "0 of 0"
		_set_title(KINDS[_kind_index]["name"])
		_file_lbl.text = ""
		_trigger_lbl.text = "No example for this structure yet."
		_why_lbl.text = ""
		_set_ops([])
		_set_code("", 1, [])
		return
	var e: Dictionary = entries[_entry_index]
	_count_lbl.text = "%d of %d" % [_entry_index + 1, entries.size()]
	_set_title(e["title"])
	_file_lbl.text = "%s:%d-%d" % [e["file"], e["first_line"], e["last_line"]]
	_trigger_lbl.text = e["trigger"]
	_why_lbl.text = e["why"]
	_set_ops(e["ops"])
	_set_code(e["code"], e["first_line"], e["focus_lines"])


## Big title; a long title gets the smaller size so it stays on one line.
func _set_title(text: String) -> void:
	_title_lbl.text = text
	var size: int = FS_TITLE
	if KantoTheme.font_read_bold().get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x > PAGE_W:
		size = FS_TITLE_SMALL
	_title_lbl.add_theme_font_size_override("font_size", size)


## One chip per operation: its name and its Big-O.
func _set_ops(ops: Array) -> void:
	for chip: Node in _ops_flow.get_children():
		chip.queue_free()
	for op: Array in ops:
		var chip: PanelContainer = PanelContainer.new()
		chip.add_theme_stylebox_override("panel", KantoTheme.flat(KantoTheme.PAPER_DARK, INK, 2, 8))
		var lbl: Label = _label(FS_LABEL, true)
		lbl.text = "%s  %s" % [op[0], op[1]]
		chip.add_child(lbl)
		_ops_flow.add_child(chip)


## Shows the code with the real file line numbers; focus lines (file line numbers) get a gold background.
func _set_code(code: String, first_line: int, focus_lines: Array) -> void:
	_code.text = code.strip_edges(false, true)
	for i: int in range(_code.get_line_count()):
		_code.set_line_background_color(i, Color(0, 0, 0, 0))
		_code.set_line_gutter_text(i, 0, str(first_line + i).lpad(4))
		_code.set_line_gutter_item_color(i, 0, CODE_COMMENT)
	for file_line: int in focus_lines:
		var i: int = file_line - first_line
		if i >= 0 and i < _code.get_line_count():
			_code.set_line_background_color(i, Color(KantoTheme.GOLD, 0.28))
			_code.set_line_gutter_item_color(i, 0, KantoTheme.GOLD)
	_code.scroll_vertical = 0.0


# ---------------------------------------------------------------- "Try it"

func _rebuild_sandbox() -> void:
	var kind: Dictionary = KINDS[_kind_index]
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
			_text(Vector2(first_x - 10.0, y0 - 14.0), "bottom", FS_LABEL, MUTED, CELL + 20.0)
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
		@warning_ignore("integer_division")
		if slot > 1 and spots.has(slot / 2):
			@warning_ignore("integer_division")
			_board.draw_line(spots[slot], spots[slot / 2], MUTED, 3.0)
	for p: int in range(0, slots.size(), 2):
		var at: Vector2 = spots[slots[p]]
		_board.draw_circle(at + Vector2(2, 3), radius, Color(0, 0, 0, 0.35))
		_board.draw_circle(at, radius, KantoTheme.GOLD if slots[p] == 1 else PAPER)
		_board.draw_arc(at, radius, 0.0, TAU, 24, INK, 3.0)
		_text(Vector2(at.x - radius, at.y + 8.0), str(slots[p + 1]), FS_LABEL + 2, INK, radius * 2.0, true)
	_text(Vector2(16.0, 24.0), "height %d  |  %d keys" % [height, n], FS_LABEL, MUTED)
