class_name KantoTheme
extends RefCounted
## Shared look for every 2D UI in the game: chunky pixel panels (dark outline, bevel, block shadow),
## warm kanto colors.
## FONT POLICY (one place): Pixelify Kanto (font_ui / font_ui_semibold / font_ui_regular) is for titles, headers,
## buttons, numbers (pesos, counts, clock), HUD, speech bubbles, and short UI labels/hints. Atkinson Hyperlegible
## (font_read / font_read_bold) is for wrapped multi-line prose (credits paragraphs, how-to-play descriptions,
## dialogue/story, loading tips, and ADT Lab). Scale: FS_TITLE 52, FS_BIG 40, FS_BODY 30, FS_HINT 28.
## Usage: KantoTheme.apply(some_control)  -> the control and all its children use this theme.
## Theme type variations: Banner / Inset / Dark (PanelContainer), TealButton (Button),
## Title / Heading / Hint / OnDark / OnBar (Label), KeyCap / KeyCapLabel.

const INK := Color("2b1d14")
const PAPER := Color("fbefd5")
const PAPER_DARK := Color("e2c48e")
const ORANGE := Color("f0884a")
const TEAL := Color("38a8a2")
const GOLD := Color("f6c445")
const GOOD := Color("4caf6a")
const BAD := Color("d9534f")
const CREAM := Color("fff6e0")
const BROWN := Color("6b4a35")
const NIGHT := Color("3b2a3f")

## Rarity colors, indexed 0..3 = common, uncommon, rare, legendary.
const RARITY_COLORS: Array[Color] = [
	Color("9aa0a6"), Color("4caf6a"), Color("4f8fe0"), Color("f2c14e"),
]

const FONT_PATH := "res://assets/fonts/Jersey10.ttf"
const READ_FONT_PATH := "res://assets/fonts/AtkinsonHyperlegible-Regular.ttf"
const READ_BOLD_FONT_PATH := "res://assets/fonts/AtkinsonHyperlegible-Bold.ttf"
## Pixelify Kanto: the paper-sticker UI font for buttons, labels and titles (Jersey 10 stays for big numbers).
const UI_FONT_PATH := "res://fonts/pixelify_kanto/PixelifyKanto-Bold.ttf"
const UI_SEMIBOLD_FONT_PATH := "res://fonts/pixelify_kanto/PixelifyKanto-SemiBold.ttf"
const UI_MEDIUM_FONT_PATH := "res://fonts/pixelify_kanto/PixelifyKanto-Medium.ttf"
const UI_REGULAR_FONT_PATH := "res://fonts/pixelify_kanto/PixelifyKanto-Regular.ttf"
## The ink-brown of hint text and the muted tone of disabled buttons.
const MUTE := Color("7a5634")
## The three flat bands of a colored block: light top, base, dark bottom (from the style guide).
const BANDS: Dictionary = {
	"f0884a": [Color("ffb27a"), Color("c25e2a")],
	"38a8a2": [Color("7fd6cf"), Color("21746f")],
	"f6c445": [Color("ffe592"), Color("c48d1c")],
	"6b4a35": [Color("8c6a52"), Color("4a3122")],
	"fbefd5": [Color("ffffff"), Color("c9a46a")],
}
## Reading text is 30 px or more (about 17 px on a 1152x648 window); Display headings stay 40-52 px.
const FS_BODY: int = 30
## Short hints and tags may go down to 26 px, never lower (28 = about 17 px on a 1152x648 window).
const FS_HINT: int = 28
const FS_BIG: int = 40
const FS_TITLE: int = 52

static var _cached: Theme = null
static var _font: Font = null
static var _font_read: Font = null
static var _font_read_bold: Font = null
static var _font_body: Font = null
static var _font_bold: Font = null
static var _font_ui: Font = null
static var _font_ui_semibold: Font = null
static var _font_ui_medium: Font = null
static var _font_ui_regular: Font = null


static func apply(root: Control) -> void:
	root.theme = build()
	root.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


