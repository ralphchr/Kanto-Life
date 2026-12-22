class_name StoreArt
extends RefCounted
## Code-generated pixel art for the Sari-Sari Store screen. Every function returns a crisp, outlined,
## deterministic texture (seeded RNG only). Use with TEXTURE_FILTER_NEAREST.
## Grid rule: one art pixel = 2 screen pixels. Items are 32 px (shown at x2), large items 64 px (shown at x1),
## small UI art is drawn on a 16 px grid and stored x2, the window background is 640x360 (shown at x2).

const INK: Color = Color("1a1020")
const CREAM: Color = Color("fff6e0")
const BG_W: int = 640
const BG_H: int = 360
## The opening of the window inside the background image.
const WINDOW: Rect2i = Rect2i(18, 48, 440, 174)
const LEDGE_Y: int = 222
const CUSTOMER_VARIANTS: int = 4

const ITEM_IDS: Array[StringName] = [
	&"candy", &"chichirya", &"ice_candy", &"softdrinks", &"blind_pack", &"slammer_bigat", &"slammer_gilid",
]

static var _cache: Dictionary = {}


# ================================================================ items

## 32x32 icon for one store item. Unknown ids give a red question block.
static func item_icon(item_id: StringName) -> ImageTexture:
	var key: String = "icon_" + String(item_id)
	if not _cache.has(key):
		_cache[key] = ImageTexture.create_from_image(_icon_image(item_id))
	return _cache[key]


## 64x64 icon (the 32 px drawing at x2) for the detail view.
static func item_icon_large(item_id: StringName) -> ImageTexture:
	var key: String = "large_" + String(item_id)
	if not _cache.has(key):
		_cache[key] = ImageTexture.create_from_image(_up(_icon_image(item_id), 2))
	return _cache[key]


static func _icon_image(item_id: StringName) -> Image:
	var img: Image = _new(32, 32)
	match item_id:
		&"candy":
			_draw_candy(img)
		&"chichirya":
			_draw_chips(img)
		&"ice_candy":
			_draw_ice_candy(img)
		&"softdrinks":
			_draw_softdrinks(img)
		&"blind_pack":
			_draw_blind_pack(img)
		&"slammer_bigat":
			_draw_bigat(img)
		&"slammer_gilid":
			_draw_gilid(img)
		_:
			_rect(img, 6, 6, 20, 20, Color("d9534f"))
	PixelTextures.outline(img, INK)
	return img


static func _draw_candy(img: Image) -> void:
	var wrap: Color = Color("fff0c8")
	var wrap_dark: Color = Color("d9b878")
	for side: int in range(2):
		var pts: PackedVector2Array = PackedVector2Array([Vector2(10, 13), Vector2(2, 7), Vector2(4, 16), Vector2(2, 25), Vector2(10, 19)])
		if side == 1:
			for i: int in range(pts.size()):
				pts[i] = Vector2(32.0 - pts[i].x, pts[i].y)
		_poly(img, pts, wrap)
		for pair: Array in [[Vector2i(4, 16), Vector2i(10, 16)], [Vector2i(3, 10), Vector2i(10, 14)], [Vector2i(3, 22), Vector2i(10, 18)]]:
			var a: Vector2i = pair[0]
			var b: Vector2i = pair[1]
			if side == 1:
				a.x = 31 - a.x
				b.x = 31 - b.x
			_line(img, a, b, wrap_dark)
	var body: Color = Color("e8445f")
	for y: int in range(8, 25):
		for x: int in range(6, 27):
			if not _inside(x, y, 16.0, 16.0, 9.0, 7.5):
				continue
			var c: Color = body
			if (x + y) % 8 < 3:
				c = Color("ffc0cc")
			if not _inside(x, y, 14.0, 14.5, 9.0, 7.5):
				c = c.darkened(0.25)
			_px(img, x, y, c)
	_rect(img, 10, 11, 4, 1, Color.WHITE)
	_rect(img, 9, 12, 1, 2, Color.WHITE)
	_px(img, 27, 4, Color.WHITE)
	_px(img, 26, 5, Color.WHITE)
	_px(img, 28, 5, Color.WHITE)
	_px(img, 27, 6, Color.WHITE)


static func _draw_chips(img: Image) -> void:
	var red: Color = Color("d8402f")
	_rect(img, 6, 6, 20, 21, red)
	_rect(img, 6, 6, 1, 21, red.lightened(0.3))
	_rect(img, 24, 6, 2, 21, red.darkened(0.25))
	_rect(img, 6, 3, 20, 4, Color("f27a5a"))
	_rect(img, 6, 27, 20, 4, Color("f27a5a"))
	for x: int in range(6, 26):
		if x % 2 == 1:
			_px(img, x, 3, Color(0, 0, 0, 0))
			_px(img, x, 30, Color(0, 0, 0, 0))
		else:
			_rect(img, x, 4, 1, 3, Color("c8503a"))
			_rect(img, x, 27, 1, 3, Color("c8503a"))
	_rect(img, 9, 9, 14, 2, Color("fff6e0"))
	_rect(img, 11, 12, 10, 1, Color("f0b838"))
	_ell(img, 16.0, 19.0, 7.5, 6.5, Color("d98a1c"))
	_ell(img, 16.0, 19.0, 6.5, 5.5, Color("f0b838"))
	_ell(img, 15.0, 18.0, 4.0, 3.0, Color("f8d878"))
	_rect(img, 13, 17, 2, 2, INK)
	_rect(img, 18, 17, 2, 2, INK)
	_rect(img, 15, 21, 3, 1, INK)
	_px(img, 14, 20, INK)
	_px(img, 18, 20, INK)
	_rect(img, 9, 25, 14, 1, Color("fff6e0"))


static func _draw_ice_candy(img: Image) -> void:
	# two frozen plastic tubes, tied at the top: mango and ube
	_ice_tube(img, 5, 6, Color("f7a838"))
	_ice_tube(img, 18, 4, Color("a868d0"))
	for p: Vector2i in [Vector2i(28, 22), Vector2i(27, 23), Vector2i(29, 23), Vector2i(28, 24)]:
		_px(img, p.x, p.y, Color.WHITE)


static func _ice_tube(img: Image, x: int, top: int, flavor: Color) -> void:
	var plastic: Color = Color("dcf0f8")
	var h: int = 30 - top - 4
	# twisted knot with two ears
	_poly(img, PackedVector2Array([Vector2(x + 3, top + 2), Vector2(x, top - 3), Vector2(x + 3, top - 1)]), plastic)
	_poly(img, PackedVector2Array([Vector2(x + 5, top + 2), Vector2(x + 8, top - 3), Vector2(x + 5, top - 1)]), plastic)
	_rect(img, x + 3, top, 2, 4, plastic)
	_rect(img, x, top + 4, 8, h, flavor)
	_rect(img, x + 1, top + 3, 6, 1, plastic)
	_rect(img, x + 1, top + 4 + h, 6, 1, flavor.darkened(0.25))
	_rect(img, x, top + 4, 8, 2, flavor.lightened(0.45))
	_rect(img, x + 1, top + 7, 2, h - 6, flavor.lightened(0.6))
	_rect(img, x + 6, top + 6, 2, h - 2, flavor.darkened(0.25))
	for dot: Vector2i in [Vector2i(4, 10), Vector2i(3, 15), Vector2i(5, 18)]:
		_px(img, x + dot.x, top + dot.y, Color.WHITE)


