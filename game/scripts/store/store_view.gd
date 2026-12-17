extends Control
## Sari-Sari Store screen: VISUAL ONLY. No prices, stock, cart or queue rules live here.
## The store backend pushes plain values in (set_* / show_*) and listens to the signals.
## Items are shown as cards, up to CARD_SLOTS at a time; the backend decides which shelf is on show
## and calls set_items() again after prev_pressed / next_pressed.

const Art := preload("res://scripts/art/store_art.gd")

signal prev_pressed
signal next_pressed
signal item_selected(item_id: StringName)
signal add_pressed(item_id: StringName)
signal undo_pressed
signal buy_pressed
signal leave_pressed

const CARD_SLOTS: int = 4
const BAD_TEXT: Color = Color("b32d27")

var _items: Array = []
var _selected: StringName = &""
var _cards: Dictionary = {}

var _pesos_label: Label
var _cards_row: HBoxContainer
var _pila: Control
var _pila_customers: Array[Node2D] = []
var _bubbles: Dictionary = {}
var _customer_scale: int = 4

var _detail_icon: TextureRect
var _detail_name: Label
var _detail_price: Label
var _detail_buff: Label
var _detail_tingi: TextureRect
var _detail_add: Button
var _detail_box: VBoxContainer
var _detail_empty: Label

var _lines_box: VBoxContainer
var _total_label: Label
var _error_label: Label
var _undo_btn: Button
var _buy_btn: Button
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


# ================================================================ public display API

func set_pesos(n: int) -> void:
	_pesos_label.text = str(n)


## items: Array of Dictionary {id, name, price, stock, tingi, buff_text}.
func set_items(items: Array) -> void:
	_items = items.slice(0, CARD_SLOTS)
	var keep: bool = false
	for item: Dictionary in _items:
		if StringName(str(item.get("id", ""))) == _selected:
			keep = true
	if not keep:
		_selected = StringName(str(_items[0].get("id", ""))) if not _items.is_empty() else &""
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
	_refresh_selection()


## lines: Array of Dictionary {id, name, qty, price (each), subtotal (optional)}.
func set_cart(lines: Array, total: int) -> void:
	for child: Node in _lines_box.get_children():
		_lines_box.remove_child(child)
		child.queue_free()
	if lines.is_empty():
		var empty: VBoxContainer = VBoxContainer.new()
		empty.alignment = BoxContainer.ALIGNMENT_CENTER
		empty.size_flags_vertical = Control.SIZE_EXPAND_FILL
		var rec: TextureRect = _tex_rect(Art.receipt_strip(2))
		rec.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		rec.modulate = Color(1, 1, 1, 0.55)
		empty.add_child(rec)
		var hint: Label = Label.new()
		hint.text = "Empty for now."
		hint.theme_type_variation = &"Hint"
		hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		empty.add_child(hint)
		_lines_box.add_child(empty)
	for line: Dictionary in lines:
		var qty: int = int(line.get("qty", 1))
		var each: int = int(line.get("price", 0))
		var sub: int = int(line.get("subtotal", each * qty))
		var row: HBoxContainer = HBoxContainer.new()
		row.add_theme_constant_override("separation", 6)
		var name_l: Label = Label.new()
		name_l.text = str(line.get("name", "?"))
		name_l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		name_l.clip_text = true
		name_l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		row.add_child(name_l)
		var qty_l: Label = Label.new()
		qty_l.text = "x%d" % qty
		qty_l.theme_type_variation = &"Hint"
		row.add_child(qty_l)
		var price_l: Label = Label.new()
		price_l.text = "₱%d" % sub
		price_l.custom_minimum_size.x = 46
		price_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		row.add_child(price_l)
		_lines_box.add_child(row)
		var dash: HSeparator = HSeparator.new()
		dash.add_theme_constant_override("separation", 2)
		dash.modulate = Color(1, 1, 1, 0.35)
		_lines_box.add_child(dash)
	_total_label.text = "₱%d" % total
	_undo_btn.disabled = lines.is_empty()
	_buy_btn.disabled = lines.is_empty()


