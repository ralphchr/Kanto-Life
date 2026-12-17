class_name TitleArt
extends RefCounted
## The title backdrop: a kanto in morning light, painted into 640x360 layers (shown about x2), plus the
## tricycle and aso that title.gd moves around. clouds() is the sunset layer the story scenes still use.

const SIZE: Vector2i = Vector2i(656, 360)  # width of the story cloud layer
const VIEW: Vector2i = Vector2i(640, 360)
const SUN: Vector2i = Vector2i(262, 150)
const GROUND: int = 292  # where the house fronts meet the sidewalk


static func _blank(w: int = VIEW.x, h: int = VIEW.y) -> Image:
	return Image.create_empty(w, h, false, Image.FORMAT_RGBA8)


static func sky() -> Image:
	var img: Image = _blank()
	PixelPaint.vgrad(img, Rect2i(0, 0, VIEW.x, VIEW.y), [Color("4f97d6"), Color("74b4e2"), Color("a6d4ea"),
		Color("d6ecde"), Color("fff0c4"), Color("ffe3a6"), Color("ffe3a6"), Color("ffe3a6")], 36)
	PixelPaint.glow(img, SUN.x, SUN.y, 150, Color("fff4b8"), 0.8, 0.8, 10)
	PixelPaint.glow(img, SUN.x, SUN.y, 48, Color("fffbe0"), 0.95, 1.0, 5)
	PixelPaint.disc(img, SUN.x, SUN.y, 17, Color("fffdf0"))
	return img


## The Christmas-break sky: midnight blue overhead, a warm glow of town lights at the horizon. The title
## tints the street with title.gd's night overlay, so the sky is painted at its final colors.
static func night_sky() -> Image:
	var img: Image = _blank()
	PixelPaint.vgrad(img, Rect2i(0, 0, VIEW.x, VIEW.y), [Color("0b1233"), Color("101a47"), Color("1b2a63"), Color("3a3470"),
		Color("8e4a63"), Color("d9855a"), Color("d9855a"), Color("d9855a")], 36)
	return img


## Sunset clouds (CloudKit puffs; a few long streaks between them). Wraps horizontally so the layer can scroll forever.
## Each call hands back its own copy, because callers tint it.
static var _clouds: Image = null


static func clouds() -> Image:
	if _clouds == null:
		_clouds = _make_clouds()
	return _clouds.duplicate() as Image


static func _make_clouds() -> Image:
	var img: Image = _blank(SIZE.x, SIZE.y)
	# x, y (the base), half width
	var list: Array[Vector3i] = [Vector3i(60, 60, 50), Vector3i(250, 38, 34), Vector3i(400, 100, 60), Vector3i(580, 54, 42),
		Vector3i(170, 134, 44), Vector3i(520, 152, 36), Vector3i(330, 168, 28)]
	for index: int in range(list.size()):
		var c: Vector3i = list[index]
		var w: int = c.z * 3 + 20
		var kind: CloudKit.Kind = CloudKit.Kind.STRATUS if index % 3 == 2 else CloudKit.Kind.SUNSET
		var h: int = maxi(12, int(w * (0.16 if kind == CloudKit.Kind.STRATUS else 0.42)))
		var cloud: Image = CloudKit.sprite(kind, w, h, 21 + index, CloudKit.Tone.SUNSET)
		for wrap: int in [-SIZE.x, 0, SIZE.x]:
			@warning_ignore("integer_division")
			img.blend_rect(cloud, Rect2i(0, 0, w, h), Vector2i(c.x - w / 2 + wrap, c.y - h + 4))
	return img


## Two hazy ridges and the palms in front of them.
static func far() -> Image:
	var img: Image = _blank()
	for ridge: Array in [[206, 16.0, 0.008, Color("94bcd0")], [226, 9.0, 0.017, Color("77a8a4")]]:
		for x: int in range(VIEW.x):
			var y: int = int(ridge[0] + sin(x * ridge[2]) * ridge[1] + sin(x * 0.043 + 1.0) * 4.0)
			PixelPaint.rect(img, x, y, 1, VIEW.y - y, ridge[3])
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 8
	for x: int in [30, 70, 216, 360, 392, 568, 624]:
		var palm: Image = SceneKit.palm(rng.randi_range(56, 84), rng.randi_range(-12, 14), Color("4f8a6c"), Color("7fb87e"), x)
		@warning_ignore("integer_division")
		PixelPaint.stamp(img, palm, Vector2i(x - palm.get_width() / 2, 252 - palm.get_height()))
	return img


