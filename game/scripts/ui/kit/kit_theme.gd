class_name KitTheme
extends RefCounted
## KantoTheme plus the kit's extra type variations. Use KitTheme.apply(root) instead of KantoTheme.apply(root)
## on any screen that uses kit components.
##
## Button variations : BigButton (orange, big) / BigTeal / BigDark / IconButton / Tab (toggle) / Row
## HSlider           : KitSlider
## PanelContainer    : Toast / Tooltip / Dialog / Bubble
## Label             : Splash / Caption / Dim

const INK: Color = KantoTheme.INK

static var _cached: Theme = null


static func apply(root: Control) -> void:
	root.theme = build()
	root.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


static func build() -> Theme:
	if _cached != null:
		return _cached
	var t: Theme = KantoTheme.build().duplicate() as Theme

	# ---- big menu buttons
	_button(t, "BigButton", KantoTheme.ORANGE, INK, 14, 36)
	_button(t, "BigTeal", KantoTheme.TEAL, KantoTheme.CREAM, 14, 36)
	_button(t, "BigDark", Color("5a4030"), KantoTheme.CREAM, 14, 36)
	_button(t, "IconButton", KantoTheme.PAPER, INK, 6, KantoTheme.FS_BODY)
	_button(t, "Tab", KantoTheme.PAPER_DARK, INK, 8, KantoTheme.FS_BODY)
	# A toggled tab is the "pressed" look, kept raised so a row of tabs reads as one selected card.
	t.set_stylebox("pressed", "Tab", KantoTheme._tex_box(KantoTheme.ORANGE, 3, 0, 8))
	t.set_stylebox("hover_pressed", "Tab", KantoTheme._tex_box(KantoTheme.ORANGE.lightened(0.2), 3, 0, 8))
	t.set_color("font_hover_pressed_color", "Tab", INK)
	_button(t, "Row", KantoTheme.PAPER, INK, 4, KantoTheme.FS_BODY)
	t.set_stylebox("normal", "Row", KantoTheme._tex_box(KantoTheme.PAPER, 0, 0, 4))
	t.set_stylebox("hover", "Row", KantoTheme._tex_box(KantoTheme.PAPER.lightened(0.5), 0, 0, 4))
	t.set_stylebox("pressed", "Row", KantoTheme._tex_box(KantoTheme.GOLD, 0, 0, 4))
	t.set_stylebox("hover_pressed", "Row", KantoTheme._tex_box(KantoTheme.GOLD.lightened(0.2), 0, 0, 4))
	t.set_stylebox("disabled", "Row", KantoTheme._tex_box(KantoTheme.PAPER_DARK.darkened(0.08), 0, 0, 4))
	t.set_stylebox("focus", "Row", KantoTheme._tex_box(Color(0, 0, 0, 0), 0, 0, 4, false, KantoTheme.TEAL))
	t.set_constant("h_separation", "Row", 10)

	# ---- slider: inset groove, teal fill, pixel handle
	t.add_type("KitSlider")
	t.set_type_variation("KitSlider", "HSlider")
	t.set_stylebox("slider", "KitSlider", KantoTheme._tex_box(KantoTheme.PAPER_DARK, 0, 0, 5, true))
	t.set_stylebox("grabber_area", "KitSlider", KantoTheme._tex_box(KantoTheme.TEAL, 0, 0, 5))
	t.set_stylebox("grabber_area_highlight", "KitSlider", KantoTheme._tex_box(KantoTheme.TEAL.lightened(0.2), 0, 0, 5))
	t.set_icon("grabber", "KitSlider", KitArt.texture(KitArt.HANDLE, 3))
	t.set_icon("grabber_highlight", "KitSlider", KitArt.texture(KitArt.HANDLE_GRAB, 3))
	var grey: Dictionary = {"k": INK, "y": Color("e6dcc4"), "o": Color("c0b394"), "d": Color("9c8f74")}
	t.set_icon("grabber_disabled", "KitSlider", ImageTexture.create_from_image(KitArt.bitmap(KitArt.HANDLE, 3, grey)))
	t.set_constant("center_grabber", "KitSlider", 1)

	# ---- panels
	_panel(t, "Toast", KantoTheme._tex_box(Color("4a3426"), 3, 0, 6))
	_panel(t, "Tooltip", KantoTheme._tex_box(Color("4a3426"), 2, 0, 4))
	_panel(t, "Dialog", KantoTheme._tex_box(KantoTheme.PAPER, 4, 0, 14))
	_panel(t, "Bubble", KitArt.bubble_style())

	# ---- labels
	_label(t, "Splash", 72, KantoTheme.CREAM)
	t.set_font("font", "Splash", KantoTheme.font_ui())
	t.set_color("font_shadow_color", "Splash", INK)
	t.set_constant("shadow_offset_x", "Splash", 4)
	t.set_constant("shadow_offset_y", "Splash", 4)
	t.set_constant("outline_size", "Splash", 5)
	t.set_color("font_outline_color", "Splash", INK)
	_label(t, "Caption", 30, KantoTheme.CREAM)
	t.set_font("font", "Caption", KantoTheme.font_read())
	t.set_color("font_shadow_color", "Caption", INK)
	t.set_constant("shadow_offset_x", "Caption", 1)
	t.set_constant("shadow_offset_y", "Caption", 1)
	_label(t, "Dim", KantoTheme.FS_BODY, Color("e8d9b8"))
	t.set_font("font", "Dim", KantoTheme.font_read())

	_cached = t
	return t