## The pixel font (regular). Crisp: no antialiasing, no subpixel positioning.
static func font() -> Font:
	if _font == null:
		var f: FontFile = load(FONT_PATH)
		f.antialiasing = TextServer.FONT_ANTIALIASING_NONE
		f.subpixel_positioning = TextServer.SUBPIXEL_POSITIONING_DISABLED
		f.hinting = TextServer.HINTING_NORMAL
		f.generate_mipmaps = false
		# Jersey 10 has no peso sign; borrow it (and anything else missing) from a system font.
		var sys: SystemFont = SystemFont.new()
		sys.font_names = PackedStringArray(["Arial", "Helvetica", "Segoe UI", "sans-serif"])
		sys.antialiasing = TextServer.FONT_ANTIALIASING_NONE
		sys.subpixel_positioning = TextServer.SUBPIXEL_POSITIONING_DISABLED
		f.fallbacks = [sys]
		_font = f
	return _font


## The reading font (Atkinson Hyperlegible): antialiased, clear digits and sentences.
static func font_read() -> Font:
	if _font_read == null:
		var f: FontFile = load(READ_FONT_PATH)
		f.antialiasing = TextServer.FONT_ANTIALIASING_GRAY
		f.subpixel_positioning = TextServer.SUBPIXEL_POSITIONING_AUTO
		f.hinting = TextServer.HINTING_NORMAL
		f.generate_mipmaps = false
		var sys: SystemFont = SystemFont.new()
		sys.font_names = PackedStringArray(["Arial", "Helvetica", "Segoe UI", "sans-serif"])
		sys.antialiasing = TextServer.FONT_ANTIALIASING_GRAY
		f.fallbacks = [sys]
		_font_read = f
	return _font_read


static func font_read_bold() -> Font:
	if _font_read_bold == null:
		var f: FontFile = load(READ_BOLD_FONT_PATH)
		f.antialiasing = TextServer.FONT_ANTIALIASING_GRAY
		f.subpixel_positioning = TextServer.SUBPIXEL_POSITIONING_AUTO
		f.hinting = TextServer.HINTING_NORMAL
		f.generate_mipmaps = false
		var sys: SystemFont = SystemFont.new()
		sys.font_names = PackedStringArray(["Arial", "Helvetica", "Segoe UI", "sans-serif"])
		sys.antialiasing = TextServer.FONT_ANTIALIASING_GRAY
		f.fallbacks = [sys]
		_font_read_bold = f
	return _font_read_bold


static func font_body() -> Font:
	if _font_body == null:
		_font_body = font_read()
	return _font_body


static func font_bold() -> Font:
	if _font_bold == null:
		_font_bold = font_read_bold()
	return _font_bold


static func _load_pixel_ui_font(path: String) -> Font:
	var f: FontFile = load(path)
	f.antialiasing = TextServer.FONT_ANTIALIASING_NONE
	f.subpixel_positioning = TextServer.SUBPIXEL_POSITIONING_DISABLED
	f.hinting = TextServer.HINTING_NONE
	f.generate_mipmaps = false
	var sys: SystemFont = SystemFont.new()
	sys.font_names = PackedStringArray(["Arial", "Helvetica", "Segoe UI", "sans-serif"])
	sys.antialiasing = TextServer.FONT_ANTIALIASING_NONE
	sys.subpixel_positioning = TextServer.SUBPIXEL_POSITIONING_DISABLED
	f.fallbacks = [sys]
	return f


## Pixelify Kanto Bold, crisp: buttons, labels, numbers and titles. The peso sign comes from a system font if missing.
static func font_ui() -> Font:
	if _font_ui == null:
		_font_ui = _load_pixel_ui_font(UI_FONT_PATH)
	return _font_ui


## Pixelify Kanto SemiBold, crisp: secondary UI labels, hints and speech bubbles.
static func font_ui_semibold() -> Font:
	if _font_ui_semibold == null:
		_font_ui_semibold = _load_pixel_ui_font(UI_SEMIBOLD_FONT_PATH)
	return _font_ui_semibold


## Pixelify Kanto Medium, crisp: quotes and helper text.
static func font_ui_medium() -> Font:
	if _font_ui_medium == null:
		_font_ui_medium = _load_pixel_ui_font(UI_MEDIUM_FONT_PATH)
	return _font_ui_medium


