class_name BunotArt
extends RefCounted
## Code-generated pixel art for Bunot-Bunot (the sari-sari paper-pick luck game).
## Everything is drawn from seeded RNG, so output is identical on every run. Textures are meant to be
## shown nearest-filtered. Sizes: board 640x360, folded paper 32x32, open slip / unfold frames 48x48,
## prize icons 32x32 and 64x64, see docs/assets/bunot.md.

const INK: Color = PixelTextures.INK
const CHALK: Color = PixelTextures.CHALK
const GOLD: Color = Color("f2c14e")
const GOLD_DARK: Color = Color("b9832a")
const GOLD_LIGHT: Color = Color("fbe58a")
const CREAM: Color = Color("f6ecd2")
const RED: Color = Color("d9534f")
const BLUE_RARE: Color = Color("4f8fe0")
const TEAL: Color = Color("3aa6a0")
const WOOD: Color = Color("c99a5e")
const THREAD: Color = Color("efe0b4")
const PEN: Color = Color("23307a")

const PRIZE_IDS: Array[StringName] = [&"nothing", &"candy", &"peso5", &"blind_pack", &"rare_pog", &"legendary_pog"]
const PAPER_COLORS: Array[Color] = [Color("f4a9bc"), Color("a8dcb4"), Color("a4cdf0"), Color("f6dc7c")]

## Where the 6x5 slot grid sits on board_background (art pixels). Slot i is column i % 6, row i / 6.
const GRID_ORIGIN: Vector2i = Vector2i(54, 108)
const GRID_PITCH: Vector2i = Vector2i(52, 46)
const GRID_COLS: int = 6
const GRID_ROWS: int = 5
const BOARD_SIZE: Vector2i = Vector2i(640, 360)

const _DIGITS: Dictionary = {
	"0": [".###.", "#...#", "#...#", "#...#", "#...#", "#...#", ".###."],
	"1": ["..#..", ".##..", "#.#..", "..#..", "..#..", "..#..", "#####"],
	"2": [".###.", "#...#", "....#", "...#.", "..#..", ".#...", "#####"],
	"3": ["####.", "....#", "....#", ".###.", "....#", "....#", "####."],
	"4": ["...#.", "..##.", ".#.#.", "#..#.", "#####", "...#.", "...#."],
	"5": ["#####", "#....", "#....", "####.", "....#", "#...#", ".###."],
	"6": [".###.", "#....", "#....", "####.", "#...#", "#...#", ".###."],
	"7": ["#####", "....#", "...#.", "..#..", ".#...", ".#...", ".#..."],
	"8": [".###.", "#...#", "#...#", ".###.", "#...#", "#...#", ".###."],
	"9": [".###.", "#...#", "#...#", ".####", "....#", "....#", ".###."],
	"?": [".###.", "#...#", "....#", "...#.", "..#..", ".....", "..#.."],
	"P": ["####.", "#...#", "#####", "#...#", "#####", "#....", "#...."],
}

const _HAND: Array[String] = [
	".....kk.........", "....kwwk........", "....kwwk........", "....kwwk........",
	"....kwwk........", "....kwwkkk......", "....kwwkwwkkk...", ".kk.kwwkwwkwwk..",
	"kwwkkwwwwwwwwwk.", "kwwwkwwwwwwwwsk.", ".kwwwwwwwwwwwsk.", "..kwwwwwwwwwwsk.",
	"..kwwwwwwwwwsk..", "...kwwwwwwwsk...", "...kwwwwwwwsk...", "....kkkkkkkk....",
]

static var _cache: Dictionary = {}


# ------------------------------------------------------------------ board

static func board_background() -> ImageTexture:
	return _cached("board", _draw_board)


## Top-left corner (art px, on board_background) of slot `index`'s 32x32 cell.
static func slot_origin(index: int) -> Vector2i:
	@warning_ignore("integer_division")
	return GRID_ORIGIN + Vector2i((index % GRID_COLS) * GRID_PITCH.x, (index / GRID_COLS) * GRID_PITCH.y)