## customers: Array of int variants 0..3, or Dictionary {variant}. Index 0 is the front of the line (nearest the window).
func set_pila(customers: Array) -> void:
	for node: Node2D in _pila_customers:
		node.queue_free()
	_pila_customers.clear()
	# untyped: a faded bubble is already freed, and a typed loop variable would error on it
	for bubble: Variant in _bubbles.values():
		if is_instance_valid(bubble):
			(bubble as Control).queue_free()
	_bubbles.clear()
	var order: Array = range(customers.size())
	order.reverse()
	for at: int in order:
		var entry: Variant = customers[at]
		var variant: int = int(entry.get("variant", 0)) if entry is Dictionary else int(entry)
		var holder: Node2D = Node2D.new()
		var shadow: Sprite2D = Sprite2D.new()
		shadow.texture = _shadow_texture()
		shadow.centered = true
		holder.add_child(shadow)
		var sprite: AnimatedSprite2D = AnimatedSprite2D.new()
		sprite.sprite_frames = Art.customer_frames(variant)
		sprite.centered = false
		sprite.play(&"idle")
		sprite.frame = at % 2
		holder.add_child(sprite)
		holder.set_meta("sprite", sprite)
		holder.set_meta("shadow", shadow)
		_pila.add_child(holder)
		_pila_customers.push_front(holder)
	_place_pila()


## A speech bubble over customer `who_index` (0 = front of the line). Fades by itself.
func show_bubble(who_index: int, text: String) -> void:
	if who_index < 0 or who_index >= _pila_customers.size():
		return
	if _bubbles.has(who_index) and is_instance_valid(_bubbles[who_index]):
		(_bubbles[who_index] as Control).queue_free()
	# a plain Control, not a container, so the tail can sit under the speaker even when the body is clamped
	var box: Control = Control.new()
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var panel: PanelContainer = PanelContainer.new()
	panel.add_theme_stylebox_override("panel", Art.speech_bubble_style())
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var label: Label = Label.new()
	label.text = text
	panel.add_child(label)
	box.add_child(panel)
	var tail: TextureRect = _tex_rect(Art.bubble_tail())
	box.add_child(tail)
	_pila.add_child(box)
	_bubbles[who_index] = box
	var body: Vector2 = panel.get_combined_minimum_size()
	panel.size = body
	var holder: Node2D = _pila_customers[who_index]
	var sprite: AnimatedSprite2D = holder.get_meta("sprite")
	var left: float = clampf(holder.position.x - body.x * 0.5, 0.0, maxf(_pila.size.x - body.x + 8.0, 0.0))
	box.position = Vector2(left, holder.position.y + sprite.position.y - body.y - 14.0)
	tail.size = tail.texture.get_size()
	tail.position = Vector2(clampf(holder.position.x - left - tail.size.x * 0.5, 6.0, body.x - tail.size.x - 6.0), body.y - 3.0)
	var tween: Tween = box.create_tween()
	tween.tween_interval(2.0)
	tween.tween_property(box, "modulate:a", 0.0, 0.4)
	tween.tween_callback(box.queue_free)


func show_error(text: String) -> void:
	_error_label.text = text
	_error_label.modulate.a = 1.0
	_error_label.show()
	if _error_tween != null:
		_error_tween.kill()
	_error_tween = create_tween()
	_error_tween.tween_property(_error_label, "position:x", 5.0, 0.04)
	_error_tween.tween_property(_error_label, "position:x", -5.0, 0.06)
	_error_tween.tween_property(_error_label, "position:x", 0.0, 0.04)
	_error_tween.tween_interval(2.4)
	_error_tween.tween_property(_error_label, "modulate:a", 0.0, 0.4)
	_error_tween.tween_callback(_error_label.hide)


