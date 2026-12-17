class_name SceneKit
extends RefCounted
## Painted props for the title and story pictures (640x360 art): kanto houses with yero roofs, the sari-sari
## store, palms, trees, jeepney, poste and wires, banderitas. Every prop is drawn on its own transparent Image,
## graded to the scene's light (`grade`) and rim-lit toward the sun, then stamped by the caller. Deterministic.

const INK: Color = Color("2b1d14")
const WALLS: Array[Color] = [
	Color("e8c49a"), Color("9ac7c0"), Color("e8a0a0"), Color("a9b8e0"), Color("f0d070"),
	Color("c0d890"), Color("d9885a"), Color("b8b0a8"),
]
const ROOFS: Array[Color] = [Color("a8542c"), Color("a8b4bc"), Color("4a7a5a"), Color("b8402c"), Color("4a6a9a"), Color("8a7a6a")]
const PENNANT: Array[Color] = [
	Color("d9534f"), Color("f2c14e"), Color("3aa6a0"), Color("4f8fe0"), Color("e8809a"), Color("4caf6a"), Color("f08a4b"),
]
const WARM_WINDOW: Color = Color("ffd27a")


# ------------------------------------------------------------------ lighting helpers

## Lerp every opaque pixel toward `c` by c.a (dusk grade for a whole prop).
static func grade(img: Image, c: Color) -> void:
	PixelPaint.tint(img, Rect2i(Vector2i.ZERO, img.get_size()), c)


## Rim light: opaque pixels next to transparency on the sun side (dirx +1 = sun on the right) and on top.
static func rim(img: Image, c: Color, dirx: int = 1, top: bool = true) -> void:
	var src: Image = img.duplicate() as Image
	var w: int = img.get_width()
	var h: int = img.get_height()
	for y: int in range(h):
		for x: int in range(w):
			if src.get_pixel(x, y).a < 0.5:
				continue
			var edge: bool = false
			var nx: int = x + dirx
			if nx < 0 or nx >= w or src.get_pixel(nx, y).a < 0.5:
				edge = true
			if top and (y == 0 or src.get_pixel(x, y - 1).a < 0.5):
				edge = true
			if edge:
				img.set_pixel(x, y, img.get_pixel(x, y).lerp(c, c.a))


## Soft ground contact: a dark strip under a prop.
static func contact(img: Image, x: int, y: int, w: int, c: Color = Color(0.1, 0.05, 0.1, 0.35)) -> void:
	PixelPaint.rect(img, x, y, w, 2, c)
	PixelPaint.rect(img, x + 2, y + 2, w - 4, 1, Color(c, c.a * 0.6))


# ------------------------------------------------------------------ houses