static func _draw_board() -> Image:
	var img: Image = _canvas(BOARD_SIZE.x, BOARD_SIZE.y)
	var rng: RandomNumberGenerator = _rng(7)
	# store wall: teal painted planks
	var wall: Color = Color("2c847f")
	for x: int in range(BOARD_SIZE.x):
		@warning_ignore("integer_division")
		var plank: int = x / 20
		var tone: Color = wall.darkened(0.06) if plank % 2 == 0 else wall
		for y: int in range(BOARD_SIZE.y):
			var c: Color = tone
			if x % 20 == 0:
				c = wall.darkened(0.35)
			elif x % 20 == 1:
				c = wall.lightened(0.1)
			elif rng.randf() < 0.025:
				c = tone.darkened(0.15)
			img.set_pixel(x, y, c)
	# counter ledge along the bottom
	_rect(img, 0, 346, 640, 14, Color("7a4a28"))
	_rect(img, 0, 346, 640, 2, Color("a8703c"))
	_rect(img, 0, 346, 640, 1, INK)
	for x: int in range(0, 640, 3):
		_px(img, x, 352 + rng.randi_range(0, 4), Color("5e381c"))
	# board: drop shadow, plywood, grain
	_rect(img, 30, 66, 352, 284, Color(0.07, 0.04, 0.06, 0.4))
	var board: Rect2i = Rect2i(24, 58, 352, 284)
	_rect(img, board.position.x, board.position.y, board.size.x, board.size.y, WOOD)
	for y: int in range(board.position.y + 2, board.end.y - 2):
		var row_tone: float = 0.0
		if y % 11 == 3 or y % 17 == 5:
			row_tone = -0.12
		elif y % 13 == 8:
			row_tone = 0.07
		if row_tone != 0.0:
			var x: int = board.position.x + 2 + rng.randi_range(0, 30)
			while x < board.end.x - 6:
				var run: int = rng.randi_range(14, 60)
				for i: int in range(run):
					if x + i < board.end.x - 2:
						_px(img, x + i, y, WOOD.darkened(-row_tone) if row_tone < 0 else WOOD.lightened(row_tone))
				x += run + rng.randi_range(6, 28)
	for _knot: int in range(5):
		var kx: int = rng.randi_range(40, 360)
		var ky: int = rng.randi_range(110, 330)
		_disc(img, kx, ky, 3.0, 2.0, WOOD.darkened(0.22))
		_disc(img, kx, ky, 1.5, 1.0, WOOD.darkened(0.4))
	# board edge: ink outline + bevel
	_frame(img, board, INK, 2)
	_rect(img, board.position.x + 2, board.position.y + 2, board.size.x - 4, 2, WOOD.lightened(0.3))
	_rect(img, board.position.x + 2, board.position.y + 2, 2, board.size.y - 4, WOOD.lightened(0.3))
	_rect(img, board.position.x + 2, board.end.y - 4, board.size.x - 4, 2, WOOD.darkened(0.3))
	_rect(img, board.end.x - 4, board.position.y + 2, 2, board.size.y - 4, WOOD.darkened(0.3))
	# string frame with pegs
	var cord: Rect2i = Rect2i(board.position.x + 10, board.position.y + 10, board.size.x - 20, board.size.y - 20)
	_frame(img, Rect2i(cord.position + Vector2i(0, 1), cord.size), Color("8a6a3c"), 1)
	_frame(img, cord, THREAD, 1)
	var peg_points: Array[Vector2i] = []
	for fx: float in [0.0, 0.25, 0.5, 0.75, 1.0]:
		var px: int = cord.position.x + int(fx * (cord.size.x - 1))
		peg_points.append(Vector2i(px, cord.position.y))
		peg_points.append(Vector2i(px, cord.end.y - 1))
	for fy: float in [0.25, 0.5, 0.75]:
		var py: int = cord.position.y + int(fy * (cord.size.y - 1))
		peg_points.append(Vector2i(cord.position.x, py))
		peg_points.append(Vector2i(cord.end.x - 1, py))
	for p: Vector2i in peg_points:
		_disc(img, p.x + 0.5, p.y + 0.5, 3.0, 3.0, INK)
		_disc(img, p.x + 0.5, p.y + 0.5, 2.0, 2.0, Color("6b4a2f"))
		_px(img, p.x - 1, p.y - 1, Color("d9b27a"))
	# hanging strings up to a nail under the awning
	var nail: Vector2i = Vector2i(200, 44)
	_line(img, nail, Vector2i(board.position.x + 22, board.position.y + 2), Color("8a6a3c"))
	_line(img, nail, Vector2i(board.end.x - 22, board.position.y + 2), Color("8a6a3c"))
	_line(img, nail + Vector2i(0, -1), Vector2i(board.position.x + 22, board.position.y + 1), THREAD)
	_line(img, nail + Vector2i(0, -1), Vector2i(board.end.x - 22, board.position.y + 1), THREAD)
	_disc(img, nail.x + 0.5, nail.y + 0.5, 3.0, 3.0, INK)
	_disc(img, nail.x + 0.5, nail.y + 0.5, 2.0, 2.0, Color("c8c8d0"))
	# hand-painted title strip
	var strip: Rect2i = Rect2i(board.position.x + 28, board.position.y + 14, board.size.x - 56, 34)
	_rect(img, strip.position.x + 2, strip.position.y + 3, strip.size.x, strip.size.y, Color(0.1, 0.05, 0.05, 0.35))
	_rect(img, strip.position.x, strip.position.y, strip.size.x, strip.size.y, Color("f8e9b8"))
	_rect(img, strip.position.x, strip.position.y, strip.size.x, 2, Color("fffaf0"))
	_rect(img, strip.position.x, strip.end.y - 3, strip.size.x, 3, Color("e0c887"))
	_frame(img, strip, INK, 2)
	for _brush: int in range(14):
		var bx: int = rng.randi_range(strip.position.x + 4, strip.end.x - 14)
		_rect(img, bx, strip.position.y + rng.randi_range(3, strip.size.y - 5), rng.randi_range(5, 12), 1, Color("e0c887"))
	var title: String = "BUNOT-BUNOT"
	var tw: int = PixelFont.width(title) * 4
	@warning_ignore("integer_division")
	var tx: int = strip.position.x + (strip.size.x - tw) / 2
	@warning_ignore("integer_division")
	var ty: int = strip.position.y + (strip.size.y - 20) / 2
	PixelFont.draw_scaled(img, title, Vector2i(tx + 1, ty + 2), Color("7a1f18"), 4)
	PixelFont.draw_scaled(img, title, Vector2i(tx, ty), Color("d9382c"), 4)
	for _scratch: int in range(18):  # rough paint: dry-brush gaps in the letters
		var sx: int = rng.randi_range(tx, tx + tw)
		var sy: int = ty + rng.randi_range(0, 19)
		if img.get_pixel(sx, sy).is_equal_approx(Color("d9382c")):
			img.set_pixel(sx, sy, Color("f8e9b8"))
	for side: int in [-1, 1]:  # little coins either side of the title
		@warning_ignore("integer_division")
		var cx: int = strip.position.x + strip.size.x / 2 + side * (tw / 2 + 16)
		_disc(img, cx, strip.position.y + 17, 6.0, 6.0, INK)
		_disc(img, cx, strip.position.y + 17, 5.0, 5.0, GOLD)
		_disc(img, cx - 1, strip.position.y + 16, 3.0, 3.0, GOLD_LIGHT)
		_glyph(img, "P", Vector2i(cx - 2, strip.position.y + 14), 1, GOLD_DARK)
	# striped awning with scalloped edge, drawn on its own layer so it can be outlined
	var awning: Image = _canvas(640, 44)
	for x: int in range(640):
		var edge: int = 26 + int(sqrt(maxf(0.0, 64.0 - pow((x % 16) - 7.5, 2.0))))
		@warning_ignore("integer_division")
		var stripe: Color = Color("d9382c") if (x / 16) % 2 == 0 else Color("fff1d6")
		for y: int in range(0, edge):
			var c2: Color = stripe
			if y < 3:
				c2 = stripe.lightened(0.2)
			elif y > 22 and (x % 16) % 15 != 0:
				c2 = stripe.darkened(0.1)
			awning.set_pixel(x, y, c2)
	PixelTextures.outline(awning, INK)
	_rect(img, 0, 34, 640, 10, Color(0.05, 0.1, 0.12, 0.28))
	img.blend_rect(awning, Rect2i(0, 0, 640, 44), Vector2i(0, 0))
	# warm light from the top-left, soft vignette in the corners
	var warm: Color = Color("ffd88a")
	for y: int in range(BOARD_SIZE.y):
		for x: int in range(BOARD_SIZE.x):
			var d: float = Vector2(x - 150.0, y - 70.0).length() / 520.0
			var lift: float = clampf(1.0 - d, 0.0, 1.0)
			var c3: Color = img.get_pixel(x, y)
			c3 = c3.lerp(warm, lift * 0.20)
			var edge_d: float = Vector2(x - 320.0, y - 180.0).length() / 400.0
			c3 = c3.darkened(clampf(edge_d - 0.55, 0.0, 1.0) * 0.45)
			img.set_pixel(x, y, c3)
	return img