static func _button(t: Theme, vname: String, fill: Color, font: Color, pad: int, size: int) -> void:
	t.add_type(vname)
	t.set_type_variation(vname, "Button")
	if vname.begins_with("Big"):
		# the big sticker: white edge, three bands, hard shadow (see KantoTheme.sticker_box)
		t.set_stylebox("normal", vname, KantoTheme.sticker_box(fill, 0))
		t.set_stylebox("hover", vname, KantoTheme.sticker_box(fill, 1))
		t.set_stylebox("pressed", vname, KantoTheme.sticker_box(fill, 2))
		t.set_stylebox("disabled", vname, KantoTheme.sticker_box(Color("d9ccb0"), 0))
		t.set_stylebox("focus", vname, KantoTheme.sticker_box(fill, 0, true))
	else:
		t.set_stylebox("normal", vname, KantoTheme._tex_box(fill, 3, 0, pad))
		t.set_stylebox("hover", vname, KantoTheme._tex_box(fill.lightened(0.1), 3, 0, pad))
		t.set_stylebox("pressed", vname, KantoTheme._tex_box(fill, 1, 3, pad))
		t.set_stylebox("disabled", vname, KantoTheme._tex_box(Color("d9ccb0"), 1, 0, pad))
		t.set_stylebox("focus", vname, KantoTheme._tex_box(Color(0, 0, 0, 0), 3, 0, pad, false, KantoTheme.GOLD))
	# Colored blocks get white text with an ink outline and drop; cream, tan and gold blocks get plain ink text.
	var light_fill: bool = KantoTheme.is_light(fill)
	var text: Color = INK if light_fill else Color.WHITE
	for state: String in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"]:
		t.set_color(state, vname, text)
	t.set_color("font_disabled_color", vname, KantoTheme.MUTE)
	t.set_font_size("font_size", vname, size)
	t.set_font("font", vname, KantoTheme.font_read_bold())
	if not light_fill:
		t.set_color("font_outline_color", vname, INK)
		t.set_constant("outline_size", vname, 3 if vname.begins_with("Big") else 2)
		t.set_color("font_shadow_color", vname, INK)
		t.set_constant("shadow_offset_y", vname, 3)


static func _panel(t: Theme, vname: String, box: StyleBox) -> void:
	t.add_type(vname)
	t.set_type_variation(vname, "PanelContainer")
	t.set_stylebox("panel", vname, box)


static func _label(t: Theme, vname: String, size: int, color: Color) -> void:
	t.add_type(vname)
	t.set_type_variation(vname, "Label")
	t.set_font("font", vname, KantoTheme.font_read())
	t.set_font_size("font_size", vname, size)
	t.set_color("font_color", vname, color)
