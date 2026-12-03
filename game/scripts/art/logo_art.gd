class_name LogoArt
extends RefCounted
## The "KANTO LIFE" logo, painted in code: chunky 7x9 letters, gold-to-orange banded fill, bevel, 3D extrusion,
## ink outline, a sari-sari awning on top and little banderitas on the sides. Art pixels; show at x4 or x5, nearest.

const INK: Color = Color("2b1d14")
const UNIT: int = 3  # art pixels per glyph cell

## 7x9 cells ('#' = filled). Hand-built for the nine letters the title needs.
const GLYPHS: Dictionary = {
	"K": ["##...##", "##..##.", "##.##..", "####...", "###....", "####...", "##.##..", "##..##.", "##...##"],
	"A": ["..###..", ".#####.", "##...##", "##...##", "##...##", "#######", "#######", "##...##", "##...##"],
	"N": ["##...##", "###..##", "###..##", "####.##", "##.####", "##..###", "##..###", "##...##", "##...##"],
	"T": ["#######", "#######", "..###..", "..###..", "..###..", "..###..", "..###..", "..###..", "..###.."],
	"O": [".#####.", "#######", "##...##", "##...##", "##...##", "##...##", "##...##", "#######", ".#####."],
	"L": ["##.....", "##.....", "##.....", "##.....", "##.....", "##.....", "##.....", "#######", "#######"],
	"I": ["#####", "#####", ".###.", ".###.", ".###.", ".###.", ".###.", "#####", "#####"],
	"F": ["#######", "#######", "##.....", "##.....", "#####..", "#####..", "##.....", "##.....", "##....."],
	"E": ["#######", "#######", "##.....", "##.....", "#####..", "#####..", "##.....", "#######", "#######"],
}

const FILL: Array[Color] = [Color("fff3a8"), Color("ffd95a"), Color("f6b13c"), Color("ee8a3a"), Color("d96a2b")]
const EXTRUDE: Color = Color("8f3c1c")
const PENNANTS: Array[Color] = [Color("d9534f"), Color("f2c14e"), Color("3aa6a0"), Color("4f8fe0"), Color("e8809a"), Color("4caf6a")]


static func texture() -> ImageTexture:
	return ImageTexture.create_from_image(image())


static func image() -> Image:
	var text: String = "KANTO LIFE"
	# layout: x position of every glyph
	var xs: Array[int] = []
	var cur: int = 0
	for ch: String in text:
		xs.append(cur)
		cur += (3 if ch == " " else _glyph_w(ch) + 2) * UNIT
	var word_w: int = cur - 2 * UNIT
	var pad: int = 34
	var w: int = word_w + pad * 2
	var h: int = 9 * UNIT + 32
	var img: Image = Image.create_empty(w, h, false, Image.FORMAT_RGBA8)
	var top: int = 23  # letters start here (awning above)

	# 1. letter mask with a little baseline wobble
	var mask: Image = Image.create_empty(w, h, false, Image.FORMAT_RGBA8)
	var wob: Array[int] = [0, -1, 1, 0, -1, 0, 1, 0, -1, 1]
	for i: int in range(text.length()):
		var ch: String = text[i]
		if ch == " ":
			continue
		var rows: Array = GLYPHS[ch]
		for gy: int in range(9):
			for gx: int in range(String(rows[gy]).length()):
				if String(rows[gy])[gx] == "#":
					mask.fill_rect(Rect2i(pad + xs[i] + gx * UNIT, top + wob[i] + gy * UNIT, UNIT, UNIT), Color.WHITE)

	# 2. extrusion (down-right), then outline around everything
	var depth: int = 2
	var solid: Image = mask.duplicate() as Image
	for d: int in range(depth, 0, -1):
		_blit_shifted(img, mask, Vector2i(d, d), EXTRUDE if d > 1 else EXTRUDE.darkened(0.15))
		_blit_shifted(solid, mask, Vector2i(d, d), Color.WHITE)
	var outline: Image = _dilate(solid, 2)
	var out_img: Image = Image.create_empty(w, h, false, Image.FORMAT_RGBA8)
	for y: int in range(h):
		for x: int in range(w):
			if outline.get_pixel(x, y).a > 0.0:
				out_img.set_pixel(x, y, INK)
	out_img.blend_rect(img, Rect2i(0, 0, w, h), Vector2i.ZERO)
	img = out_img
	var ring: Image = _dilate(mask, 1)
	for y: int in range(h):
		for x: int in range(w):
			if ring.get_pixel(x, y).a > 0.0 and mask.get_pixel(x, y).a <= 0.0:
				img.set_pixel(x, y, INK)

	# 3. banded gold fill + bevel
	var span: int = 9 * UNIT + 2
	for y: int in range(h):
		for x: int in range(w):
			if mask.get_pixel(x, y).a <= 0.0:
				continue
			var t: float = clampf(float(y - top + 1) / span, 0.0, 0.999)
			var c: Color = FILL[int(t * FILL.size())]
			var up: bool = y == 0 or mask.get_pixel(x, y - 1).a <= 0.0
			var down: bool = y == h - 1 or mask.get_pixel(x, y + 1).a <= 0.0
			if up and y <= top + 2:
				c = Color("fffbe0")
			elif down:
				c = c.darkened(0.25)
			img.set_pixel(x, y, c)
	# 4. tiny glints
	for g: Vector2i in [Vector2i(pad + 6, top + 5), Vector2i(pad + word_w - 14, top + 4), Vector2i(pad + xs[5] + 3, top + 5)]:
		_sparkle(img, g)

	_awning(img, pad - 6, 2, word_w + 12)
	_banderitas(img, 0, 11, pad - 12, true)
	_banderitas(img, w - pad + 12, 11, pad - 12, false)
	return img


