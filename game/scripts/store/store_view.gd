extends Control
## Sari-Sari Store screen: VISUAL ONLY. No prices, stock, cart or queue rules live here.
## The store backend pushes plain values in (set_* / show_*) and listens to the signals.
## Layout (1920x1080):
##   - Top bar: wallet pill, Sari-Sari Store title banner, Leave button (space left of Leave for "? How to use").
##   - Center: large horizontal shelf of 4 prominent item cards with big icons, names, descriptions, and prices.
##   - Bottom: Pila (waiting kids) on the left + wide Basket bar (items list, total, Add/Undo/Buy) on the right.
##   - Footer: keyboard/gamepad hints strip.
## Fonts: Pixelify Kanto (font_ui / font_ui_semibold) for headers, numbers, buttons, badges, and speech bubbles;
## Atkinson Hyperlegible (font_read) for wrapped multi-line item descriptions.

const Art := preload("res://scripts/art/store_art.gd")

signal prev_pressed
signal next_pressed
signal item_selected(item_id: StringName)
signal add_pressed(item_id: StringName)
signal undo_pressed
signal buy_pressed
signal leave_pressed

const CARD_SLOTS: int = 4
const CARD_HEIGHT: float = 430.0
const ICON_BOX_SIZE: float = 132.0
const NAME_HEIGHT: float = 74.0
const DESC_HEIGHT: float = 70.0
const MESSAGE_HEIGHT: float = 34.0
const BAD_TEXT: Color = Color("b32d27")
const GOOD_TEXT: Color = Color("1f6f4a")
const MUTE_TEXT: Color = Color("5a3d22")

var _items: Array = []
var _selected: StringName = &""
var _cards: Dictionary = {}
var _last_pesos: int = -1
var _last_total: int = -1
var _pending_select_edge: int = 0  # after a shelf change: -1 = select the last card, 1 = the first

var _pesos_label: Label
var _cards_row: HBoxContainer
var _pila: Control
var _pila_customers: Array[Node2D] = []
var _bubble: Control = null
var _bubble_owner: Node2D = null
var _page_dir: int = 1  # which way the last shelf change went, for the deal-in order
var _cart_shown: String = ""
var _customer_scale: int = 5

var _add_btn: Button
var _undo_btn: Button
var _buy_btn: Button
var _leave_btn: Button
var _prev_btn: Button
var _next_btn: Button
var _lines_box: VBoxContainer
var _total_label: Label
var _error_label: Label
var _error_tween: Tween

var _demo_page: int = 0
var _demo_items: Array = []
var _demo_lines: Array = []


func _ready() -> void:
	KantoTheme.apply(self)
	_build()
	resized.connect(_apply_layout)
	_apply_layout()
	set_pesos(0)
	set_items([])
	set_cart([], 0)
	set_pila([])
	PanelAnim.pop_in(self)


# ================================================================ public display API

func set_pesos(n: int) -> void:
	if _pesos_label == null:
		return
	if _last_pesos < 0:
		_pesos_label.text = str(n)
	elif n != _last_pesos:
		PanelAnim.count_up(_pesos_label, _last_pesos, n)
	_last_pesos = n


## items: Array of Dictionary {id, name, price, stock, tingi, buff_text}.
func set_items(items: Array) -> void:
	var shown: Array = items.slice(0, CARD_SLOTS)
	var same_shelf: bool = not _cards.is_empty() and shown.size() == _cards.size()
	for item: Dictionary in shown:
		same_shelf = same_shelf and _cards.has(StringName(str(item.get("id", ""))))
	_items = shown
	if _pending_select_edge < 0 and not _items.is_empty():
		_selected = StringName(str(_items[_items.size() - 1].get("id", "")))
		_pending_select_edge = 0
	elif _pending_select_edge > 0 and not _items.is_empty():
		_selected = StringName(str(_items[0].get("id", "")))
		_pending_select_edge = 0
	else:
		var keep: bool = false
		for item: Dictionary in _items:
			if StringName(str(item.get("id", ""))) == _selected:
				keep = true
		if not keep:
			_selected = StringName(str(_items[0].get("id", ""))) if not _items.is_empty() else &""

	if same_shelf:
		# The line moves while the player shops: keep the cards so a press or a stamp is not lost.
		for item: Dictionary in _items:
			_update_card(_cards[StringName(str(item.get("id", "")))], int(item.get("stock", 0)))
	else:
		_build_cards()
	_refresh_selection()


func _build_cards() -> void:
	var dealing: bool = not _cards.is_empty() and not PanelAnim.reduced_motion()
	for child: Node in _cards_row.get_children():
		if child.has_meta("card"):
			_cards_row.remove_child(child)
			child.queue_free()
	_cards.clear()

	var at: int = 1
	for item: Dictionary in _items:
		var card: Button = _make_card(item)
		_cards_row.add_child(card)
		_cards_row.move_child(card, at)
		at += 1
		_cards[StringName(str(item.get("id", "")))] = card
		if dealing:
			var order: int = at - 2 if _page_dir > 0 else _items.size() - at + 1
			card.modulate.a = 0.0
			var tween: Tween = card.create_tween()
			tween.tween_interval(0.035 * order)
			tween.tween_property(card, "modulate:a", 1.0, 0.12).set_ease(Tween.EASE_OUT)

	# Fill trailing empty placeholders if fewer than CARD_SLOTS items so card widths stay fixed.
	while at <= CARD_SLOTS:
		var pad: Control = Control.new()
		pad.set_meta("card", true)
		pad.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		pad.custom_minimum_size = Vector2(220, CARD_HEIGHT)
		pad.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_cards_row.add_child(pad)
		_cards_row.move_child(pad, at)
		at += 1


func _update_card(card: Button, stock: int) -> void:
	var pill: PanelContainer = card.get_meta("pill")
	var box: StyleBoxFlat = pill.get_theme_stylebox("panel")
	box.bg_color = Color("2f8a4a") if stock > 3 else (Color("b35f18") if stock > 0 else Color("7a6d66"))
	(card.get_meta("stock_label") as Label).text = "x%d" % stock if stock > 0 else "OUT"
	(card.get_meta("icon") as TextureRect).modulate = Color(0.58, 0.56, 0.64) if stock <= 0 else Color.WHITE
	if not card.has_meta("flash"):
		(card.get_meta("dim") as Control).visible = stock <= 0
		(card.get_meta("stamp") as Control).visible = stock <= 0