static func _draw_softdrinks(img: Image) -> void:
	var plastic: Color = Color("dce8f0")
	_poly(img, PackedVector2Array([Vector2(13, 6), Vector2(19, 6), Vector2(21, 10), Vector2(11, 10)]), plastic)
	_poly(img, PackedVector2Array([Vector2(11, 9), Vector2(21, 9), Vector2(25, 13), Vector2(26, 29), Vector2(6, 29), Vector2(7, 13)]), plastic)
	_ell(img, 16.0, 5.0, 3.0, 2.5, plastic)
	_poly(img, PackedVector2Array([Vector2(14, 5), Vector2(9, 3), Vector2(10, 7)]), plastic)
	_poly(img, PackedVector2Array([Vector2(18, 5), Vector2(23, 3), Vector2(22, 7)]), plastic)
	_poly(img, PackedVector2Array([Vector2(8, 16), Vector2(24, 16), Vector2(25, 28), Vector2(7, 28)]), Color("4a2418"))
	_rect(img, 8, 16, 17, 1, Color("8a4a26"))
	_rect(img, 8, 17, 17, 1, Color("6b3a22"))
	for b: Vector2i in [Vector2i(11, 21), Vector2i(15, 24), Vector2i(20, 20), Vector2i(18, 26), Vector2i(12, 18), Vector2i(22, 24)]:
		_px(img, b.x, b.y, Color("c88a58"))
	_rect(img, 8, 12, 1, 4, Color.WHITE)
	_rect(img, 9, 14, 1, 12, Color(1, 1, 1, 0.8))
	_rect(img, 24, 14, 2, 14, Color("a8bccc"))
	_rect(img, 12, 9, 8, 1, Color("a8bccc"))
	# straw: red and white, bent
	for i: int in range(22):
		var y: int = 24 - i
		@warning_ignore("integer_division")
		var x: int = 17 + i / 9
		@warning_ignore("integer_division")
		var c: Color = Color("d9534f") if (i / 3) % 2 == 0 else Color.WHITE
		_rect(img, x, y, 2, 1, c)
	_rect(img, 19, 2, 7, 2, Color("d9534f"))
	_rect(img, 22, 2, 2, 2, Color.WHITE)
	_rect(img, 25, 3, 2, 3, Color("d9534f"))


static func _draw_blind_pack(img: Image) -> void:
	var teal: Color = Color("2f9a9a")
	_rect(img, 6, 6, 20, 21, teal)
	_rect(img, 6, 6, 2, 21, teal.lightened(0.3))
	_rect(img, 24, 6, 2, 21, teal.darkened(0.28))
	_rect(img, 6, 3, 20, 4, Color("e8f0f0"))
	_rect(img, 6, 27, 20, 4, Color("e8f0f0"))
	for x: int in range(6, 26):
		if x % 2 == 1:
			_px(img, x, 3, Color(0, 0, 0, 0))
			_px(img, x, 30, Color(0, 0, 0, 0))
		else:
			_rect(img, x, 4, 1, 3, Color("b8c8cc"))
			_rect(img, x, 27, 1, 3, Color("b8c8cc"))
	_rect(img, 8, 10, 16, 12, Color("f08a4b"))
	_rect(img, 8, 10, 16, 1, Color("ffc080"))
	_rect(img, 8, 21, 16, 1, Color("c0602a"))
	var q: PackedStringArray = PackedStringArray([".111.", "1...1", "....1", "...1.", "..1..", ".....", "..1.."])
	for shadow: int in [1, 0]:
		var col: Color = Color("7a3a14") if shadow == 1 else Color("fff6e0")
		for qy: int in range(q.size()):
			for qx: int in range(5):
				if q[qy][qx] == "1":
					_px(img, 14 + qx + shadow, 11 + qy + shadow, col)
	# a pog peeking from the label
	_ell(img, 16.0, 24.5, 3.0, 2.5, Color("f2c14e"))
	_ell(img, 16.0, 24.5, 1.5, 1.2, Color("d9534f"))
	_px(img, 10, 7, Color("f2c14e"))
	_px(img, 22, 7, Color("f2c14e"))


static func _draw_bigat(img: Image) -> void:
	var steel: Color = Color("6f7a8c")
	var dark: Color = Color("3e4658")
	_ell(img, 16.0, 24.0, 12.0, 5.0, dark)
	_rect(img, 4, 13, 24, 11, steel)
	for x: int in range(4, 28):
		var t: float = float(x - 4) / 23.0
		var c: Color = steel.lightened(0.25 - t * 0.55)
		_rect(img, x, 13, 1, 11, c)
		# lower curve of the side and the gold band
		var s: float = sqrt(maxf(0.0, 1.0 - pow((x + 0.5 - 16.0) / 12.0, 2.0)))
		var bottom: int = 24 + int(round(5.0 * s))
		_rect(img, x, 24, 1, bottom - 24, c.darkened(0.15))
		var band: int = 18 + int(round(5.2 * s))
		_rect(img, x, band, 1, 2, Color("f2c14e").darkened(t * 0.3))
	_ell(img, 16.0, 13.0, 12.0, 5.5, Color("b4bfd2"))
	_ell(img, 16.0, 13.0, 9.5, 4.2, dark)
	_ell(img, 16.0, 13.0, 8.5, 3.5, Color("8a96ac"))
	_rect(img, 14, 12, 5, 1, Color("f2c14e"))
	_rect(img, 16, 10, 1, 5, Color("f2c14e"))
	_rect(img, 9, 11, 3, 1, Color.WHITE)
	_rect(img, 7, 13, 2, 1, Color.WHITE)


