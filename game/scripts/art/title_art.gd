class_name TitleArt
extends RefCounted
## The title backdrop: a sunset kanto seen against the low sun, split into parallax layers.
## Every layer is SIZE art pixels (shown about x2); the extra 16 px of width is the parallax margin.

const SIZE: Vector2i = Vector2i(656, 360)
const SUN: Vector2i = Vector2i(486, 214)


static func _blank(w: int = SIZE.x, h: int = SIZE.y) -> Image:
	return Image.create_empty(w, h, false, Image.FORMAT_RGBA8)


static func sky() -> Image:
	var img: Image = _blank()
	PixelPaint.vgrad(img, Rect2i(0, 0, SIZE.x, 262), [Color("2a1b4d"), Color("4d2a68"), Color("8a3a72"), Color("d0536a"),
		Color("f4824e"), Color("ffb85a"), Color("ffe096")], 26)
	img.fill_rect(Rect2i(0, 262, SIZE.x, SIZE.y - 262), Color("2a1530"))
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 5
	for i: int in range(60):
		var p: Vector2i = Vector2i(rng.randi_range(0, SIZE.x - 1), rng.randi_range(0, 80))
		PixelPaint.px(img, p.x, p.y, Color(1, 0.95, 0.85, rng.randf_range(0.2, 0.8) * (1.0 - p.y / 90.0)))
	PixelPaint.glow(img, SUN.x, SUN.y, 190, Color("ffd070"), 0.75, 0.62, 9)
	PixelPaint.glow(img, SUN.x, SUN.y, 70, Color("fff0b0"), 0.9, 1.0, 7)
	# the sun, with the lower half sliced into thin bands
	for y: int in range(-30, 31):
		var half: int = int(sqrt(maf(30 * 30 - y * y)))
		if y > 4 and (y % 7 == 0 or (y > 17 and y % 7 == 1)):
			continue
		var c: Color = Color("fffbe0").lerp(Color("ffc050"), clampf((y + 30) / 60.0, 0.0, 1.0))
		PixelPaint.rect(img, SUN.x - half, SUN.y + y, half * 2, 1, c)
	# a few birds heading home
	for b: Vector3i in [Vector3i(150, 112, 4), Vector3i(166, 104, 3), Vector3i(178, 118, 3), Vector3i(432, 150, 4), Vector3i(448, 142, 3)]:
		for k: int in range(b.z):
			PixelPaint.px(img, b.x - k - 1, b.y - (k + 1) / 2, Color("3a1c4a"))
			PixelPaint.px(img, b.x + k, b.y - (k + 1) / 2, Color("3a1c4a"))
	return img


static func maf(v: float) -> float:
	return maxf(v, 0.0)


## Streaked sunset clouds. Wraps horizontally so the layer can scroll forever.
static func clouds() -> Image:
	var img: Image = _blank()
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 21
	var list: Array[Vector3i] = [Vector3i(60, 54, 50), Vector3i(250, 30, 34), Vector3i(400, 90, 60), Vector3i(580, 46, 42),
		Vector3i(170, 128, 44), Vector3i(520, 146, 36), Vector3i(330, 162, 28)]
	for c: Vector3i in list:
		var puffs: Array[Vector3i] = []
		for i: int in range(9):
			var dx: int = int(lerpf(-c.z, c.z, i / 8.0)) + rng.randi_range(-4, 4)
			var rx: int = rng.randi_range(c.z / 5, c.z / 3 + 3)
			var swell: float = 1.0 - absf(dx) / float(c.z + 8) * 0.8
			var ry: int = int((c.z / 5.0 + rng.randi_range(-2, c.z / 6)) * swell)
			puffs.append(Vector3i(dx, rx, maxi(ry, 3)))
		puffs.append(Vector3i(0, c.z + c.z / 3, 3))
		var low: float = clampf((c.y - 20) / 150.0, 0.0, 1.0)
		var lit: Color = Color("ff9a78").lerp(Color("ffd890"), low)
		var body: Color = Color("6a3a78").lerp(Color("c25a6c"), low)
		for pass_: int in range(3):
			for wrap: int in [-SIZE.x, 0, SIZE.x]:
				for p: Vector3i in puffs:
					var cx: int = c.x + p.x + wrap
					if cx < -p.y or cx > SIZE.x + p.y:
						continue
					var col: Color = lit if pass_ == 0 else (body if pass_ == 1 else body.lightened(0.14))
					var oy: int = 0 if pass_ == 0 else (-3 if pass_ == 1 else -5)
					var shrink: int = 0 if pass_ < 2 else 5
					_cloud_blob(img, cx, c.y + oy, p.y - shrink, maxi(p.z - shrink / 2, 2), col)
	return img


## Flat-bottomed puff (upper half of an ellipse plus a short skirt).
static func _cloud_blob(img: Image, cx: int, cy: int, rx: int, ry: int, c: Color) -> void:
	for y: int in range(-ry, 3):
		var f: float = float(y) / ry if y < 0 else float(y) / 4.0
		var half: int = int(rx * sqrt(maf(1.0 - f * f)))
		PixelPaint.rect(img, cx - half, cy + y, half * 2, 1, c)