## Pops the SOLD OUT stamp on an item's card.
func show_sold_out(item_id: StringName) -> void:
	if not _cards.has(item_id):
		return
	var card: Button = _cards[item_id]
	var stamp: Control = card.get_meta("stamp")
	var dim: Control = card.get_meta("dim")
	dim.show()
	stamp.show()
	stamp.pivot_offset = stamp.size * 0.5
	stamp.scale = Vector2(1.6, 1.6)
	stamp.modulate.a = 0.0
	var tween: Tween = stamp.create_tween().set_parallel(true)
	tween.tween_property(stamp, "scale", Vector2.ONE, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_property(stamp, "modulate:a", 1.0, 0.1)


## Fills the screen with fake sample data and lets the arrow, add, undo and buy buttons play with it.
## Demo only: the real rules belong to the store backend.
func demo() -> void:
	_demo_items = [
		{"id": "candy", "name": "Candy", "price": 1, "stock": 30, "tingi": true, "buff_text": "Sold by the piece: buy even one."},
		{"id": "chichirya", "name": "Chichirya", "price": 7, "stock": 10, "tingi": false, "buff_text": "Just a salty snack."},
		{"id": "ice_candy", "name": "Ice Candy", "price": 5, "stock": 3, "tingi": false, "buff_text": "Patintero buff: run faster!"},
		{"id": "softdrinks", "name": "Softdrinks", "price": 12, "stock": 6, "tingi": false, "buff_text": "Pogs buff: wider sweet spot next match."},
		{"id": "blind_pack", "name": "Blind Pack", "price": 10, "stock": 5, "tingi": false, "buff_text": "3 random pogs inside!"},
		{"id": "slammer_bigat", "name": "Bigat Slammer", "price": 25, "stock": 1, "tingi": false, "buff_text": "Heavyweight: stronger flip, smaller sweet spot."},
		{"id": "slammer_gilid", "name": "Gilid Slammer", "price": 25, "stock": 0, "tingi": false, "buff_text": "Wide edge: bigger sweet spot, lighter flip."},
	]
	set_pesos(87)
	_demo_page = 0
	_demo_lines = [
		{"id": "candy", "name": "Candy", "qty": 3, "price": 1},
		{"id": "ice_candy", "name": "Ice candy", "qty": 1, "price": 5},
		{"id": "blind_pack", "name": "Blind pack", "qty": 2, "price": 10},
	]
	_demo_show()
	set_pila([0, 2, 1])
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
				show_error("Sold out na ang " + str(item["name"]) + "!")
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
	var bg: TextureRect = TextureRect.new()
	bg.texture = Art.shelf_background()
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)

	var margin: MarginContainer = MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for side: String in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 12)
	add_child(margin)
	var cols: HBoxContainer = HBoxContainer.new()
	cols.add_theme_constant_override("separation", 12)
	cols.mouse_filter = Control.MOUSE_FILTER_IGNORE
	margin.add_child(cols)

	var left: VBoxContainer = VBoxContainer.new()
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cols.add_child(left)
	var right: VBoxContainer = VBoxContainer.new()
	right.custom_minimum_size.x = 300
	right.add_theme_constant_override("separation", 8)
	right.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cols.add_child(right)

	# header: pesos
	var header: HBoxContainer = HBoxContainer.new()
	header.mouse_filter = Control.MOUSE_FILTER_IGNORE
	left.add_child(header)
	var pesos: PanelContainer = PanelContainer.new()
	var pesos_row: HBoxContainer = HBoxContainer.new()
	pesos_row.add_theme_constant_override("separation", 8)
	pesos_row.add_child(_tex_rect(Art.coin()))
	_pesos_label = Label.new()
	_pesos_label.theme_type_variation = &"Heading"
	pesos_row.add_child(_pesos_label)
	pesos.add_child(pesos_row)
	header.add_child(pesos)
	var spacer: Control = Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	left.add_child(spacer)

	# bottom: pila + shelf cards
	var bottom: HBoxContainer = HBoxContainer.new()
	bottom.add_theme_constant_override("separation", 8)
	bottom.mouse_filter = Control.MOUSE_FILTER_IGNORE
	left.add_child(bottom)
	_pila = Control.new()
	_pila.custom_minimum_size = Vector2(274, 184)
	_pila.z_index = 1
	_pila.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bottom.add_child(_pila)
	_pila.resized.connect(_place_pila)
	var tag: HBoxContainer = HBoxContainer.new()
	tag.add_theme_constant_override("separation", 6)
	tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tag.add_child(_tex_rect(Art.queue_arrow()))
	var tag_label: Label = Label.new()
	tag_label.text = "Line"
	tag_label.theme_type_variation = &"OnDark"
	tag.add_child(tag_label)
	tag.position = Vector2(2, -74)
	_pila.add_child(tag)

	var shelf: PanelContainer = PanelContainer.new()
	shelf.theme_type_variation = &"Dark"
	shelf.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bottom.add_child(shelf)
	_cards_row = HBoxContainer.new()
	_cards_row.add_theme_constant_override("separation", 6)
	shelf.add_child(_cards_row)
	var prev_btn: Button = _arrow_button("left", "Previous shelf")
	prev_btn.pressed.connect(func() -> void: prev_pressed.emit())
	_cards_row.add_child(prev_btn)
	var next_btn: Button = _arrow_button("right", "Next shelf")
	next_btn.pressed.connect(func() -> void: next_pressed.emit())
	_cards_row.add_child(next_btn)

	# right column
	var leave: Button = Button.new()
	leave.text = "Leave"
	leave.icon = Art.leave_icon()
	leave.expand_icon = false
	leave.pressed.connect(func() -> void: leave_pressed.emit())
	right.add_child(leave)
	right.add_child(_build_detail())
	right.add_child(_build_cart())