## The bought thing hops from its card into the basket.
func show_pickup(item_id: StringName) -> void:
	if not _cards.has(item_id) or PanelAnim.reduced_motion():
		return
	var source: TextureRect = (_cards[item_id] as Button).get_meta("icon")
	var ghost: TextureRect = TextureRect.new()
	ghost.texture = source.texture
	ghost.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ghost.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	ghost.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ghost.z_index = 30
	add_child(ghost)
	ghost.size = source.size
	ghost.global_position = source.global_position
	var goal: Vector2 = _lines_box.global_position + Vector2(40.0, 8.0)
	var tween: Tween = ghost.create_tween().set_parallel(true)
	tween.tween_property(ghost, "global_position:x", goal.x, 0.24)
	tween.tween_property(ghost, "global_position:y", goal.y, 0.24).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	tween.tween_property(ghost, "size", Vector2(44, 44), 0.24)
	tween.chain().tween_callback(ghost.queue_free)


## lines: Array of Dictionary {id, name, qty, price (each), subtotal (optional)}.
func set_cart(lines: Array, total: int) -> void:
	var shown: String = str(lines, total)
	if shown == _cart_shown:
		return
	_cart_shown = shown
	for child: Node in _lines_box.get_children():
		_lines_box.remove_child(child)
		child.queue_free()

	var f_ui: Font = KantoTheme.font_ui()
	var f_semi: Font = KantoTheme.font_ui_semibold()

	if lines.is_empty():
		var empty: VBoxContainer = VBoxContainer.new()
		empty.alignment = BoxContainer.ALIGNMENT_CENTER
		empty.size_flags_vertical = Control.SIZE_EXPAND_FILL
		empty.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var rec: TextureRect = _tex_rect(Art.receipt_strip(2))
		rec.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		rec.modulate = Color(1, 1, 1, 0.55)
		empty.add_child(rec)
		var hint: Label = Label.new()
		hint.text = "Basket is empty. Pick an item above."
		hint.add_theme_font_override("font", f_semi)
		hint.add_theme_font_size_override("font_size", 26)
		hint.add_theme_color_override("font_color", MUTE_TEXT)
		hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		empty.add_child(hint)
		_lines_box.add_child(empty)

	for line: Dictionary in lines:
		var qty: int = int(line.get("qty", 1))
		var each: int = int(line.get("price", 0))
		var sub: int = int(line.get("subtotal", each * qty))
		var row: HBoxContainer = HBoxContainer.new()
		row.add_theme_constant_override("separation", 12)
		row.custom_minimum_size.y = 38

		var name_l: Label = Label.new()
		name_l.text = str(line.get("name", "?"))
		name_l.add_theme_font_override("font", f_ui)
		name_l.add_theme_font_size_override("font_size", 26)
		name_l.add_theme_color_override("font_color", KantoTheme.INK)
		name_l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		name_l.clip_text = true
		name_l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		name_l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		row.add_child(name_l)

		var qty_l: Label = Label.new()
		qty_l.text = "x%d" % qty
		qty_l.add_theme_font_override("font", f_semi)
		qty_l.add_theme_font_size_override("font_size", 26)
		qty_l.add_theme_color_override("font_color", MUTE_TEXT)
		qty_l.custom_minimum_size.x = 56
		qty_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		qty_l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		row.add_child(qty_l)

		var price_l: Label = Label.new()
		price_l.text = "₱%d" % sub
		price_l.add_theme_font_override("font", f_ui)
		price_l.add_theme_font_size_override("font_size", 26)
		price_l.add_theme_color_override("font_color", KantoTheme.INK)
		price_l.custom_minimum_size.x = 92
		price_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		price_l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		row.add_child(price_l)

		_lines_box.add_child(row)
		var dash: HSeparator = HSeparator.new()
		dash.add_theme_constant_override("separation", 2)
		dash.modulate = Color(1, 1, 1, 0.35)
		_lines_box.add_child(dash)

	if _last_total < 0:
		_total_label.text = "₱%d" % total
	elif total != _last_total:
		PanelAnim.count_up(_total_label, _last_total, total, 0.25, "₱")
	_last_total = total
	_undo_btn.disabled = lines.is_empty()
	_buy_btn.disabled = lines.is_empty()


## customers: Array of int variants 0..3, or Dictionary {variant, name, id}. Index 0 is the front of the line.
func set_pila(customers: Array) -> void:
	var waiting: Dictionary = {}
	for node: Node2D in _pila_customers:
		waiting[node.get_meta("id")] = node
	var had_line: bool = not _pila_customers.is_empty()
	_pila_customers.clear()
	for at: int in range(customers.size()):
		var entry: Variant = customers[at]
		var variant: int = int(entry.get("variant", 0)) if entry is Dictionary else int(entry)
		var id: int = int(entry.get("id", -1 - at)) if entry is Dictionary else -1 - at
		var holder: Node2D = waiting.get(id)
		if holder == null:
			holder = _make_customer(variant, at)
			holder.set_meta("id", id)
			_pila.add_child(holder)
		waiting.erase(id)
		_pila_customers.append(holder)
	for gone: Node2D in waiting.values():
		if gone == _bubble_owner and is_instance_valid(_bubble):
			_bubble.queue_free()
		_walk_away(gone)
	# Kids further back are drawn first, so the front of the line overlaps them.
	for at: int in range(_pila_customers.size() - 1, -1, -1):
		_pila.move_child(_pila_customers[at], -1)
	if is_instance_valid(_bubble):
		_pila.move_child(_bubble, -1)
	var eh: Node = _pila.get_node_or_null("EmptyHint")
	if eh is CanvasItem:
		(eh as CanvasItem).visible = _pila_customers.is_empty()
	_place_pila(had_line or not waiting.is_empty())


func _make_customer(variant: int, at: int) -> Node2D:
	var holder: Node2D = Node2D.new()
	var shadow: Sprite2D = Sprite2D.new()
	shadow.texture = _shadow_texture()
	shadow.centered = true
	holder.add_child(shadow)
	var sprite: AnimatedSprite2D = AnimatedSprite2D.new()
	sprite.sprite_frames = Art.customer_frames(variant)
	sprite.centered = false
	sprite.animation = &"idle"
	sprite.frame = at % 2
	if not PanelAnim.reduced_motion():
		sprite.play()
	holder.add_child(sprite)
	holder.set_meta("sprite", sprite)
	holder.set_meta("shadow", shadow)
	return holder


