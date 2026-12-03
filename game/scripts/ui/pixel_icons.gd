class_name PixelIcons
extends RefCounted
## Tiny pixel icons drawn from string bitmaps (8x8), scaled by whole numbers, nearest filtered.
## Usage: PixelIcons.icon("coin", 3) -> Texture2D (24x24).  PixelIcons.key_cap("E") -> Control.
## Palette letters: k ink, y light gold, g gold, d dark gold, o orange, t teal, c cream, w white,
## b brown, r red, s sky blue, n navy, e green, '.' empty.

const PALETTE: Dictionary = {
	"k": Color("2b1d14"), "y": Color("fbe58a"), "g": Color("f2c14e"), "d": Color("b9832a"),
	"o": Color("f08a4b"), "t": Color("3aa6a0"), "c": Color("f6e7c8"), "w": Color("fffaf0"),
	"b": Color("8a5a36"), "r": Color("d9534f"), "s": Color("8ec9e8"), "n": Color("3b4a7a"),
	"e": Color("4caf6a"),
}

const BITMAPS: Dictionary = {
	"coin": [
		"..kkkk..",
		".kyyggk.",
		"kyggggdk",
		"kygddgdk",
		"kyggggdk",
		"kgggggdk",
		".kddddk.",
		"..kkkk..",
	],
	# Peso sign: a P with two bars, readable at 2x/3x.
	"peso": [
		".kkkkk..",
		"kgggggk.",
		"kkkkkkgk",
		"kgggggk.",
		"kkkkkkgk",
		"kgkkkkk.",
		"kgk.....",
		".k......",
	],
	"pog": [
		"..kkkk..",
		".kooook.",
		"kootttok",
		"kotcctok",
		"kotcctok",
		"kootttok",
		".kooook.",
		"..kkkk..",
	],
	"album": [
		"kkkkkkk.",
		"kbkbbbbk",
		"kbkwwwbk",
		"kbkwkwbk",
		"kbkwwwbk",
		"kbkbbbbk",
		"kkkkkkkk",
		".kkkkkk.",
	],
	"sun": [
		"...k....",
		"k.kgk.k.",
		".kyggk..",
		"kkgggkkk",
		".kgggk..",
		"k.kgk.k.",
		"...k....",
		"........",
	],
	"moon": [
		"..kkk...",
		".kyyk...",
		"kyyk....",
		"kyyk....",
		"kyyk....",
		"kyyyk..k",
		".kyyykk.",
		"..kkkk..",
	],
	"clock": [
		"..kkkk..",
		".kwwwwk.",
		"kwwwkwwk",
		"kwwwkwwk",
		"kwwwkkwk",
		"kwwwwwwk",
		".kwwwwk.",
		"..kkkk..",
	],
	"bag": [
		"..k..k..",
		"..kkkk..",
		".kbbbbk.",
		"kbbyybbk",
		"kbbbbbbk",
		"kbbbbbbk",
		"kbbbbbbk",
		".kkkkkk.",
	],
	"up": [
		"........",
		"...kk...",
		"..kkkk..",
		".kkkkkk.",
		"........",
		"........",
		"........",
		"........",
	],
	"down": [
		"........",
		"........",
		"........",
		"........",
		".kkkkkk.",
		"..kkkk..",
		"...kk...",
		"........",
	],
	"left": [
		"....k...",
		"...kk...",
		"..kkk...",
		".kkkk...",
		"..kkk...",
		"...kk...",
		"....k...",
		"........",
	],
	"right": [
		"...k....",
		"...kk...",
		"...kkk..",
		"...kkkk.",
		"...kkk..",
		"...kk...",
		"...k....",
		"........",
	],
	"check": [
		"........",
		"......kk",
		".....kkk",
		"k...kkk.",
		"kk.kkk..",
		".kkkk...",
		"..kk....",
		"........",
	],
	"updown": [
		"...kk...",
		"..kkkk..",
		".kkkkkk.",
		"........",
		"........",
		".kkkkkk.",
		"..kkkk..",
		"...kk...",
	],
	"box": [
		"kkkkkkkk",
		"kwwwwwwk",
		"kwwwwwwk",
		"kwwwwwwk",
		"kwwwwwwk",
		"kwwwwwwk",
		"kwwwwwwk",
		"kkkkkkkk",
	],
	"box_on": [
		"kkkkkkkk",
		"kwwwwwek",
		"kwwwweek",
		"kewweekk",
		"keeeekwk",
		"kweeekwk",
		"kwweewwk",
		"kkkkkkkk",
	],
	"star": [
		"...kk...",
		"..kggk..",
		"kkkggkkk",
		"kgyggggk",
		".kgggdk.",
		".kggggk.",
		"kggkkggk",
		"kkk..kkk",
	],
	"lock": [
		"..kkkk..",
		".k....k.",
		".k....k.",
		"kkkkkkkk",
		"kbbkkbbk",
		"kbbkkbbk",
		"kbbbbbbk",
		"kkkkkkkk",
	],
}

static var _cache: Dictionary = {}


## Icon `name` scaled by an integer factor. Unknown names give a blank texture.
static func icon(icon_name: String, scale: int = 2) -> Texture2D:
	var key: String = "%s@%d" % [icon_name, scale]
	if _cache.has(key):
		return _cache[key]
	var rows: Array = BITMAPS.get(icon_name, [])
	var img: Image = Image.create_empty(8, 8, false, Image.FORMAT_RGBA8)
	for y: int in range(mini(rows.size(), 8)):
		var row: String = rows[y]
		for x: int in range(mini(row.length(), 8)):
			var col: Color = PALETTE.get(row[x], Color(0, 0, 0, 0))
			img.set_pixel(x, y, col)
	if scale > 1:
		img.resize(8 * scale, 8 * scale, Image.INTERPOLATE_NEAREST)
	var tex: ImageTexture = ImageTexture.create_from_image(img)
	_cache[key] = tex
	return tex


## Same bitmap recolored to one flat color (for arrows and ticks inside the theme).
static func icon_tinted(icon_name: String, color: Color, scale: int = 2) -> Texture2D:
	var src: Image = icon(icon_name, scale).get_image()
	for y: int in range(src.get_height()):
		for x: int in range(src.get_width()):
			if src.get_pixel(x, y).a > 0.0:
				src.set_pixel(x, y, color)
	return ImageTexture.create_from_image(src)


## A TextureRect showing an icon, never stretched.
static func rect(icon_name: String, scale: int = 2) -> TextureRect:
	var r: TextureRect = TextureRect.new()
	r.texture = icon(icon_name, scale)
	r.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	r.stretch_mode = TextureRect.STRETCH_KEEP
	r.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return r


## A small keyboard key cap, e.g. key_cap("E") or key_cap("Space").
static func key_cap(text: String) -> PanelContainer:
	var pc: PanelContainer = PanelContainer.new()
	pc.theme_type_variation = &"KeyCap"
	pc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pc.custom_minimum_size = Vector2(28, 0)
	var l: Label = Label.new()
	l.text = text
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.theme_type_variation = &"KeyCapLabel"
	pc.add_child(l)
	return pc