## Pixelify Kanto Regular, crisp: lighter pixel UI captions.
static func font_ui_regular() -> Font:
	if _font_ui_regular == null:
		_font_ui_regular = _load_pixel_ui_font(UI_REGULAR_FONT_PATH)
	return _font_ui_regular


## Cream, tan and gold blocks take ink text; orange, teal and brown blocks take white text.
static func is_light(fill: Color) -> bool:
	return fill.get_luminance() > 0.7


## The three flat bands of a color: [light, dark]. Unknown colors get a lighter and a darker copy.
static func bands(fill: Color) -> Array[Color]:
	var pair: Array = BANDS.get(fill.to_html(false), [])
	if pair.size() == 2:
		return [pair[0] as Color, pair[1] as Color]
	return [fill.lightened(0.3), fill.darkened(0.3)]


static func build() -> Theme:
	if _cached != null:
		return _cached
	var t := Theme.new()
	t.default_font = font_body()
	t.default_font_size = FS_BODY

	# ---- panels
	t.set_stylebox("panel", "PanelContainer", _tex_box(PAPER, 3, 0, 10))
	t.set_stylebox("panel", "Panel", _tex_box(PAPER, 3, 0, 10))
	t.add_type("Banner")
	t.set_type_variation("Banner", "PanelContainer")
	t.set_stylebox("panel", "Banner", _tex_box(ORANGE, 3, 0, 6))
	t.add_type("Inset")
	t.set_type_variation("Inset", "PanelContainer")
	t.set_stylebox("panel", "Inset", _tex_box(PAPER_DARK, 0, 0, 6, true))
	t.add_type("Dark")
	t.set_type_variation("Dark", "PanelContainer")
	t.set_stylebox("panel", "Dark", _tex_box(Color("4a3426"), 3, 0, 10))
	t.add_type("KeyCap")
	t.set_type_variation("KeyCap", "PanelContainer")
	t.set_stylebox("panel", "KeyCap", _tex_box(CREAM, 2, 0, 4))

	# ---- buttons
	_button_set(t, "Button", ORANGE, 8)
	t.add_type("TealButton")
	t.set_type_variation("TealButton", "Button")
	_button_set(t, "TealButton", TEAL, 8)
	t.set_color("font_color", "TealButton", CREAM)
	t.set_color("font_hover_color", "TealButton", CREAM)
	t.set_color("font_pressed_color", "TealButton", CREAM)
	t.set_color("font_focus_color", "TealButton", CREAM)
	t.set_color("font_shadow_color", "TealButton", INK)
	t.set_constant("shadow_offset_x", "TealButton", 1)
	t.set_constant("shadow_offset_y", "TealButton", 1)
	t.set_constant("h_separation", "Button", 8)

	# ---- labels
	t.set_color("font_color", "Label", INK)
	t.set_font_size("font_size", "Label", FS_BODY)
	_label_variation(t, "Title", font_ui(), FS_TITLE, INK)
	_label_variation(t, "Heading", font_ui(), FS_BIG, INK)
	_label_variation(t, "Hint", font_body(), FS_HINT, MUTE)
	_label_variation(t, "OnDark", font_body(), FS_BODY, CREAM)
	_label_variation(t, "OnBar", font_ui(), FS_TITLE, CREAM)
	t.set_color("font_shadow_color", "OnBar", INK)
	t.set_constant("shadow_offset_x", "OnBar", 2)
	t.set_constant("shadow_offset_y", "OnBar", 2)
	_label_variation(t, "KeyCapLabel", font_body(), FS_BODY, INK)

	# ---- option button + popup
	t.set_stylebox("normal", "OptionButton", _tex_box(PAPER_DARK, 3, 0, 6))
	t.set_stylebox("hover", "OptionButton", _tex_box(PAPER_DARK.lightened(0.25), 3, 0, 6))
	t.set_stylebox("pressed", "OptionButton", _tex_box(PAPER_DARK, 1, 2, 6))
	t.set_stylebox("focus", "OptionButton", _tex_box(Color(0, 0, 0, 0), 3, 0, 6, false, GOLD))
	t.set_stylebox("disabled", "OptionButton", _tex_box(PAPER_DARK.darkened(0.1), 3, 0, 6))
	for state: String in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		t.set_color(state, "OptionButton", INK)
	t.set_icon("arrow", "OptionButton", PixelIcons.icon_tinted("down", INK, 1))
	t.set_constant("arrow_margin", "OptionButton", 6)
	t.set_stylebox("panel", "PopupMenu", _tex_box(PAPER, 3, 0, 4))
	t.set_stylebox("hover", "PopupMenu", flat(ORANGE, INK, 0, 2))
	t.set_color("font_color", "PopupMenu", INK)
	t.set_color("font_hover_color", "PopupMenu", INK)
	t.set_constant("v_separation", "PopupMenu", 6)
	t.set_icon("radio_checked", "PopupMenu", PixelIcons.icon_tinted("right", INK, 1))
	t.set_icon("radio_unchecked", "PopupMenu", ImageTexture.create_from_image(Image.create_empty(16, 16, false, Image.FORMAT_RGBA8)))

	# ---- line edit + spin box
	t.set_stylebox("normal", "LineEdit", _tex_box(PAPER_DARK, 0, 0, 6, true))
	t.set_stylebox("focus", "LineEdit", _tex_box(PAPER_DARK.lightened(0.2), 0, 0, 6, true, GOLD))
	t.set_stylebox("read_only", "LineEdit", _tex_box(PAPER_DARK.darkened(0.1), 0, 0, 6, true))
	t.set_color("font_color", "LineEdit", INK)
	t.set_color("caret_color", "LineEdit", INK)
	t.set_color("selection_color", "LineEdit", ORANGE)
	var updown: Texture2D = PixelIcons.icon_tinted("updown", INK, 1)
	for icon_name: String in ["updown", "up", "down", "up_hover", "up_pressed", "up_disabled",
			"down_hover", "down_pressed", "down_disabled"]:
		t.set_icon(icon_name, "SpinBox", updown)

	# ---- check box
	t.set_icon("unchecked", "CheckBox", PixelIcons.icon("box", 1))
	t.set_icon("checked", "CheckBox", PixelIcons.icon("box_on", 1))
	for state: String in ["normal", "hover", "pressed", "hover_pressed", "disabled"]:
		var empty := StyleBoxEmpty.new()
		empty.set_content_margin_all(4)
		t.set_stylebox(state, "CheckBox", empty)
	t.set_stylebox("focus", "CheckBox", flat(Color(0, 0, 0, 0), GOLD, 2, 4))
	t.set_constant("h_separation", "CheckBox", 8)
	t.set_color("font_color", "CheckBox", INK)
	t.set_color("font_hover_color", "CheckBox", INK)
	t.set_color("font_pressed_color", "CheckBox", INK)

	# ---- progress bar, separators, scroll bars, tooltips
	t.set_stylebox("background", "ProgressBar", _tex_box(PAPER_DARK, 0, 0, 0, true))
	t.set_stylebox("fill", "ProgressBar", _tex_box(TEAL, 0, 0, 0))
	t.set_color("font_color", "ProgressBar", INK)
	for sep: String in ["HSeparator", "VSeparator"]:
		var line := StyleBoxLine.new()
		line.color = INK
		line.thickness = 2
		line.vertical = sep == "VSeparator"
		t.set_stylebox("separator", sep, line)
	t.set_constant("separation", "HSeparator", 8)
	for bar: String in ["VScrollBar", "HScrollBar"]:
		t.set_stylebox("scroll", bar, flat(PAPER_DARK, INK, 2, 0))
		t.set_stylebox("grabber", bar, flat(ORANGE, INK, 2, 0))
		t.set_stylebox("grabber_highlight", bar, flat(ORANGE.lightened(0.2), INK, 2, 0))
		t.set_stylebox("grabber_pressed", bar, flat(ORANGE.darkened(0.15), INK, 2, 0))
	t.set_stylebox("panel", "TooltipPanel", _tex_box(Color("4a3426"), 2, 0, 4))
	t.set_color("font_color", "TooltipLabel", CREAM)
	t.set_font_size("font_size", "TooltipLabel", FS_BODY)

	_cached = t
	return t