func _walk_away(holder: Node2D) -> void:
	if PanelAnim.reduced_motion():
		holder.queue_free()
		return
	var tween: Tween = holder.create_tween().set_parallel(true)
	tween.tween_property(holder, "position:x", holder.position.x + 56.0, 0.22).set_ease(Tween.EASE_IN)
	tween.tween_property(holder, "modulate:a", 0.0, 0.22)
	tween.chain().tween_callback(holder.queue_free)


## A speech bubble over customer `who_index` (0 = front of the line). Fades by itself.
func show_bubble(who_index: int, text: String) -> void:
	if who_index < 0 or who_index >= _pila_customers.size():
		return
	if is_instance_valid(_bubble):
		_bubble.queue_free()
	var box: Control = Control.new()
	box.z_index = 20
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var panel: PanelContainer = PanelContainer.new()
	panel.add_theme_stylebox_override("panel", Art.speech_bubble_style())
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var label: Label = Label.new()
	label.text = text
	label.add_theme_font_override("font", KantoTheme.font_ui_semibold())
	label.add_theme_font_size_override("font_size", 26)
	label.add_theme_color_override("font_color", KantoTheme.INK)
	panel.add_child(label)
	box.add_child(panel)
	var tail: TextureRect = _tex_rect(Art.bubble_tail())
	box.add_child(tail)
	_pila.add_child(box)
	_bubble = box
	_bubble_owner = _pila_customers[who_index]
	var body: Vector2 = panel.get_combined_minimum_size()
	panel.size = body
	var sprite: AnimatedSprite2D = _bubble_owner.get_meta("sprite")
	var spot: Vector2 = _bubble_owner.get_meta("spot", _bubble_owner.position)
	var left: float = clampf(spot.x - body.x * 0.5, 0.0, maxf(_pila.size.x - body.x + 8.0, 0.0))
	box.position = Vector2(left, maxf(0.0, spot.y + sprite.position.y - body.y - 8.0))
	tail.size = tail.texture.get_size()
	tail.position = Vector2(clampf(spot.x - left - tail.size.x * 0.5, 6.0, body.x - tail.size.x - 6.0), body.y - 3.0)
	var tween: Tween = box.create_tween()
	tween.tween_interval(2.0)
	tween.tween_property(box, "modulate:a", 0.0, 0.4)
	tween.tween_callback(box.queue_free)


func show_error(text: String) -> void:
	_error_label.text = text
	var is_good: bool = text.begins_with("Blind pack:") or text.begins_with("Bought")
	_error_label.add_theme_color_override("font_color", GOOD_TEXT if is_good else BAD_TEXT)
	_error_label.modulate.a = 1.0
	_error_label.show()
	# Several blind packs name up to 15 pogs: the header grows so none of them is cut off.
	var holder: Control = _error_label.get_parent()
	var font: Font = _error_label.get_theme_font("font")
	holder.custom_minimum_size.y = maxf(MESSAGE_HEIGHT, font.get_multiline_string_size(text, HORIZONTAL_ALIGNMENT_RIGHT, holder.size.x, 26).y)
	if _error_tween != null:
		_error_tween.kill()
	_error_tween = create_tween()
	_error_tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	if not is_good and not PanelAnim.reduced_motion():
		_error_tween.tween_property(_error_label, "position:x", 5.0, 0.04)
		_error_tween.tween_property(_error_label, "position:x", -5.0, 0.06)
		_error_tween.tween_property(_error_label, "position:x", 0.0, 0.04)
	_error_tween.tween_interval(2.6)
	_error_tween.tween_property(_error_label, "modulate:a", 0.0, 0.4)
	_error_tween.tween_callback(clear_message)


## Drops an old message, so "Cart is empty." does not sit over a basket that has things in it.
func clear_message() -> void:
	if _error_tween != null:
		_error_tween.kill()
	_error_label.hide()
	(_error_label.get_parent() as Control).custom_minimum_size.y = MESSAGE_HEIGHT