static func _draw_gilid(img: Image) -> void:
	var bronze: Color = Color("c97a3a")
	_ell(img, 16.0, 21.0, 14.0, 7.0, bronze.darkened(0.45))
	_rect(img, 2, 14, 28, 7, bronze)
	for x: int in range(2, 30):
		var t: float = float(x - 2) / 27.0
		var c: Color = bronze.lightened(0.2 - t * 0.5)
		_rect(img, x, 14, 1, 7, c)
		if x % 3 == 0:
			_rect(img, x, 14, 1, 7, c.darkened(0.3))
		var s: float = sqrt(maxf(0.0, 1.0 - pow((x + 0.5 - 16.0) / 14.0, 2.0)))
		var bottom: int = 21 + int(round(7.0 * s))
		_rect(img, x, 21, 1, bottom - 21, c.darkened(0.2))
		if x % 3 == 0:
			_rect(img, x, 21, 1, bottom - 21, c.darkened(0.45))
	_ell(img, 16.0, 14.0, 14.0, 7.0, Color("e8a860"))
	_ell(img, 16.0, 14.0, 12.0, 5.8, Color("8a4a24"))
	_ell(img, 16.0, 14.5, 10.5, 4.8, Color("a8602c"))
	_ell(img, 16.0, 14.5, 4.0, 2.0, Color("e8a860"))
	_rect(img, 15, 14, 3, 1, Color("fff0c8"))
	for x: int in range(4, 29, 3):
		var s2: float = sqrt(maxf(0.0, 1.0 - pow((x + 0.5 - 16.0) / 14.0, 2.0)))
		_px(img, x, 14 - int(round(7.0 * s2)) + 1, Color("fff0c8"))
	_rect(img, 6, 11, 3, 1, Color.WHITE)
	_rect(img, 4, 13, 1, 1, Color.WHITE)


# ================================================================ small UI art

## Gold peso coin, 32x32.
static func coin() -> ImageTexture:
	return _cached("coin", func() -> Image:
		var img: Image = _new(16, 16)
		_ell(img, 8.0, 8.0, 7.5, 7.5, Color("b9832a"))
		_ell(img, 8.0, 8.0, 6.5, 6.5, Color("f2c14e"))
		_ell(img, 8.0, 8.0, 4.7, 4.7, Color("d9a838"))
		_ell(img, 8.0, 8.0, 3.7, 3.7, Color("f8d56a"))
		for p: Vector2i in [Vector2i(4, 3), Vector2i(3, 4), Vector2i(5, 3), Vector2i(3, 5)]:
			_px(img, p.x, p.y, Color("fff0b0"))
		_peso(img, 6, 5, Color("a06a1c"))
		PixelTextures.outline(img, INK)
		return _up(img, 2))


## Hanging price tag, "P12". Width depends on the digits; height 28.
static func price_tag(price: int) -> ImageTexture:
	var key: String = "price_%d" % price
	if _cache.has(key):
		return _cache[key]
	var digits: String = str(price)
	var text_w: int = PixelFont.width(digits)
	var img: Image = _new(text_w + 17, 14)
	var paper: Color = Color("f6e7c8")
	img.fill_rect(Rect2i(5, 0, text_w + 12, 14), paper)
	for x: int in range(5):
		img.fill_rect(Rect2i(x, 5 - x, 1, 4 + x * 2), paper)
	_rect(img, 5, 0, text_w + 12, 1, Color.WHITE)
	_rect(img, 5, 13, text_w + 12, 1, Color("c9a868"))
	_rect(img, 3, 6, 2, 2, INK)
	_peso(img, 8, 3, Color("b9531f"))
	PixelFont.draw(img, digits, Vector2i(15, 4), Color("2b1d14"))
	PixelTextures.outline(img, INK)
	var tex: ImageTexture = ImageTexture.create_from_image(_up(img, 2))
	_cache[key] = tex
	return tex


## Stock badge "X12": green when plenty, orange when low, grey at 0. Height 22.
static func stock_badge(count: int) -> ImageTexture:
	var key: String = "stock_%d" % count
	if _cache.has(key):
		return _cache[key]
	var text: String = "X%d" % count
	var w: int = PixelFont.width(text) + 6
	var img: Image = _new(w, 11)
	var fill: Color = Color("4caf6a")
	if count <= 0:
		fill = Color("8a8a90")
	elif count <= 3:
		fill = Color("f08a4b")
	_rect(img, 0, 0, w, 11, fill)
	_rect(img, 0, 0, w, 1, fill.lightened(0.35))
	_rect(img, 0, 10, w, 1, fill.darkened(0.3))
	for p: Vector2i in [Vector2i(0, 0), Vector2i(w - 1, 0), Vector2i(0, 10), Vector2i(w - 1, 10)]:
		_px(img, p.x, p.y, Color(0, 0, 0, 0))
	PixelFont.draw(img, text, Vector2i(3, 3), Color("fff6e0"))
	PixelTextures.outline(img, INK)
	var tex: ImageTexture = ImageTexture.create_from_image(_up(img, 2))
	_cache[key] = tex
	return tex


## Red rubber stamp "SOLD OUT", tilted, cropped to its pixels (about 108x50).
static func sold_out_stamp() -> ImageTexture:
	return _cached("stamp", func() -> Image:
		var red: Color = Color("d23a2e")
		var text: String = "SOLD OUT"
		var scale: int = 3
		var w: int = PixelFont.width(text) * scale + 16
		var h: int = PixelFont.GLYPH_HEIGHT * scale + 14
		var img: Image = _new(w, h)
		_rect(img, 0, 0, w, h, Color(1.0, 0.96, 0.88, 0.92))
		for ring: int in [0, 4]:
			_rect(img, ring, ring, w - ring * 2, 2, red)
			_rect(img, ring, h - ring - 2, w - ring * 2, 2, red)
			_rect(img, ring, ring, 2, h - ring * 2, red)
			_rect(img, w - ring - 2, ring, 2, h - ring * 2, red)
		PixelFont.draw_scaled(img, text, Vector2i(8, 7), red, scale)
		# worn ink: seeded holes
		var rot: Image = _rotated(img, deg_to_rad(-11.0))
		return rot.get_region(rot.get_used_rect()))


## Little woven basket, 32x32.
static func cart_icon() -> ImageTexture:
	return _cached("cart", func() -> Image:
		var img: Image = _new(16, 16)
		_rect(img, 5, 3, 3, 3, Color("d9534f"))
		_rect(img, 8, 3, 3, 3, Color("f0b838"))
		_rect(img, 5, 3, 3, 1, Color("ff9080"))
		_rect(img, 4, 1, 8, 1, Color("8a5a36"))
		_rect(img, 4, 1, 1, 5, Color("8a5a36"))
		_rect(img, 11, 1, 1, 5, Color("8a5a36"))
		_poly(img, PackedVector2Array([Vector2(2, 7), Vector2(14, 7), Vector2(12, 14), Vector2(4, 14)]), Color("f08a4b"))
		for y: int in range(7, 14):
			for x: int in range(1, 15):
				if img.get_pixel(x, y).a > 0.0 and (x + y) % 2 == 0:
					img.set_pixel(x, y, Color("c0602a"))
		_rect(img, 1, 5, 14, 2, Color("b9783e"))
		_rect(img, 1, 5, 14, 1, Color("e8a860"))
		PixelTextures.outline(img, INK)
		return _up(img, 2))


