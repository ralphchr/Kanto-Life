extends Control
## Pad-paper + stickers Bag overlay at 1920x1080: displays pesos, pogs-in-bag, and 5 item slots.

signal closed

const BAG_DIR := "res://ui/kanto_ui_1080p/bag/"
const SHARED_DIR := "res://ui/kanto_ui_1080p/shared/"

const COL_INK := Color("2b1d14")
const COL_BLUE := Color("2b3a67")
const COL_MUTED := Color("3a476e")

var _pesos: int = 0
var _bag_count: int = 0
var _pesos_val_lbl: Label = null
var _pogs_val_lbl: Label = null
var _hint_lbl: Label = null
var _grid: GridContainer = null
var _back_btn: TextureButton = null
var _slot_tex: Texture2D = null
var _items: Array = []


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP

	var f_semi: Font = KantoTheme.font_ui_semibold()
	var f_bold: Font = KantoTheme.font_ui()
	_slot_tex = load(BAG_DIR + "item_slot_empty.png") as Texture2D

	var dim := ColorRect.new()
	dim.color = Color(0.08, 0.03, 0.1, 0.6)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	PanelAnim.pop_in(self)

	# Draw order: page first, then frame, then title, then everything else
	_add_tex(BAG_DIR + "bag_page.png", 529, 126)
	XmasFrame.attach(self, Rect2(576.0, 171.0, 768.0, 768.0))
	_add_tex(BAG_DIR + "bag_title.png", 848, 106)

	# Pesos row
	_add_tex(SHARED_DIR + "hud_icon_coin.png", 711, 297)
	_make_label("Pesos", 798, 314, 98, 39, f_semi, 33, COL_BLUE)
	_pesos_val_lbl = _make_label(str(_pesos), 1140, 303, 130, 62, f_bold, 51, COL_INK, HORIZONTAL_ALIGNMENT_RIGHT)

	# Pogs row
	_add_tex(SHARED_DIR + "hud_icon_pogs.png", 711, 396)
	_make_label("Pogs in bag", 798, 412, 177, 39, f_semi, 33, COL_BLUE)
	_pogs_val_lbl = _make_label(str(_bag_count), 1140, 402, 128, 62, f_bold, 51, COL_INK, HORIZONTAL_ALIGNMENT_RIGHT)

	# Items section
	_add_tex(BAG_DIR + "label_items.png", 706, 520)

	_grid = GridContainer.new()
	_grid.columns = 6  # the store sells 6 kinds of carried item (blind packs open on purchase)
	_grid.position = Vector2(711, 621)
	_grid.size = Vector2(573, 93)
	_grid.add_theme_constant_override("h_separation", 3)
	_grid.add_theme_constant_override("v_separation", 21)
	_grid.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for _i: int in range(6):
		var slot := TextureRect.new()
		slot.texture = _slot_tex
		slot.stretch_mode = TextureRect.STRETCH_KEEP
		slot.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_grid.add_child(slot)
	add_child(_grid)

	_hint_lbl = _make_label("Items from the tindahan will show up here", 711, 747, 573, 36, f_semi, 28, COL_MUTED)
	set_items(_items)

	# Back button (rect 808, 816 -> texture at rect - (11, 12))
	_back_btn = TextureButton.new()
	_back_btn.name = "BackBtn"
	_back_btn.position = Vector2(808 - 11, 816 - 12)
	_back_btn.size = Vector2(337, 112)
	_back_btn.texture_normal = load(SHARED_DIR + "btn_back_normal.png") as Texture2D
	_back_btn.texture_hover = XmasUiArt.glow_texture(load(SHARED_DIR + "btn_back_hover.png") as Texture2D)
	_back_btn.texture_focused = XmasUiArt.glow_texture(load(SHARED_DIR + "btn_back_hover.png") as Texture2D)
	_back_btn.texture_pressed = XmasUiArt.glow_texture(load(SHARED_DIR + "btn_back_pressed.png") as Texture2D, XmasArt.DEEP_GOLD)
	_back_btn.stretch_mode = TextureButton.STRETCH_KEEP
	_back_btn.focus_mode = Control.FOCUS_ALL
	_back_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_back_btn.pressed.connect(close)
	add_child(_back_btn)

	SoundBank.play_sfx(&"ui_open", self)
	_back_btn.grab_focus.call_deferred()