# ---------------------------------------------------------------- public helpers

## Pixel panel style with any fill (result banners, cards). `shadow` 0 gives a flat sticker.
static func box(fill: Color, shadow: int = 3, pad: int = 10, inset: bool = false) -> StyleBoxTexture:
	return _tex_box(fill, shadow, 0, pad, inset)


## Tiling two-tone checker for screen backgrounds. Use as a Panel's "panel" stylebox.
static func checker_bg(a: Color = Color("2b1d14"), b: Color = Color("33231a")) -> StyleBoxTexture:
	var img: Image = Image.create_empty(8, 8, false, Image.FORMAT_RGBA8)
	img.fill(a)
	for y: int in range(4):
		for x: int in range(4):
			img.set_pixel(x, y, b)
			img.set_pixel(x + 4, y + 4, b)
	var s := StyleBoxTexture.new()
	s.texture = ImageTexture.create_from_image(img)
	s.axis_stretch_horizontal = StyleBoxTexture.AXIS_STRETCH_MODE_TILE
	s.axis_stretch_vertical = StyleBoxTexture.AXIS_STRETCH_MODE_TILE
	return s


# ---------------------------------------------------------------- builders

static func _label_variation(t: Theme, vname: String, f: Font, size: int, color: Color) -> void:
	t.add_type(vname)
	t.set_type_variation(vname, "Label")
	t.set_font("font", vname, f)
	t.set_font_size("font_size", vname, size)
	t.set_color("font_color", vname, color)