## Hazy far ridge, palm silhouettes and tiny distant roofs.
static func far() -> Image:
	var img: Image = _blank()
	var ridge: Color = Color("8e4a74")
	for x: int in range(SIZE.x):
		var y: int = int(222 + sin(x * 0.011) * 14 + sin(x * 0.037 + 2.0) * 5 + sin(x * 0.13) * 1.5)
		var near_sun: float = maf(1.0 - absf(x - SUN.x) / 200.0)
		PixelPaint.rect(img, x, y, 1, SIZE.y - y, ridge.lerp(Color("d0706a"), near_sun * 0.7))
		PixelPaint.rect(img, x, y, 1, 1, Color("f09a70", 0.35 + near_sun * 0.6))
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 8
	for x: int in [34, 66, 214, 372, 396, 566, 628]:
		var pm: Image = SceneKit.palm(rng.randi_range(40, 62), rng.randi_range(-10, 12), Color("6e3566"), Color(0, 0, 0, 0), x)
		PixelPaint.stamp(img, pm, Vector2i(x - pm.get_width() / 2, 244 - pm.get_height()))
	var x2: int = -6
	while x2 < SIZE.x:
		var w: int = rng.randi_range(20, 38)
		var hh: int = rng.randi_range(8, 20)
		var c: Color = Color("6e3566") if rng.randf() < 0.5 else Color("7a3c6a")
		var top: int = 244 - hh
		PixelPaint.rect(img, x2, top, w, SIZE.y - top, c)
		PixelPaint.poly(img, PackedVector2Array([Vector2(x2 - 3, top), Vector2(x2 + w + 3, top), Vector2(x2 + w * 0.6, top - rng.randi_range(5, 10)), Vector2(x2 + w * 0.3, top - 6)]), c.darkened(0.12))
		for k: int in range(rng.randi_range(0, 3)):
			PixelPaint.rect(img, x2 + 4 + k * 8, top + 4, 3, 3, Color("ffb060", 0.9))
		x2 += w + rng.randi_range(-2, 8)
	return img


## The street itself: a row of houses and the sari-sari store against the sun, trees, sidewalk and road.
static func street() -> Image:
	var img: Image = _blank()
	var base: int = 280
	var dusk: Color = Color(Color("3a1c4a"), 0.5)
	var rimc: Color = Color(Color("ffb468"), 0.9)

	# trees behind the houses
	for t: Array in [[8, 96, 120, 3], [352, 92, 116, 9], [610, 90, 108, 4]]:
		var tr: Image = SceneKit.tree(t[1], t[2], Color("46304e"), Color("2e1c30"), t[3], Color(Color("ff9a60"), 0.8))
		PixelPaint.stamp(img, tr, Vector2i(int(t[0]) - tr.get_width() / 2, base - tr.get_height() - 4))

	# x, width, wall height, wall color, roof color, seed, tank, antenna, laundry
	var houses: Array = [
		[0, 78, 58, 1, 0, 3, true, false, false],
		[92, 86, 72, 2, 1, 11, false, true, true],
		[290, 70, 56, 4, 3, 5, true, false, false],
		[374, 74, 50, 3, 0, 14, false, true, true],
		[508, 84, 68, 0, 4, 9, true, true, false],
		[592, 80, 52, 5, 2, 23, false, false, false],
	]
	for h: Array in houses:
		var dirx: int = 1 if int(h[0]) < SUN.x else -1
		var pic: Image = SceneKit.house(h[1], h[2], {"wall": SceneKit.WALLS[h[3]], "roof": SceneKit.ROOFS[h[4]], "seed": h[5],
			"tank": h[6], "antenna": h[7], "laundry": h[8], "plants": true, "grade": dusk, "rim": rimc, "dirx": dirx})
		SceneKit.contact(img, int(h[0]), base, h[1])
		PixelPaint.stamp(img, pic, Vector2i(int(h[0]) - 8, base - pic.get_height() + 2))
	var store: Image = SceneKit.sari_sari(94, 66, {"wall": Color("3aa6a0"), "grade": Color(Color("3a1c4a"), 0.3), "rim": rimc, "glow": false})
	PixelPaint.glow(img, 237, base - 22, 76, Color("ffc860"), 0.42, 0.7, 10)
	PixelPaint.stamp(img, store, Vector2i(190 - 8, base - store.get_height() + 2))

	# people at the store and on the sidewalk
	var shade: Color = Color(Color("3a1c4a"), 0.35)
	PixelPaint.person(img, PixelSprites.preset_look(&"ineng"), Vector2i(214, base + 3), 1, &"idle_up", shade)
	PixelPaint.person(img, PixelSprites.preset_look(&"buboy"), Vector2i(462, base + 4), 1, &"idle_down", shade)
	PixelPaint.person(img, PixelSprites.preset_look(&"tisoy"), Vector2i(480, base + 4), 1, &"idle_left", shade)

	_ground(img, base)
	return img