# ------------------------------------------------------------------ papers

static func paper_folded(variant: int) -> ImageTexture:
	return _cached("fold%d" % (variant % 4), func() -> Image: return _paper_image(variant, 2, false))


static func paper_selected(variant: int) -> ImageTexture:
	return _cached("sel%d" % (variant % 4), func() -> Image: return _paper_image(variant, -2, true))


static func _paper_image(variant: int, dy: int, lifted: bool) -> Image:
	var img: Image = _canvas(32, 32)
	_paper_body(img, variant, dy)
	if lifted:
		PixelTextures.outline(img, GOLD)
	PixelTextures.outline(img, INK)
	# Contact shadow on the plywood, down and right of the top-left light; thinner when lifted.
	var shadow: Image = _canvas(32, 32)
	if lifted:
		_disc(shadow, 18, 30, 10.0, 1.5, Color(0.1, 0.05, 0.05, 0.4))
	else:
		_disc(shadow, 18, 24, 11.0, 6.0, Color(0.12, 0.06, 0.04, 0.3))
	shadow.blend_rect(img, Rect2i(0, 0, 32, 32), Vector2i.ZERO)
	return shadow


## Paints the tied, twisted slip: a tilted folded square with a twisted tail on top.
## dy shifts it vertically (selected papers rise).
static func _paper_body(img: Image, variant: int, dy: int) -> void:
	var v: int = variant % 4
	var base: Color = PAPER_COLORS[v]
	var shade: Color = base.darkened(0.22)
	var deep: Color = base.darkened(0.38)
	var light: Color = base.lightened(0.42)
	var tilt: float = [-0.22, 0.16, -0.08, 0.26][v]
	var ax: float = cos(tilt)
	var ay: float = sin(tilt)
	var cx: float = 16.0
	var cy: float = 19.0 + float(dy)
	var half: float = 9.5
	var tie_v: float = -half - 3.0
	for y: int in range(32):
		for x: int in range(32):
			var dx: float = x + 0.5 - cx
			var dv: float = y + 0.5 - cy
			var u: float = dx * ax + dv * ay
			var w: float = -dx * ay + dv * ax
			var c: Color = Color(0, 0, 0, 0)
			if absf(u) <= half and absf(w) <= half and absf(u) + absf(w) <= half * 1.78:
				c = base
				if u > 6.5 or w > 6.5:
					c = shade
				elif u < -6.8 or w < -6.8:
					c = light
				var edge: float = maxf(absf(u), absf(w))
				if absf(w + 2.5) < 0.6 or (absf(u - 2.5) < 0.6 and w > -2.5):
					c = shade  # quarter-fold creases
				elif absf(w + 3.5) < 0.6 and c == base:
					c = light  # lit edge of the fold
				if v == 2 and edge < 4.0 and (int(floor(u / 2.0)) + int(floor(w / 2.0))) % 2 == 0:
					c = light.lerp(base, 0.5)
			elif absf(u) <= 2.0 and w < -half and w > -half - 6.5:
				c = base
				if absf(u) > 1.2:
					c = shade
				elif int(floor(w)) % 2 == 0:
					c = light
				if w < tie_v + 0.6 and w > tie_v - 0.6 or (w < tie_v + 1.6 and w > tie_v + 0.4 and absf(u) <= 2.0):
					c = Color("8a5a36")
			if c.a > 0.0:
				img.set_pixel(x, y, c)
	# loose end of the string
	var knot: Vector2 = Vector2(cx + (2.4) * ax - tie_v * -ay, cy + 2.4 * ay + tie_v * ax)
	_px(img, int(knot.x), int(knot.y), Color("8a5a36"))
	_px(img, int(knot.x) + 1, int(knot.y) + 1, Color("8a5a36"))
	_px(img, int(knot.x) + 1, int(knot.y) + 2, Color("c89a5a"))