func _build_detail() -> PanelContainer:
	var panel: PanelContainer = PanelContainer.new()
	var stack: VBoxContainer = VBoxContainer.new()
	stack.add_theme_constant_override("separation", 6)
	panel.add_child(stack)
	_detail_empty = Label.new()
	_detail_empty.text = "Pick an item to inspect."
	_detail_empty.theme_type_variation = &"Hint"
	_detail_empty.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	stack.add_child(_detail_empty)
	_detail_box = VBoxContainer.new()
	_detail_box.add_theme_constant_override("separation", 6)
	stack.add_child(_detail_box)
	var top: HBoxContainer = HBoxContainer.new()
	top.add_theme_constant_override("separation", 10)
	_detail_box.add_child(top)
	var frame: PanelContainer = PanelContainer.new()
	frame.theme_type_variation = &"Inset"
	_detail_icon = _tex_rect(null)
	frame.add_child(_detail_icon)
	top.add_child(frame)
	var info: VBoxContainer = VBoxContainer.new()
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info.add_theme_constant_override("separation", 2)
	top.add_child(info)
	_detail_name = Label.new()
	_detail_name.theme_type_variation = &"Heading"
	_detail_name.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	info.add_child(_detail_name)
	var price_row: HBoxContainer = HBoxContainer.new()
	price_row.add_theme_constant_override("separation", 6)
	price_row.add_child(_tex_rect(Art.coin()))
	_detail_price = Label.new()
	_detail_price.theme_type_variation = &"Heading"
	price_row.add_child(_detail_price)
	_detail_tingi = _tex_rect(Art.tingi_tag())
	price_row.add_child(_detail_tingi)
	info.add_child(price_row)
	_detail_buff = Label.new()
	_detail_buff.theme_type_variation = &"Hint"
	_detail_buff.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_detail_buff.custom_minimum_size.y = 46
	_detail_box.add_child(_detail_buff)
	_detail_add = Button.new()
	_detail_add.text = "Add to basket"
	_detail_add.theme_type_variation = &"TealButton"
	_detail_add.icon = Art.cart_icon()
	_detail_add.pressed.connect(func() -> void: add_pressed.emit(_selected))
	_detail_box.add_child(_detail_add)
	return panel


