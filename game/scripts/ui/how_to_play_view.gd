class_name HowToPlayView
extends Control
## Sticker-style How to Play screen laid out at 1280x720 over a dimmed backdrop.

signal sfx(id: StringName)
signal back_pressed

const ASSET_DIR := "res://ui/kanto_ui_final/how_to_play/"
const SHARED_DIR := "res://ui/kanto_ui_final/shared/"
const FONT_SEMIBOLD := "res://fonts/pixelify_kanto/PixelifyKanto-SemiBold.ttf"
const FONT_BOLD := "res://fonts/pixelify_kanto/PixelifyKanto-Bold.ttf"
const FONT_ATKINSON := "res://assets/fonts/AtkinsonHyperlegible-Regular.ttf"

const COL_INK := Color("2b1d14")
const COL_BLUE := Color("2b3a67")
const COL_MUTED := Color("5a6a90")

var _back_btn: TextureButton = null


func _init() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


func _ready() -> void:
	var f_semi: FontFile = load(FONT_SEMIBOLD) as FontFile
	var f_bold: FontFile = load(FONT_BOLD) as FontFile
	var f_atk: FontFile = load(FONT_ATKINSON) as FontFile

	# Background & title
	_add_tex("howto_page.png", 80, 39)
	_add_tex("howto_title.png", 493, 31)

	# Controls column
	_add_tex("label_controls.png", 197, 159)
	_add_tex("keys_wasd.png", 197, 220)
	_add_tex("key_e.png", 197, 317)
	_add_tex("keys_jim.png", 197, 361)
	_add_tex("key_space.png", 197, 405)
	_add_tex("keys_123.png", 197, 449)
	_add_tex("key_esc.png", 197, 493)

	_make_label("Walk", 344, 242, 133, 26, f_bold, 22, COL_BLUE)
	_make_label("around the kanto", 344, 268, 133, 18, f_semi, 15, COL_MUTED)
	_make_label("Talk / enter", 340, 326, 112, 22, f_semi, 19, COL_BLUE)
	_make_label("Album · Bag · Map", 340, 370, 151, 22, f_semi, 19, COL_BLUE)
	_make_label("Confirm / press", 340, 414, 145, 22, f_semi, 19, COL_BLUE)
	_make_label("Pick a pog or option", 340, 458, 185, 22, f_semi, 19, COL_BLUE)
	_make_label("Pause / back", 340, 502, 120, 22, f_semi, 19, COL_BLUE)

	# Around the Kanto column
	_add_tex("label_around_the_kanto.png", 581, 159)
	_add_tex("badge_pogs.png", 581, 223)
	_add_tex("tag_waiting_shed.png", 719, 218)
	_add_tex("chip_win_pogs.png", 1022, 234)
	_add_tex("badge_patintero.png", 581, 307)
	_add_tex("tag_chalk_court.png", 776, 302)
	_add_tex("chip_20_per_win.png", 1001, 317)
	_add_tex("badge_sari_sari.png", 581, 391)
	_add_tex("chip_shop.png", 1052, 402)
	_add_tex("badge_bunot_bunot.png", 581, 475)
	_add_tex("chip_legendary.png", 980, 486)

	_make_label("Pogs", 662, 222, 50, 25, f_bold, 21, COL_INK)
	_make_desc("Place a bet, play rock-paper-scissors, and slam. Face-up pogs are yours.", 662, 249, 347, 40, f_atk)

	_make_label("Patintero", 662, 306, 107, 25, f_bold, 21, COL_INK)
	_make_desc("Cross the court and get back without getting tagged.", 662, 333, 326, 40, f_atk)

	_make_label("Sari-Sari Store", 662, 400, 164, 25, f_bold, 21, COL_INK)
	_make_desc("Wait in line to buy snacks, blind packs, and slammers.", 662, 427, 377, 20, f_atk)

	_make_label("Bunot-Bunot", 662, 474, 137, 25, f_bold, 21, COL_INK)
	var bunot_desc := RichTextLabel.new()
	bunot_desc.bbcode_enabled = true
	bunot_desc.scroll_active = false
	bunot_desc.fit_content = false
	bunot_desc.position = Vector2(662, 501)
	bunot_desc.size = Vector2(305, 40)
	bunot_desc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bunot_desc.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	bunot_desc.add_theme_font_override("normal_font", f_atk)
	bunot_desc.add_theme_font_size_override("normal_font_size", 16)
	bunot_desc.add_theme_color_override("default_color", COL_BLUE)
	bunot_desc.text = "[img]res://ui/kanto_ui_final/shared/coin_inline.png[/img]5 per draw. The only place to find the 2 legendary pogs."
	add_child(bunot_desc)

	# Goal row
	_add_tex("label_goal.png", 197, 586)
	_make_label("Collect all 30 pogs for your album!", 297, 587, 595, 24, f_bold, 20, COL_INK)

	var slots := HBoxContainer.new()
	slots.position = Vector2(297, 617)
	slots.size = Vector2(595, 15)
	slots.add_theme_constant_override("separation", 5)
	slots.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var slot_tex: Texture2D = load(ASSET_DIR + "pog_slot_empty.png") as Texture2D
	for _i: int in range(30):
		var st := TextureRect.new()
		st.texture = slot_tex
		st.stretch_mode = TextureRect.STRETCH_KEEP
		st.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		st.mouse_filter = Control.MOUSE_FILTER_IGNORE
		slots.add_child(st)
	add_child(slots)

	# Back button (rect 908, 582 -> texture at rect - 7)
	_back_btn = TextureButton.new()
	_back_btn.name = "BackBtn"
	_back_btn.position = Vector2(908 - 7, 582 - 7)
	_back_btn.size = Vector2(224, 73)
	_back_btn.stretch_mode = TextureButton.STRETCH_KEEP
	_back_btn.texture_normal = load(SHARED_DIR + "btn_back_normal.png") as Texture2D
	_back_btn.texture_hover = load(SHARED_DIR + "btn_back_hover.png") as Texture2D
	_back_btn.texture_focused = load(SHARED_DIR + "btn_back_hover.png") as Texture2D
	_back_btn.texture_pressed = load(SHARED_DIR + "btn_back_pressed.png") as Texture2D
	_back_btn.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_back_btn.focus_mode = Control.FOCUS_ALL
	_back_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_back_btn.pressed.connect(func() -> void:
		sfx.emit(&"ui_close")
		back_pressed.emit())
	add_child(_back_btn)


func first_focus_control() -> Control:
	return _back_btn if _back_btn != null else self


func _add_tex(png_name: String, x: int, y: int) -> TextureRect:
	var tr: TextureRect = TextureRect.new()
	tr.texture = load(ASSET_DIR + png_name) as Texture2D
	tr.stretch_mode = TextureRect.STRETCH_KEEP
	tr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	tr.position = Vector2(x, y)
	tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(tr)
	return tr


func _make_label(text: String, x: int, y: int, w: int, h: int, font: Font, sz: int, col: Color) -> Label:
	var lbl: Label = Label.new()
	lbl.text = text
	lbl.position = Vector2(x, y)
	lbl.size = Vector2(w, h)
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


func _make_desc(text: String, x: int, y: int, w: int, h: int, font: Font) -> Label:
	var lbl: Label = _make_label(text, x, y, w, h, font, 16, COL_BLUE)
	lbl.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lbl.custom_minimum_size = Vector2(w, h)
	lbl.size = Vector2(w, h)
	lbl.add_theme_constant_override("line_spacing", -1)
	return lbl