static func _ground(img: Image, base: int) -> void:
	# sidewalk, curb, road with the sun's reflection
	PixelPaint.rect(img, 0, base + 2, SIZE.x, 12, Color("7a4a62"))
	for x: int in range(0, SIZE.x, 22):
		PixelPaint.rect(img, x, base + 2, 1, 12, Color("5a324e"))
	PixelPaint.rect(img, 0, base + 2, SIZE.x, 1, Color("c87a6a"))
	PixelPaint.rect(img, 0, base + 14, SIZE.x, 3, Color("d89070"))
	PixelPaint.rect(img, 0, base + 17, SIZE.x, 2, Color("2e1830"))
	PixelPaint.vgrad(img, Rect2i(0, base + 19, SIZE.x, SIZE.y - base - 19), [Color("5c3452"), Color("42243e"), Color("2c162c")], 8)
	PixelPaint.speckle(img, Rect2i(0, base + 20, SIZE.x, SIZE.y - base - 20), Color("1e0e20", 0.55), 520, 3)
	PixelPaint.speckle(img, Rect2i(0, base + 20, SIZE.x, SIZE.y - base - 20), Color("b06a70", 0.4), 300, 4)
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 44
	for y: int in range(base + 20, SIZE.y - 4, 3):
		var spread: int = 14 + (y - base) / 2
		for k: int in range(3):
			var w: int = rng.randi_range(4, 16)
			var x: int = SUN.x + rng.randi_range(-spread, spread) - w / 2
			PixelPaint.rect(img, x, y, w, 1, Color("ffb060", 0.55 - (y - base) * 0.004))
	for x: int in range(10, SIZE.x, 66):
		PixelPaint.rect(img, x, base + 46, 30, 3, Color("c89878", 0.55))


## Poles, tangled wires and two sagging strings of banderitas.
static func wires() -> Image:
	var img: Image = _blank()
	var pole_c: Color = Color("2a1628")
	var wire_c: Color = Color("2a1628", 0.9)
	var a: Array[Vector2i] = SceneKit.poste(img, 186, 292, 150, pole_c, wire_c)
	var b: Array[Vector2i] = SceneKit.poste(img, 458, 292, 164, pole_c, wire_c)
	var left: Array[Vector2i] = [Vector2i(-10, 132), Vector2i(-10, 140), Vector2i(-10, 126), Vector2i(-10, 148)]
	var right: Array[Vector2i] = [Vector2i(666, 118), Vector2i(666, 126), Vector2i(666, 138), Vector2i(666, 150)]
	SceneKit.wires(img, left, a, wire_c, 9)
	SceneKit.wires(img, a, b, wire_c, 12)
	SceneKit.wires(img, b, right, wire_c, 9)
	PixelPaint.sag(img, Vector2i(186, 160), Vector2i(300, 214), 8, wire_c)
	PixelPaint.sag(img, Vector2i(458, 146), Vector2i(380, 222), 10, wire_c)
	var tint: Color = Color(Color("5a2a5a"), 0.18)
	SceneKit.banderitas(img, Vector2i(186, 188), Vector2i(458, 178), 24, 2, 7, pole_c, tint)
	SceneKit.banderitas(img, Vector2i(-8, 170), Vector2i(186, 196), 18, 4, 7, pole_c, tint)
	SceneKit.banderitas(img, Vector2i(458, 190), Vector2i(664, 166), 18, 6, 7, pole_c, tint)
	return img


## Dark foreground frame: roofs of the near side of the street, potted plants, a sleeping dog.
static func front() -> Image:
	var img: Image = _blank()
	var dark: Color = Color("1c0c20")
	var rimc: Color = Color("a8506a")
	# near yero roof edges in the bottom corners
	for side: int in [0, 1]:
		var pts: PackedVector2Array = PackedVector2Array([Vector2(0, 322), Vector2(96, 346), Vector2(96, 360), Vector2(0, 360)])
		if side == 1:
			pts = PackedVector2Array([Vector2(656, 314), Vector2(548, 348), Vector2(548, 360), Vector2(656, 360)])
		PixelPaint.poly(img, pts, dark)
		var a: Vector2i = Vector2i(pts[0])
		var b: Vector2i = Vector2i(pts[1])
		PixelPaint.line(img, a, b, rimc, 2)
		for i: int in range(1, 12):
			var t: float = i / 12.0
			var p: Vector2i = Vector2i(roundi(lerpf(a.x, b.x, t)), roundi(lerpf(a.y, b.y, t)))
			PixelPaint.rect(img, p.x, p.y + 2, 1, 360 - p.y, Color("34183a"))
	# banana leaves
	for leaf: Array in [[30, 334, -2.3], [34, 336, -1.7], [40, 338, -0.9], [622, 330, -2.2], [628, 332, -1.4], [618, 336, -2.9]]:
		var p0: Vector2 = Vector2(leaf[0], leaf[1])
		var dir: Vector2 = Vector2.from_angle(leaf[2])
		for s: int in range(46):
			var f: float = s / 46.0
			dir.y += 0.018
			p0 += dir.normalized()
			var half: int = int(sin(f * PI) * 7.0) + 1
			PixelPaint.rect(img, int(p0.x) - 1, int(p0.y) - half / 2, 3, half, dark)
			PixelPaint.px(img, int(p0.x), int(p0.y), rimc)
	return img