## Paper receipt strip with a torn bottom. `lines` is how many item lines it shows. 16 px wide x2.
static func receipt_strip(lines: int = 3) -> ImageTexture:
	var key: String = "receipt_%d" % lines
	if _cache.has(key):
		return _cache[key]
	var h: int = 8 + lines * 4 + 6
	var img: Image = _new(18, h)
	_rect(img, 0, 0, 18, h - 2, Color("fffaf0"))
	_rect(img, 0, 0, 1, h - 2, Color("e8d8b0"))
	_rect(img, 17, 0, 1, h - 2, Color("e8d8b0"))
	for x: int in range(18):
		if x % 2 == 0:
			_rect(img, x, h - 2, 1, 2, Color("fffaf0"))
		else:
			_px(img, x, h - 2, Color("e8d8b0"))
	_rect(img, 4, 2, 10, 2, Color("d9534f"))
	var rng: RandomNumberGenerator = _rng(lines + 20)
	for i: int in range(lines):
		_rect(img, 3, 7 + i * 4, rng.randi_range(6, 9), 1, Color("8a7a60"))
		_rect(img, 13, 7 + i * 4, 2, 1, Color("8a7a60"))
	_rect(img, 3, h - 5, 12, 1, Color("2b1d14"))
	PixelTextures.outline(img, INK)
	var tex: ImageTexture = ImageTexture.create_from_image(_up(img, 2))
	_cache[key] = tex
	return tex


## Orange "hook" arrow for Undo, 32x32.
static func undo_icon() -> ImageTexture:
	return _cached("undo", func() -> Image:
		var img: Image = _new(16, 16)
		var o: Color = Color("f08a4b")
		var shine: Color = Color("ffc890")
		_poly(img, PackedVector2Array([Vector2(1, 5), Vector2(6, 1), Vector2(6, 9)]), o)
		_rect(img, 5, 4, 7, 3, o)
		_rect(img, 11, 5, 3, 6, o)
		_rect(img, 7, 10, 7, 3, o)
		_rect(img, 5, 4, 7, 1, shine)
		_rect(img, 11, 5, 1, 1, shine)
		_px(img, 6, 2, shine)
		_rect(img, 7, 12, 7, 1, o.darkened(0.25))
		PixelTextures.outline(img, INK)
		return _up(img, 2))


## Door with an exit arrow, for the Leave button, 32x32.
static func leave_icon() -> ImageTexture:
	return _cached("leave", func() -> Image:
		var img: Image = _new(16, 16)
		_rect(img, 1, 1, 8, 14, Color("8a5a36"))
		_rect(img, 1, 1, 8, 1, Color("b98a5a"))
		_rect(img, 3, 3, 4, 4, Color("a8744a"))
		_rect(img, 3, 9, 4, 4, Color("a8744a"))
		_px(img, 7, 8, Color("f2c14e"))
		_rect(img, 8, 1, 1, 14, Color("5a3a22"))
		_rect(img, 9, 7, 3, 2, Color("d9534f"))
		_poly(img, PackedVector2Array([Vector2(11, 4), Vector2(15, 8), Vector2(11, 12)]), Color("d9534f"))
		PixelTextures.outline(img, INK)
		return _up(img, 2))


## Small "TINGI" ribbon (sold by the piece), about 50x22.
static func tingi_tag() -> ImageTexture:
	return _cached("tingi", func() -> Image:
		var w: int = PixelFont.width("TINGI") + 7
		var img: Image = _new(w, 11)
		_rect(img, 0, 0, w, 11, Color("f08a4b"))
		_rect(img, 0, 0, w, 1, Color("ffc080"))
		_rect(img, 0, 10, w, 1, Color("c0602a"))
		_px(img, 0, 5, Color(0, 0, 0, 0))
		_px(img, 1, 5, Color(0, 0, 0, 0))
		_px(img, 1, 4, Color(0, 0, 0, 0))
		_px(img, 1, 6, Color(0, 0, 0, 0))
		_px(img, 0, 5, Color(0, 0, 0, 0))
		PixelFont.draw(img, "TINGI", Vector2i(5, 3), Color("fff6e0"))
		PixelTextures.outline(img, INK)
		return _up(img, 2))


## Double chevron pointing right: the line moves toward the window. 32x32.
static func queue_arrow() -> ImageTexture:
	return _cached("queue", func() -> Image:
		var img: Image = _new(16, 16)
		for shift: int in [0, 6]:
			var pts: PackedVector2Array = PackedVector2Array([
				Vector2(1 + shift, 3), Vector2(5 + shift, 3), Vector2(9 + shift, 8), Vector2(5 + shift, 13), Vector2(1 + shift, 13), Vector2(5 + shift, 8)])
			_poly(img, pts, Color("3aa6a0"))
			_line(img, Vector2i(1 + shift, 3), Vector2i(5 + shift, 3), Color("8ee0d8"))
		PixelTextures.outline(img, INK)
		return _up(img, 2))


## Speech bubble body as a nine-patch (margins 10). Put a Label inside a PanelContainer using it.
static func speech_bubble_style() -> StyleBoxTexture:
	var img: Image = _new(16, 16)
	for y: int in range(16):
		for x: int in range(16):
			var edge_x: bool = x == 0 or x == 15
			var edge_y: bool = y == 0 or y == 15
			if edge_x and edge_y:
				continue
			var c: Color = CREAM
			if edge_x or edge_y or x == 1 or x == 14 or y == 1 or y == 14:
				c = INK
			elif y == 14 - 1 or x == 14 - 1:
				c = Color("e8d8b0")
			_px(img, x, y, c)
	for p: Vector2i in [Vector2i(1, 1), Vector2i(14, 1), Vector2i(1, 14), Vector2i(14, 14)]:
		_px(img, p.x, p.y, INK)
	_px(img, 2, 2, CREAM)
	_px(img, 13, 2, CREAM)
	_px(img, 2, 13, CREAM)
	_px(img, 13, 13, CREAM)
	_rect(img, 3, 13, 10, 1, Color("e8d8b0"))
	var s: StyleBoxTexture = StyleBoxTexture.new()
	s.texture = ImageTexture.create_from_image(img)
	s.texture_margin_left = 6
	s.texture_margin_top = 6
	s.texture_margin_right = 6
	s.texture_margin_bottom = 6
	s.content_margin_left = 12
	s.content_margin_right = 12
	s.content_margin_top = 6
	s.content_margin_bottom = 8
	return s


## The little pointer under a speech bubble (points down), 20x14.
static func bubble_tail() -> ImageTexture:
	return _cached("tail", func() -> Image:
		var img: Image = _new(10, 7)
		_poly(img, PackedVector2Array([Vector2(0, 0), Vector2(10, 0), Vector2(5, 6)]), CREAM)
		_rect(img, 0, 0, 10, 1, CREAM)
		PixelTextures.outline(img, INK)
		_rect(img, 1, 0, 8, 1, CREAM)
		return _up(img, 2))


# ================================================================ customers