## A kanto house, frontal. Canvas bottom edge = ground. o: wall, roof, door, seed, lit(bool), tank, antenna,
## laundry, grade(Color), rim(Color), dirx(int), floors(1|2), plants(bool). Returns the prop image.
static func house(w: int, wall_h: int, o: Dictionary) -> Image:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = int(o.get("seed", 1))
	var wall: Color = o.get("wall", WALLS[0])
	var roof: Color = o.get("roof", ROOFS[0])
	var roof_h: int = int(w * 0.22) + 6
	var m: int = 8
	var top_pad: int = 30
	var h: int = wall_h + roof_h + top_pad
	var img: Image = Image.create_empty(w + m * 2, h, false, Image.FORMAT_RGBA8)
	var base: int = h - 2
	var wt: int = base - wall_h  # wall top
	var dirx: int = int(o.get("dirx", 1))

	# --- antenna / tank behind the roof
	if o.get("antenna", false):
		var ax: int = m + int(w * rng.randf_range(0.2, 0.7))
		PixelPaint.rect(img, ax, wt - roof_h - 20, 1, 20, Color("4a4450"))
		for k: int in range(3):
			PixelPaint.rect(img, ax - 5 + k, wt - roof_h - 18 + k * 5, 11 - k * 2, 1, Color("4a4450"))
	if o.get("tank", false):
		var tx: int = m + int(w * rng.randf_range(0.1, 0.55))
		var ty: int = wt - roof_h
		PixelPaint.rect(img, tx + 1, ty - 4, 2, 5, Color("4a4450"))
		PixelPaint.rect(img, tx + 11, ty - 4, 2, 5, Color("4a4450"))
		PixelPaint.rect(img, tx, ty - 17, 14, 13, Color("3f6fa8"))
		PixelPaint.rect(img, tx + 1, ty - 18, 12, 1, Color("5f8fc8"))
		PixelPaint.rect(img, tx + 2, ty - 16, 2, 11, Color("6f9fd8"))
		PixelPaint.rect(img, tx + 11, ty - 16, 2, 11, Color("2f5a8a"))
		PixelPaint.rect(img, tx, ty - 11, 14, 1, Color("2f5a8a"))

	# --- walls: hollow-block courses, stains, plinth
	img.fill_rect(Rect2i(m, wt, w, wall_h), wall)
	var mortar: Color = wall.darkened(0.1)
	for row: int in range(0, wall_h, 6):
		img.fill_rect(Rect2i(m, wt + row, w, 1), mortar)
		@warning_ignore("integer_division")
		var off: int = 0 if (row / 6) % 2 == 0 else 6
		for jx: int in range(off, w, 12):
			img.fill_rect(Rect2i(m + jx, wt + row, 1, 6), mortar)
	PixelPaint.rect(img, m, wt, w, 3, wall.darkened(0.25))
	PixelPaint.rect(img, m, wt + 3, w, 3, Color(wall.darkened(0.25), 0.5))
	for i: int in range(5):
		var sx: int = m + rng.randi_range(2, w - 4)
		PixelPaint.rect(img, sx, wt + 6, 1, rng.randi_range(4, 12), wall.darkened(0.14))
	PixelPaint.rect(img, m, base - 4, w, 5, wall.darkened(0.3))
	PixelPaint.rect(img, m + w - 3, wt, 3, wall_h, Color(wall.lightened(0.2), 0.4))  # sunny edge
	PixelPaint.rect(img, m, wt, 3, wall_h, Color(wall.darkened(0.3), 0.4))
	for e: int in [m - 1, m + w]:
		PixelPaint.rect(img, e, wt, 1, wall_h, wall.darkened(0.45))

	# --- yero roof: trapezoid, corrugation, rust, ridge cap, fascia, eave shadow
	var rx0: int = m - 6
	var rx1: int = m + w + 6
	var rt: int = wt - roof_h
	PixelPaint.poly(img, PackedVector2Array([Vector2(rx0, wt), Vector2(rx1, wt), Vector2(rx1 - 7, rt), Vector2(rx0 + 7, rt)]), roof)
	for x: int in range(rx0, rx1):
		var shade: float = 0.0
		match x % 4:
			0:
				shade = -0.12
			1:
				shade = 0.0
			2:
				shade = 0.1
			_:
				shade = 0.0
		var col: Color = roof.lightened(shade) if shade >= 0.0 else roof.darkened(-shade)
		for y: int in range(rt, wt):
			var left_edge: float = lerpf(rx0, rx0 + 7, float(wt - y) / roof_h)
			var right_edge: float = lerpf(rx1, rx1 - 7, float(wt - y) / roof_h)
			if x >= left_edge and x < right_edge:
				img.set_pixel(x, y, col)
	for i: int in range(int(o.get("rust", 6))):
		var bx: int = rng.randi_range(rx0 + 8, rx1 - 12)
		var by: int = rng.randi_range(rt + 1, wt - 4)
		PixelPaint.rect(img, bx, by, rng.randi_range(2, 6), rng.randi_range(2, 4), Color("8a4a2a", 0.6))
	PixelPaint.rect(img, rx0 + 7, rt - 1, rx1 - rx0 - 14, 2, roof.lightened(0.28))
	PixelPaint.rect(img, rx0, wt - 1, rx1 - rx0, 3, roof.darkened(0.45))
	PixelPaint.rect(img, rx0 + 1, wt + 2, rx1 - rx0 - 2, 2, Color(0.1, 0.05, 0.1, 0.35))

	# --- details drawn later (after grading) so lit windows stay bright
	var g: Color = o.get("grade", Color(0, 0, 0, 0))
	if g.a > 0.0:
		grade(img, g)
	var r: Color = o.get("rim", Color(0, 0, 0, 0))
	if r.a > 0.0:
		rim(img, r, dirx)

	_openings(img, m, wt, w, wall_h, base, o, rng)
	if o.get("laundry", false):
		_laundry(img, m + w - 4, wt + 12, m + w + 22, wt + 6, rng)
	if o.get("plants", false):
		for px_: int in [m + 3, m + w - 12]:
			_plant_can(img, px_, base - 1, rng.randi_range(0, 2))
	return img