## Pops the SOLD OUT stamp on an item's card.
func show_sold_out(item_id: StringName) -> void:
	if not _cards.has(item_id):
		return
	var card: Button = _cards[item_id]
	var stamp: Control = card.get_meta("stamp")
	var dim: Control = card.get_meta("dim")
	dim.show()
	stamp.show()
	if not card.has_meta("flash") and (card.get_meta("stock_label") as Label).text != "OUT":
		# The basket holds the last of it: show the stamp for a moment only.
		card.set_meta("flash", true)
		var flash: Tween = card.create_tween()
		flash.tween_interval(1.4)
		flash.tween_callback(func() -> void:
			card.remove_meta("flash")
			dim.hide()
			stamp.hide())
	if PanelAnim.reduced_motion():
		stamp.scale = Vector2.ONE
		stamp.modulate.a = 1.0
		return
	stamp.pivot_offset = stamp.size * 0.5
	stamp.scale = Vector2(1.5, 1.5)
	stamp.modulate.a = 0.0
	var tween: Tween = stamp.create_tween().set_parallel(true)
	tween.tween_property(stamp, "scale", Vector2.ONE, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_property(stamp, "modulate:a", 1.0, 0.12)


# ================================================================ keyboard & gamepad navigation

func _unhandled_input(event: InputEvent) -> void:
	if not is_visible_in_tree():
		return
	for t: Node in get_tree().get_nodes_in_group(&"tutorial_overlay"):
		if t is CanvasItem and (t as CanvasItem).is_visible_in_tree():
			return

	if event is InputEventKey:
		var k: InputEventKey = event as InputEventKey
		if not k.pressed or k.echo:
			return
		match k.keycode:
			KEY_LEFT, KEY_A:
				_move_selection(-1)
				get_viewport().set_input_as_handled()
			KEY_RIGHT, KEY_D:
				_move_selection(1)
				get_viewport().set_input_as_handled()
			KEY_Q:
				_page_dir = -1
				_pending_select_edge = 1
				prev_pressed.emit()
				get_viewport().set_input_as_handled()
			KEY_E:
				_page_dir = 1
				_pending_select_edge = 1
				next_pressed.emit()
				get_viewport().set_input_as_handled()
			KEY_ENTER, KEY_KP_ENTER, KEY_SPACE:
				_emit_add_selected()
				get_viewport().set_input_as_handled()
			KEY_BACKSPACE, KEY_X, KEY_Z:
				undo_pressed.emit()
				get_viewport().set_input_as_handled()
			KEY_P, KEY_B, KEY_F:
				if not _buy_btn.disabled:
					buy_pressed.emit()
				get_viewport().set_input_as_handled()
			KEY_ESCAPE:
				leave_pressed.emit()
				get_viewport().set_input_as_handled()
	elif event is InputEventJoypadButton:  # the other buttons arrive as keys (GamepadKeys)
		var jb: InputEventJoypadButton = event as InputEventJoypadButton
		if not jb.pressed:
			return
		match jb.button_index:
			JOY_BUTTON_X:
				undo_pressed.emit()
				get_viewport().set_input_as_handled()
			JOY_BUTTON_Y:
				if not _buy_btn.disabled:
					buy_pressed.emit()
				get_viewport().set_input_as_handled()


func _move_selection(delta: int) -> void:
	if _items.is_empty():
		return
	var idx: int = 0
	for i: int in range(_items.size()):
		if StringName(str(_items[i].get("id", ""))) == _selected:
			idx = i
			break
	var next_idx: int = idx + delta
	# The shelf slides by one, so the selection follows the card that just came into view.
	if next_idx < 0:
		_pending_select_edge = 1
		_page_dir = -1
		prev_pressed.emit()
	elif next_idx >= _items.size():
		_pending_select_edge = -1
		_page_dir = 1
		next_pressed.emit()
	else:
		_selected = StringName(str(_items[next_idx].get("id", "")))
		_refresh_selection()
		item_selected.emit(_selected)


func _emit_add_selected() -> void:
	if _selected != &"":
		add_pressed.emit(_selected)


# ================================================================ demo

func demo() -> void:
	_demo_items = [
		{"id": "candy", "name": "Candy", "price": 1, "stock": 30, "tingi": true, "buff_text": "Sold by the piece."},
		{"id": "chichirya", "name": "Chichirya", "price": 7, "stock": 10, "tingi": false, "buff_text": "Crunchy salty snack."},
		{"id": "ice_candy", "name": "Ice Candy", "price": 5, "stock": 3, "tingi": false, "buff_text": "Patintero: no line pause!"},
		{"id": "softdrinks", "name": "Softdrinks", "price": 12, "stock": 6, "tingi": false, "buff_text": "Pogs: wider sweet spot."},
		{"id": "blind_pack", "name": "Blind Pack", "price": 10, "stock": 5, "tingi": false, "buff_text": "3 random pogs inside!"},
		{"id": "slammer_bigat", "name": "Bigat Slammer", "price": 25, "stock": 1, "tingi": false, "buff_text": "Stronger flip, tighter zone."},
		{"id": "slammer_gilid", "name": "Gilid Slammer", "price": 25, "stock": 0, "tingi": false, "buff_text": "Wider zone, lighter flip."},
	]
	set_pesos(87)
	_demo_page = 0
	_demo_lines = [
		{"id": "candy", "name": "Candy", "qty": 3, "price": 1},
		{"id": "ice_candy", "name": "Ice Candy", "qty": 1, "price": 5},
		{"id": "blind_pack", "name": "Blind Pack", "qty": 2, "price": 10},
	]
	_demo_show()
	var demo_names: Array[String] = NamePool.pick_distinct(3)
	set_pila([
		{"variant": 0, "name": demo_names[0]},
		{"variant": 2, "name": demo_names[1]},
		{"variant": 1, "name": demo_names[2]},
	])
	if not prev_pressed.is_connected(_demo_page_step):
		prev_pressed.connect(_demo_page_step.bind(-1))
		next_pressed.connect(_demo_page_step.bind(1))
		add_pressed.connect(_demo_add)
		undo_pressed.connect(func() -> void:
			if not _demo_lines.is_empty():
				_demo_lines.pop_back()
			_demo_cart())
		buy_pressed.connect(func() -> void: show_error("Demo mode only; nothing purchased."))


func _demo_show() -> void:
	var start: int = _demo_page * CARD_SLOTS
	set_items(_demo_items.slice(start, start + CARD_SLOTS))
	_demo_cart()


func _demo_page_step(step: int) -> void:
	var pages: int = ceili(_demo_items.size() / float(CARD_SLOTS))
	_demo_page = posmod(_demo_page + step, pages)
	_demo_show()


func _demo_add(item_id: StringName) -> void:
	for item: Dictionary in _demo_items:
		if StringName(item["id"]) == item_id:
			if int(item["stock"]) <= 0:
				show_sold_out(item_id)
				show_error(str(item["name"]) + " is sold out!")
				return
			_demo_lines.append({"id": item["id"], "name": item["name"], "qty": 1, "price": item["price"]})
	_demo_cart()


func _demo_cart() -> void:
	var total: int = 0
	for line: Dictionary in _demo_lines:
		total += int(line["qty"]) * int(line["price"])
	set_cart(_demo_lines, total)


# ================================================================ building the screen

func _build() -> void:
	var f_semi: Font = KantoTheme.font_ui_semibold()
	var f_ui: Font = KantoTheme.font_ui()
	var f_title: Font = KantoTheme.font_ui()

	# Backdrop: existing sari-sari window art + subtle scrim for crisp contrast
	var scrim: ColorRect = ColorRect.new()
	scrim.color = Color(0.08, 0.05, 0.03, 1.0)
	scrim.set_anchors_preset(Control.PRESET_FULL_RECT)
	scrim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(scrim)

	var bg: TextureRect = TextureRect.new()
	bg.texture = Art.shelf_background()
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	bg.modulate = Color(0.8, 0.74, 0.7, 1.0)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)

	var margin: MarginContainer = MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	margin.add_theme_constant_override("margin_left", 28)
	margin.add_theme_constant_override("margin_right", 28)
	margin.add_theme_constant_override("margin_top", 18)
	margin.add_theme_constant_override("margin_bottom", 14)
	add_child(margin)

	var root_col: VBoxContainer = VBoxContainer.new()
	root_col.add_theme_constant_override("separation", 16)
	root_col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	margin.add_child(root_col)

	# ---- 1. Top bar: Wallet | Title | (spacer for ? How to use) | Leave
	var top_bar: HBoxContainer = HBoxContainer.new()
	top_bar.custom_minimum_size.y = 76
	top_bar.add_theme_constant_override("separation", 16)
	top_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root_col.add_child(top_bar)

	var wallet_panel: PanelContainer = PanelContainer.new()
	wallet_panel.custom_minimum_size = Vector2(210, 68)
	wallet_panel.add_theme_stylebox_override("panel", KantoTheme.box(KantoTheme.PAPER, 4, 5))
	var wallet_row: HBoxContainer = HBoxContainer.new()
	wallet_row.alignment = BoxContainer.ALIGNMENT_CENTER
	wallet_row.add_theme_constant_override("separation", 10)
	var coin_ic: TextureRect = _tex_rect(Art.coin())
	coin_ic.custom_minimum_size = Vector2(36, 36)
	coin_ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	coin_ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	wallet_row.add_child(coin_ic)
	_pesos_label = Label.new()
	_pesos_label.add_theme_font_override("font", f_ui)
	_pesos_label.add_theme_font_size_override("font_size", 36)
	_pesos_label.add_theme_color_override("font_color", KantoTheme.INK)
	_pesos_label.custom_minimum_size.x = 90
	wallet_row.add_child(_pesos_label)
	wallet_panel.add_child(wallet_row)
	top_bar.add_child(wallet_panel)

	var left_balance: Control = Control.new()
	left_balance.custom_minimum_size.x = 310
	left_balance.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_bar.add_child(left_balance)

	var left_sp: Control = Control.new()
	left_sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left_sp.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_bar.add_child(left_sp)

	var title_panel: PanelContainer = PanelContainer.new()
	title_panel.custom_minimum_size = Vector2(520, 72)
	title_panel.add_theme_stylebox_override("panel", KantoTheme.box(KantoTheme.ORANGE, 4, 6))
	var title_lbl: Label = Label.new()
	title_lbl.text = "Sari-Sari Store"
	title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	var tls: LabelSettings = LabelSettings.new()
	tls.font = f_title
	tls.font_size = 42
	tls.font_color = Color.WHITE
	tls.outline_size = 4
	tls.outline_color = KantoTheme.INK
	tls.shadow_color = KantoTheme.INK
	tls.shadow_offset = Vector2(0, 3)
	tls.shadow_size = 4
	title_lbl.label_settings = tls
	title_panel.add_child(title_lbl)
	top_bar.add_child(title_panel)

	var right_sp: Control = Control.new()
	right_sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_sp.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_bar.add_child(right_sp)

	# Leave space for "? How to use" (310 px wide, attached at top-right by store_screen.gd)
	var help_gap: Control = Control.new()
	help_gap.custom_minimum_size.x = 326
	help_gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_bar.add_child(help_gap)

	_leave_btn = Button.new()
	_leave_btn.text = "Leave"
	_leave_btn.icon = Art.leave_icon()
	_leave_btn.expand_icon = false
	_leave_btn.custom_minimum_size = Vector2(190, 68)
	_leave_btn.add_theme_font_override("font", f_ui)
	_leave_btn.add_theme_font_size_override("font_size", 28)
	_leave_btn.focus_mode = Control.FOCUS_NONE
	_leave_btn.pressed.connect(func() -> void: leave_pressed.emit())
	PanelAnim.bind_press_feedback(_leave_btn)
	top_bar.add_child(_leave_btn)

	# ---- 2. Center: large, prominent shelf of 4 item cards
	var shelf: PanelContainer = PanelContainer.new()
	shelf.add_theme_stylebox_override("panel", Art.shelf_style())
	shelf.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	shelf.size_flags_vertical = Control.SIZE_EXPAND_FILL
	shelf.custom_minimum_size.y = CARD_HEIGHT + 36.0
	var shelf_pad: MarginContainer = MarginContainer.new()
	shelf_pad.add_theme_constant_override("margin_left", 14)
	shelf_pad.add_theme_constant_override("margin_right", 14)
	shelf_pad.add_theme_constant_override("margin_top", 14)
	shelf_pad.add_theme_constant_override("margin_bottom", 14)
	shelf.add_child(shelf_pad)
	_cards_row = HBoxContainer.new()
	_cards_row.add_theme_constant_override("separation", 18)
	_cards_row.alignment = BoxContainer.ALIGNMENT_CENTER
	shelf_pad.add_child(_cards_row)

	_prev_btn = _arrow_button("left", "Previous shelf (Q)")
	_prev_btn.pressed.connect(func() -> void:
		_page_dir = -1
		_pending_select_edge = 1
		prev_pressed.emit())
	_cards_row.add_child(_prev_btn)

	_next_btn = _arrow_button("right", "Next shelf (E)")
	_next_btn.pressed.connect(func() -> void:
		_page_dir = 1
		_pending_select_edge = 1
		next_pressed.emit())
	_cards_row.add_child(_next_btn)
	root_col.add_child(shelf)

	# ---- 3. Bottom: Pila (left) + wide Basket bar (right)
	var bottom_row: HBoxContainer = HBoxContainer.new()
	bottom_row.add_theme_constant_override("separation", 18)
	bottom_row.custom_minimum_size.y = 330
	bottom_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root_col.add_child(bottom_row)

	var pila_panel: PanelContainer = PanelContainer.new()
	pila_panel.custom_minimum_size = Vector2(360, 330)
	pila_panel.add_theme_stylebox_override("panel", KantoTheme.box(Color("3b2a1e"), 4, 5))
	var pila_wrap: VBoxContainer = VBoxContainer.new()
	pila_wrap.add_theme_constant_override("separation", 6)
	pila_panel.add_child(pila_wrap)

	var tag: HBoxContainer = HBoxContainer.new()
	tag.add_theme_constant_override("separation", 8)
	tag.add_child(_tex_rect(Art.queue_arrow()))
	var tag_label: Label = Label.new()
	tag_label.text = "Line"
	tag_label.add_theme_font_override("font", f_ui)
	tag_label.add_theme_font_size_override("font_size", 28)
	tag_label.add_theme_color_override("font_color", KantoTheme.CREAM)
	tag.add_child(tag_label)
	pila_wrap.add_child(tag)

	_pila = Control.new()
	_pila.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_pila.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_pila.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_pila.resized.connect(_place_pila)
	var pila_empty: Label = Label.new()
	pila_empty.name = "EmptyHint"
	pila_empty.text = "No one waiting."
	pila_empty.set_anchors_preset(Control.PRESET_FULL_RECT)
	pila_empty.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	pila_empty.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	pila_empty.add_theme_font_override("font", f_semi)
	pila_empty.add_theme_font_size_override("font_size", 26)
	pila_empty.add_theme_color_override("font_color", Color(0.95, 0.88, 0.78, 0.78))
	pila_empty.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_pila.add_child(pila_empty)
	pila_wrap.add_child(_pila)
	bottom_row.add_child(pila_panel)

	bottom_row.add_child(_build_cart(f_semi, f_ui))

	var counter: TextureRect = TextureRect.new()
	counter.texture = Art.counter_edge()
	counter.stretch_mode = TextureRect.STRETCH_TILE
	counter.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	counter.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	counter.mouse_filter = Control.MOUSE_FILTER_IGNORE
	counter.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	counter.offset_top = 640.0
	counter.offset_bottom = 664.0
	add_child(counter)
	move_child(counter, margin.get_index())

	# ---- 4. Key hints strip
	var hint_panel: PanelContainer = PanelContainer.new()
	hint_panel.custom_minimum_size.y = 40
	var hsb: StyleBoxFlat = StyleBoxFlat.new()
	hsb.bg_color = Color(0.11, 0.07, 0.05, 0.86)
	hsb.set_corner_radius_all(8)
	hsb.content_margin_left = 20
	hsb.content_margin_right = 20
	hsb.content_margin_top = 4
	hsb.content_margin_bottom = 4
	hint_panel.add_theme_stylebox_override("panel", hsb)
	var hint_lbl: Label = Label.new()
	hint_lbl.text = "← / →  Browse     Q / E  Next Shelf     Enter / Space  Add     Backspace / X  Undo     P / F  Pay     Esc  Leave"
	hint_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	hint_lbl.add_theme_font_override("font", f_semi)
	hint_lbl.add_theme_font_size_override("font_size", 26)
	hint_lbl.add_theme_color_override("font_color", KantoTheme.CREAM)
	hint_panel.add_child(hint_lbl)
	root_col.add_child(hint_panel)