## 4 customers seen from the front (0 boy in cap, 1 girl, 2 tito, 3 tita). Animation "idle", 2 frames (a small bob).
static func customer_frames(variant: int) -> SpriteFrames:
	var look: CharacterLook = _customer_look(variant)
	var source: SpriteFrames = PixelSprites.character_frames(look)
	var frames: SpriteFrames = SpriteFrames.new()
	frames.remove_animation(&"default")
	frames.add_animation(&"idle")
	frames.set_animation_speed(&"idle", PixelSprites.IDLE_FPS)
	frames.set_animation_loop(&"idle", true)
	for i: int in range(source.get_frame_count(&"idle_down")):
		frames.add_frame(&"idle", source.get_frame_texture(&"idle_down", i))
	return frames


## First idle frame of a customer (for the gallery and for static use).
static func customer_texture(variant: int) -> Texture2D:
	return customer_frames(variant).get_frame_texture(&"idle", 0)


static func _customer_look(variant: int) -> CharacterLook:
	match posmod(variant, CUSTOMER_VARIANTS):
		0:
			return PixelSprites.preset_look(&"customer_0")
		1:
			return PixelSprites.preset_look(&"customer_1")
		2:
			return PixelSprites.preset_look(&"customer_2")
		_:
			return PixelSprites.preset_look(&"customer_3")


# ================================================================ the window

## The view through the store window: rejas, shelves, goods, ledge, painted sign. 640x360.
static func shelf_background() -> ImageTexture:
	return _cached("shelf_bg", func() -> Image: return _build_shelf_bg())


static func _build_shelf_bg() -> Image:
	var rng: RandomNumberGenerator = _rng(2024)
	var img: Image = _new(BG_W, BG_H)
	# outer wall: painted hollow blocks
	var wall_tile: Image = PixelTextures.painted_wall(Color("3a9aa6")).get_image()
	_tile_fill(img, wall_tile, Rect2i(0, 0, BG_W, BG_H))
	for y: int in range(10, 300, 14):
		_rect(img, 0, y, BG_W, 1, Color("2f8590"))
		@warning_ignore("integer_division")
		var off: int = 0 if (y / 14) % 2 == 0 else 14
		for x: int in range(off, BG_W, 28):
			_rect(img, x, y, 1, 14, Color("2f8590"))
	# roof edge
	var roof_tile: Image = PixelTextures.yero_fresh().get_image()
	_tile_fill(img, roof_tile, Rect2i(0, 0, BG_W, 8))
	_rect(img, 0, 8, BG_W, 2, INK)
	_rect(img, 0, 10, BG_W, 3, Color(INK, 0.35))
	# sidewalk and curb
	_rect(img, 0, 298, BG_W, 3, Color("d8ccb8"))
	_rect(img, 0, 301, BG_W, 3, INK)
	_tile_fill(img, PixelTextures.sidewalk().get_image(), Rect2i(0, 304, BG_W, BG_H - 304))
	_rect(img, 0, 304, BG_W, 4, Color(INK, 0.25))
	# window interior
	_interior(img, rng)
	_light(img)
	_bulb(img)
	_grille(img)
	_ledge(img, rng)
	_awning(img)
	return img


## Striped cloth awning across the top, scalloped, with its shadow on the wall.
static func _awning(img: Image) -> void:
	for x: int in range(BG_W):
		@warning_ignore("integer_division")
		var cloth: Color = Color("c8392f") if (x / 16) % 2 == 0 else Color("f6e7c8")
		var from_edge: float = absf((x % 16) - 7.5)
		var bottom: int = 17 + int(sqrt(maxf(64.0 - from_edge * from_edge, 0.0)) * 0.6)
		for y: int in range(bottom):
			var c: Color = cloth.lightened(0.25) if y < 2 else cloth.darkened(float(y) * 0.012)
			if x % 16 == 15:
				c = c.darkened(0.15)
			img.set_pixel(x, y, c)
		_px(img, x, bottom, INK)
		for y: int in range(bottom + 1, bottom + 6):
			img.set_pixel(x, y, img.get_pixel(x, y).darkened(0.3))


## Wooden shelf behind the item cards: dark back boards, a lit top edge and a thick bottom plank.
static func shelf_style() -> StyleBoxTexture:
	var img: Image = _new(96, 160)
	for x: int in range(96):
		for y: int in range(160):
			var c: Color = Color("4a2f1e") if (x / 24) % 2 == 0 else Color("533524")
			if x % 24 == 0:
				c = Color("2e1c12")
			elif x % 24 == 1:
				c = Color("6a4630")
			if (x * 7 + (y / 3) * 13) % 29 == 0:
				c = c.darkened(0.12)
			c = c.darkened(maxf(0.0, 0.35 - y * 0.03))
			img.set_pixel(x, y, c)
	_rect(img, 0, 0, 96, 2, INK)
	_rect(img, 0, 2, 96, 2, Color("b9834e"))
	_rect(img, 0, 146, 96, 2, INK)
	_rect(img, 0, 148, 96, 3, Color("d9a066"))
	_rect(img, 0, 151, 96, 7, Color("a06a3a"))
	_rect(img, 0, 158, 96, 2, INK)
	var box := StyleBoxTexture.new()
	box.texture = ImageTexture.create_from_image(img)
	box.texture_margin_top = 12.0
	box.texture_margin_bottom = 16.0
	box.content_margin_bottom = 8.0
	box.axis_stretch_horizontal = StyleBoxTexture.AXIS_STRETCH_MODE_TILE
	return box


## Front lip of the counter the basket and the line sit on (tiles sideways).
static func counter_edge() -> ImageTexture:
	return _cached("counter_edge", func() -> Image:
		var img: Image = _new(64, 24)
		_rect(img, 0, 0, 64, 2, INK)
		_rect(img, 0, 2, 64, 3, Color("e0ac72"))
		_rect(img, 0, 5, 64, 8, Color("a8703e"))
		_rect(img, 0, 13, 64, 2, Color("3a2418"))
		_rect(img, 0, 15, 64, 9, Color("7a4e2c"))
		_rect(img, 30, 5, 1, 8, Color("7a4e2c"))
		_rect(img, 6, 8, 14, 1, Color("8a5a30"))
		_rect(img, 40, 10, 18, 1, Color("8a5a30"))
		return img)


static func _interior(img: Image, rng: RandomNumberGenerator) -> void:
	var w: Rect2i = WINDOW
	_rect(img, w.position.x, w.position.y, w.size.x, w.size.y, Color("86583a"))
	for x: int in range(w.position.x, w.end.x, 9):
		_rect(img, x, w.position.y, 1, w.size.y, Color("6e4630"))
		_rect(img, x + 1, w.position.y, 1, w.size.y, Color("9a6844"))
	# shelf planks
	for base: int in [108, 154]:
		_rect(img, w.position.x, base, w.size.x, 1, Color("e0a870"))
		_rect(img, w.position.x, base + 1, w.size.x, 3, Color("a8703e"))
		_rect(img, w.position.x, base + 4, w.size.x, 1, Color("3a2418"))
		_rect(img, w.position.x, base + 5, w.size.x, 3, Color(INK, 0.4))
	# hanging tingi strips, two zones
	_hang_strips(img, rng, 52, 3, 4, 3)
	_hang_strips(img, rng, 160, 2, 3, 4)
	# goods on the shelves
	_row(img, rng, 108, [0, 1, 1, 5, 2], 4)
	_row(img, rng, 154, [2, 3, 0, 4, 2, 1], 6)
	_row(img, rng, LEDGE_Y, [6, 8, 7, 6, 9, 4, 6], 8)


