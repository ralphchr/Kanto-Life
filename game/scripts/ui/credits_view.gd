class_name CreditsView
extends Control
## Pad-paper + stickers Credits screen laid out at 1920x1080 over a dimmed backdrop.

signal sfx(id: StringName)
signal back_pressed

const CREDITS_DIR := "res://ui/kanto_ui_1080p/credits/"
const SHARED_DIR := "res://ui/kanto_ui_1080p/shared/"
const FONT_BOLD := "res://fonts/pixelify_kanto/PixelifyKanto-Bold.ttf"
const FONT_SEMIBOLD := "res://fonts/pixelify_kanto/PixelifyKanto-SemiBold.ttf"
const FONT_ATKINSON := "res://assets/fonts/AtkinsonHyperlegible-Regular.ttf"

const COL_INK := Color("2b1d14")
const COL_BLUE := Color("2b3a67")
const COL_ORANGE := Color("c25e2a")

var _back_btn: TextureButton = null


func _init() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP


func _ready() -> void:
	var f_bold: FontFile = load(FONT_BOLD) as FontFile
	var f_semi: FontFile = load(FONT_SEMIBOLD) as FontFile
	var f_atk: FontFile = load(FONT_ATKINSON) as FontFile

	# Draw order: page first, then title, then everything else
	_add_tex(CREDITS_DIR + "credits_page.png", 390, 39)
	_add_tex(CREDITS_DIR + "credits_title.png", 790, 25)
	XmasFrame.attach(self, Rect2(390.0, 40.0, 1140.0, 989.0))

	_add_tex(CREDITS_DIR + "label_group.png", 910, 175)
	_make_label("RCB Collectibles", 838, 254, 304, 39, f_bold, 39, COL_INK, HORIZONTAL_ALIGNMENT_CENTER)

	_add_tex(CREDITS_DIR + "label_code_art_sound.png", 790, 311)
	_make_wrapped("Made with all our creativity, our nostalgia, and the wish to be kids again, just one more Christmas break on the kanto.", 585, 390, 810, 78, f_atk, 27, COL_BLUE)

	_add_tex(CREDITS_DIR + "label_fonts.png", 911, 487)
	_make_wrapped("Jersey 10, Bungee, Atkinson Hyperlegible, and Pixelify Kanto (modified from Pixelify Sans). All under the SIL Open Font License.", 585, 566, 810, 78, f_atk, 27, COL_BLUE)

	_add_tex(CREDITS_DIR + "label_engine.png", 907, 662)
	_make_label("Godot 4, GDExtension", 814, 741, 351, 33, f_bold, 33, COL_INK, HORIZONTAL_ALIGNMENT_CENTER)

	_add_tex(CREDITS_DIR + "icon_thanks_pog.png", 775, 797)
	_make_label("Salamat sa paglalaro!", 828, 801, 324, 36, f_semi, 30, COL_ORANGE, HORIZONTAL_ALIGNMENT_CENTER)
	_add_tex(CREDITS_DIR + "icon_thanks_pog.png", 1162, 797)

	# Back button (rect 868, 906 -> texture at rect - (11, 12))
	_back_btn = TextureButton.new()
	_back_btn.name = "BackBtn"
	_back_btn.position = Vector2(868 - 11, 906 - 12)
	_back_btn.size = Vector2(337, 112)
	_back_btn.texture_normal = load(SHARED_DIR + "btn_back_normal.png") as Texture2D
	_back_btn.texture_hover = XmasUiArt.glow_texture(load(SHARED_DIR + "btn_back_hover.png") as Texture2D)
	_back_btn.texture_focused = XmasUiArt.glow_texture(load(SHARED_DIR + "btn_back_hover.png") as Texture2D)
	_back_btn.texture_pressed = XmasUiArt.glow_texture(load(SHARED_DIR + "btn_back_pressed.png") as Texture2D, XmasArt.DEEP_GOLD)
	_back_btn.stretch_mode = TextureButton.STRETCH_KEEP
	_back_btn.focus_mode = Control.FOCUS_ALL
	_back_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_back_btn.pressed.connect(func() -> void:
		sfx.emit(&"ui_close")
		back_pressed.emit())
	add_child(_back_btn)


func first_focus_control() -> Control:
	return _back_btn if _back_btn != null else self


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


func _make_wrapped(text: String, x: int, y: int, w: int, h: int, font: Font, sz: int, col: Color) -> Label:
	var lbl: Label = _make_label(text, x, y, w, h, font, sz, col, HORIZONTAL_ALIGNMENT_CENTER)
	lbl.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lbl.custom_minimum_size = Vector2(w, h)
	lbl.size = Vector2(w, h)
	return lbl