static func _openings(img: Image, m: int, wt: int, w: int, wall_h: int, base: int, o: Dictionary, rng: RandomNumberGenerator) -> void:
	var lit: bool = o.get("lit", true)
	var door_c: Color = Color("6a4a30") if rng.randf() < 0.6 else Color("3f8a62")
	var n_win: int = 2 if w >= 70 else 1
	@warning_ignore("integer_division")
	var door_x: int = m + w / 2 - 7 + rng.randi_range(-w / 6, w / 6)
	# door
	PixelPaint.rect(img, door_x - 1, base - 27, 16, 27, INK.lightened(0.1))
	PixelPaint.rect(img, door_x, base - 26, 14, 26, door_c)
	PixelPaint.rect(img, door_x + 2, base - 22, 4, 8, door_c.darkened(0.2))
	PixelPaint.rect(img, door_x + 8, base - 22, 4, 8, door_c.darkened(0.2))
	PixelPaint.rect(img, door_x + 11, base - 12, 1, 2, Color("f2c14e"))
	if lit and rng.randf() < 0.5:  # open door glow
		PixelPaint.rect(img, door_x + 2, base - 24, 10, 24, Color(WARM_WINDOW, 0.55))
	# windows on either side of the door
	var slots: Array[int] = []
	if door_x - m > 22:
		@warning_ignore("integer_division")
		slots.append(m + (door_x - m) / 2 - 8)
	if m + w - (door_x + 14) > 22:
		@warning_ignore("integer_division")
		slots.append(door_x + 14 + (m + w - door_x - 14) / 2 - 8)
	for s: int in slots:
		if slots.size() > n_win:
			break
		var wy: int = wt + 12
		PixelPaint.rect(img, s - 1, wy - 1, 18, 20, Color("3a2a22"))
		var glass: Color = WARM_WINDOW if lit and rng.randf() < 0.8 else Color("7a90b0")
		PixelPaint.rect(img, s, wy, 16, 18, glass)
		if glass == WARM_WINDOW:
			PixelPaint.rect(img, s, wy, 16, 4, Color("fff0b0", 0.5))
			PixelPaint.rect(img, s, wy + 14, 16, 4, Color("e09a50", 0.5))
		# capiz panes and grille
		for gx: int in range(0, 16, 8):
			PixelPaint.rect(img, s + gx + 7, wy, 1, 18, Color("3a2a22"))
		PixelPaint.rect(img, s, wy + 8, 16, 1, Color("3a2a22"))
		for gx: int in range(2, 16, 4):
			PixelPaint.rect(img, s + gx, wy, 1, 18, Color(0.15, 0.1, 0.1, 0.55))
		PixelPaint.rect(img, s - 2, wy + 18, 20, 2, Color("3a2a22"))


static func _laundry(img: Image, x0: int, y0: int, x1: int, y1: int, rng: RandomNumberGenerator) -> void:
	PixelPaint.rect(img, x1, y1 - 2, 1, 30, Color("5a4a3a"))
	var pts: Array[Vector2i] = PixelPaint.sag(img, Vector2i(x0, y0), Vector2i(x1, y1), 3, Color("5a4a3a"), 1)
	var cols: Array[Color] = [Color("f0f0e8"), Color("e8809a"), Color("4f8fe0"), Color("f2c14e")]
	for i: int in range(3, pts.size() - 2, 7):
		var p: Vector2i = pts[i]
		var c: Color = cols[rng.randi_range(0, cols.size() - 1)]
		PixelPaint.rect(img, p.x, p.y, 5, 8, c)
		PixelPaint.rect(img, p.x, p.y, 5, 1, c.lightened(0.3))
		PixelPaint.rect(img, p.x + 4, p.y + 2, 1, 6, c.darkened(0.2))