func _build_cart(f_semi: Font, f_ui: Font) -> PanelContainer:
	var panel: PanelContainer = PanelContainer.new()
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel.custom_minimum_size.y = 330
	panel.add_theme_stylebox_override("panel", KantoTheme.box(KantoTheme.PAPER, 4, 5))

	var pad: MarginContainer = MarginContainer.new()
	pad.add_theme_constant_override("margin_left", 16)
	pad.add_theme_constant_override("margin_right", 16)
	pad.add_theme_constant_override("margin_top", 12)
	pad.add_theme_constant_override("margin_bottom", 12)
	panel.add_child(pad)

	var hbox: HBoxContainer = HBoxContainer.new()
	hbox.add_theme_constant_override("separation", 20)
	pad.add_child(hbox)

	# Left: Basket header + scrollable receipt list + feedback toast
	var left: VBoxContainer = VBoxContainer.new()
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left.add_theme_constant_override("separation", 8)
	hbox.add_child(left)

	var header: HBoxContainer = HBoxContainer.new()
	header.add_theme_constant_override("separation", 10)
	header.add_child(_tex_rect(Art.cart_icon()))
	var title_label: Label = Label.new()
	title_label.text = "Basket"
	title_label.add_theme_font_override("font", f_ui)
	title_label.add_theme_font_size_override("font_size", 32)
	title_label.add_theme_color_override("font_color", KantoTheme.INK)
	header.add_child(title_label)

	var error_holder: Control = Control.new()
	error_holder.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	error_holder.custom_minimum_size.y = MESSAGE_HEIGHT
	header.add_child(error_holder)
	_error_label = Label.new()
	_error_label.set_anchors_preset(Control.PRESET_FULL_RECT)
	_error_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_error_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_error_label.add_theme_font_override("font", f_semi)
	_error_label.add_theme_font_size_override("font_size", 26)
	_error_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_error_label.hide()
	error_holder.add_child(_error_label)
	left.add_child(header)

	var paper: PanelContainer = PanelContainer.new()
	paper.theme_type_variation = &"Inset"
	paper.size_flags_vertical = Control.SIZE_EXPAND_FILL
	left.add_child(paper)

	var scroll: ScrollContainer = ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	paper.add_child(scroll)

	_lines_box = VBoxContainer.new()
	_lines_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_lines_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_lines_box.add_theme_constant_override("separation", 2)
	scroll.add_child(_lines_box)

	# Right: Add selected + Total + Undo / Pay
	var right: VBoxContainer = VBoxContainer.new()
	right.custom_minimum_size.x = 430
	right.alignment = BoxContainer.ALIGNMENT_CENTER
	right.add_theme_constant_override("separation", 14)
	hbox.add_child(right)

	_add_btn = Button.new()
	_add_btn.text = "Add selected  [Enter]"
	_add_btn.theme_type_variation = &"TealButton"
	_add_btn.icon = Art.cart_icon()
	_add_btn.custom_minimum_size.y = 70
	_add_btn.add_theme_font_override("font", f_ui)
	_add_btn.add_theme_font_size_override("font_size", 28)
	_add_btn.focus_mode = Control.FOCUS_NONE
	_add_btn.pressed.connect(_emit_add_selected)
	PanelAnim.bind_press_feedback(_add_btn)
	right.add_child(_add_btn)

	var total_box: PanelContainer = PanelContainer.new()
	total_box.add_theme_stylebox_override("panel", KantoTheme.box(KantoTheme.PAPER_DARK, 3, 0))
	total_box.custom_minimum_size.y = 76
	var total_row: HBoxContainer = HBoxContainer.new()
	total_row.alignment = BoxContainer.ALIGNMENT_CENTER
	total_row.add_theme_constant_override("separation", 10)
	var total_name: Label = Label.new()
	total_name.text = "Total"
	total_name.add_theme_font_override("font", f_ui)
	total_name.add_theme_font_size_override("font_size", 30)
	total_name.add_theme_color_override("font_color", KantoTheme.INK)
	total_name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	total_row.add_child(total_name)
	total_row.add_child(_tex_rect(Art.coin()))
	_total_label = Label.new()
	_total_label.add_theme_font_override("font", f_ui)
	_total_label.add_theme_font_size_override("font_size", 40)
	_total_label.add_theme_color_override("font_color", KantoTheme.INK)
	_total_label.custom_minimum_size.x = 130
	_total_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	total_row.add_child(_total_label)
	var tpad: MarginContainer = MarginContainer.new()
	tpad.add_theme_constant_override("margin_left", 16)
	tpad.add_theme_constant_override("margin_right", 16)
	tpad.add_child(total_row)
	total_box.add_child(tpad)
	right.add_child(total_box)

	var buttons: HBoxContainer = HBoxContainer.new()
	buttons.add_theme_constant_override("separation", 12)
	right.add_child(buttons)

	_undo_btn = Button.new()
	_undo_btn.text = "Undo [X]"
	_undo_btn.icon = Art.undo_icon()
	_undo_btn.custom_minimum_size = Vector2(165, 70)
	_undo_btn.add_theme_font_override("font", f_ui)
	_undo_btn.add_theme_font_size_override("font_size", 26)
	_undo_btn.focus_mode = Control.FOCUS_NONE
	_undo_btn.pressed.connect(func() -> void: undo_pressed.emit())
	PanelAnim.bind_press_feedback(_undo_btn)
	buttons.add_child(_undo_btn)

	_buy_btn = Button.new()
	_buy_btn.text = "Pay  [P]"
	_buy_btn.theme_type_variation = &"TealButton"
	_buy_btn.icon = Art.coin()
	_buy_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_buy_btn.custom_minimum_size.y = 70
	_buy_btn.add_theme_font_override("font", f_ui)
	_buy_btn.add_theme_font_size_override("font_size", 28)
	_buy_btn.focus_mode = Control.FOCUS_NONE
	_buy_btn.pressed.connect(func() -> void: buy_pressed.emit())
	PanelAnim.bind_press_feedback(_buy_btn)
	buttons.add_child(_buy_btn)

	return panel