static func _hang_strips(img: Image, rng: RandomNumberGenerator, top: int, min_count: int, max_count: int, gap: int) -> void:
	var w: Rect2i = WINDOW
	_rect(img, w.position.x, top - 2, w.size.x, 2, Color("3a2418"))
	_rect(img, w.position.x, top - 2, w.size.x, 1, Color("7a5230"))
	var pairs: Array[Color] = [
		Color("d9534f"), Color("2f5a9a"), Color("f0b838"), Color("3f8a62"), Color("e8809a"), Color("f08a4b"), Color("b86ad8"), Color("3fa0d8"),
	]
	var x: int = w.position.x + 10
	var strip_w: int = 9
	while x < w.end.x - 12:
		if top < 100 and x > 205 and x < 262:
			x = 262
		var a: Color = pairs[rng.randi_range(0, pairs.size() - 1)]
		var b: Color = pairs[rng.randi_range(0, pairs.size() - 1)]
		var count: int = rng.randi_range(min_count, max_count)
		var strip: Image = _new(strip_w, count * 7 + 2)
		_rect(strip, 4, 0, 1, 2, Color("e8e0c8"))
		for i: int in range(count):
			var c: Color = a if i % 2 == 0 else b
			var y: int = 2 + i * 7
			_rect(strip, 0, y, 8, 6, c)
			_rect(strip, 0, y, 8, 1, c.lightened(0.5))
			_rect(strip, 0, y + 5, 8, 1, c.darkened(0.3))
			_rect(strip, 7, y, 1, 6, c.darkened(0.15))
			_rect(strip, 2, y + 2, 4, 2, CREAM)
			_px(strip, 3, y + 3, c.darkened(0.2))
		PixelTextures.outline(strip, INK)
		_blit(img, strip, x, top)
		x += strip_w + gap + rng.randi_range(0, 3)


static func _row(img: Image, rng: RandomNumberGenerator, base: int, kinds: Array, gap: int) -> void:
	var w: Rect2i = WINDOW
	var x: int = w.position.x + 8
	var n: int = 0
	while x < w.end.x - 14:
		var kind: int = int(kinds[n % kinds.size()])
		var good: Image = _good(kind, rng.randi_range(0, 5))
		if x + good.get_width() > w.end.x - 6:
			break
		_blit(img, good, x, base - good.get_height())
		x += good.get_width() + rng.randi_range(2, gap)
		n += 1


## One tiny shelf good, outlined. Kinds: 0 suka bottle, 1 can, 2 box, 3 jar, 4 chip bag, 5 tall bottle, 6 big candy jar, 7 soda crate.
static func _good(kind: int, tone: int) -> Image:
	var pal: Array[Color] = [Color("d9534f"), Color("2f5a9a"), Color("f0b838"), Color("3f8a62"), Color("e8809a"), Color("f08a4b")]
	var c: Color = pal[tone % pal.size()]
	var img: Image
	match kind:
		0, 5:
			var h: int = 22 if kind == 0 else 28
			img = _new(8, h)
			var glass: Color = [Color("a8542c"), Color("4e8a3c"), Color("c8a850")][tone % 3]
			_rect(img, 2, 0, 4, 3, c)
			_rect(img, 3, 3, 2, 5, glass.darkened(0.2))
			_rect(img, 1, 8, 6, 2, glass)
			_rect(img, 0, 10, 8, h - 10, glass)
			_rect(img, 0, h - 11, 8, 6, CREAM)
			_rect(img, 0, h - 9, 8, 2, c)
			_rect(img, 1, 10, 1, h - 12, glass.lightened(0.4))
			_rect(img, 7, 10, 1, h - 10, glass.darkened(0.3))
		1:
			img = _new(9, 11)
			_rect(img, 0, 0, 9, 11, c)
			_rect(img, 0, 0, 9, 1, Color("d8dce0"))
			_rect(img, 0, 10, 9, 1, Color("8a90a0"))
			_rect(img, 0, 4, 9, 4, CREAM)
			_rect(img, 3, 5, 3, 2, c.darkened(0.2))
			_rect(img, 1, 1, 1, 9, c.lightened(0.4))
			_rect(img, 8, 1, 1, 9, c.darkened(0.3))
		2:
			img = _new(10, 16)
			_rect(img, 0, 0, 10, 16, c)
			_rect(img, 0, 0, 10, 3, c.lightened(0.35))
			_rect(img, 2, 5, 6, 6, CREAM)
			_rect(img, 3, 6, 4, 4, c.darkened(0.1))
			_rect(img, 9, 1, 1, 15, c.darkened(0.3))
			_rect(img, 0, 13, 10, 3, c.darkened(0.25))
		3:
			img = _new(14, 18)
			_rect(img, 2, 0, 10, 3, Color("d9a838"))
			_rect(img, 2, 0, 10, 1, Color("f8d56a"))
			_rect(img, 1, 3, 12, 15, Color("b8d4de"))
			_candies(img, Rect2i(2, 8, 10, 9), tone)
			_rect(img, 2, 4, 1, 12, Color.WHITE)
		4:
			img = _new(14, 17)
			_rect(img, 0, 2, 14, 13, c)
			_rect(img, 0, 0, 14, 3, c.lightened(0.35))
			_rect(img, 0, 14, 14, 3, c.lightened(0.35))
			for x: int in range(0, 14, 2):
				_px(img, x, 0, Color(0, 0, 0, 0))
				_px(img, x, 16, Color(0, 0, 0, 0))
			_ell(img, 7.0, 8.5, 4.5, 3.8, Color("f8e08a"))
			_px(img, 5, 8, INK)
			_px(img, 9, 8, INK)
			_rect(img, 6, 10, 3, 1, INK)
			_rect(img, 13, 3, 1, 11, c.darkened(0.3))
		6:
			img = _new(20, 26)
			_rect(img, 3, 0, 14, 4, Color("d9534f"))
			_rect(img, 3, 0, 14, 1, Color("ff9080"))
			_rect(img, 1, 4, 18, 22, Color("b8d4de"))
			_candies(img, Rect2i(2, 8, 16, 17), tone + 3)
			_rect(img, 3, 5, 1, 18, Color.WHITE)
			_rect(img, 18, 4, 1, 22, Color("8aa8b8"))
		8:
			img = _new(22, 20)
			_rect(img, 0, 3, 22, 17, Color("d8c090"))
			_rect(img, 0, 0, 22, 5, Color("b89860"))
			_rect(img, 0, 0, 22, 1, Color("e8d4a8"))
			_rect(img, 5, 9, 12, 6, CREAM)
			_rect(img, 7, 11, 8, 2, Color("d9534f"))
			_rect(img, 21, 5, 1, 15, Color("a88850"))
			for y: int in range(6, 19, 4):
				_rect(img, 1, y, 3, 1, Color("c0a870"))
		9:
			img = _new(18, 15)
			_rect(img, 0, 2, 18, 13, Color("2f5a9a"))
			_rect(img, 0, 0, 18, 3, Color("d8dce0"))
			_rect(img, 0, 6, 18, 5, Color("f0b838"))
			_ell(img, 9.0, 8.5, 3.0, 2.2, Color("d9534f"))
			_rect(img, 1, 3, 1, 11, Color("5f8ad8"))
			_rect(img, 17, 3, 1, 12, Color("1f3a6a"))
		_:
			img = _new(28, 18)
			_rect(img, 0, 7, 28, 11, Color("c23a2e"))
			_rect(img, 0, 7, 28, 1, Color("ff7a60"))
			for x: int in range(2, 27, 4):
				_rect(img, x, 11, 1, 6, Color("8a2418"))
			for i: int in range(6):
				var bx: int = 1 + i * 4
				_rect(img, bx, 1, 2, 7, Color("3f8a62"))
				_rect(img, bx, 0, 2, 2, Color("d8dce0"))
	PixelTextures.outline(img, INK)
	return img