static func _button_set(t: Theme, type: String, fill: Color, pad: int) -> void:
	t.set_stylebox("normal", type, _tex_box(fill, 3, 0, pad))
	t.set_stylebox("hover", type, _tex_box(fill.lightened(0.1), 3, 0, pad))
	t.set_stylebox("pressed", type, _tex_box(fill, 1, 3, pad))
	t.set_stylebox("disabled", type, _tex_box(Color("d9ccb0"), 1, 0, pad))
	t.set_stylebox("focus", type, _tex_box(Color(0, 0, 0, 0), 3, 0, pad, false, GOLD))
	# Colored blocks get white outlined text; cream, tan and gold blocks get plain ink text.
	var light_fill: bool = is_light(fill)
	var text: Color = INK if light_fill else Color.WHITE
	for state: String in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"]:
		t.set_color(state, type, text)
	t.set_color("font_disabled_color", type, MUTE)
	t.set_font("font", type, font_ui())
	t.set_font_size("font_size", type, FS_BODY)
	if not light_fill:
		t.set_color("font_outline_color", type, INK)
		t.set_constant("outline_size", type, 2)
		t.set_color("font_shadow_color", type, INK)
		t.set_constant("shadow_offset_y", type, 3)


## Hard-edged flat box (scroll bars, menu highlight).
static func flat(fill: Color, border: Color, border_px: int, pad: int) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = fill
	s.border_color = border
	s.set_border_width_all(border_px)
	s.set_corner_radius_all(0)
	s.set_content_margin_all(pad)
	return s


## Chunky 9-patch drawn in code, in the paper-sticker look: a 3px ink border around three flat bands
## (light top, base color, dark bottom) and a hard shadow straight down. `shadow` > 0 turns the shadow on,
## `offset` is how far a pressed block sits lower (its shadow shrinks to 1px). `inset` swaps the bands so
## the box looks pressed into the page. `ring` (alpha > 0) draws only a 3px ring instead of the fill (focus).
## `pad` is extra content padding. Content margins already skip the border, bands and shadow.
static func _tex_box(fill: Color, shadow: int, offset: int, pad: int, inset: bool = false,
		ring: Color = Color(0, 0, 0, 0), outline: Color = INK) -> StyleBoxTexture:
	const N: int = 24
	const BORDER: int = 3
	const TOP_BAND: int = 3
	const BOTTOM_BAND: int = 4
	var drop: int = 0 if shadow <= 0 else (4 if offset == 0 else 1)
	var y0: int = offset
	var y1: int = N - 1 - drop
	var img: Image = Image.create_empty(N, N, false, Image.FORMAT_RGBA8)
	var pair: Array[Color] = bands(fill)
	var light: Color = pair[0]
	var dark: Color = pair[1]
	if inset:
		var tmp: Color = light
		light = dark
		dark = tmp
		drop = 0
		y1 = N - 1
	if ring.a > 0.0:
		_draw_ring(img, 0, y0, N - 1, y1, ring)
	else:
		if drop > 0:
			_draw_block(img, 0, y0 + drop, N - 1, y1 + drop, Color(INK, 0.4), Color(INK, 0.4), Color(INK, 0.4), BORDER, 0, 0)
		_draw_block(img, 0, y0, N - 1, y1, fill, outline, light, BORDER, TOP_BAND, BOTTOM_BAND, dark)
	var s := StyleBoxTexture.new()
	s.texture = ImageTexture.create_from_image(img)
	var side: int = BORDER + TOP_BAND
	var top: int = y0 + BORDER + TOP_BAND
	var bottom: int = (N - 1 - y1) + BORDER + BOTTOM_BAND
	s.texture_margin_left = side
	s.texture_margin_right = side
	s.texture_margin_top = top
	s.texture_margin_bottom = bottom
	if ring.a > 0.0:
		return s  # focus ring: keep the button's own content margins
	var extra: int = maxi(pad - 4, 0)
	s.content_margin_left = side + extra
	s.content_margin_right = side + extra
	s.content_margin_top = top + extra
	s.content_margin_bottom = bottom + extra
	return s