## The empty peg left behind after a paper is drawn.
static func paper_removed() -> ImageTexture:
	return _cached("removed", func() -> Image:
		var img: Image = _canvas(32, 32)
		_disc(img, 16, 18, 7.0, 6.0, Color("5e381c"))
		_disc(img, 16, 18, 5.0, 4.0, Color("3a2212"))
		_disc(img, 16, 17, 4.0, 3.5, Color("8a5a34"))
		_disc(img, 15.5, 16.5, 2.5, 2.0, Color("c48a52"))
		_px(img, 14, 15, Color("e8c088"))
		# cut thread end
		for i: int in range(5):
			_px(img, 18 + i, 20 + (i % 2), THREAD)
		_px(img, 23, 21, Color("8a6a3c"))
		PixelTextures.outline(img, INK)
		return img)


## Sunburst behind a won prize, 80x80.
static func prize_rays() -> ImageTexture:
	return _cached("rays", func() -> Image:
		var img: Image = _canvas(80, 80)
		for y: int in range(80):
			for x: int in range(80):
				var from: Vector2 = Vector2(x - 39.5, y - 39.5)
				var d: float = from.length() / 40.0
				if d > 1.0 or (d > 0.75 and (x + y) % 2 == 0):
					continue  # dithered rim keeps the pixel look
				var bright: bool = int(floor((from.angle() + PI) / TAU * 16.0)) % 2 == 0
				img.set_pixel(x, y, Color(GOLD, 0.55 if bright else 0.18))
		return img)


## 6 frames, 48x48: tied paper -> flat blank slip.
static func unfold_frames(variant: int) -> Array[Texture2D]:
	var out: Array[Texture2D] = []
	var base: Color = PAPER_COLORS[variant % 4]
	var specs: Array[Vector3i] = [Vector3i(0, 0, 0), Vector3i(24, 22, 9), Vector3i(28, 24, 8),
		Vector3i(32, 28, 6), Vector3i(36, 31, 3), Vector3i(40, 34, 0)]
	for f: int in range(6):
		var key: String = "unfold%d_%d" % [variant % 4, f]
		var spec: Vector3i = specs[f]
		out.append(_cached(key, func() -> Image:
			var img: Image = _canvas(48, 48)
			if f == 0:
				var tmp: Image = _canvas(32, 32)
				_paper_body(tmp, variant, 0)
				img.blend_rect(tmp, Rect2i(0, 0, 32, 32), Vector2i(8, 10))
			else:
				var t: float = float(f - 1) / 4.0
				_slip(img, Vector2i(24, 25), spec.x, spec.y, spec.z, base.lerp(CREAM, t * 0.85), base)
			PixelTextures.outline(img, INK)
			return img))
	return out


## A flat slip centred on c; `flap` is how much of each corner is still folded over.
static func _slip(img: Image, c: Vector2i, w: int, h: int, flap: int, fill: Color, tint: Color) -> void:
	@warning_ignore("integer_division")
	var x0: int = c.x - w / 2
	@warning_ignore("integer_division")
	var y0: int = c.y - h / 2
	_rect(img, x0, y0, w, h, fill)
	_rect(img, x0, y0, w, 1, fill.lightened(0.3))
	_rect(img, x0, y0 + h - 1, w, 1, fill.darkened(0.18))
	_rect(img, x0 + w - 1, y0, 1, h, fill.darkened(0.18))
	_line(img, Vector2i(c.x, y0 + 2), Vector2i(c.x, y0 + h - 3), fill.darkened(0.1))
	_line(img, Vector2i(x0 + 2, c.y), Vector2i(x0 + w - 3, c.y), fill.darkened(0.1))
	if flap > 0:  # corners still folded over show the white back of the paper
		var back: Color = Color("fffaf0").lerp(tint, 0.12)
		for corner: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 1)]:
			var ox: int = x0 if corner.x == 0 else x0 + w - 1
			var oy: int = y0 if corner.y == 0 else y0 + h - 1
			var sx: int = 1 if corner.x == 0 else -1
			var sy: int = 1 if corner.y == 0 else -1
			for i: int in range(flap):
				for j: int in range(flap - i):
					_px(img, ox + sx * i, oy + sy * j, tint.darkened(0.3) if i + j == flap - 1 else back)


static func paper_unfolded(number: int) -> ImageTexture:
	@warning_ignore("integer_division")
	return _cached("open%d" % number, func() -> Image:
		var img: Image = _canvas(48, 48)
		_slip(img, Vector2i(24, 25), 42, 38, 0, CREAM, CREAM)
		# torn-off bottom-right corner curl
		_poly(img, PackedVector2Array([Vector2(36, 44), Vector2(45, 36), Vector2(45, 44)]), CREAM.darkened(0.2))
		_poly(img, PackedVector2Array([Vector2(36, 44), Vector2(45, 36), Vector2(36, 36)]), Color("fffaf0"))
		var text: String = str(number)
		var scale: int = 3
		var total: int = text.length() * 5 * scale + (text.length() - 1) * scale
		var left: int = 24 - total / 2
		var rng: RandomNumberGenerator = _rng(number)
		for i: int in range(text.length()):
			var jitter: int = rng.randi_range(-1, 1) if text.length() > 1 else 0
			_glyph(img, text[i], Vector2i(left + i * 6 * scale, 11 + jitter), scale, PEN)
		if text.contains("6") or text.contains("9"):  # underline so 6 and 9 can't be read upside down
			_rect(img, left, 35, total, 2, PEN)
		PixelTextures.outline(img, INK)
		return img)