static func _candies(img: Image, area: Rect2i, tone: int) -> void:
	var cs: Array[Color] = [Color("d9534f"), Color("f0b838"), Color("3f8a62"), Color("e8809a"), Color("3fa0d8"), Color("f08a4b")]
	for y: int in range(area.position.y, area.end.y, 2):
		for x: int in range(area.position.x, area.end.x, 2):
			var k: int = (x * 7 + y * 13 + tone * 5) % cs.size()
			_rect(img, x, y, 2, 2, cs[k])
			_px(img, x, y, cs[k].lightened(0.5))


## Warm bulb light: bright near the bulb, dim and brown at the corners of the opening.
static func _light(img: Image) -> void:
	var w: Rect2i = WINDOW
	for y: int in range(w.position.y, w.end.y):
		for x: int in range(w.position.x, w.end.x):
			var dx: float = (x - 235.0) / 215.0
			var dy: float = (y - 80.0) / 120.0
			var f: float = 0.74 + 0.55 * exp(-(dx * dx + dy * dy) * 1.8)
			var c: Color = img.get_pixel(x, y)
			img.set_pixel(x, y, Color(minf(c.r * f * 1.06, 1.0), minf(c.g * f, 1.0), minf(c.b * f * 0.9, 1.0), 1.0))


static func _bulb(img: Image) -> void:
	for r: int in [34, 26, 19, 13]:
		var halo: Image = _new(r * 2 + 1, r * 2 + 1)
		_ell(halo, r + 0.5, r + 0.5, r, r, Color(1.0, 0.9, 0.55, 0.16))
		img.blend_rect(halo, Rect2i(Vector2i.ZERO, halo.get_size()), Vector2i(235 - r, 66 - r))
	_rect(img, 235, WINDOW.position.y, 1, 12, INK)
	_rect(img, 233, 60, 5, 4, Color("8a8a90"))
	_rect(img, 233, 60, 5, 1, Color("c8c8d0"))
	_ell(img, 235.5, 69.0, 5.0, 5.5, Color("fff6c0"))
	_ell(img, 235.0, 68.0, 3.0, 3.0, Color.WHITE)


static func _grille(img: Image) -> void:
	var w: Rect2i = WINDOW
	var iron: Color = Color("4a4450")
	var hi: Color = Color("9088a0")
	# concrete frame
	_rect(img, w.position.x - 6, w.position.y - 6, w.size.x + 12, 6, Color("e8dcc0"))
	_rect(img, w.position.x - 6, w.position.y - 6, 6, w.size.y + 6, Color("e8dcc0"))
	_rect(img, w.end.x, w.position.y - 6, 6, w.size.y + 6, Color("e8dcc0"))
	_rect(img, w.position.x - 6, w.position.y - 6, w.size.x + 12, 1, Color.WHITE)
	_rect(img, w.position.x - 1, w.position.y - 1, w.size.x + 2, 1, Color("8a7a60"))
	_rect(img, w.position.x - 1, w.position.y, 1, w.size.y, Color("8a7a60"))
	_rect(img, w.end.x, w.position.y, 1, w.size.y, Color("8a7a60"))
	_rect(img, w.position.x - 7, w.position.y - 7, w.size.x + 14, 1, INK)
	_rect(img, w.position.x - 7, w.position.y - 7, 1, w.size.y + 7, INK)
	_rect(img, w.end.x + 6, w.position.y - 7, 1, w.size.y + 7, INK)
	# rails
	for ry: int in [108, 155]:
		_rect(img, w.position.x, ry, w.size.x, 4, iron)
		_rect(img, w.position.x, ry, w.size.x, 1, hi)
		_rect(img, w.position.x, ry + 3, w.size.x, 1, INK)
	# bars
	var x: int = w.position.x + 14
	while x < w.end.x - 6:
		_rect(img, x, w.position.y, 4, w.size.y, iron)
		_rect(img, x, w.position.y, 1, w.size.y, hi)
		_rect(img, x + 3, w.position.y, 1, w.size.y, INK)
		# spear tip on top, rosette on the first rail
		_poly(img, PackedVector2Array([Vector2(x - 1, w.position.y + 3), Vector2(x + 5, w.position.y + 3), Vector2(x + 2, w.position.y - 2)]), hi.darkened(0.3))
		x += 34
	var cx: int = w.position.x + 14 + 17 + 2
	while cx < w.end.x - 6:
		for ry2: int in [110, 157]:
			_poly(img, PackedVector2Array([Vector2(cx - 5, ry2), Vector2(cx, ry2 - 5), Vector2(cx + 5, ry2), Vector2(cx, ry2 + 5)]), INK)
			_poly(img, PackedVector2Array([Vector2(cx - 4, ry2), Vector2(cx, ry2 - 4), Vector2(cx + 4, ry2), Vector2(cx, ry2 + 4)]), iron)
			_poly(img, PackedVector2Array([Vector2(cx - 2, ry2), Vector2(cx, ry2 - 2), Vector2(cx + 2, ry2), Vector2(cx, ry2 + 2)]), hi.darkened(0.2))
		cx += 34