static func _plant_can(img: Image, x: int, y: int, kind: int) -> void:
	var can: Color = [Color("c23a2e"), Color("f0b838"), Color("2f5a9a")][kind]
	PixelPaint.rect(img, x, y - 7, 8, 7, can)
	PixelPaint.rect(img, x, y - 7, 8, 1, can.lightened(0.3))
	PixelPaint.rect(img, x + 6, y - 7, 2, 7, can.darkened(0.25))
	for i: int in range(5):
		PixelPaint.rect(img, x + 1 + i, y - 12 + (i % 2) * 2, 2, 5, Color("4e8a3c") if i % 2 == 0 else Color("6aa84c"))


# ------------------------------------------------------------------ sari-sari store

## The glowing store. w x h wall, striped awning, snack curtain, counter, sign. warm = glow strength 0..1.
static func sari_sari(w: int, wall_h: int, o: Dictionary) -> Image:
	var wall: Color = o.get("wall", Color("3aa6a0"))
	var base_img: Image = house(w, wall_h, {
		"wall": wall, "roof": o.get("roof", Color("b8402c")), "seed": int(o.get("seed", 7)), "tank": false,
		"grade": o.get("grade", Color(0, 0, 0, 0)), "rim": o.get("rim", Color(0, 0, 0, 0)), "dirx": int(o.get("dirx", 1)),
		"lit": false, "rust": 4,
	})
	var m: int = 8
	var h: int = base_img.get_height()
	var base: int = h - 2
	var wt: int = base - wall_h
	# wipe the house door/windows area by overpainting the store front
	PixelPaint.rect(base_img, m + 4, wt + 10, w - 8, wall_h - 10, wall.darkened(0.1))
	# open counter window
	var wx: int = m + 8
	var ww: int = w - 16
	var wy: int = wt + 14
	var wh: int = wall_h - 22
	PixelPaint.rect(base_img, wx - 2, wy - 2, ww + 4, wh + 4, INK)
	PixelPaint.rect(base_img, wx, wy, ww, wh, Color("ffcf70"))
	PixelPaint.rect(base_img, wx, wy, ww, 5, Color("fff0b0"))
	# shelves with tiny goods
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 33
	for sy: int in range(wy + 8, wy + wh - 6, 9):
		PixelPaint.rect(base_img, wx, sy + 6, ww, 1, Color("8a5a36"))
		for gx: int in range(wx + 2, wx + ww - 4, 5):
			var c: Color = PENNANT[rng.randi_range(0, PENNANT.size() - 1)]
			var gh: int = rng.randi_range(3, 6)
			PixelPaint.rect(base_img, gx, sy + 6 - gh, 3, gh, c)
			PixelPaint.rect(base_img, gx, sy + 6 - gh, 3, 1, c.lightened(0.4))
	# counter + bars
	PixelPaint.rect(base_img, wx - 3, wy + wh - 5, ww + 6, 6, Color("8a5a36"))
	PixelPaint.rect(base_img, wx - 3, wy + wh - 5, ww + 6, 2, Color("b88050"))
	for bx: int in range(wx + 3, wx + ww, 8):
		PixelPaint.rect(base_img, bx, wy, 1, wh - 5, Color(0.15, 0.1, 0.1, 0.6))
	# hanging snack curtain on the right third
	var cx: int = wx + ww - 18
	PixelPaint.rect(base_img, cx, wy - 1, 18, 1, INK)
	for k: int in range(6):
		var c2: Color = PENNANT[(k * 3) % PENNANT.size()]
		PixelPaint.rect(base_img, cx + k * 3, wy, 2, 8 + (k % 3) * 3, c2)
		PixelPaint.rect(base_img, cx + k * 3, wy, 2, 2, c2.lightened(0.4))
	# striped awning
	var ax: int = m - 2
	var ay: int = wt + 4
	for sx: int in range(w + 4):
		@warning_ignore("integer_division")
		var c3: Color = Color("d9534f") if (sx / 6) % 2 == 0 else Color("fff3d6")
		var drop: int = 9 + (1 if sx % 6 in [1, 2, 3, 4] else 0)
		PixelPaint.rect(base_img, ax + sx, ay, 1, drop, c3)
		PixelPaint.rect(base_img, ax + sx, ay, 1, 1, c3.lightened(0.2))
		PixelPaint.rect(base_img, ax + sx, ay + drop - 2, 1, 2, c3.darkened(0.22))
		PixelPaint.px(base_img, ax + sx, ay + drop, INK)
	# sign board
	var sign_img: Image = Image.create_empty(w - 6, 13, false, Image.FORMAT_RGBA8)
	sign_img.fill(Color("fff3d6"))
	PixelPaint.rect(sign_img, 0, 0, sign_img.get_width(), 1, INK)
	PixelPaint.rect(sign_img, 0, 12, sign_img.get_width(), 1, INK)
	PixelPaint.rect(sign_img, 0, 0, 1, 13, INK)
	PixelPaint.rect(sign_img, sign_img.get_width() - 1, 0, 1, 13, INK)
	PixelFont.draw_centered(sign_img, "SARI-SARI", 4, Color("d9534f"))
	PixelPaint.stamp(base_img, sign_img, Vector2i(m + 3, wt - 8))
	# glow spill on the ground + pool of light
	if o.get("glow", true):
		@warning_ignore("integer_division")
		PixelPaint.glow(base_img, m + w / 2, base - 8, int(w * 0.8), Color("ffc860", 0.8), 0.55, 0.5)
	return base_img