## The big sticker (menu buttons, dialog buttons): a white die-cut edge, a 4px ink border, three flat bands
## (4px light top, base, 6px dark bottom) and a 5px hard shadow. state 0 normal, 1 hover (10% brighter),
## 2 pressed (3px lower, shadow 2px). `ring` draws only the gold focus ring around the sticker.
## The sticker is 8px of edge on each side, so give buttons a minimum height of at least 64.
static func sticker_box(fill: Color, state: int = 0, ring: bool = false) -> StyleBoxTexture:
	const N: int = 40
	const EDGE: int = 4
	const BORDER: int = 4
	const TOP_BAND: int = 4
	const BOTTOM_BAND: int = 6
	var drop: int = 2 if state == 2 else 5
	var y0: int = 3 if state == 2 else 0
	var y1: int = N - 1 - drop
	var img: Image = Image.create_empty(N, N, false, Image.FORMAT_RGBA8)
	if ring:
		_draw_ring(img, 0, y0, N - 1, y1, GOLD)
		_draw_ring(img, 1, y0 + 1, N - 2, y1 - 1, GOLD)
	else:
		var pair: Array[Color] = bands(fill)
		var base: Color = fill
		var light: Color = pair[0]
		var dark: Color = pair[1]
		if state == 1:
			base = base.lightened(0.1)
			light = light.lightened(0.1)
			dark = dark.lightened(0.1)
		_draw_block(img, 0, y0 + drop, N - 1, y1 + drop, Color(INK, 0.4), Color(INK, 0.4), Color(INK, 0.4), 0, 0, 0)
		_draw_block(img, 0, y0, N - 1, y1, Color.WHITE, Color.WHITE, Color.WHITE, 0, 0, 0)
		_draw_block(img, EDGE, y0 + EDGE, N - 1 - EDGE, y1 - EDGE, base, INK, light, BORDER, TOP_BAND, BOTTOM_BAND, dark)
	var s := StyleBoxTexture.new()
	s.texture = ImageTexture.create_from_image(img)
	s.texture_margin_left = EDGE + BORDER
	s.texture_margin_right = EDGE + BORDER
	s.texture_margin_top = y0 + EDGE + BORDER + TOP_BAND
	s.texture_margin_bottom = drop + EDGE + BORDER + BOTTOM_BAND
	if not ring:
		s.content_margin_left = EDGE + BORDER + 8
		s.content_margin_right = EDGE + BORDER + 8
		s.content_margin_top = y0 + EDGE + BORDER + TOP_BAND
		s.content_margin_bottom = drop + EDGE + BORDER + BOTTOM_BAND
	return s


