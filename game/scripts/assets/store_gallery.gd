extends Control
## Review screen: every Sari-Sari Store asset with its name. Scroll with the mouse wheel.

const Art := preload("res://scripts/art/store_art.gd")

var _scroll: ScrollContainer


func _ready() -> void:
	KantoTheme.apply(self)
	var back: Panel = Panel.new()
	back.add_theme_stylebox_override("panel", KantoTheme.checker_bg())
	back.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(back)
	_scroll = ScrollContainer.new()
	_scroll.set_anchors_preset(Control.PRESET_FULL_RECT)
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(_scroll)
	var margin: MarginContainer = MarginContainer.new()
	margin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for side: String in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 16)
	_scroll.add_child(margin)
	var box: VBoxContainer = VBoxContainer.new()
	box.add_theme_constant_override("separation", 14)
	margin.add_child(box)

	box.add_child(_heading("Item icons 32x32 (shown x4)  |  item_icon(id)"))
	var items: HFlowContainer = _flow(box)
	for id: StringName in Art.ITEM_IDS:
		items.add_child(_tile(Art.item_icon(id), String(id), 4))
	box.add_child(_heading("Large item icons 64x64 (shown x2)  |  item_icon_large(id)"))
	var large: HFlowContainer = _flow(box)
	for id: StringName in Art.ITEM_IDS:
		large.add_child(_tile(Art.item_icon_large(id), String(id), 2))

	box.add_child(_heading("Customers (Line)  |  customer_frames(variant 0..3), idle bob"))
	var crowd: HFlowContainer = _flow(box)
	for v: int in range(Art.CUSTOMER_VARIANTS):
		crowd.add_child(_customer_tile(v))

	box.add_child(_heading("UI art  |  names are the StoreArt function names"))
	var ui: HFlowContainer = _flow(box)
	ui.add_child(_tile(Art.coin(), "coin()", 2))
	ui.add_child(_tile(Art.price_tag(7), "price_tag(7)", 2))
	ui.add_child(_tile(Art.price_tag(25), "price_tag(25)", 2))
	ui.add_child(_tile(Art.stock_badge(12), "stock_badge(12)", 2))
	ui.add_child(_tile(Art.stock_badge(2), "stock_badge(2)", 2))
	ui.add_child(_tile(Art.stock_badge(0), "stock_badge(0)", 2))
	ui.add_child(_tile(Art.sold_out_stamp(), "sold_out_stamp()", 1))
	ui.add_child(_tile(Art.cart_icon(), "cart_icon()", 2))
	ui.add_child(_tile(Art.receipt_strip(3), "receipt_strip(3)", 2))
	ui.add_child(_tile(Art.undo_icon(), "undo_icon()", 2))
	ui.add_child(_tile(Art.leave_icon(), "leave_icon()", 2))
	ui.add_child(_tile(Art.tingi_tag(), "tingi_tag()", 2))
	ui.add_child(_tile(Art.queue_arrow(), "queue_arrow()", 2))
	ui.add_child(_tile(Art.bubble_tail(), "bubble_tail()", 2))
	ui.add_child(_bubble_tile())

	box.add_child(_heading("shelf_background() 640x360 (shown x1; the game shows it x2)"))
	box.add_child(_tile(Art.shelf_background(), "", 1))


func scroll_to(pixels: int) -> void:
	_scroll.scroll_vertical = pixels


func _heading(text: String) -> Label:
	var l: Label = Label.new()
	l.text = text
	l.theme_type_variation = &"OnDark"
	return l


func _flow(parent: Control) -> HFlowContainer:
	var f: HFlowContainer = HFlowContainer.new()
	f.add_theme_constant_override("h_separation", 18)
	f.add_theme_constant_override("v_separation", 14)
	parent.add_child(f)
	return f


func _tile(tex: Texture2D, label: String, scale: int) -> Control:
	var v: VBoxContainer = VBoxContainer.new()
	v.add_theme_constant_override("separation", 2)
	var r: TextureRect = TextureRect.new()
	r.texture = tex
	r.custom_minimum_size = tex.get_size() * float(scale)
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.stretch_mode = TextureRect.STRETCH_SCALE
	r.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	v.add_child(r)
	if label != "":
		var l: Label = Label.new()
		l.text = label
		l.theme_type_variation = &"OnDark"
		v.add_child(l)
	return v


func _customer_tile(variant: int) -> Control:
	var v: VBoxContainer = VBoxContainer.new()
	var holder: Control = Control.new()
	holder.custom_minimum_size = Vector2(16 * 4, 32 * 4)
	var s: AnimatedSprite2D = AnimatedSprite2D.new()
	s.sprite_frames = Art.customer_frames(variant)
	s.centered = false
	s.scale = Vector2(4, 4)
	s.position = Vector2(0, 0 if variant >= 2 else 8 * 4)
	s.play(&"idle")
	holder.add_child(s)
	v.add_child(holder)
	var l: Label = Label.new()
	l.text = "variant %d" % variant
	l.theme_type_variation = &"OnDark"
	v.add_child(l)
	return v


func _bubble_tile() -> Control:
	var v: VBoxContainer = VBoxContainer.new()
	var p: PanelContainer = PanelContainer.new()
	p.add_theme_stylebox_override("panel", Art.speech_bubble_style())
	var l: Label = Label.new()
	l.text = "Hey, I'm cutting in line!"
	p.add_child(l)
	v.add_child(p)
	var n: Label = Label.new()
	n.text = "speech_bubble_style()"
	n.theme_type_variation = &"OnDark"
	v.add_child(n)
	return v