# ------------------------------------------------------------------ prizes

static func prize_icon(prize_id: StringName) -> ImageTexture:
	return _cached("prize_%s" % prize_id, func() -> Image: return _prize_image(prize_id))


static func prize_icon_large(prize_id: StringName) -> ImageTexture:
	return _cached("prize64_%s" % prize_id, func() -> Image: return _scaled(_prize_image(prize_id), 2))


static func _prize_image(prize_id: StringName) -> Image:
	match prize_id:
		&"candy":
			return _icon_candy()
		&"peso5":
			return _icon_peso()
		&"blind_pack":
			return _icon_pack()
		&"rare_pog":
			return _icon_pog(26, 2)
		&"legendary_pog":
			return _icon_pog(29, 3)
	return _icon_nothing()


static func _icon_nothing() -> Image:
	var img: Image = _canvas(32, 32)
	var pts: PackedVector2Array = PackedVector2Array([
		Vector2(6, 9), Vector2(13, 5), Vector2(19, 7), Vector2(26, 6), Vector2(27, 14), Vector2(25, 20),
		Vector2(27, 26), Vector2(18, 27), Vector2(12, 25), Vector2(5, 26), Vector2(6, 18), Vector2(4, 13)])
	var paper: Color = Color("dcd4c2")
	_poly(img, pts, paper)
	_poly(img, PackedVector2Array([Vector2(27, 14), Vector2(25, 20), Vector2(27, 26), Vector2(18, 27), Vector2(20, 18)]), paper.darkened(0.15))
	_poly(img, PackedVector2Array([Vector2(6, 9), Vector2(13, 5), Vector2(14, 10), Vector2(8, 14)]), paper.lightened(0.3))
	var wrinkle: Color = paper.darkened(0.3)
	_line(img, Vector2i(10, 8), Vector2i(14, 12), wrinkle)
	_line(img, Vector2i(22, 9), Vector2i(19, 13), wrinkle)
	_line(img, Vector2i(8, 22), Vector2i(12, 20), wrinkle)
	_line(img, Vector2i(21, 23), Vector2i(24, 21), wrinkle)
	_rect(img, 11, 13, 3, 3, INK)  # sad face
	_rect(img, 19, 13, 3, 3, INK)
	_rect(img, 13, 20, 6, 1, INK)
	_px(img, 12, 21, INK)
	_px(img, 19, 21, INK)
	_rect(img, 22, 16, 1, 3, Color("6ab4ec"))  # tear
	_px(img, 22, 19, Color("a8d8f8"))
	PixelTextures.outline(img, INK)
	return img


static func _icon_candy() -> Image:
	var img: Image = _canvas(32, 32)
	var wrap: Color = Color("9ed4f0")
	for side: int in [0, 1]:
		var pts: PackedVector2Array = PackedVector2Array([Vector2(9, 13), Vector2(1, 8), Vector2(3, 16), Vector2(1, 24), Vector2(9, 19)])
		if side == 1:
			for i: int in range(pts.size()):
				pts[i] = Vector2(32.0 - pts[i].x, pts[i].y)
		_poly(img, pts, wrap)
		var lx: int = 5 if side == 0 else 26
		_line(img, Vector2i(lx, 12), Vector2i(lx + (1 if side == 0 else -1), 20), Color("5a9ec8"))
	var pink: Color = Color("e8506a")
	_disc(img, 16, 16, 9.0, 8.0, pink)
	for y: int in range(7, 25):
		for x: int in range(6, 27):
			if img.get_pixel(x, y).is_equal_approx(pink) and (x + y) % 7 < 2:
				img.set_pixel(x, y, Color("fff1d6"))
			elif img.get_pixel(x, y).is_equal_approx(pink) and (x - y + 40) % 11 == 0:
				img.set_pixel(x, y, pink.darkened(0.2))
	_rect(img, 11, 11, 3, 2, Color.WHITE)
	_px(img, 10, 13, Color.WHITE)
	_rect(img, 20, 21, 4, 1, pink.darkened(0.25))
	PixelTextures.outline(img, INK)
	return img


static func _icon_peso() -> Image:
	var img: Image = _canvas(32, 32)
	_disc(img, 16, 16, 14.5, 14.5, GOLD_DARK)
	_disc(img, 15.5, 15.5, 13.0, 13.0, GOLD)
	for y: int in range(32):
		for x: int in range(32):
			var d: float = Vector2(x + 0.5 - 16.0, y + 0.5 - 16.0).length()
			if d > 10.5 and d < 11.8 and img.get_pixel(x, y).a > 0.0:
				img.set_pixel(x, y, GOLD_DARK)
	for i: int in range(6):  # glint arc, top-left
		@warning_ignore("integer_division")
		_px(img, 6 + i, 11 - i / 2 - i / 3, GOLD_LIGHT)
	_px(img, 6, 12, GOLD_LIGHT)
	_glyph(img, "5", Vector2i(12, 9), 2, Color("5e3a10"))
	_glyph(img, "5", Vector2i(11, 8), 2, Color("fff1b0"))
	_glyph(img, "5", Vector2i(12, 9), 2, Color("6b3f10"))
	PixelTextures.outline(img, INK)
	return img