## One block: border, light top band, base color, dark bottom band. Corner pixels are cut off.
static func _draw_block(img: Image, x0: int, y0: int, x1: int, y1: int, fill: Color, outline: Color,
		light: Color, border: int, top_band: int, bottom_band: int, dark: Color = Color(0, 0, 0, 0)) -> void:
	for y: int in range(y0, y1 + 1):
		for x: int in range(x0, x1 + 1):
			if x < 0 or y < 0 or x >= img.get_width() or y >= img.get_height():
				continue
			var edge_x: bool = x == x0 or x == x1
			var edge_y: bool = y == y0 or y == y1
			if edge_x and edge_y:
				continue  # notched corner
			var c: Color = fill
			if x < x0 + border or x > x1 - border or y < y0 + border or y > y1 - border:
				c = outline
			elif y < y0 + border + top_band:
				c = light
			elif y > y1 - border - bottom_band:
				c = dark
			img.set_pixel(x, y, c)


## A 3px ring with notched corners and a clear middle: the keyboard focus marker.
static func _draw_ring(img: Image, x0: int, y0: int, x1: int, y1: int, color: Color) -> void:
	for y: int in range(y0, y1 + 1):
		for x: int in range(x0, x1 + 1):
			var corner: bool = (x == x0 or x == x1) and (y == y0 or y == y1)
			var on_ring: bool = x < x0 + 3 or x > x1 - 3 or y < y0 + 3 or y > y1 - 3
			if on_ring and not corner and x < img.get_width() and y < img.get_height():
				img.set_pixel(x, y, color)


## The original 2px-outline pixel panel. Only the title screen buttons still use it.
static func classic_box(fill: Color, shadow: int, offset: int, pad: int, inset: bool = false,
		ring: Color = Color(0, 0, 0, 0), outline: Color = INK) -> StyleBoxTexture:
	var n: int = 16
	var img: Image = Image.create_empty(n, n, false, Image.FORMAT_RGBA8)
	var x0: int = offset
	var x1: int = n - 1 - shadow
	var light: Color = fill.lightened(0.35)
	var dark: Color = fill.darkened(0.25)
	if inset:
		var tmp: Color = light
		light = dark
		dark = tmp
	if shadow > 0 and ring.a == 0.0:
		_classic_rect(img, x0 + shadow, x0 + shadow, x1 + shadow, x1 + shadow, Color(INK, 0.45), Color(INK, 0.45), Color(INK, 0.45), Color(INK, 0.45), true)
	if ring.a > 0.0:
		for y: int in range(x0, x1 + 1):
			for x: int in range(x0, x1 + 1):
				var corner: bool = (x == x0 or x == x1) and (y == x0 or y == x1)
				var on_ring: bool = x <= x0 + 1 or x >= x1 - 1 or y <= x0 + 1 or y >= x1 - 1
				if on_ring and not corner:
					img.set_pixel(x, y, ring)
	else:
		_classic_rect(img, x0, x0, x1, x1, fill, outline, light, dark, false)
	var s := StyleBoxTexture.new()
	s.texture = ImageTexture.create_from_image(img)
	var tl: int = x0 + 5
	var br: int = n - (x1 - 4)
	s.texture_margin_left = tl
	s.texture_margin_top = tl
	s.texture_margin_right = br
	s.texture_margin_bottom = br
	if ring.a > 0.0:
		return s  # focus ring: keep the button's own content margins
	s.content_margin_left = tl + pad - 5
	s.content_margin_top = tl + pad - 5
	s.content_margin_right = br + pad - 5
	s.content_margin_bottom = br + pad - 5
	return s


## Outline + bevel + fill into rect [x0..x1] x [y0..y1] (inclusive), corner pixels cut off.
static func _classic_rect(img: Image, x0: int, y0: int, x1: int, y1: int, fill: Color, outline: Color,
		light: Color, dark: Color, solid: bool) -> void:
	for y: int in range(y0, y1 + 1):
		for x: int in range(x0, x1 + 1):
			if x >= img.get_width() or y >= img.get_height():
				continue
			var edge_x: bool = x == x0 or x == x1
			var edge_y: bool = y == y0 or y == y1
			if edge_x and edge_y:
				continue  # notched corner
			var c: Color = fill
			if solid:
				c = fill
			elif edge_x or edge_y or x == x0 + 1 or x == x1 - 1 or y == y0 + 1 or y == y1 - 1:
				c = outline
			elif y == y0 + 2 or x == x0 + 2:
				c = light
			elif y == y1 - 2 or x == x1 - 2:
				c = dark
			img.set_pixel(x, y, c)