func set_game_state(gs: Object) -> void:
	if gs == null:
		return
	var s: Dictionary = gs.call("get_hud_summary")
	_pesos = int(s.get("pesos", 0))
	_bag_count = int(s.get("bag_count", 0))
	if gs.has_method("get_items"):
		set_items(gs.call("get_items"))
	if _pesos_val_lbl != null:
		_pesos_val_lbl.text = str(_pesos)
	if _pogs_val_lbl != null:
		_pogs_val_lbl.text = str(_bag_count)


## items: [{id, qty}] from KantoGameState.get_items(). Shown in store-shelf order, one slot per kind with its count.
func set_items(items: Array) -> void:
	_items = items
	if _grid == null:
		return
	var counts: Dictionary = {}
	for entry: Variant in items:
		counts[StringName(String(entry["id"]))] = int(entry["qty"])
	var shown: Array[StringName] = []
	for id: StringName in StoreArt.ITEM_IDS:
		if counts.has(id):
			shown.append(id)
	if _hint_lbl != null:
		_hint_lbl.visible = shown.is_empty()
	for i: int in range(_grid.get_child_count()):
		var slot: TextureRect = _grid.get_child(i) as TextureRect
		for c: Node in slot.get_children():
			c.queue_free()
		if i >= shown.size():
			continue
		var icon := TextureRect.new()
		icon.texture = StoreArt.item_icon_large(shown[i])
		icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		icon.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
		icon.set_anchors_preset(Control.PRESET_FULL_RECT)
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		slot.add_child(icon)
		var qty := Label.new()
		qty.text = "x%d" % int(counts[shown[i]])
		qty.set_anchors_preset(Control.PRESET_FULL_RECT)
		qty.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		qty.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
		qty.mouse_filter = Control.MOUSE_FILTER_IGNORE
		qty.add_theme_font_override("font", KantoTheme.font_ui())
		qty.add_theme_font_size_override("font_size", 22)
		qty.add_theme_color_override("font_color", COL_INK)
		slot.add_child(qty)


func _add_tex(path: String, x: int, y: int) -> TextureRect:
	var tr := TextureRect.new()
	tr.texture = load(path) as Texture2D
	tr.stretch_mode = TextureRect.STRETCH_KEEP
	tr.position = Vector2(x, y)
	tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(tr)
	return tr


func _make_label(text: String, x: int, y: int, w: int, h: int, font: Font, sz: int, col: Color, align: HorizontalAlignment = HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	var lbl := Label.new()
	lbl.text = text
	lbl.position = Vector2(x, y)
	lbl.size = Vector2(w, h)
	lbl.horizontal_alignment = align
	lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lbl.add_theme_font_override("font", font)
	lbl.add_theme_font_size_override("font_size", sz)
	lbl.add_theme_color_override("font_color", col)
	lbl.add_theme_constant_override("outline_size", 0)
	lbl.add_theme_constant_override("shadow_offset_x", 0)
	lbl.add_theme_constant_override("shadow_offset_y", 0)
	lbl.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0))
	add_child(lbl)
	return lbl


## The key that opens the bag also closes it.
func _unhandled_key_input(event: InputEvent) -> void:
	if event.is_pressed() and not event.is_echo() and (event as InputEventKey).keycode == KEY_I:
		get_viewport().set_input_as_handled()
		close()


func close() -> void:
	if has_meta(&"closing"):
		return
	SoundBank.play_sfx(&"ui_close", self)
	await PanelAnim.pop_out(self)
	closed.emit()