func _arrow_button(icon_name: String, tip: String) -> Button:
	var b: Button = Button.new()
	b.icon = PixelIcons.icon_24(icon_name)
	b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	b.size_flags_vertical = Control.SIZE_EXPAND_FILL
	b.custom_minimum_size.x = 64
	b.tooltip_text = tip
	b.expand_icon = true
	b.focus_mode = Control.FOCUS_NONE
	PanelAnim.bind_press_feedback(b)
	return b


func _make_card(item: Dictionary) -> Button:
	var f_reg: Font = KantoTheme.font_read()
	var f_ui: Font = KantoTheme.font_ui()
	var id: StringName = StringName(str(item.get("id", "")))
	var stock: int = int(item.get("stock", 0))
	var price: int = int(item.get("price", 0))

	var card: Button = Button.new()
	card.set_meta("card", true)
	card.custom_minimum_size = Vector2(220, CARD_HEIGHT)
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.size_flags_vertical = Control.SIZE_EXPAND_FILL
	card.focus_mode = Control.FOCUS_NONE
	card.pressed.connect(_on_card_pressed.bind(id))
	PanelAnim.bind_press_feedback(card)

	var inner: MarginContainer = MarginContainer.new()
	inner.set_anchors_preset(Control.PRESET_FULL_RECT)
	inner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	inner.add_theme_constant_override("margin_left", 16)
	inner.add_theme_constant_override("margin_top", 44)
	inner.add_theme_constant_override("margin_right", 16)
	inner.add_theme_constant_override("margin_bottom", 18)
	card.add_child(inner)

	var stack: VBoxContainer = VBoxContainer.new()
	stack.add_theme_constant_override("separation", 10)
	stack.alignment = BoxContainer.ALIGNMENT_CENTER
	stack.mouse_filter = Control.MOUSE_FILTER_IGNORE
	inner.add_child(stack)

	var icon_center: CenterContainer = CenterContainer.new()
	icon_center.custom_minimum_size = Vector2(ICON_BOX_SIZE, ICON_BOX_SIZE)
	icon_center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var icon: TextureRect = TextureRect.new()
	icon.texture = Art.item_icon_large(id)
	icon.custom_minimum_size = Vector2(ICON_BOX_SIZE, ICON_BOX_SIZE)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if stock <= 0:
		icon.modulate = Color(0.58, 0.56, 0.64)
	var ground: TextureRect = _tex_rect(_shadow_texture())
	ground.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ground.stretch_mode = TextureRect.STRETCH_SCALE
	ground.show_behind_parent = true
	ground.position = Vector2(20.0, ICON_BOX_SIZE - 20.0)
	ground.size = Vector2(ICON_BOX_SIZE - 32.0, 22.0)
	icon.add_child(ground)
	icon_center.add_child(icon)
	stack.add_child(icon_center)

	var name_label: Label = Label.new()
	name_label.text = str(item.get("name", id))
	name_label.add_theme_font_override("font", f_ui)
	name_label.add_theme_font_size_override("font_size", 28)
	name_label.add_theme_color_override("font_color", KantoTheme.INK)
	name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	name_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	name_label.clip_text = true
	name_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	name_label.max_lines_visible = 2
	name_label.custom_minimum_size.y = NAME_HEIGHT
	name_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stack.add_child(name_label)

	var desc_label: Label = Label.new()
	desc_label.text = str(item.get("buff_text", ""))
	desc_label.add_theme_font_override("font", f_reg)
	desc_label.add_theme_font_size_override("font_size", 26)
	desc_label.add_theme_color_override("font_color", MUTE_TEXT)
	desc_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	desc_label.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	desc_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	desc_label.clip_text = true
	desc_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	desc_label.custom_minimum_size.y = DESC_HEIGHT
	desc_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stack.add_child(desc_label)

	var price_pill: PanelContainer = PanelContainer.new()
	price_pill.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	price_pill.custom_minimum_size = Vector2(140, 50)
	price_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var psb: StyleBoxFlat = StyleBoxFlat.new()
	psb.bg_color = KantoTheme.INK
	psb.set_corner_radius_all(8)
	psb.content_margin_left = 14
	psb.content_margin_right = 14
	price_pill.add_theme_stylebox_override("panel", psb)
	var price_lbl: Label = Label.new()
	price_lbl.text = "₱%d" % price
	price_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	price_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	price_lbl.add_theme_font_override("font", f_ui)
	price_lbl.add_theme_font_size_override("font_size", 32)
	price_lbl.add_theme_color_override("font_color", Color("ffe592"))
	price_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	price_pill.add_child(price_lbl)
	stack.add_child(price_pill)

	# Corner overlays: TINGI tag + stock count pill
	var overlay: Control = Control.new()
	overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(overlay)

	var stock_pill: PanelContainer = PanelContainer.new()
	var ssb: StyleBoxFlat = StyleBoxFlat.new()
	ssb.bg_color = Color("2f8a4a") if stock > 3 else (Color("b35f18") if stock > 0 else Color("7a6d66"))
	ssb.set_corner_radius_all(6)
	ssb.border_color = KantoTheme.INK
	ssb.set_border_width_all(2)
	ssb.content_margin_left = 10
	ssb.content_margin_right = 10
	ssb.content_margin_top = 2
	ssb.content_margin_bottom = 2
	stock_pill.add_theme_stylebox_override("panel", ssb)
	stock_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var stock_lbl: Label = Label.new()
	stock_lbl.text = "x%d" % stock if stock > 0 else "OUT"
	stock_lbl.add_theme_font_override("font", f_ui)
	stock_lbl.add_theme_font_size_override("font_size", 26)
	stock_lbl.add_theme_color_override("font_color", Color.WHITE)
	stock_pill.add_child(stock_lbl)
	overlay.add_child(stock_pill)
	stock_pill.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT, Control.PRESET_MODE_MINSIZE, 14)
	stock_pill.grow_horizontal = Control.GROW_DIRECTION_BEGIN

	if bool(item.get("tingi", false)):
		var tingi: TextureRect = _tex_rect(Art.tingi_tag())
		overlay.add_child(tingi)
		tingi.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT, Control.PRESET_MODE_MINSIZE, 12)

	var dim: ColorRect = ColorRect.new()
	dim.color = Color(0.17, 0.11, 0.08, 0.42)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.set_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 6)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dim.visible = stock <= 0
	overlay.add_child(dim)

	var stamp: TextureRect = _tex_rect(Art.sold_out_stamp())
	stamp.visible = stock <= 0
	overlay.add_child(stamp)
	stamp.set_anchors_and_offsets_preset(Control.PRESET_CENTER, Control.PRESET_MODE_MINSIZE)
	stamp.position.y -= 18
	card.set_meta("dim", dim)
	card.set_meta("pill", stock_pill)
	card.set_meta("stock_label", stock_lbl)
	card.set_meta("icon", icon)
	card.set_meta("stamp", stamp)
	return card