func _build_cart() -> PanelContainer:
	var panel: PanelContainer = PanelContainer.new()
	panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var stack: VBoxContainer = VBoxContainer.new()
	stack.add_theme_constant_override("separation", 6)
	panel.add_child(stack)
	var title: HBoxContainer = HBoxContainer.new()
	title.add_theme_constant_override("separation", 8)
	title.add_child(_tex_rect(Art.cart_icon()))
	var title_label: Label = Label.new()
	title_label.text = "Basket"
	title_label.theme_type_variation = &"Heading"
	title.add_child(title_label)
	stack.add_child(title)
	var paper: PanelContainer = PanelContainer.new()
	paper.theme_type_variation = &"Inset"
	paper.size_flags_vertical = Control.SIZE_EXPAND_FILL
	stack.add_child(paper)
	var scroll: ScrollContainer = ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	paper.add_child(scroll)
	_lines_box = VBoxContainer.new()
	_lines_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_lines_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_lines_box.add_theme_constant_override("separation", 2)
	scroll.add_child(_lines_box)
	var total_row: HBoxContainer = HBoxContainer.new()
	total_row.add_theme_constant_override("separation", 8)
	var total_name: Label = Label.new()
	total_name.text = "Total"
	total_name.theme_type_variation = &"Heading"
	total_name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	total_row.add_child(total_name)
	total_row.add_child(_tex_rect(Art.coin()))
	_total_label = Label.new()
	_total_label.theme_type_variation = &"Heading"
	total_row.add_child(_total_label)
	stack.add_child(total_row)
	var error_holder: Control = Control.new()
	error_holder.custom_minimum_size.y = 26
	stack.add_child(error_holder)
	_error_label = Label.new()
	_error_label.set_anchors_preset(Control.PRESET_FULL_RECT)
	_error_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_error_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_error_label.add_theme_color_override("font_color", BAD_TEXT)
	_error_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_error_label.hide()
	error_holder.add_child(_error_label)
	var buttons: HBoxContainer = HBoxContainer.new()
	buttons.add_theme_constant_override("separation", 8)
	stack.add_child(buttons)
	_undo_btn = Button.new()
	_undo_btn.text = "Undo"
	_undo_btn.icon = Art.undo_icon()
	_undo_btn.pressed.connect(func() -> void: undo_pressed.emit())
	buttons.add_child(_undo_btn)
	_buy_btn = Button.new()
	_buy_btn.text = "Buy"
	_buy_btn.theme_type_variation = &"TealButton"
	_buy_btn.icon = Art.coin()
	_buy_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_buy_btn.pressed.connect(func() -> void: buy_pressed.emit())
	buttons.add_child(_buy_btn)
	return panel


func _arrow_button(icon_name: String, tip: String) -> Button:
	var b: Button = Button.new()
	b.icon = PixelIcons.icon_24(icon_name)
	b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	b.size_flags_vertical = Control.SIZE_EXPAND_FILL
	b.custom_minimum_size.x = 38
	b.tooltip_text = tip
	return b