# ------------------------------------------------------------------ vegetation

## Coconut palm. Origin = trunk base. lean in px at the top (+ right), tall px, c = foliage/trunk color.
static func palm(tall: int, lean: int, c: Color, hi: Color = Color(0, 0, 0, 0), seed_value: int = 3) -> Image:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = seed_value
	var span: int = tall + 40
	var img: Image = Image.create_empty(span, tall + 20, false, Image.FORMAT_RGBA8)
	@warning_ignore("integer_division")
	var base: Vector2i = Vector2i(span / 2 - lean / 2, tall + 18)
	var top: Vector2i = base + Vector2i(lean, -tall)
	var prev: Vector2i = base
	for i: int in range(1, tall + 1):
		var t: float = float(i) / tall
		var p: Vector2i = Vector2i(roundi(base.x + lean * t * t), base.y - i)
		var wdt: int = 3 if t < 0.35 else 2
		@warning_ignore("integer_division")
		PixelPaint.rect(img, p.x - wdt / 2, p.y, wdt, 1, c)
		prev = p
	for k: int in range(8):
		var ang: float = -PI + float(k) / 7.0 * PI + rng.randf_range(-0.1, 0.1)
		var len_: float = rng.randf_range(15.0, 23.0)
		var pt: Vector2 = Vector2(top)
		var dir: Vector2 = Vector2(cos(ang), sin(ang) * 0.5 - 0.15)
		for s: int in range(int(len_)):
			var f: float = float(s) / len_
			dir.y += 0.035
			pt += dir.normalized()
			PixelPaint.rect(img, int(pt.x), int(pt.y), 2 if f < 0.7 else 1, 2 if f < 0.5 else 1, c)
			if s % 3 == 1 and f > 0.2:
				PixelPaint.rect(img, int(pt.x), int(pt.y) + 2, 1, 3, c)
				PixelPaint.rect(img, int(pt.x), int(pt.y) - 1, 1, 2, c)
	PixelPaint.disc(img, top.x, top.y + 1, 2, c)
	if hi.a > 0.0:
		rim(img, hi, 1)
	return img


## Round leafy tree (mango / acacia): trunk plus clustered foliage blobs. Origin bottom center.
static func tree(w: int, h: int, leaf: Color, trunk: Color, seed_value: int = 5, hi: Color = Color(0, 0, 0, 0)) -> Image:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = seed_value
	var img: Image = Image.create_empty(w, h, false, Image.FORMAT_RGBA8)
	@warning_ignore("integer_division")
	var tx: int = w / 2
	@warning_ignore("integer_division")
	PixelPaint.rect(img, tx - 3, h * 45 / 100, 6, h - h * 45 / 100, trunk)
	@warning_ignore("integer_division")
	PixelPaint.rect(img, tx - 3, h * 45 / 100, 2, h - h * 45 / 100, trunk.darkened(0.2))
	@warning_ignore("integer_division")
	PixelPaint.line(img, Vector2i(tx, h * 60 / 100), Vector2i(tx - w / 4, h * 40 / 100), trunk, 2)
	@warning_ignore("integer_division")
	PixelPaint.line(img, Vector2i(tx, h * 60 / 100), Vector2i(tx + w / 4, h * 38 / 100), trunk, 2)
	var blobs: int = 9
	for i: int in range(blobs):
		var a: float = float(i) / blobs * TAU
		var bx: int = tx + int(cos(a) * w * 0.26) + rng.randi_range(-4, 4)
		@warning_ignore("integer_division")
		var by: int = h * 30 / 100 + int(sin(a) * h * 0.16) + rng.randi_range(-3, 3)
		@warning_ignore("integer_division")
		PixelPaint.disc(img, bx, by, rng.randi_range(w / 8, w / 5), leaf.darkened(0.12))
	@warning_ignore("integer_division")
	PixelPaint.disc(img, tx, h * 30 / 100, w / 4, leaf)
	for i: int in range(40):
		@warning_ignore("integer_division")
		var bx2: int = rng.randi_range(w / 8, w * 7 / 8)
		@warning_ignore("integer_division")
		var by2: int = rng.randi_range(2, h * 55 / 100)
		if img.get_pixel(bx2, by2).a > 0.0:
			PixelPaint.rect(img, bx2, by2, 3, 2, leaf.lightened(0.2) if rng.randf() < 0.5 else leaf.darkened(0.3))
	if hi.a > 0.0:
		rim(img, hi, 1)
	return img