static func _icon_pack() -> Image:
	var img: Image = _canvas(32, 32)
	var teal: Color = Color("2f9d9a")
	_rect(img, 7, 4, 19, 25, teal)
	_rect(img, 7, 4, 3, 25, teal.lightened(0.25))
	_rect(img, 23, 4, 3, 25, teal.darkened(0.2))
	for i: int in range(7, 26):  # crimped top and bottom
		var crimp: Color = teal.darkened(0.3) if i % 2 == 0 else teal.lightened(0.15)
		_rect(img, i, 4, 1, 4, crimp)
		_rect(img, i, 25, 1, 4, crimp)
	_rect(img, 7, 8, 19, 1, teal.darkened(0.35))
	_rect(img, 7, 24, 19, 1, teal.darkened(0.35))
	_glyph(img, "?", Vector2i(13, 11), 2, Color("5e3a10"))
	_glyph(img, "?", Vector2i(12, 10), 2, GOLD_LIGHT)
	_disc(img, 25, 27, 2.0, 2.0, Color("f08a4b"))
	_px(img, 9, 26, Color("f08a4b"))
	PixelTextures.outline(img, INK)
	return img


static func _icon_pog(design: int, rarity: int) -> Image:
	var img: Image = _canvas(32, 32)
	var glow: Color = BLUE_RARE if rarity == 2 else GOLD
	if rarity == 3:
		for corner: Vector2i in [Vector2i(0, 0), Vector2i(31, 0), Vector2i(0, 31), Vector2i(31, 31),
				Vector2i(16, 0), Vector2i(16, 31), Vector2i(0, 16), Vector2i(31, 16)]:
			_line(img, Vector2i(16, 16), corner, GOLD_LIGHT)
	for y: int in range(32):
		for x: int in range(32):
			var d: float = Vector2(x + 0.5 - 16.0, y + 0.5 - 16.0).length()
			if d <= 16.0 and d > 12.5:
				var a: float = 0.85 if d < 14.5 else 0.45
				var cur: Color = img.get_pixel(x, y)
				if cur.a < a:
					img.set_pixel(x, y, Color(glow.lightened(0.15) if d < 14.5 else glow, a))
	var face: Image = (PogFaces.texture_for(design, rarity) as Texture2D).get_image()
	face.resize(26, 26, Image.INTERPOLATE_NEAREST)
	img.blend_rect(face, Rect2i(0, 0, 26, 26), Vector2i(3, 3))
	var spark: Color = Color("e8f4ff") if rarity == 2 else Color("fffbe0")
	_star(img, Vector2i(27, 5), 2, spark)
	_star(img, Vector2i(4, 27), 2 if rarity == 3 else 1, spark)
	return img


# ------------------------------------------------------------------ effects

## 6 frames of 64x64: a starburst from the middle.
static func sparkle_burst_frames() -> Array[Texture2D]:
	var out: Array[Texture2D] = []
	for f: int in range(6):
		out.append(_cached("sparkle%d" % f, func() -> Image:
			var img: Image = _canvas(64, 64)
			var t: float = float(f) / 5.0
			var cols: Array[Color] = [GOLD_LIGHT, Color.WHITE, Color("ffb3c8"), Color("a8e0ff")]
			if f < 3:
				_star(img, Vector2i(32, 32), 10 - f * 3, Color.WHITE)
			for k: int in range(8):
				var ang: float = TAU * (float(k) + 0.5 * float(k % 2)) / 8.0
				var r: float = 10.0 + t * 18.0 + float(k % 2) * 4.0
				var arm: int = maxi(1, 6 - int(t * 5.0) - (k % 2) * 2)
				var at: Vector2i = Vector2i(32 + int(cos(ang) * r), 32 + int(sin(ang) * r))
				_star(img, at, arm, cols[k % 4])
			_fade(img, 1.0 - t * t * 0.55)
			return img))
	return out


## 8 frames of 96x96: confetti flying up from the middle and falling.
static func confetti_burst_frames() -> Array[Texture2D]:
	var out: Array[Texture2D] = []
	var cols: Array[Color] = [Color("d9534f"), Color("f2c14e"), Color("3aa6a0"), Color("4f8fe0"), Color("f08a4b"), Color("e8809a")]
	var rng: RandomNumberGenerator = _rng(31)
	var bits: Array[Vector4] = []
	for _i: int in range(44):
		var ang: float = deg_to_rad(rng.randf_range(-165.0, -15.0))
		bits.append(Vector4(cos(ang), sin(ang), rng.randf_range(34.0, 62.0), float(rng.randi_range(0, 5))))
	for f: int in range(8):
		out.append(_cached("confetti%d" % f, func() -> Image:
			var img: Image = _canvas(96, 96)
			var t: float = float(f + 1) / 8.0
			for i: int in range(bits.size()):
				var b: Vector4 = bits[i]
				var ease_t: float = 1.0 - pow(1.0 - t, 2.0)
				var at: Vector2 = Vector2(48.0, 58.0) + Vector2(b.x, b.y) * b.z * ease_t + Vector2(0.0, 34.0 * t * t)
				var c: Color = cols[int(b.w)]
				if (i + f) % 2 == 0:
					_rect(img, int(at.x), int(at.y), 5, 3, c)
				else:
					_rect(img, int(at.x), int(at.y), 3, 5, c.darkened(0.15))
			_fade(img, 1.0 if f < 5 else 1.0 - float(f - 4) * 0.28)
			return img))
	return out


