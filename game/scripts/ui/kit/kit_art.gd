class_name KitArt
extends RefCounted
## Tiny generated bitmaps for the UI kit: slider handle, toggle knob, mouse cursors, bubble nine-patch.
## Palette letters: k ink, c cream, w white, y light orange, o orange, d dark orange, g gold, t teal, s shade.

const PAL: Dictionary = {
	"k": Color("2b1d14"), "c": Color("fff6e0"), "w": Color("ffffff"), "y": Color("fbb98a"),
	"o": Color("f08a4b"), "d": Color("c4602b"), "g": Color("f2c14e"), "t": Color("3aa6a0"),
	"s": Color("c9b48a"), "l": Color("7fd1c9"), "e": Color("2a7f7a"),
}

const HANDLE: Array[String] = [
	".kkkkkk.",
	"kyyyyyyk",
	"kyoooodk",
	"kyoooodk",
	"kyokkodk",
	"kyoooodk",
	"kyokkodk",
	"kyoooodk",
	"kyoooodk",
	"kddddddk",
	".kkkkkk.",
]

const HANDLE_GRAB: Array[String] = [
	".kkkkkk.",
	"kwwwwwwk",
	"kgyyyydk",
	"kgyyyydk",
	"kgykkydk",
	"kgyyyydk",
	"kgykkydk",
	"kgyyyydk",
	"kgyyyydk",
	"kddddddk",
	".kkkkkk.",
]

const ARROW: Array[String] = [
	"k..........",
	"kk.........",
	"kck........",
	"kcck.......",
	"kccck......",
	"kcccck.....",
	"kccccck....",
	"kcccccck...",
	"kccccccck..",
	"kcccccckkk.",
	"kcckcck....",
	"kck.kcck...",
	"kk..kcck...",
	"k....kcck..",
	".....kcck..",
	"......kk...",
]

const HAND: Array[String] = [
	"....kk.......",
	"...kcck......",
	"...kcck......",
	"...kcck......",
	"...kcckkk....",
	"...kcckcckkk.",
	"kk.kcckcckcck",
	"kckkcccccckck",
	"kcckcccccccck",
	".kcccccccccck",
	"..kccccccccck",
	"...kcccccccck",
	"...kkkkkkkkk.",
]

static var _cache: Dictionary = {}


## Image from string rows, scaled by whole numbers. `pal` falls back to PAL.
static func bitmap(rows: Array[String], scale: int = 2, pal: Dictionary = PAL) -> Image:
	var w: int = 0
	for r: String in rows:
		w = maxi(w, r.length())
	var img: Image = Image.create_empty(w, rows.size(), false, Image.FORMAT_RGBA8)
	for y: int in range(rows.size()):
		for x: int in range(rows[y].length()):
			img.set_pixel(x, y, pal.get(rows[y][x], Color(0, 0, 0, 0)))
	if scale > 1:
		img.resize(w * scale, rows.size() * scale, Image.INTERPOLATE_NEAREST)
	return img


static func texture(rows: Array[String], scale: int = 2) -> ImageTexture:
	var key: String = "%d_%d" % [rows.hash(), scale]
	if not _cache.has(key):
		_cache[key] = ImageTexture.create_from_image(bitmap(rows, scale))
	return _cache[key]


## Speech bubble nine-patch frame: 16x16, 2px ink outline, notched corners, cream fill.
## Use as StyleBoxTexture with margins 6 (see `bubble_style`).
static func bubble_frame(fill: Color = Color("fffaf0")) -> Image:
	var n: int = 16
	var img: Image = Image.create_empty(n, n, false, Image.FORMAT_RGBA8)
	var ink: Color = PAL["k"]
	for y: int in range(n):
		for x: int in range(n):
			var ex: bool = x <= 1 or x >= n - 2
			var ey: bool = y <= 1 or y >= n - 2
			if (x == 0 or x == n - 1) and (y == 0 or y == n - 1):
				continue
			if (x <= 1 and y <= 1 and (x + y) < 2) or (x >= n - 2 and y <= 1 and (n - 1 - x + y) < 2) \
					or (x <= 1 and y >= n - 2 and (x + n - 1 - y) < 2) or (x >= n - 2 and y >= n - 2 and (n - 1 - x + n - 1 - y) < 2):
				continue
			img.set_pixel(x, y, ink if (ex or ey) else fill)
	return img


static func bubble_style(fill: Color = Color("fffaf0")) -> StyleBoxTexture:
	var s: StyleBoxTexture = StyleBoxTexture.new()
	s.texture = ImageTexture.create_from_image(bubble_frame(fill))
	s.texture_margin_left = 6
	s.texture_margin_top = 6
	s.texture_margin_right = 6
	s.texture_margin_bottom = 6
	s.content_margin_left = 12
	s.content_margin_right = 12
	s.content_margin_top = 8
	s.content_margin_bottom = 8
	return s


## The little triangle under a bubble, pointing down. 12x8 at scale 1.
static func bubble_tail(fill: Color = Color("fffaf0"), scale: int = 2) -> ImageTexture:
	var rows: Array[String] = [
		"kffffffk",
		".kffffk.",
		"..kffk..",
		"...kk...",
	]
	var pal: Dictionary = {"k": PAL["k"], "f": fill}
	return ImageTexture.create_from_image(bitmap(rows, scale, pal))


static var _boxes: Dictionary = {}


## Cached KantoTheme pixel box. Boxes drawn from _draw() must outlive the draw call, so never build them inline.
static func box(fill: Color, shadow: int = 0, inset: bool = false, ring: bool = false) -> StyleBoxTexture:
	var key: String = "%s_%d_%s_%s" % [fill.to_html(), shadow, inset, ring]
	if not _boxes.has(key):
		_boxes[key] = KantoTheme._tex_box(fill, shadow, 0, 0, inset, KantoTheme.GOLD if ring else Color(0, 0, 0, 0))
	return _boxes[key]
