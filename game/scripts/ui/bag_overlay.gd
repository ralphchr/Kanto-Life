extends Control
## Pad-paper + stickers Bag overlay: displays pesos, pogs-in-bag, and 5 item slots.

signal closed

const BAG_DIR := "res://ui/kanto_ui_final/bag/"
const SHARED_DIR := "res://ui/kanto_ui_final/shared/"
const FONT_SEMIBOLD := "res://fonts/pixelify_kanto/PixelifyKanto-SemiBold.ttf"
const FONT_BOLD := "res://fonts/pixelify_kanto/PixelifyKanto-Bold.ttf"

const COL_INK := Color("2b1d14")
const COL_BLUE := Color("2b3a67")
const COL_MUTED := Color("5a6a90")

var _pesos: int = 0
var _bag_count: int = 0
var _pesos_val_lbl: Label = null
var _pogs_val_lbl: Label = null
var _hint_lbl: Label = null
var _grid: GridContainer = null
var _back_btn: TextureButton = null
var _slot_tex: Texture2D = null


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST

	var f_semi: FontFile = load(FONT_SEMIBOLD) as FontFile
	var f_bold: FontFile = load(FONT_BOLD) as FontFile
	_slot_tex = load(BAG_DIR + "item_slot_empty.png") as Texture2D

	var dim := ColorRect.new()
	dim.color = Color(0.08, 0.03, 0.1, 0.6)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(dim)

	# Draw order: page first, then title, then everything else
	_add_tex(BAG_DIR + "bag_page.png", 353, 84)
	_add_tex(BAG_DIR + "bag_title.png", 566, 71)

	# Pesos row
	_add_tex(SHARED_DIR + "hud_icon_coin.png", 474, 198)
	_make_label("Pesos", 532, 209, 65, 26, f_semi, 22, COL_BLUE)
	_pesos_val_lbl = _make_label(str(_pesos), 760, 202, 86, 41, f_bold, 34, COL_INK, HORIZONTAL_ALIGNMENT_RIGHT)

	# Pogs row
	_add_tex(SHARED_DIR + "hud_icon_pogs.png", 474, 264)
	_make_label("Pogs in bag", 532, 275, 118, 26, f_semi, 22, COL_BLUE)
	_pogs_val_lbl = _make_label(str(_bag_count), 760, 268, 86, 41, f_bold, 34, COL_INK, HORIZONTAL_ALIGNMENT_RIGHT)

	# Items section
	_add_tex(BAG_DIR + "label_items.png", 471, 347)

	_grid = GridContainer.new()
	_grid.columns = 5
	_grid.position = Vector2(474, 414)
	_grid.size = Vector2(366, 62)
	_grid.add_theme_constant_override("h_separation", 14)
	_grid.add_theme_constant_override("v_separation", 14)
	_grid.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for _i: int in range(5):
		var slot := TextureRect.new()
		slot.texture = _slot_tex
		slot.stretch_mode = TextureRect.STRETCH_KEEP
		slot.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		slot.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_grid.add_child(slot)
	add_child(_grid)

	_hint_lbl = _make_label("Items from the tindahan will show up here", 474, 498, 382, 19, f_semi, 16, COL_MUTED)

	# Back button (rect 539, 544 -> texture at rect - 7)
	_back_btn = TextureButton.new()
	_back_btn.name = "BackBtn"
	_back_btn.position = Vector2(539 - 7, 544 - 7)
	_back_btn.size = Vector2(224, 73)
	_back_btn.texture_normal = load(SHARED_DIR + "btn_back_normal.png") as Texture2D
	_back_btn.texture_hover = load(SHARED_DIR + "btn_back_hover.png") as Texture2D
	_back_btn.texture_focused = load(SHARED_DIR + "btn_back_hover.png") as Texture2D
	_back_btn.texture_pressed = load(SHARED_DIR + "btn_back_pressed.png") as Texture2D
	_back_btn.stretch_mode = TextureButton.STRETCH_KEEP
	_back_btn.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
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
	if _pesos_val_lbl != null:
		_pesos_val_lbl.text = str(_pesos)
	if _pogs_val_lbl != null:
		_pogs_val_lbl.text = str(_bag_count)


func set_items(item_textures: Array[Texture2D]) -> void:
	if _grid == null:
		return
	var has_items: bool = not item_textures.is_empty()
	if _hint_lbl != null:
		_hint_lbl.visible = not has_items
	for i: int in range(_grid.get_child_count()):
		var slot: TextureRect = _grid.get_child(i) as TextureRect
		for c: Node in slot.get_children():
			c.queue_free()
		if i < item_textures.size() and item_textures[i] != null:
			var icon := TextureRect.new()
			icon.texture = item_textures[i]
			icon.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
			icon.set_anchors_preset(Control.PRESET_FULL_RECT)
			icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
			slot.add_child(icon)


func _add_tex(path: String, x: int, y: int) -> TextureRect:
	var tr := TextureRect.new()
	tr.texture = load(path) as Texture2D
	tr.stretch_mode = TextureRect.STRETCH_KEEP
	tr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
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


func close() -> void:
	SoundBank.play_sfx(&"ui_close", self)
	closed.emit()