static func _ledge(img: Image, rng: RandomNumberGenerator) -> void:
	var x0: int = WINDOW.position.x - 10
	var w: int = WINDOW.size.x + 20
	var top: Color = Color("c08850")
	_rect(img, x0, LEDGE_Y, w, 6, top)
	for i: int in range(26):
		_rect(img, x0 + rng.randi_range(0, w - 14), LEDGE_Y + rng.randi_range(1, 4), rng.randi_range(5, 13), 1, top.darkened(0.18))
	_rect(img, x0, LEDGE_Y, w, 1, top.lightened(0.45))
	_rect(img, x0, LEDGE_Y + 6, w, 10, Color("7a4c2a"))
	_rect(img, x0, LEDGE_Y + 6, w, 1, Color("a8703e"))
	_rect(img, x0, LEDGE_Y + 14, w, 2, Color("4a2c18"))
	_rect(img, x0, LEDGE_Y - 1, w, 1, INK)
	_rect(img, x0, LEDGE_Y + 16, w, 1, INK)
	_rect(img, x0 - 1, LEDGE_Y, 1, 16, INK)
	_rect(img, x0 + w, LEDGE_Y, 1, 16, INK)
	_rect(img, x0, LEDGE_Y + 17, w, 4, Color(INK, 0.4))
	# coin dish on the ledge
	_ell(img, 90.0, LEDGE_Y + 2.5, 10.0, 3.0, Color("8a90a0"))
	_ell(img, 90.0, LEDGE_Y + 2.0, 8.0, 2.0, Color("c8ccd8"))
	for p: Vector2i in [Vector2i(86, LEDGE_Y), Vector2i(91, LEDGE_Y - 1), Vector2i(94, LEDGE_Y + 1)]:
		_rect(img, p.x, p.y, 3, 2, Color("f2c14e"))
		_rect(img, p.x, p.y, 3, 1, Color("fbe58a"))


# ================================================================ painting helpers

static func _new(w: int, h: int) -> Image:
	return Image.create_empty(w, h, false, Image.FORMAT_RGBA8)


static func _rng(seed_value: int) -> RandomNumberGenerator:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = seed_value
	return rng


static func _cached(key: String, build: Callable) -> ImageTexture:
	if not _cache.has(key):
		var img: Image = build.call()
		_cache[key] = ImageTexture.create_from_image(img)
	return _cache[key]


static func _rect(img: Image, x: int, y: int, w: int, h: int, c: Color) -> void:
	if c.a >= 1.0:
		img.fill_rect(Rect2i(x, y, w, h), c)
		return
	var layer: Image = _new(maxi(w, 1), maxi(h, 1))
	layer.fill(c)
	img.blend_rect(layer, Rect2i(0, 0, w, h), Vector2i(x, y))


static func _px(img: Image, x: int, y: int, c: Color) -> void:
	if x >= 0 and y >= 0 and x < img.get_width() and y < img.get_height():
		img.set_pixel(x, y, c)


static func _inside(x: int, y: int, cx: float, cy: float, rx: float, ry: float) -> bool:
	var dx: float = (x + 0.5 - cx) / rx
	var dy: float = (y + 0.5 - cy) / ry
	return dx * dx + dy * dy <= 1.0


static func _ell(img: Image, cx: float, cy: float, rx: float, ry: float, c: Color) -> void:
	for y: int in range(floori(cy - ry), ceili(cy + ry) + 1):
		for x: int in range(floori(cx - rx), ceili(cx + rx) + 1):
			if _inside(x, y, cx, cy, rx, ry):
				_px(img, x, y, c)


static func _poly(img: Image, pts: PackedVector2Array, c: Color) -> void:
	var lo: Vector2 = pts[0]
	var hi: Vector2 = pts[0]
	for p: Vector2 in pts:
		lo = Vector2(minf(lo.x, p.x), minf(lo.y, p.y))
		hi = Vector2(maxf(hi.x, p.x), maxf(hi.y, p.y))
	for y: int in range(floori(lo.y), ceili(hi.y) + 1):
		for x: int in range(floori(lo.x), ceili(hi.x) + 1):
			if Geometry2D.is_point_in_polygon(Vector2(x + 0.5, y + 0.5), pts):
				_px(img, x, y, c)


static func _line(img: Image, a: Vector2i, b: Vector2i, c: Color) -> void:
	var n: int = maxi(absi(b.x - a.x), absi(b.y - a.y))
	for i: int in range(n + 1):
		var t: float = 0.0 if n == 0 else float(i) / float(n)
		_px(img, int(round(lerpf(a.x, b.x, t))), int(round(lerpf(a.y, b.y, t))), c)


static func _blit(dst: Image, src: Image, x: int, y: int) -> void:
	dst.blend_rect(src, Rect2i(Vector2i.ZERO, src.get_size()), Vector2i(x, y))


static func _tile_fill(dst: Image, tile: Image, area: Rect2i) -> void:
	var t: Image = tile.duplicate() as Image
	if t.has_mipmaps():
		t.clear_mipmaps()
	for y: int in range(area.position.y, area.end.y, t.get_height()):
		for x: int in range(area.position.x, area.end.x, t.get_width()):
			var w: int = mini(t.get_width(), area.end.x - x)
			var h: int = mini(t.get_height(), area.end.y - y)
			dst.blit_rect(t, Rect2i(0, 0, w, h), Vector2i(x, y))


static func _up(img: Image, factor: int) -> Image:
	var out: Image = img.duplicate() as Image
	out.resize(img.get_width() * factor, img.get_height() * factor, Image.INTERPOLATE_NEAREST)
	return out


static func _peso(img: Image, x: int, y: int, c: Color) -> void:
	var rows: PackedStringArray = PackedStringArray(["1111.", "11111", "1...1", "11111", "1111.", "1....", "1...."])
	for ry: int in range(rows.size()):
		for rx: int in range(5):
			if rows[ry][rx] == "1":
				_px(img, x + rx, y + ry, c)


## String bitmap with the same letters as PixelIcons.
static func _bitmap(img: Image, rows: PackedStringArray, at: Vector2i) -> void:
	for y: int in range(rows.size()):
		for x: int in range(rows[y].length()):
			var ch: String = rows[y][x]
			if PixelIcons.PALETTE.has(ch):
				_px(img, at.x + x, at.y + y, PixelIcons.PALETTE[ch])


static func _rotated(src: Image, radians: float) -> Image:
	var w: int = src.get_width()
	var h: int = src.get_height()
	var size: int = ceili(sqrt(float(w * w + h * h))) + 2
	var dst: Image = _new(size, size)
	var center: Vector2 = Vector2(size / 2.0, size / 2.0)
	var half: Vector2 = Vector2(w / 2.0, h / 2.0)
	var cs: float = cos(-radians)
	var sn: float = sin(-radians)
	for y: int in range(size):
		for x: int in range(size):
			var px: float = x + 0.5 - center.x
			var py: float = y + 0.5 - center.y
			var sx: int = int(floor(px * cs - py * sn + half.x))
			var sy: int = int(floor(px * sn + py * cs + half.y))
			if sx >= 0 and sy >= 0 and sx < w and sy < h:
				dst.set_pixel(x, y, src.get_pixel(sx, sy))
	return dst