# ------------------------------------------------------------------ jeepney

## Side view, facing right. 132x56. `body` main paint color, `trim` second color. wheels at bottom edge.
static func jeepney(body: Color = Color("d9534f"), trim: Color = Color("f2c14e"), label: String = "KANTO", night: bool = false) -> Image:
	var img: Image = Image.create_empty(136, 58, false, Image.FORMAT_RGBA8)
	var gy: int = 56  # ground
	# lower body
	PixelPaint.rect(img, 6, 26, 118, 20, body)
	PixelPaint.rect(img, 6, 26, 118, 2, body.lightened(0.3))
	PixelPaint.rect(img, 6, 44, 118, 2, body.darkened(0.3))
	# hood (front, right)
	PixelPaint.poly(img, PackedVector2Array([Vector2(96, 26), Vector2(132, 30), Vector2(134, 44), Vector2(96, 46)]), body)
	PixelPaint.rect(img, 100, 30, 32, 2, body.lightened(0.3))
	# roof and window band
	PixelPaint.rect(img, 10, 5, 90, 3, trim.darkened(0.1))
	PixelPaint.rect(img, 10, 8, 90, 18, body.darkened(0.15))
	PixelPaint.poly(img, PackedVector2Array([Vector2(100, 5), Vector2(100, 26), Vector2(112, 26), Vector2(106, 5)]), body.darkened(0.15))
	# windows with passengers
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 12
	for i: int in range(6):
		var wx: int = 13 + i * 14
		PixelPaint.rect(img, wx, 10, 12, 12, Color("2a3550") if not night else Color("ffd27a"))
		PixelPaint.rect(img, wx, 10, 12, 2, Color("6a80a8", 0.5))
		if rng.randf() < 0.75:
			var hc: Color = [Color("1e1612"), Color("4a3222"), Color("6a4a30")][rng.randi_range(0, 2)]
			PixelPaint.disc(img, wx + 6, 16, 3, hc)
			PixelPaint.rect(img, wx + 3, 19, 7, 3, [Color("e04848"), Color("3f8a62"), Color("f0b838")][rng.randi_range(0, 2)])
	PixelPaint.poly(img, PackedVector2Array([Vector2(102, 8), Vector2(102, 22), Vector2(109, 22), Vector2(105, 8)]), Color("2a3550"))
	# roof rack with sacks
	PixelPaint.rect(img, 12, 3, 80, 1, Color("c0c0c0"))
	for k: int in range(3):
		PixelPaint.ellipse(img, 22 + k * 22, 1, 8, 4, [Color("c8a870"), Color("8aa870"), Color("b88050")][k])
	# stripes and lettering
	PixelPaint.rect(img, 6, 33, 118, 3, trim)
	PixelPaint.rect(img, 6, 37, 118, 1, Color("fff3d6"))
	for z: int in range(10):
		PixelPaint.rect(img, 10 + z * 11, 39, 6, 3, trim.darkened(0.1) if z % 2 == 0 else Color("4f8fe0"))
	PixelFont.draw(img, label, Vector2i(14, 28), Color("fff3d6"))
	# chrome bumper, grill, headlight
	PixelPaint.rect(img, 126, 40, 9, 5, Color("e8e8e8"))
	PixelPaint.rect(img, 126, 40, 9, 1, Color.WHITE)
	PixelPaint.rect(img, 104, 33, 18, 10, Color("c8d0d8"))
	for gx: int in range(0, 18, 3):
		PixelPaint.rect(img, 104 + gx, 33, 1, 10, Color("8a949c"))
	PixelPaint.rect(img, 130, 31, 4, 5, Color("fff3b0") if not night else Color.WHITE)
	# horse hood ornament + flags
	PixelPaint.rect(img, 118, 24, 4, 3, Color("e8e8e8"))
	PixelPaint.rect(img, 121, 21, 2, 4, Color("e8e8e8"))
	PixelPaint.rect(img, 100, 1, 1, 6, Color("5a4a3a"))
	PixelPaint.poly(img, PackedVector2Array([Vector2(101, 1), Vector2(107, 3), Vector2(101, 5)]), Color("d9534f"))
	# wheels
	for wxc: int in [24, 108]:
		PixelPaint.disc(img, wxc, gy - 8, 9, INK)
		PixelPaint.disc(img, wxc, gy - 8, 4, Color("c8d0d8"))
		PixelPaint.disc(img, wxc, gy - 8, 1, INK)
		PixelPaint.rect(img, wxc - 11, gy - 19, 22, 3, body.darkened(0.45))
	PixelPaint.rect(img, 0, 0, 0, 0, INK)
	PixelTextures.outline(img, INK)
	return img