func _on_card_pressed(id: StringName) -> void:
	if _selected == id:
		add_pressed.emit(id)
		return
	_selected = id
	_refresh_selection()
	item_selected.emit(id)


func _refresh_selection() -> void:
	for id: StringName in _cards.keys():
		var card: Button = _cards[id]
		var is_sel: bool = (id == _selected)
		if is_sel:
			var normal: StyleBoxFlat = StyleBoxFlat.new()
			normal.bg_color = Color("fff3c4")
			normal.border_color = KantoTheme.TEAL
			normal.set_border_width_all(6)
			normal.set_corner_radius_all(8)
			normal.shadow_color = KantoTheme.INK
			normal.shadow_offset = Vector2(0, 5)
			normal.shadow_size = 2
			var hover: StyleBoxFlat = normal.duplicate() as StyleBoxFlat
			hover.bg_color = Color("fff8dc")
			var pressed: StyleBoxFlat = normal.duplicate() as StyleBoxFlat
			pressed.bg_color = Color("f6e39c")
			card.add_theme_stylebox_override("normal", normal)
			card.add_theme_stylebox_override("hover", hover)
			card.add_theme_stylebox_override("pressed", pressed)
		else:
			card.add_theme_stylebox_override("normal", KantoTheme.box(KantoTheme.PAPER, 3, 4))
			card.add_theme_stylebox_override("hover", KantoTheme.box(KantoTheme.PAPER.lightened(0.18), 3, 4))
			card.add_theme_stylebox_override("pressed", KantoTheme.box(KantoTheme.PAPER.darkened(0.08), 3, 4))
		card.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	var can_add: bool = false
	for item: Dictionary in _items:
		if StringName(str(item.get("id", ""))) == _selected:
			can_add = int(item.get("stock", 0)) > 0
			break
	if _add_btn != null:
		_add_btn.disabled = not can_add