## Trees, a block wall, the houses and sari-sari store standing on concrete footings, sidewalk and road.
static func street() -> Image:
	var img: Image = _blank()
	var warm: Color = Color(Color("ffd890"), 0.07)
	var rimc: Color = Color(Color("fff6cc"), 0.8)

	for t: Array in [[6, 96, 112, 3], [352, 90, 108, 9], [616, 92, 104, 4]]:
		var tree: Image = SceneKit.tree(t[1], t[2], Color("5c9a54"), Color("7a5236"), t[3], Color(Color("d4ec7a"), 0.9))
		@warning_ignore("integer_division")
		PixelPaint.stamp(img, tree, Vector2i(int(t[0]) - tree.get_width() / 2, GROUND - tree.get_height() - 4))

	# the hollow-block wall closes the gaps, so nothing between the houses looks like it floats
	PixelPaint.rect(img, 0, GROUND - 26, VIEW.x, 28, Color("b3a999"))
	PixelPaint.rect(img, 0, GROUND - 26, VIEW.x, 3, Color("ded4c0"))
	for row: int in range(3):
		var y: int = GROUND - 23 + row * 8
		PixelPaint.rect(img, 0, y + 7, VIEW.x, 1, Color("8d8478"))
		for x: int in range((row % 2) * 8, VIEW.x, 16):
			PixelPaint.rect(img, x, y, 1, 7, Color("8d8478"))

	# x, width, wall height, wall color, roof color, seed, tank, antenna, laundry
	var houses: Array = [
		[-6, 84, 58, 1, 0, 3, true, false, false],
		[88, 86, 70, 0, 1, 11, false, true, true],
		[290, 70, 56, 4, 3, 5, true, false, false],
		[372, 76, 50, 3, 0, 14, false, true, true],
		[460, 84, 66, 2, 4, 9, true, true, false],
		[556, 90, 54, 5, 2, 23, false, false, false],
	]
	for h: Array in houses:
		var pic: Image = SceneKit.house(h[1], h[2], {"wall": SceneKit.WALLS[h[3]], "roof": SceneKit.ROOFS[h[4]], "seed": h[5],
			"tank": h[6], "antenna": h[7], "laundry": h[8], "plants": true, "lit": false, "grade": warm, "rim": rimc,
			"dirx": 1 if int(h[0]) < SUN.x else -1})
		PixelPaint.stamp(img, pic, Vector2i(int(h[0]) - 8, GROUND - pic.get_height() + 2))
		_footing(img, h[0], h[1])
	var store: Image = SceneKit.sari_sari(94, 66, {"wall": Color("3aa6a0"), "grade": warm, "rim": rimc, "glow": false})
	PixelPaint.stamp(img, store, Vector2i(190 - 8, GROUND - store.get_height() + 2))
	_footing(img, 190, 94)

	_ground(img)
	return img


## Concrete plinth under a house front.
static func _footing(img: Image, x: int, w: int) -> void:
	PixelPaint.rect(img, x - 2, GROUND - 3, w + 4, 6, Color("9a9084"))
	PixelPaint.rect(img, x - 2, GROUND - 3, w + 4, 1, Color("d4cab8"))
	PixelPaint.rect(img, x - 2, GROUND + 2, w + 4, 1, Color("5c544e"))


static func _ground(img: Image) -> void:
	var base: int = GROUND + 3
	PixelPaint.rect(img, 0, base, VIEW.x, 12, Color("cdbfa8"))
	for x: int in range(0, VIEW.x, 22):
		PixelPaint.rect(img, x, base, 1, 12, Color("a8998a"))
	PixelPaint.rect(img, 0, base, VIEW.x, 3, Color("a89c8c"))  # shadow of the house fronts
	PixelPaint.rect(img, 0, base + 12, VIEW.x, 3, Color("e8dcc0"))
	PixelPaint.rect(img, 0, base + 15, VIEW.x, 2, Color("5a5660"))
	var road: Rect2i = Rect2i(0, base + 17, VIEW.x, VIEW.y - base - 17)
	PixelPaint.vgrad(img, road, [Color("8d8a92"), Color("77747e"), Color("625f6a")], 6)
	PixelPaint.speckle(img, road, Color("4a4752"), 420, 3)
	PixelPaint.speckle(img, road, Color("a8a2aa"), 240, 4)
	for x: int in range(10, VIEW.x, 66):
		PixelPaint.rect(img, x, GROUND + 43, 30, 3, Color("e4dcc4"))


## One pole with its wires and the banderitas strung off it.
static func wires() -> Image:
	var img: Image = _blank()
	var pole: Color = Color("5a4438")
	var wire: Color = Color("4a4a60", 0.8)
	var ends: Array[Vector2i] = SceneKit.poste(img, 286, GROUND + 10, 166, pole, wire)
	var left: Array[Vector2i] = [Vector2i(-10, 120), Vector2i(-10, 130), Vector2i(-10, 112), Vector2i(-10, 140)]
	var right: Array[Vector2i] = [Vector2i(650, 168), Vector2i(650, 176), Vector2i(650, 184), Vector2i(650, 192)]
	SceneKit.wires(img, left, ends, wire, 9)
	SceneKit.wires(img, ends, right, wire, 12)
	SceneKit.banderitas(img, Vector2i(-8, 178), Vector2i(286, 190), 20, 4, 7, pole)
	SceneKit.banderitas(img, Vector2i(286, 190), Vector2i(648, 186), 28, 2, 7, pole)
	return img