# ------------------------------------------------------------------ poles, wires, flags

static func poste(img: Image, x: int, base_y: int, tall: int, c: Color, wire_c: Color) -> Array[Vector2i]:
	PixelPaint.rect(img, x - 1, base_y - tall, 3, tall, c)
	PixelPaint.rect(img, x - 1, base_y - tall, 1, tall, c.lightened(0.15))
	var arm_y: int = base_y - tall + 5
	PixelPaint.rect(img, x - 13, arm_y, 27, 2, c)
	PixelPaint.rect(img, x - 8, arm_y + 10, 17, 2, c)
	var ends: Array[Vector2i] = []
	for dx: int in [-12, -6, 6, 12]:
		PixelPaint.rect(img, x + dx, arm_y - 2, 2, 3, Color("c8d0d8"))
		ends.append(Vector2i(x + dx, arm_y - 2))
	# transformer can
	PixelPaint.rect(img, x + 3, arm_y + 14, 8, 10, Color("6a7480"))
	PixelPaint.rect(img, x + 3, arm_y + 14, 8, 2, Color("8a949c"))
	return ends


## Wires between two sets of insulator points, plus a few stray loops for the tangled look.
static func wires(img: Image, a: Array[Vector2i], b: Array[Vector2i], c: Color, sag_px: int = 8) -> void:
	for i: int in range(mini(a.size(), b.size())):
		PixelPaint.sag(img, a[i], b[i], sag_px + (i % 2) * 2, c, 1)


## A string of paper pennants. Returns the string's points.
static func banderitas(img: Image, a: Vector2i, b: Vector2i, sag_px: int, seed_value: int, size: int = 6, line_c: Color = Color("3a2a22"), shade: Color = Color(0, 0, 0, 0), sway_phase: int = 0) -> void:
	var pts: Array[Vector2i] = PixelPaint.sag(img, a, b, sag_px, line_c, 1)
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = seed_value
	var step: int = size + 2
	var k: int = rng.randi_range(0, PENNANT.size() - 1)
	for i: int in range(3, pts.size() - 3, step):
		var p: Vector2i = pts[i]
		var c: Color = PENNANT[k % PENNANT.size()]
		k += 1
		if shade.a > 0.0:
			c = c.lerp(shade, shade.a)
		var sway: int = rng.randi_range(-1, 1)
		if sway_phase != 0:
			sway += 1 if (k + sway_phase) % 2 == 0 else -1
			sway = clampi(sway, -2, 2)
		PixelPaint.poly(img, PackedVector2Array([Vector2(p.x - size / 2.0, p.y + 1), Vector2(p.x + size / 2.0 + 0.5, p.y + 1),
			Vector2(p.x + sway + 0.5, p.y + 1 + size * 1.2)]), c)
		@warning_ignore("integer_division")
		PixelPaint.rect(img, p.x - size / 2 + 1, p.y + 1, size - 1, 1, c.lightened(0.35))