static func _glyph_w(ch: String) -> int:
	return String((GLYPHS[ch] as Array)[0]).length()


static func _blit_shifted(dst: Image, mask: Image, off: Vector2i, c: Color) -> void:
	for y: int in range(mask.get_height()):
		for x: int in range(mask.get_width()):
			if mask.get_pixel(x, y).a > 0.0:
				var p: Vector2i = Vector2i(x, y) + off
				if p.x < dst.get_width() and p.y < dst.get_height():
					dst.set_pixelv(p, c if c.a > 0.0 else dst.get_pixelv(p))


static func _dilate(src: Image, r: int) -> Image:
	var out: Image = Image.create_empty(src.get_width(), src.get_height(), false, Image.FORMAT_RGBA8)
	for y: int in range(src.get_height()):
		for x: int in range(src.get_width()):
			if src.get_pixel(x, y).a > 0.0:
				for dy: int in range(-r, r + 1):
					for dx: int in range(-r, r + 1):
						if dx * dx + dy * dy <= r * r + 1:
							var p: Vector2i = Vector2i(x + dx, y + dy)
							if p.x >= 0 and p.y >= 0 and p.x < out.get_width() and p.y < out.get_height():
								out.set_pixelv(p, Color.WHITE)
	return out


static func _sparkle(img: Image, at: Vector2i) -> void:
	for d: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1), Vector2i(2, 0), Vector2i(-2, 0), Vector2i(0, 2), Vector2i(0, -2)]:
		PixelPaint.px(img, at.x + d.x, at.y + d.y, Color.WHITE if d == Vector2i.ZERO else Color("fffbe0"))


## Striped scalloped store awning lying across the top of the letters.
static func _awning(img: Image, x: int, y: int, w: int) -> void:
	var red: Color = Color("d9534f")
	var cream: Color = Color("fff3d6")
	var stripe: int = 8
	for sx: int in range(0, w, 1):
		var idx: int = sx / stripe
		var c: Color = red if idx % 2 == 0 else cream
		var local: int = sx % stripe
		# scallop: each stripe ends in a rounded bottom
		var drop: int = 10 + (2 if local > 0 and local < stripe - 1 else 0) + (1 if local > 1 and local < stripe - 2 else 0) + (1 if local > 2 and local < stripe - 3 else 0)
		for sy: int in range(0, drop):
			var shade: Color = c
			if sy == 0:
				shade = c.lightened(0.25)
			elif sy >= drop - 2:
				shade = c.darkened(0.2)
			PixelPaint.px(img, x + sx, y + sy, shade)
		# outline bottom
		PixelPaint.px(img, x + sx, y + drop, INK)
	for sy: int in range(0, 10):
		PixelPaint.px(img, x - 1, y + sy, INK)
		PixelPaint.px(img, x + w, y + sy, INK)
	for sx: int in range(-1, w + 1):
		PixelPaint.px(img, x + sx, y - 1, INK)


## A short string of pennants swinging down from the awning's end toward the edge.
static func _banderitas(img: Image, x0: int, y0: int, span: int, left_side: bool) -> void:
	var a: Vector2i = Vector2i(x0 if left_side else x0 + span, y0 + 14)
	var b: Vector2i = Vector2i(x0 + span if left_side else x0, y0 - 2)
	var pts: Array[Vector2i] = PixelPaint.sag(img, a, b, 7, INK, 1)
	var n: int = 0
	for i: int in range(4, pts.size() - 3, 7):
		var p: Vector2i = pts[i]
		var c: Color = PENNANTS[(n + (0 if left_side else 3)) % PENNANTS.size()]
		n += 1
		PixelPaint.poly(img, PackedVector2Array([Vector2(p.x - 3, p.y + 1), Vector2(p.x + 4, p.y + 1), Vector2(p.x + 0.5, p.y + 9)]), c)
		PixelPaint.px(img, p.x, p.y + 2, c.lightened(0.4))