## A tricycle heading left: motorcycle and driver behind, the sidecar with one passenger toward the camera.
static func tricycle() -> Image:
	var img: Image = _blank(76, 48)
	var paint: Color = Color("2f6fb8")
	var trim: Color = Color("f2c14e")
	var skin: Color = Color("b87850")
	# driver, drawn facing right and mirrored at the end
	PixelPaint.rect(img, 45, 18, 9, 13, Color("e04848"))
	PixelPaint.disc(img, 51, 14, 4, skin)
	PixelPaint.rect(img, 47, 9, 10, 3, Color("2a3550"))
	PixelPaint.line(img, Vector2i(52, 21), Vector2i(62, 25), skin, 2)
	PixelPaint.line(img, Vector2i(51, 30), Vector2i(58, 38), Color("3a4468"), 3)
	# motorcycle: tank, engine, fork, headlight, front wheel
	PixelPaint.rect(img, 49, 29, 14, 5, Color("c83830"))
	PixelPaint.rect(img, 50, 34, 10, 6, Color("8a949c"))
	PixelPaint.line(img, Vector2i(62, 25), Vector2i(66, 39), Color("c8d0d8"), 2)
	PixelPaint.rect(img, 62, 23, 6, 5, Color("fff3b0"))
	_wheel(img, 66, 39)
	# canopy and its posts
	for post_x: int in [7, 39, 57]:
		PixelPaint.rect(img, post_x, 7, 2, 17, Color("c8d0d8"))
	PixelPaint.rect(img, 3, 2, 60, 4, paint)
	PixelPaint.rect(img, 3, 6, 60, 2, trim)
	# passenger, then the sidecar body over their lap
	PixelPaint.rect(img, 17, 17, 11, 7, Color("3f8a62"))
	PixelPaint.disc(img, 22, 14, 4, skin)
	PixelPaint.rect(img, 18, 9, 9, 3, Color("1e1612"))
	PixelPaint.poly(img, PackedVector2Array([Vector2(5, 23), Vector2(41, 23), Vector2(51, 30), Vector2(47, 41), Vector2(5, 41)]), paint)
	PixelPaint.rect(img, 5, 23, 36, 2, trim)
	PixelPaint.rect(img, 5, 36, 43, 2, Color("fff3d6"))
	_wheel(img, 19, 39)
	PixelTextures.outline(img, SceneKit.INK)
	img.flip_x()
	PixelFont.draw(img, "TODA", Vector2i(38, 27), Color("fff3d6"))  # after the flip, so it reads
	return img


static func _wheel(img: Image, x: int, y: int) -> void:
	PixelPaint.disc(img, x, y, 7, SceneKit.INK)
	PixelPaint.disc(img, x, y, 3, Color("c8d0d8"))
	PixelPaint.disc(img, x, y, 1, SceneKit.INK)


## An aso trotting to the right. `frame` 0..3: diagonal leg pairs swing, the tail wags.
static func dog(frame: int) -> Image:
	var img: Image = _blank(28, 20)
	var fur: Color = Color("c8884a")
	var bob: int = frame % 2
	var swing: int = [3, 0, -3, 0][frame]
	# leg: hip x, how far the paw swings, far side
	for leg: Array in [[8, swing, true], [11, -swing, false], [17, -swing, true], [20, swing, false]]:
		var tone: Color = fur.darkened(0.3) if leg[2] else fur
		PixelPaint.line(img, Vector2i(leg[0], 12), Vector2i(int(leg[0]) + int(leg[1]), 18), tone, 2)
	PixelPaint.rect(img, 6, 8 + bob, 16, 6, fur)
	PixelPaint.rect(img, 7, 13 + bob, 14, 1, fur.lightened(0.3))
	PixelPaint.line(img, Vector2i(6, 9 + bob), Vector2i(2 + bob * 2, 3), fur, 2)
	PixelPaint.rect(img, 18, 3 + bob, 7, 8, fur)
	PixelPaint.rect(img, 24, 6 + bob, 3, 4, fur.lightened(0.25))
	PixelPaint.rect(img, 18, 2 + bob, 3, 5, fur.darkened(0.35))
	PixelPaint.rect(img, 23, 5 + bob, 1, 1, SceneKit.INK)
	PixelPaint.rect(img, 26, 6 + bob, 1, 2, SceneKit.INK)
	PixelTextures.outline(img, SceneKit.INK)
	return img