# ================================================================ layout and small helpers

func _apply_layout() -> void:
	_customer_scale = 5 if size.x >= 1240.0 else 4
	_place_pila.call_deferred()


func _place_pila(glide: bool = false) -> void:
	if _pila == null:
		return
	var slot: float = 16.0 * _customer_scale
	for i: int in range(_pila_customers.size()):
		var holder: Node2D = _pila_customers[i]
		var sprite: AnimatedSprite2D = holder.get_meta("sprite")
		var shadow: Sprite2D = holder.get_meta("shadow")
		var tex: Texture2D = sprite.sprite_frames.get_frame_texture(&"idle", 0)
		sprite.scale = Vector2(_customer_scale, _customer_scale)
		sprite.position = Vector2(-tex.get_width() * _customer_scale * 0.5, -tex.get_height() * _customer_scale)
		shadow.scale = Vector2(_customer_scale, _customer_scale) * 0.5
		var spot := Vector2(_pila.size.x - slot * (i + 1) + slot * 0.5 - 12.0, _pila.size.y - 6.0)
		var fresh: bool = not holder.has_meta("spot")
		holder.set_meta("spot", spot)
		if holder.has_meta("move"):
			(holder.get_meta("move") as Tween).kill()
			holder.remove_meta("move")
		if not glide or PanelAnim.reduced_motion():
			holder.position = spot
			holder.modulate.a = 1.0
			continue
		if fresh:
			# Kids join from the back of the line; a singit drops in from above.
			holder.position = spot + (Vector2(0, -36) if i == 0 and _pila_customers.size() > 1 else Vector2(-48, 0))
			holder.modulate.a = 0.0
		var tween: Tween = holder.create_tween().set_parallel(true)
		tween.tween_property(holder, "position", spot, 0.25).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		tween.tween_property(holder, "modulate:a", 1.0, 0.15)
		holder.set_meta("move", tween)


func _tex_rect(tex: Texture2D) -> TextureRect:
	var r: TextureRect = TextureRect.new()
	r.texture = tex
	r.stretch_mode = TextureRect.STRETCH_KEEP
	r.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return r


static var _shadow_tex: ImageTexture = null


func _shadow_texture() -> ImageTexture:
	if _shadow_tex == null:
		var img: Image = Image.create_empty(32, 10, false, Image.FORMAT_RGBA8)
		for y: int in range(10):
			for x: int in range(32):
				var dx: float = (x + 0.5 - 16.0) / 16.0
				var dy: float = (y + 0.5 - 5.0) / 5.0
				if dx * dx + dy * dy <= 1.0:
					img.set_pixel(x, y, Color(0.1, 0.06, 0.12, 0.38))
		_shadow_tex = ImageTexture.create_from_image(img)
	return _shadow_tex