func _make_card(item: Dictionary) -> Button:
	var id: StringName = StringName(str(item.get("id", "")))
	var stock: int = int(item.get("stock", 0))
	var card: Button = Button.new()
	card.set_meta("card", true)
	card.custom_minimum_size = Vector2(108, 170)
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.pressed.connect(_on_card_pressed.bind(id))
	var inner: MarginContainer = MarginContainer.new()
	inner.set_anchors_preset(Control.PRESET_FULL_RECT)
	inner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	inner.add_theme_constant_override("margin_left", 8)
	inner.add_theme_constant_override("margin_top", 8)
	inner.add_theme_constant_override("margin_right", 10)
	inner.add_theme_constant_override("margin_bottom", 10)
	card.add_child(inner)
	var stack: VBoxContainer = VBoxContainer.new()
	stack.add_theme_constant_override("separation", 2)
	stack.mouse_filter = Control.MOUSE_FILTER_IGNORE
	inner.add_child(stack)
	var icon_center: CenterContainer = CenterContainer.new()
	icon_center.custom_minimum_size.y = 78
	icon_center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var icon: TextureRect = _tex_rect(Art.item_icon_large(id))
	if stock <= 0:
		icon.modulate = Color(0.62, 0.6, 0.68)
	icon_center.add_child(icon)
	stack.add_child(icon_center)
	var name_label: Label = Label.new()
	name_label.text = str(item.get("name", id))
	name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	name_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	name_label.custom_minimum_size.y = 46
	name_label.size_flags_vertical = Control.SIZE_EXPAND_FILL
	name_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stack.add_child(name_label)
	var price_center: CenterContainer = CenterContainer.new()
	price_center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	price_center.add_child(_tex_rect(Art.price_tag(int(item.get("price", 0)))))
	stack.add_child(price_center)
	# corner overlays
	var overlay: Control = Control.new()
	overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(overlay)
	var badge: TextureRect = _tex_rect(Art.stock_badge(stock))
	overlay.add_child(badge)
	badge.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT, Control.PRESET_MODE_MINSIZE, 7)
	if bool(item.get("tingi", false)):
		var tingi: TextureRect = _tex_rect(Art.tingi_tag())
		overlay.add_child(tingi)
		tingi.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT, Control.PRESET_MODE_MINSIZE, 7)
	var dim: ColorRect = ColorRect.new()
	dim.color = Color(0.17, 0.11, 0.08, 0.42)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.set_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 5)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dim.visible = stock <= 0
	overlay.add_child(dim)
	var stamp: TextureRect = _tex_rect(Art.sold_out_stamp())
	stamp.visible = stock <= 0
	overlay.add_child(stamp)
	stamp.set_anchors_and_offsets_preset(Control.PRESET_CENTER, Control.PRESET_MODE_MINSIZE)
	stamp.position.y -= 14
	card.set_meta("dim", dim)
	card.set_meta("stamp", stamp)
	return card


func _on_card_pressed(id: StringName) -> void:
	_selected = id
	_refresh_selection()
	item_selected.emit(id)


func _refresh_selection() -> void:
	for id: StringName in _cards.keys():
		var card: Button = _cards[id]
		var fill: Color = KantoTheme.GOLD.lightened(0.5) if id == _selected else KantoTheme.PAPER
		card.add_theme_stylebox_override("normal", KantoTheme.box(fill, 3, 4))
		card.add_theme_stylebox_override("hover", KantoTheme.box(fill.lightened(0.25), 3, 4))
		card.add_theme_stylebox_override("pressed", KantoTheme.box(fill.darkened(0.1), 3, 4))
	var shown: Dictionary = {}
	for item: Dictionary in _items:
		if StringName(str(item.get("id", ""))) == _selected:
			shown = item
	_detail_box.visible = not shown.is_empty()
	_detail_empty.visible = shown.is_empty()
	if shown.is_empty():
		return
	_detail_icon.texture = Art.item_icon_large(_selected)
	_detail_name.text = str(shown.get("name", ""))
	_detail_price.text = "%d" % int(shown.get("price", 0))
	_detail_buff.text = str(shown.get("buff_text", ""))
	_detail_tingi.visible = bool(shown.get("tingi", false))


# ================================================================ layout and small helpers

func _apply_layout() -> void:
	var wide: bool = size.x >= 1240.0
	_customer_scale = 5 if wide else 4
	_pila.custom_minimum_size = Vector2(274 if wide else 212, 184)
	_place_pila.call_deferred()


func _place_pila() -> void:
	var slot: float = 13.0 * _customer_scale
	for i: int in range(_pila_customers.size()):
		var holder: Node2D = _pila_customers[i]
		var sprite: AnimatedSprite2D = holder.get_meta("sprite")
		var shadow: Sprite2D = holder.get_meta("shadow")
		var tex: Texture2D = sprite.sprite_frames.get_frame_texture(&"idle", 0)
		sprite.scale = Vector2(_customer_scale, _customer_scale)
		sprite.position = Vector2(-tex.get_width() * _customer_scale * 0.5, -tex.get_height() * _customer_scale)
		shadow.scale = Vector2(_customer_scale, _customer_scale) * 0.5
		holder.position = Vector2(_pila.size.x - slot * (i + 1) + slot * 0.5 - 4.0, _pila.size.y - 6.0)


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