## 4 frames of 64x64: a grey "Sayang!" smoke puff that grows and thins out.
static func sayang_puff_frames() -> Array[Texture2D]:
	var out: Array[Texture2D] = []
	var offs: Array[Vector3] = [Vector3(0, 0, 11), Vector3(-9, 3, 8), Vector3(9, 3, 8), Vector3(-4, -8, 8), Vector3(5, -7, 7), Vector3(0, 8, 8)]
	for f: int in range(4):
		out.append(_cached("puff%d" % f, func() -> Image:
			var img: Image = _canvas(64, 64)
			var spread: float = 0.6 + float(f) * 0.35
			for o: Vector3 in offs:
				_disc(img, 32.0 + o.x * spread, 34.0 + o.y * spread - float(f) * 2.0, o.z * (0.7 + 0.15 * float(f)), o.z * (0.7 + 0.15 * float(f)), Color("c8c2b8"))
			for o: Vector3 in offs:
				_disc(img, 31.0 + o.x * spread, 32.0 + o.y * spread - float(f) * 2.0, o.z * (0.55 + 0.12 * float(f)), o.z * (0.55 + 0.12 * float(f)), Color("ebe6dc"))
			PixelTextures.outline(img, Color("5a5258"))
			_fade(img, 1.0 - float(f) * 0.24)
			return img))
	return out


## 4 frames of 96x96: an expanding golden ring with rays, for the legendary win.
static func glow_ring_frames() -> Array[Texture2D]:
	var out: Array[Texture2D] = []
	for f: int in range(4):
		out.append(_cached("ring%d" % f, func() -> Image:
			var img: Image = _canvas(96, 96)
			var radius: float = 16.0 + float(f) * 9.0
			for y: int in range(96):
				for x: int in range(96):
					var d: float = Vector2(x + 0.5 - 48.0, y + 0.5 - 48.0).length()
					var off: float = absf(d - radius)
					if off < 2.5 - float(f) * 0.3:
						img.set_pixel(x, y, GOLD_LIGHT if off < 1.2 else GOLD)
					elif off < 5.0 and (x + y) % 2 == 0:
						img.set_pixel(x, y, Color(GOLD, 0.6))
			for k: int in range(12):
				var ang: float = TAU * float(k) / 12.0
				var r0: float = radius + 4.0
				var r1: float = radius + 8.0 + float(f) * 2.0
				_line(img, Vector2i(48 + int(cos(ang) * r0), 48 + int(sin(ang) * r0)), Vector2i(48 + int(cos(ang) * r1), 48 + int(sin(ang) * r1)), GOLD_LIGHT)
			_fade(img, 1.0 - float(f) * 0.2)
			return img))
	return out


# ------------------------------------------------------------------ UI art

## 64x32 ticket stub marked "P5" (the price of one draw).
static func ticket_p5() -> ImageTexture:
	return _cached("ticket", func() -> Image:
		var img: Image = _canvas(64, 32)
		_rect(img, 2, 4, 60, 24, Color("f8e9b8"))
		_rect(img, 2, 4, 60, 3, Color("f08a4b"))
		_rect(img, 2, 25, 60, 3, Color("f08a4b"))
		for y: int in range(8, 25, 4):  # perforation holes both sides: notches
			_rect(img, 2, y, 2, 2, Color(0, 0, 0, 0))
			_rect(img, 60, y, 2, 2, Color(0, 0, 0, 0))
		_line(img, Vector2i(18, 8), Vector2i(18, 23), Color("c9a95a"))
		for y: int in range(9, 23, 3):
			_px(img, 18, y, Color("f8e9b8"))
		_glyph(img, "P", Vector2i(24, 11), 2, Color("a82e24"))
		_glyph(img, "5", Vector2i(37, 11), 2, Color("a82e24"))
		for i: int in range(3):  # star on the stub
			_px(img, 10, 13 + i * 3, Color("d9534f"))
		_star(img, Vector2i(10, 16), 2, Color("d9382c"))
		PixelTextures.outline(img, INK)
		return img)


## 48x24 row background, meant as a nine-patch (margin 8). state: 0 normal, 1 rare, 2 legendary, 3 sold out.
static func prize_row_bg(state: int) -> ImageTexture:
	return _cached("row%d" % state, func() -> Image:
		var fills: Array[Color] = [Color("f6e7c8"), Color("cfe0f6"), Color("fbe58a"), Color("c9c0b0")]
		var fill: Color = fills[clampi(state, 0, 3)]
		var img: Image = _canvas(48, 24)
		for y: int in range(1, 23):
			for x: int in range(1, 47):
				if (x == 1 or x == 46) and (y == 1 or y == 22):
					continue
				img.set_pixel(x, y, fill)
		_rect(img, 3, 2, 42, 1, fill.lightened(0.4))
		_rect(img, 3, 20, 42, 1, fill.darkened(0.2))
		_rect(img, 2, 3, 1, 17, fill.lightened(0.25))
		_rect(img, 45, 3, 1, 17, fill.darkened(0.12))
		PixelTextures.outline(img, INK)
		return img)


## 200x40 red ribbon reading NEW BOARD, with swallow tails.
static func new_board_ribbon() -> ImageTexture:
	@warning_ignore("integer_division")
	return _cached("ribbon", func() -> Image:
		var img: Image = _canvas(200, 40)
		var red: Color = Color("d9382c")
		_poly(img, PackedVector2Array([Vector2(2, 14), Vector2(22, 14), Vector2(22, 38), Vector2(2, 38), Vector2(10, 26)]), red.darkened(0.3))
		_poly(img, PackedVector2Array([Vector2(198, 14), Vector2(178, 14), Vector2(178, 38), Vector2(198, 38), Vector2(190, 26)]), red.darkened(0.3))
		_rect(img, 14, 3, 172, 28, red)
		_rect(img, 14, 3, 172, 3, red.lightened(0.3))
		_rect(img, 14, 28, 172, 3, red.darkened(0.2))
		_poly(img, PackedVector2Array([Vector2(14, 31), Vector2(22, 31), Vector2(22, 38)]), red.darkened(0.5))
		_poly(img, PackedVector2Array([Vector2(186, 31), Vector2(178, 31), Vector2(178, 38)]), red.darkened(0.5))
		var text: String = "NEW BOARD"
		var w: int = PixelFont.width(text) * 3
		var x: int = (200 - w) / 2
		PixelFont.draw_scaled(img, text, Vector2i(x + 1, 11), Color("5a1410"), 3)
		PixelFont.draw_scaled(img, text, Vector2i(x, 10), Color("fff6e0"), 3)
		_star(img, Vector2i(30, 17), 2, GOLD_LIGHT)
		_star(img, Vector2i(170, 17), 2, GOLD_LIGHT)
		PixelTextures.outline(img, INK)
		return img)


## 32x32 pointing hand, fingertip at the top, for hover and pick.
static func pointer_cursor() -> ImageTexture:
	return _cached("hand", func() -> Image:
		var img: Image = _canvas(16, 16)
		var pal: Dictionary = {"k": INK, "w": Color("fffaf0"), "s": Color("d8c8a8")}
		for y: int in range(16):
			for x: int in range(16):
				var ch: String = _HAND[y][x]
				if pal.has(ch):
					img.set_pixel(x, y, pal[ch])
		return _scaled(img, 2))


# ------------------------------------------------------------------ painting helpers

static func _cached(key: String, maker: Callable) -> ImageTexture:
	if not _cache.has(key):
		_cache[key] = ImageTexture.create_from_image(maker.call() as Image)
	return _cache[key] as ImageTexture


static func _canvas(w: int, h: int) -> Image:
	return Image.create_empty(w, h, false, Image.FORMAT_RGBA8)


static func _rng(seed_value: int) -> RandomNumberGenerator:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = seed_value
	return rng


static func _px(img: Image, x: int, y: int, c: Color) -> void:
	if x >= 0 and y >= 0 and x < img.get_width() and y < img.get_height():
		img.set_pixel(x, y, c)


static func _rect(img: Image, x: int, y: int, w: int, h: int, c: Color) -> void:
	var clipped: Rect2i = Rect2i(x, y, w, h).intersection(Rect2i(Vector2i.ZERO, img.get_size()))
	if clipped.size.x > 0 and clipped.size.y > 0:
		img.fill_rect(clipped, c)


static func _frame(img: Image, r: Rect2i, c: Color, thick: int) -> void:
	_rect(img, r.position.x, r.position.y, r.size.x, thick, c)
	_rect(img, r.position.x, r.end.y - thick, r.size.x, thick, c)
	_rect(img, r.position.x, r.position.y, thick, r.size.y, c)
	_rect(img, r.end.x - thick, r.position.y, thick, r.size.y, c)


static func _disc(img: Image, cx: float, cy: float, rx: float, ry: float, c: Color) -> void:
	for y: int in range(int(cy - ry) - 1, int(cy + ry) + 2):
		for x: int in range(int(cx - rx) - 1, int(cx + rx) + 2):
			var dx: float = (x + 0.5 - cx) / rx
			var dy: float = (y + 0.5 - cy) / ry
			if dx * dx + dy * dy <= 1.0:
				_px(img, x, y, c)


static func _line(img: Image, a: Vector2i, b: Vector2i, c: Color) -> void:
	var steps: int = maxi(absi(b.x - a.x), absi(b.y - a.y))
	for i: int in range(steps + 1):
		var t: float = 0.0 if steps == 0 else float(i) / float(steps)
		_px(img, roundi(lerpf(a.x, b.x, t)), roundi(lerpf(a.y, b.y, t)), c)


static func _poly(img: Image, pts: PackedVector2Array, c: Color) -> void:
	var lo: Vector2 = pts[0]
	var hi: Vector2 = pts[0]
	for p: Vector2 in pts:
		lo = Vector2(minf(lo.x, p.x), minf(lo.y, p.y))
		hi = Vector2(maxf(hi.x, p.x), maxf(hi.y, p.y))
	for y: int in range(int(lo.y), int(hi.y) + 1):
		for x: int in range(int(lo.x), int(hi.x) + 1):
			if Geometry2D.is_point_in_polygon(Vector2(x + 0.5, y + 0.5), pts):
				_px(img, x, y, c)


## 4-point twinkle with arm length `arm` (1 = plus of 5 pixels).
static func _star(img: Image, at: Vector2i, arm: int, c: Color) -> void:
	for i: int in range(-arm, arm + 1):
		_px(img, at.x + i, at.y, c)
		_px(img, at.x, at.y + i, c)
	if arm >= 2:
		_px(img, at.x + 1, at.y + 1, c)
		_px(img, at.x - 1, at.y - 1, c)
		_px(img, at.x + 1, at.y - 1, c)
		_px(img, at.x - 1, at.y + 1, c)


## Draws one 5x7 glyph (digit, "?", or "P" for the peso sign) at integer scale.
static func _glyph(img: Image, key: String, at: Vector2i, scale: int, c: Color) -> void:
	var rows: Array = _DIGITS[key]
	for y: int in range(7):
		var row: String = rows[y]
		for x: int in range(5):
			if row[x] == "#":
				_rect(img, at.x + x * scale, at.y + y * scale, scale, scale, c)


static func _scaled(src: Image, factor: int) -> Image:
	var out: Image = src.duplicate() as Image
	out.resize(src.get_width() * factor, src.get_height() * factor, Image.INTERPOLATE_NEAREST)
	return out


static func _fade(img: Image, alpha: float) -> void:
	if alpha >= 0.999:
		return
	for y: int in range(img.get_height()):
		for x: int in range(img.get_width()):
			var c: Color = img.get_pixel(x, y)
			if c.a > 0.0:
				c.a *= alpha
				img.set_pixel(x, y, c)
