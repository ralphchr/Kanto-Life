class_name StoryArt
extends RefCounted
## The two story paintings (intro: golden-hour arrival, ending: fiesta night), at 640x360 art pixels (shown x2),
## built as layers so the scene can animate them. `layers(kind)` returns back-to-front dictionaries:
##   name: String, frames: Array[Image], fps: float, factor: float (parallax),
##   motion: &"" | &"scroll" | &"depart" (jeepney pulling away), add: bool (additive light)

const SIZE: Vector2i = Vector2i(656, 360)  # 16 px wider than the view for parallax
const KINDS: Array[StringName] = [&"intro", &"ending"]


static func layers(kind: StringName) -> Array[Dictionary]:
	if kind.begins_with("champion_"):
		return _champion(StringName(kind.trim_prefix("champion_")))
	return _ending() if kind == &"ending" else _intro()


static func _layer(layer_name: String, frames: Array[Image], factor: float, fps: float = 0.0,
		motion: StringName = &"", add: bool = false) -> Dictionary:
	return {"name": layer_name, "frames": frames, "factor": factor, "fps": fps, "motion": motion, "add": add}


static func _blank() -> Image:
	return Image.create_empty(SIZE.x, SIZE.y, false, Image.FORMAT_RGBA8)


# ================================================================== INTRO: golden hour, Christmas break begins

const GOLD_SUN: Vector2i = Vector2i(512, 126)
const STREET_Y: int = 244  # where the house fronts meet the sidewalk


static func _intro() -> Array[Dictionary]:
	var clouds: Image = TitleArt.clouds()
	PixelPaint.tint(clouds, Rect2i(0, 0, clouds.get_width(), clouds.get_height()), Color(Color("ffd9a8"), 0.45))
	return [
		_layer("sky", [_intro_sky()], 0.0),
		_layer("clouds", [clouds], 0.0),
		_layer("far", [_intro_far()], 0.0),
		_layer("street", [_intro_street()], 0.0),
		_layer("neighbors", [_neighbors(0)], 0.0),
		_layer("poles", [_intro_poles()], 0.0),
		_layer("flags", [_intro_flags(0), _intro_flags(1)], 0.0, 2.5),
		_layer("jeepney", [_intro_jeep(0)], 0.0),
		_layer("hero", [_intro_hero()], 0.0),
		_layer("light", [_intro_light()], 0.0, 0.0, &"", true),
	]


static func _intro_sky() -> Image:
	var img: Image = _blank()
	PixelPaint.vgrad(img, Rect2i(0, 0, SIZE.x, 230), [Color("6a78b8"), Color("9a8cc0"), Color("dc9ca0"), Color("f7b47c"),
		Color("ffd58a"), Color("ffeab0")], 24)
	img.fill_rect(Rect2i(0, 230, SIZE.x, SIZE.y - 230), Color("e8b878"))
	PixelPaint.glow(img, GOLD_SUN.x, GOLD_SUN.y, 200, Color("fff0b0"), 0.85, 0.8, 10)
	PixelPaint.disc(img, GOLD_SUN.x, GOLD_SUN.y, 22, Color("fff8d8"))
	PixelPaint.disc(img, GOLD_SUN.x, GOLD_SUN.y, 18, Color("ffffee"))
	return img


static func _intro_far() -> Image:
	var img: Image = _blank()
	for x: int in range(SIZE.x):
		var y1: int = int(176 + sin(x * 0.009 + 1.0) * 18 + sin(x * 0.031) * 6)
		PixelPaint.rect(img, x, y1, 1, SIZE.y - y1, Color("c890a0"))
		PixelPaint.rect(img, x, y1, 1, 1, Color("ffd0a0"))
		var y2: int = int(200 + sin(x * 0.015 + 4.0) * 9 + sin(x * 0.09) * 2)
		PixelPaint.rect(img, x, y2, 1, SIZE.y - y2, Color("a8708a"))
		PixelPaint.rect(img, x, y2, 1, 1, Color("ffc090"))
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 18
	for x: int in [22, 48, 232, 330, 356, 470, 598, 630]:
		var pm: Image = SceneKit.palm(rng.randi_range(48, 74), rng.randi_range(-14, 14), Color("8a5a74"), Color("ffc890"), x)
		@warning_ignore("integer_division")
		PixelPaint.stamp(img, pm, Vector2i(x - pm.get_width() / 2, 226 - pm.get_height()))
	var x2: int = -4
	while x2 < SIZE.x:
		var w: int = rng.randi_range(24, 40)
		var top: int = 226 - rng.randi_range(14, 28)
		var c: Color = [Color("b0788a"), Color("98688a"), Color("c08a80")][rng.randi_range(0, 2)]
		PixelPaint.rect(img, x2, top, w, 80, c)
		PixelPaint.poly(img, PackedVector2Array([Vector2(x2 - 3, top), Vector2(x2 + w + 3, top), Vector2(x2 + w - 6, top - 8), Vector2(x2 + 6, top - 8)]), c.darkened(0.15))
		PixelPaint.rect(img, x2 + 6, top - 9, w - 12, 1, Color("ffd0a0"))
		for k: int in range(rng.randi_range(1, 3)):
			PixelPaint.rect(img, x2 + 4 + k * 10, top + 5, 4, 4, Color("ffe0a0", 0.8))
		x2 += w + rng.randi_range(0, 6)
	return img


static func _intro_street() -> Image:
	var img: Image = _blank()
	var warm: Color = Color(Color("ff9c4a"), 0.14)
	var rimc: Color = Color(Color("fff0b0"), 0.95)
	var b: int = STREET_Y

	for t: Array in [[10, 112, 138, 3], [330, 96, 124, 8], [640, 104, 130, 4]]:
		var tr: Image = SceneKit.tree(t[1], t[2], Color("5e8a42"), Color("6a4430"), t[3], Color(Color("ffe080"), 0.85))
		@warning_ignore("integer_division")
		PixelPaint.stamp(img, tr, Vector2i(int(t[0]) - tr.get_width() / 2, b - tr.get_height() - 2))

	# x, width, wall height, wall color, roof color, seed, tank, antenna, laundry
	var houses: Array = [
		[24, 84, 66, 0, 0, 31, true, false, true],
		[130, 78, 56, 2, 4, 8, false, true, false],
		[360, 90, 72, 1, 3, 15, true, true, false],
		[470, 72, 54, 4, 1, 4, false, false, true],
		[566, 86, 64, 3, 2, 27, false, true, false],
	]
	for h: Array in houses:
		var pic: Image = SceneKit.house(h[1], h[2], {"wall": SceneKit.WALLS[h[3]], "roof": SceneKit.ROOFS[h[4]], "seed": h[5],
			"tank": h[6], "antenna": h[7], "laundry": h[8], "plants": true, "lit": false, "grade": warm, "rim": rimc})
		PixelPaint.stamp(img, pic, Vector2i(int(h[0]) - 8, b - pic.get_height() + 2))

	var store: Image = SceneKit.sari_sari(108, 74, {"wall": Color("3aa6a0"), "roof": Color("b8402c"),
		"grade": Color(Color("ff9c4a"), 0.08), "rim": rimc, "glow": false})
	PixelPaint.stamp(img, store, Vector2i(220 - 8, b - store.get_height() + 2))
	PixelPaint.glow(img, 274, b - 28, 52, Color("fff0a0"), 0.4, 0.75, 8)

	_ring(img, 350, b)
	_road(img, b)
	_dog(img, 150, b + 14)
	_cat(img, 436, b + 8)
	return img


## Sidewalk, curb and the road with long house shadows, sun patches, a puddle and cracks.
static func _road(img: Image, b: int) -> void:
	PixelPaint.rect(img, 0, b + 2, SIZE.x, 14, Color("d8a878"))
	PixelPaint.rect(img, 0, b + 2, SIZE.x, 1, Color("ffe0a8"))
	for x: int in range(-10, SIZE.x, 24):
		PixelPaint.line(img, Vector2i(x + 4, b + 3), Vector2i(x - 2, b + 15), Color("b08060"))
	PixelPaint.rect(img, 0, b + 16, SIZE.x, 4, Color("f0c890"))
	PixelPaint.rect(img, 0, b + 20, SIZE.x, 3, Color("6a3a48"))
	PixelPaint.vgrad(img, Rect2i(0, b + 23, SIZE.x, SIZE.y - b - 23), [Color("b8806a"), Color("94645e"), Color("744c52"), Color("5c3a48")], 12)
	PixelPaint.speckle(img, Rect2i(0, b + 24, SIZE.x, SIZE.y - b - 24), Color("4a2a38", 0.5), 900, 51)
	PixelPaint.speckle(img, Rect2i(0, b + 24, SIZE.x, SIZE.y - b - 24), Color("ffd0a0", 0.45), 500, 52)
	# house shadows lean away from the sun
	for s: Vector2i in [Vector2i(24, 84), Vector2i(130, 78), Vector2i(220, 108), Vector2i(360, 90), Vector2i(470, 72), Vector2i(566, 86)]:
		PixelPaint.cast_shadow(img, s.x, s.x + s.y - 10, b + 2, -22, 13, Color("5a2a4a", 0.3))
	# warm sun patches across the asphalt
	for s: Vector3i in [Vector3i(430, 130, 12), Vector3i(560, 90, 40), Vector3i(300, 70, 76)]:
		var sy: int = b + 28 + s.z
		PixelPaint.poly(img, PackedVector2Array([Vector2(s.x, sy), Vector2(s.x + s.y, sy), Vector2(s.x + s.y - 34, sy + 9),
			Vector2(s.x - 34, sy + 9)]), Color("ffc080", 0.22))
	# a puddle holding the sky
	PixelPaint.ellipse(img, 470, 346, 38, 6, Color("e0a080"))
	PixelPaint.ellipse(img, 474, 346, 28, 4, Color("ffd890"))
	PixelPaint.rect(img, 456, 345, 22, 1, Color("fff4c8"))
	PixelPaint.line(img, Vector2i(80, 296), Vector2i(104, 302), Color("5a3444", 0.7))
	PixelPaint.line(img, Vector2i(104, 302), Vector2i(112, 314), Color("5a3444", 0.7))
	PixelPaint.line(img, Vector2i(566, 308), Vector2i(590, 306), Color("5a3444", 0.7))


## Basketball ring nailed to a post.
static func _ring(img: Image, x: int, base: int) -> void:
	PixelPaint.cast_shadow(img, x - 2, x + 3, base + 12, -60, 20, Color("5a2a4a", 0.35))
	PixelPaint.rect(img, x - 1, base - 82, 4, 94, Color("7a5238"))
	PixelPaint.rect(img, x + 2, base - 82, 1, 94, Color("ffd090"))
	PixelPaint.rect(img, x - 14, base - 96, 30, 20, Color("5a3a2a"))
	PixelPaint.rect(img, x - 12, base - 94, 26, 16, Color("f2e2c0"))
	PixelPaint.rect(img, x - 5, base - 88, 12, 8, Color("d9534f"))
	PixelPaint.rect(img, x - 3, base - 86, 8, 6, Color("f2e2c0"))
	PixelPaint.rect(img, x - 6, base - 79, 14, 2, Color("e06a30"))
	for k: int in range(0, 13, 3):
		@warning_ignore("integer_division")
		PixelPaint.line(img, Vector2i(x - 6 + k, base - 77), Vector2i(x - 3 + k * 2 / 3, base - 68), Color("fff3e0", 0.85))


## A sitting aso, tail up.
static func _dog(img: Image, x: int, y: int) -> void:
	var d: Image = Image.create_empty(22, 18, false, Image.FORMAT_RGBA8)
	var fur: Color = Color("c8884a")
	PixelPaint.rect(d, 5, 8, 11, 6, fur)
	PixelPaint.rect(d, 13, 3, 7, 7, fur)
	PixelPaint.rect(d, 18, 6, 3, 3, fur.lightened(0.25))
	PixelPaint.rect(d, 13, 2, 2, 4, fur.darkened(0.35))
	PixelPaint.rect(d, 17, 5, 1, 1, SceneKit.INK)
	PixelPaint.rect(d, 20, 6, 1, 1, SceneKit.INK)
	PixelPaint.rect(d, 7, 14, 2, 3, fur)
	PixelPaint.rect(d, 13, 14, 2, 3, fur)
	PixelPaint.line(d, Vector2i(5, 9), Vector2i(2, 4), fur, 2)
	PixelTextures.outline(d, SceneKit.INK)
	SceneKit.rim(d, Color(Color("fff0b0"), 0.7))
	PixelPaint.cast_shadow(img, x + 4, x + 18, y + 16, -16, 4, Color("4a2040", 0.4))
	PixelPaint.stamp(img, d, Vector2i(x, y))


## A pusa loafing on the sidewalk.
static func _cat(img: Image, x: int, y: int) -> void:
	var c: Image = Image.create_empty(18, 12, false, Image.FORMAT_RGBA8)
	var fur: Color = Color("e8e0d0")
	PixelPaint.rect(c, 4, 5, 10, 5, fur)
	PixelPaint.rect(c, 11, 2, 6, 6, fur)
	PixelPaint.rect(c, 11, 1, 1, 2, fur)
	PixelPaint.rect(c, 16, 1, 1, 2, fur)
	PixelPaint.rect(c, 5, 5, 3, 3, Color("d08040"))
	PixelPaint.rect(c, 13, 4, 1, 1, SceneKit.INK)
	PixelPaint.rect(c, 15, 4, 1, 1, SceneKit.INK)
	PixelPaint.line(c, Vector2i(4, 8), Vector2i(1, 5), Color("d08040"), 2)
	PixelTextures.outline(c, SceneKit.INK)
	PixelPaint.stamp(img, c, Vector2i(x, y))


## A front-facing sprite with its right arm raised (`pose` 0/1 = the two ends of a wave). Sprite pixels, +8 wide.
static func waving(look: CharacterLook, pose: int) -> Image:
	var src: Image = PixelPaint.character(look, &"idle_down")
	var img: Image = Image.create_empty(src.get_width() + 8, src.get_height(), false, Image.FORMAT_RGBA8)
	PixelPaint.stamp(img, src, Vector2i(4, 0))
	if src.get_width() <= CastSheets.FW:
		# B1 cast sprite (18x41): flat colors, darker-shade edges, no black outline.
		var shoulder_y: int = 16 if look.is_adult else 19
		var skin: Color = look.skin
		var skin_sh: Color = skin.darkened(0.22)
		var sleeve: Color = look.shirt
		var sleeve_sh: Color = sleeve.darkened(0.22)
		# Sample actual right sleeve & arm skin if opaque so every outfit matches exactly.
		var sample_sl: Color = src.get_pixel(14, shoulder_y + 1)
		if sample_sl.a > 0.5:
			sleeve = sample_sl
			sleeve_sh = sleeve.darkened(0.22)
		var sample_sk: Color = src.get_pixel(9, 10 if look.is_adult else 13)
		if sample_sk.a > 0.5:
			skin = sample_sk
			skin_sh = skin.darkened(0.22)
		# Erase hanging right arm (x=18..19 in expanded canvas).
		for y: int in range(shoulder_y + 2, mini(shoulder_y + 11, img.get_height())):
			for x: int in [18, 19]:
				img.set_pixel(x, y, Color(0, 0, 0, 0))
		# Draw raised sleeve & arm going up past the shoulder with B1 flat shade edges.
		PixelPaint.rect(img, 18, shoulder_y, 2, 2, sleeve)
		PixelPaint.px(img, 19, shoulder_y + 1, sleeve_sh)
		var arm_pts: Array[Vector2i] = [
			Vector2i(19, shoulder_y - 1),
			Vector2i(19, shoulder_y - 2),
			Vector2i(20, shoulder_y - 3),
			Vector2i(20 + pose, shoulder_y - 4),
			Vector2i(20 + pose, shoulder_y - 5),
			Vector2i(20 + pose, shoulder_y - 6),
		]
		for p: Vector2i in arm_pts:
			PixelPaint.px(img, p.x, p.y, skin)
			PixelPaint.px(img, p.x + 1, p.y, skin_sh)
		PixelPaint.px(img, 20 + pose, shoulder_y - 7, skin)
		PixelPaint.px(img, 21 + pose, shoulder_y - 7, skin_sh)
		return img
	var torso: int = 13
	var length: int = 9 if look.is_adult else 5
	# erase the hanging arm, then draw it going up past the head
	for y: int in range(torso + 1, torso + length + 1):
		for x: int in [16, 17]:
			img.set_pixel(x, y, Color(0, 0, 0, 0))
	for p: Vector2i in [Vector2i(16, torso), Vector2i(17, torso - 1), Vector2i(18, torso - 2), Vector2i(18 + pose, torso - 4)]:
		PixelPaint.rect(img, p.x, p.y, 2, 2, look.skin)
	PixelPaint.rect(img, 18 + pose * 2, torso - 7, 3, 3, look.skin)
	PixelPaint.rect(img, 15, torso, 2, 2, look.shirt)
	PixelTextures.outline(img, SceneKit.INK)
	return img


static func _place(img: Image, spr: Image, feet: Vector2i, zoom: int, shade: Color, rimc: Color, flip: bool = false) -> void:
	var s: Image = PixelPaint.scaled(spr, zoom)
	if flip:
		s.flip_x()
	if shade.a > 0.0:
		SceneKit.grade(s, shade)
	if rimc.a > 0.0:
		SceneKit.rim(s, rimc)
	@warning_ignore("integer_division")
	PixelPaint.stamp(img, s, feet - Vector2i(s.get_width() / 2, s.get_height()))


## Silhouette shadow: the sprite laid on the ground, leaning `kx` px sideways and `ky` px down per px of height.
static func _long_shadow(img: Image, spr: Image, feet: Vector2i, kx: float, ky: float, c: Color) -> void:
	var mask: Dictionary = {}
	var w: int = spr.get_width()
	var h: int = spr.get_height()
	for y: int in range(h):
		for x: int in range(w):
			if spr.get_pixel(x, y).a < 0.5:
				continue
			var up: float = h - 1 - y
			var p: Vector2i = Vector2i(roundi(feet.x - w / 2.0 + x + up * kx), roundi(feet.y - 1 + up * ky))
			for dx: int in range(0, int(absf(kx)) + 2):
				mask[p + Vector2i(dx, 0)] = true
				mask[p + Vector2i(dx, 1)] = true
	for p: Vector2i in mask:
		PixelPaint.px(img, p.x, p.y, c)


static func _neighbors(pose: int) -> Image:
	var img: Image = _blank()
	var lola: CharacterLook = PixelSprites.preset_look(&"lola")
	var tito: CharacterLook = PixelSprites.preset_look(&"tito")
	var warm: Color = Color(Color("ff9c4a"), 0.12)
	var rimc: Color = Color(Color("fff0b0"), 0.8)
	# look, x, y offset, wave phase
	var people: Array = [[lola, 92, 0, 0], [PixelSprites.preset_look(&"ineng"), 246, 6, 1], [PixelSprites.preset_look(&"buboy"), 318, 6, 0],
		[PixelSprites.preset_look(&"tisoy"), 336, 8, 1], [tito, 520, 2, 1]]
	for p: Array in people:
		var spr: Image = waving(p[0], (pose + int(p[3])) % 2)
		var feet: Vector2i = Vector2i(p[1], STREET_Y + 10 + int(p[2]))
		_long_shadow(img, spr, feet, -1.0, 0.14, Color("4a2040", 0.35))
		_place(img, spr, feet, 1, warm, rimc)
	return img


static func _intro_poles() -> Image:
	var img: Image = _blank()
	var pole: Color = Color("5a3438")
	var a: Array[Vector2i] = SceneKit.poste(img, 196, STREET_Y + 16, 178, pole, pole)
	var b: Array[Vector2i] = SceneKit.poste(img, 556, STREET_Y + 16, 190, pole, pole)
	var left: Array[Vector2i] = [Vector2i(-8, 46), Vector2i(-8, 54), Vector2i(-8, 40), Vector2i(-8, 62)]
	var right: Array[Vector2i] = [Vector2i(664, 36), Vector2i(664, 46), Vector2i(664, 56), Vector2i(664, 66)]
	var wc: Color = Color("5a3040", 0.85)
	SceneKit.wires(img, left, a, wc, 10)
	SceneKit.wires(img, a, b, wc, 14)
	SceneKit.wires(img, b, right, wc, 8)
	return img


static func _intro_flags(frame: int = 0) -> Image:
	var img: Image = _blank()
	var pole: Color = Color("5a3438")
	SceneKit.banderitas(img, Vector2i(-8, 18), Vector2i(196, 82), 22, 11, 10, pole, Color(0, 0, 0, 0), frame)
	SceneKit.banderitas(img, Vector2i(196, 94), Vector2i(556, 70), 34, 12, 8, pole, Color(0, 0, 0, 0), frame)
	SceneKit.banderitas(img, Vector2i(196, 128), Vector2i(556, 116), 22, 13, 6, pole, Color(0, 0, 0, 0), frame)
	SceneKit.banderitas(img, Vector2i(556, 80), Vector2i(664, 30), 12, 14, 10, pole, Color(0, 0, 0, 0), frame)
	return img


## The jeepney that dropped you off, at its starting spot; the scene slides it away. Two frames of dust.
static func _intro_jeep(frame: int) -> Image:
	var img: Image = _blank()
	var jeep: Image = SceneKit.jeepney(Color("c8423a"), Color("f2c14e"), "BIYAHENG KANTO")
	SceneKit.grade(jeep, Color(Color("ff9c4a"), 0.1))
	SceneKit.rim(jeep, Color(Color("fff0b0"), 0.9))
	var at: Vector2i = Vector2i(330, 224)
	PixelPaint.cast_shadow(img, at.x + 8, at.x + 128, at.y + 55, -34, 9, Color("3a1830", 0.45))
	PixelPaint.stamp(img, jeep, at + Vector2i(0, frame))
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 70 + frame
	for i: int in range(16):
		var back: float = i / 16.0
		var p: Vector2i = at + Vector2i(int(-4 - back * 62) + rng.randi_range(-4, 4), 50 - int(back * 8) + rng.randi_range(-5, 3))
		var r: int = 3 + int(back * 6) + rng.randi_range(-1, 2)
		PixelPaint.disc(img, p.x, p.y, r, Color("f4d0a8", 0.55 * (1.0 - back * 0.75)))
		@warning_ignore("integer_division")
		PixelPaint.disc(img, p.x + 1, p.y - 2, r / 2, Color("fff0d0", 0.5 * (1.0 - back * 0.75)))
	return img


## You: just dropped off, backpack on, watching the jeepney leave. Foreground, long shadow.
static func _intro_hero() -> Image:
	var img: Image = _blank()
	var side: Image = PixelPaint.character(PixelSprites.preset_look(&"player"), &"idle_right")
	var kid: Image = Image.create_empty(side.get_width() + 4, side.get_height(), false, Image.FORMAT_RGBA8)
	var pack: Color = Color("3f6fc0")
	var pack_hi: Color = Color("6f98d8")
	var pack_sh: Color = Color("2a4e8c")
	PixelPaint.stamp(kid, side, Vector2i(4, 0))
	# B1 flat-shaded backpack behind the shoulders (no black outline), with strap over the shirt.
	var by: int = 18 if side.get_width() <= CastSheets.FW else 12
	var bx: int = 6 if side.get_width() <= CastSheets.FW else 3
	PixelPaint.rect(kid, bx, by, 5, 9, pack_sh)
	PixelPaint.rect(kid, bx + 1, by + 1, 3, 7, pack)
	PixelPaint.rect(kid, bx + 1, by + 1, 1, 6, pack_hi)
	PixelPaint.rect(kid, bx + 2, by + 4, 2, 1, Color("f5cf6a"))
	PixelPaint.rect(kid, bx + 5, by + 1, 2, 2, pack_sh)
	var feet: Vector2i = Vector2i(176, 300)
	var shadow_c: Color = Color("3a1430", 0.45)
	_long_shadow(img, PixelPaint.scaled(kid, 3), feet, -0.9, 0.14, shadow_c)
	_place(img, kid, feet, 3, Color(Color("7a3a5a"), 0.1), Color(Color("fff0a8"), 0.95))
	_bayong(img, Vector2i(116, 301), shadow_c)
	_bush(img, 8, 360, 46, 91)
	_bush(img, 648, 362, 56, 92)
	return img


## Woven travel bag with a folded cloth on top.
static func _bayong(img: Image, feet: Vector2i, shadow_c: Color) -> void:
	var bag: Image = Image.create_empty(26, 24, false, Image.FORMAT_RGBA8)
	PixelPaint.poly(bag, PackedVector2Array([Vector2(2, 9), Vector2(24, 9), Vector2(21, 23), Vector2(5, 23)]), Color("d8a860"))
	for y: int in range(10, 23, 3):
		for x: int in range(4, 22, 4):
			PixelPaint.rect(bag, x + (y % 2) * 2, y, 2, 2, Color("b8803c"))
	PixelPaint.rect(bag, 2, 9, 22, 2, Color("f0c880"))
	PixelPaint.rect(bag, 7, 3, 2, 7, Color("8a5a30"))
	PixelPaint.rect(bag, 17, 3, 2, 7, Color("8a5a30"))
	PixelPaint.rect(bag, 8, 2, 10, 2, Color("8a5a30"))
	PixelPaint.rect(bag, 5, 6, 17, 4, Color("d9534f"))
	PixelPaint.rect(bag, 5, 7, 17, 1, Color("f2c14e"))
	PixelTextures.outline(bag, SceneKit.INK)
	_long_shadow(img, PixelPaint.scaled(bag, 2), feet, -0.9, 0.12, shadow_c)
	_place(img, bag, feet, 2, Color(Color("7a3a5a"), 0.1), Color(Color("fff0a8"), 0.9))


## Gumamela bush framing a bottom corner.
static func _bush(img: Image, cx: int, cy: int, half: int, seed_value: int) -> void:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = seed_value
	for i: int in range(90):
		var p: Vector2i = Vector2i(cx + rng.randi_range(-half, half), cy - rng.randi_range(0, 26))
		@warning_ignore("integer_division")
		p.y += absi(p.x - cx) / 3
		PixelPaint.disc(img, p.x, p.y, rng.randi_range(3, 6), [Color("2e4a30"), Color("3f6a38"), Color("26382c")][rng.randi_range(0, 2)])
	for i: int in range(6):
		var f: Vector2i = Vector2i(cx + rng.randi_range(-half + 8, half - 8), cy - rng.randi_range(8, 24))
		for d: Vector2i in [Vector2i(-3, 0), Vector2i(3, 0), Vector2i(0, -3), Vector2i(0, 3)]:
			PixelPaint.disc(img, f.x + d.x, f.y + d.y, 2, Color("e0464a"))
		PixelPaint.disc(img, f.x, f.y, 1, Color("ffd860"))


## Additive warm haze, light shafts and dust motes from the low sun.
static func _intro_light() -> Image:
	var img: Image = _blank()
	PixelPaint.glow(img, GOLD_SUN.x, GOLD_SUN.y, 150, Color("c07830", 0.5), 0.6, 1.0, 10)
	for s: Vector2i in [Vector2i(-250, 40), Vector2i(-170, 18), Vector2i(-70, 30), Vector2i(60, 20)]:
		PixelPaint.poly(img, PackedVector2Array([Vector2(GOLD_SUN), Vector2(GOLD_SUN.x + s.x, 360), Vector2(GOLD_SUN.x + s.x + s.y, 360)]), Color("ffb050", 0.07))
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 6
	for i: int in range(50):
		PixelPaint.px(img, rng.randi_range(0, SIZE.x - 1), rng.randi_range(120, 340), Color("ffe0a0", rng.randf_range(0.3, 0.8)))
	return img


# ================================================================== CHAMPION: Christmas morning, the rival is hailed


## The intro street in the morning, with the winning kid in the middle and the other two cheering.
static func _champion(id: StringName) -> Array[Dictionary]:
	return [
		_layer("sky", [_intro_sky()], 0.0),
		_layer("far", [_intro_far()], 0.0),
		_layer("street", [_intro_street()], 0.0),
		_layer("flags", [_intro_flags(0), _intro_flags(1)], 0.0, 2.5),
		_layer("kids", [_hailed(id, 0), _hailed(id, 1)], 0.0, 2.0),
		_layer("light", [_intro_light()], 0.0, 0.0, &"", true),
	]


## A rival as the Pogs screens draw them: the picture goes with the name.
static func _rival_look(id: StringName) -> CharacterLook:
	var look: CharacterLook = PixelSprites.preset_look(id)
	look.sheet_path = CastSheets.path_for_name(NamePool.rival_name(id))
	return look


static func _hailed(id: StringName, frame: int) -> Image:
	var img: Image = _blank()
	var shade: Color = Color(Color("3a1c48"), 0.08)
	var rimc: Color = Color(Color("fff0b0"), 0.85)
	var x: int = 180
	for other: StringName in NamePool.RIVAL_IDS:
		if other != id:
			_place(img, _happy(_rival_look(other), frame), Vector2i(x, 262), 3, shade, rimc, x > 328)
			x = 476
	_place(img, _happy(_rival_look(id), frame), Vector2i(328, 272 - frame * 4), 5, shade, rimc)
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 25 + frame
	for i: int in range(140):  # confetti
		var c: Color = [Color("d9534f"), Color("4f8fe0"), Color("4caf6a"), Color("f2c14e")][i % 4]
		PixelPaint.rect(img, rng.randi_range(100, 556), rng.randi_range(40, 250), 3, 3, c)
	return img


# ================================================================== ENDING: fiesta night

const TABLE_Y: int = 252  # far edge of the long table


static func _ending() -> Array[Dictionary]:
	var fireworks: Array[Image] = []
	for f: int in range(8):
		fireworks.append(_fireworks(f))
	return [
		_layer("sky", [_night_sky()], 0.0),
		_layer("fireworks", fireworks, 0.1, 7.0),
		_layer("town", [_night_town()], 0.5),
		_layer("lights", [_string_lights(0), _string_lights(1)], 0.8, 2.0),
		_layer("friends", [_friends(0), _friends(1)], 1.0, 1.6),
		_layer("table", [_table()], 1.0),
		_layer("warmth", [_warmth()], 0.0, 0.0, &"", true),
	]


static func _night_sky() -> Image:
	var img: Image = _blank()
	PixelPaint.vgrad(img, Rect2i(0, 0, SIZE.x, 220), [Color("0b0a22"), Color("17123c"), Color("2c1c58"), Color("54286a"), Color("8a3a6e")], 22)
	img.fill_rect(Rect2i(0, 220, SIZE.x, SIZE.y - 220), Color("1c1030"))
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 13
	for i: int in range(150):
		var p: Vector2i = Vector2i(rng.randi_range(0, SIZE.x - 1), rng.randi_range(0, 150))
		PixelPaint.px(img, p.x, p.y, Color(1, 0.96, 0.85, rng.randf_range(0.25, 1.0) * (1.0 - p.y / 170.0)))
	PixelPaint.glow(img, 70, 52, 52, Color("b0b8ff"), 0.45, 1.0, 8)
	PixelPaint.disc(img, 70, 52, 15, Color("fff4cc"))
	PixelPaint.disc(img, 65, 48, 3, Color("e8d8a8"))
	PixelPaint.disc(img, 76, 57, 4, Color("e8d8a8"))
	PixelPaint.disc(img, 74, 46, 1, Color("e8d8a8"))
	return img


## One animation frame: five bursts, each at its own point of the rocket / grow / fade cycle.
static func _fireworks(frame: int) -> Image:
	var img: Image = _blank()
	# x, y, radius, color, phase
	var bursts: Array = [[178, 66, 46, Color("ff6a6a"), 0], [330, 40, 34, Color("ffd860"), 3], [464, 78, 52, Color("6ae0d0"), 5],
		[578, 40, 32, Color("ff9ae0"), 2], [262, 112, 24, Color("9ac0ff"), 6]]
	for b: Array in bursts:
		var t: int = (frame + int(b[4])) % 8
		var c: Color = b[3]
		var x: int = b[0]
		var y: int = b[1]
		if t == 0:  # rocket going up
			PixelPaint.rect(img, x, y + 24, 2, 3, Color("fff4c0"))
			PixelPaint.line(img, Vector2i(x, y + 28), Vector2i(x, y + 54), Color("ffb060", 0.5))
			continue
		var r: float = float(b[2]) * [0.0, 0.35, 0.65, 0.85, 0.97, 1.05, 1.1, 1.14][t]
		var a: float = [0.0, 1.0, 1.0, 1.0, 0.9, 0.7, 0.45, 0.22][t]
		var drop: float = maxf(t - 3, 0) * 2.5
		if t <= 4:
			PixelPaint.glow(img, x, y, int(b[2]), Color(c, 0.5), 0.55 * a, 1.0, 6)
		if t == 1:
			PixelPaint.disc(img, x, y, 4, Color("fffbe8"))
		for ray: int in range(18):
			var ang: float = ray / 18.0 * TAU + float(b[4])
			var reach: float = r * (1.0 if ray % 2 == 0 else 0.68)
			for k: int in range(5):
				if t >= 6 and (ray + k + frame) % 2 == 0:
					continue
				var f: float = 1.0 - k * 0.11
				var p: Vector2 = Vector2(x, y) + Vector2.from_angle(ang) * reach * f
				p.y += drop * f * f
				var col: Color = Color(c.lightened(0.55) if k == 0 else c, a * (1.0 - k * 0.18))
				var s: int = 3 if k == 0 else 2
				PixelPaint.rect(img, int(p.x), int(p.y), s, s, col)
	return img


## The neighborhood at night: dark houses with lit windows and neighbors celebrating behind the table.
static func _night_town() -> Image:
	var img: Image = _blank()
	var night: Color = Color(Color("1c1240"), 0.62)
	var rimc: Color = Color(Color("8a6ac0"), 0.8)
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 27
	for x: int in [16, 150, 330, 470, 636]:
		var pm: Image = SceneKit.palm(rng.randi_range(70, 100), rng.randi_range(-16, 16), Color("1a1038"), Color("6a4a90"), x)
		@warning_ignore("integer_division")
		PixelPaint.stamp(img, pm, Vector2i(x - pm.get_width() / 2, 224 - pm.get_height()))
	var base: int = 236
	var houses: Array = [[-10, 90, 62, 1, 0, 41], [96, 76, 50, 2, 4, 6], [186, 94, 70, 4, 3, 19], [296, 80, 54, 0, 1, 33],
		[390, 88, 66, 3, 2, 2], [492, 74, 50, 5, 0, 12], [580, 90, 64, 6, 5, 8]]
	for h: Array in houses:
		var pic: Image = SceneKit.house(h[1], h[2], {"wall": SceneKit.WALLS[h[3]], "roof": SceneKit.ROOFS[h[4]], "seed": h[5],
			"lit": true, "tank": int(h[5]) % 2 == 0, "antenna": int(h[5]) % 3 == 0, "grade": night, "rim": rimc})
		PixelPaint.stamp(img, pic, Vector2i(int(h[0]) - 8, base - pic.get_height() + 2))
	PixelPaint.vgrad(img, Rect2i(0, base + 2, SIZE.x, SIZE.y - base - 2), [Color("4a2c4c"), Color("3a2040"), Color("231430")], 10)
	PixelPaint.speckle(img, Rect2i(0, base + 4, SIZE.x, SIZE.y - base - 4), Color("160c24", 0.6), 700, 5)
	for lx: int in [110, 330, 550]:
		PixelPaint.glow(img, lx, base + 18, 110, Color("ffb050"), 0.45, 0.28, 8)
	_crowd(img)
	return img


static func _crowd(img: Image) -> void:
	var shade: Color = Color(Color("2a1848"), 0.35)
	var rimc: Color = Color(Color("ffc070"), 0.85)
	var looks: Array[CharacterLook] = [
		PixelSprites.preset_look(&"crowd_0"),
		PixelSprites.preset_look(&"crowd_1"),
		PixelSprites.preset_look(&"crowd_2"),
		PixelSprites.preset_look(&"crowd_3"),
	]
	# x, feet y, look
	var spots: Array[Vector3i] = [Vector3i(30, 264, 0), Vector3i(66, 272, 1), Vector3i(124, 262, 2), Vector3i(536, 264, 3),
		Vector3i(580, 274, 0), Vector3i(620, 262, 2), Vector3i(44, 304, 3), Vector3i(610, 308, 1)]
	for i: int in range(spots.size()):
		var s: Vector3i = spots[i]
		var spr: Image = waving(looks[s.z], i % 2) if i % 3 == 0 else PixelPaint.character(looks[s.z])
		_place(img, spr, Vector2i(s.x, s.y), 2, shade, rimc, i > 2)


## Banderitas and bulbs strung over the party. The two frames swap which bulbs burn brightest.
static func _string_lights(frame: int) -> Image:
	var img: Image = _blank()
	var pole: Color = Color("140c24")
	for x: int in [14, 642]:
		PixelPaint.rect(img, x - 2, 96, 4, 180, pole)
		PixelPaint.rect(img, x - 2, 96, 1, 180, Color("6a4a60"))
	var shade: Color = Color(Color("2a1448"), 0.2)
	SceneKit.banderitas(img, Vector2i(14, 100), Vector2i(328, 118), 30, 21, 9, Color("2a1c30"), shade)
	SceneKit.banderitas(img, Vector2i(328, 118), Vector2i(642, 100), 30, 22, 9, Color("2a1c30"), shade)
	var strands: Array = [[Vector2i(14, 132), Vector2i(224, 138), 28], [Vector2i(224, 138), Vector2i(432, 138), 24],
		[Vector2i(432, 138), Vector2i(642, 132), 28]]
	var k: int = 0
	for s: Array in strands:
		var pts: Array[Vector2i] = PixelPaint.sag(img, s[0], s[1], s[2], Color("1a1020"), 1)
		for i: int in range(8, pts.size() - 4, 17):
			var p: Vector2i = pts[i] + Vector2i(0, 4)
			var c: Color = [Color("ffd060"), Color("ff8a6a"), Color("ffe8a0"), Color("7ae0d0")][k % 4]
			var hot: bool = (k + frame) % 2 == 0
			PixelPaint.glow(img, p.x, p.y, 13 if hot else 9, Color(c, 0.75), 0.8 if hot else 0.55, 1.0, 5)
			PixelPaint.rect(img, p.x - 1, p.y - 4, 3, 2, Color("3a2a30"))
			PixelPaint.disc(img, p.x, p.y, 2, c.lightened(0.45) if hot else c)
			PixelPaint.px(img, p.x, p.y, Color.WHITE)
			k += 1
	return img


## Happy closed eyes and an open grin over a front-facing kid sprite. cheer -1 = arms down, 0/1 = arm raised.
static func _happy(look: CharacterLook, cheer: int) -> Image:
	var base: Image = PixelPaint.character(look) if cheer < 0 else waving(look, cheer)
	var img: Image = base.duplicate() as Image
	var ox: int = 0 if cheer < 0 else 4
	var is_cast: bool = (base.get_width() - ox * 2) <= CastSheets.FW
	if is_cast:
		var eye_y: int = 9 if look.is_adult else 12
		var eye_col: Color = Color("2a1a14")
		var skin: Color = img.get_pixel(9 + ox, eye_y)
		if skin.a < 0.5:
			skin = look.skin
		for ex: int in [7, 11]:
			PixelPaint.rect(img, ex + ox, eye_y, 1, 2, skin)
			PixelPaint.px(img, ex + ox, eye_y, eye_col)
			PixelPaint.px(img, ex + ox - 1, eye_y + 1, eye_col)
			PixelPaint.px(img, ex + ox + 1, eye_y + 1, eye_col)
		# Bright B1 grin (matches Bparts.MOUTH['grin'])
		PixelPaint.px(img, 7 + ox, eye_y + 3, Color("9a4a3c"))
		PixelPaint.rect(img, 8 + ox, eye_y + 3, 3, 1, Color("fff8ec"))
		PixelPaint.px(img, 11 + ox, eye_y + 3, Color("9a4a3c"))
		return img
	var eye: int = 8
	for x: int in [5, 10]:
		PixelPaint.rect(img, x + ox, eye, 1, 2, look.skin)
		PixelPaint.px(img, x + ox, eye, SceneKit.INK)
		PixelPaint.px(img, x + ox - 1, eye + 1, SceneKit.INK)
		PixelPaint.px(img, x + ox + 1, eye + 1, SceneKit.INK)
	PixelPaint.rect(img, 6 + ox, eye + 3, 4, 1, Color("5a2020"))
	PixelPaint.rect(img, 7 + ox, eye + 4, 2, 1, Color("e07070"))
	return img


## You with Buboy, Tisoy and Ineng behind the table. Two frames: they bounce in turn.
static func _friends(frame: int) -> Image:
	var img: Image = _blank()
	var shade: Color = Color(Color("3a1c48"), 0.1)
	var rimc: Color = Color(Color("ffcf80"), 0.85)
	# id, center x, cheering
	var who: Array = [[&"buboy", 178, true], [&"player", 272, false], [&"ineng", 384, false], [&"tisoy", 478, true]]
	for i: int in range(who.size()):
		var w: Array = who[i]
		var spr: Image = _happy(PixelSprites.preset_look(w[0]), frame if w[2] else -1)
		var bob: int = 4 if (i + frame) % 2 == 0 else 0
		_place(img, spr, Vector2i(w[1], 272 + bob), 4, shade, rimc)
	return img


## The long table: cloth, fiesta food, softdrinks, and the finished pog album in the middle.
static func _table() -> Image:
	var img: Image = _blank()
	var y: int = TABLE_Y
	var x0: int = 84
	var x1: int = 572
	PixelPaint.rect(img, x0 - 10, y + 86, x1 - x0 + 20, 6, Color(0.05, 0.02, 0.1, 0.35))
	for lx: int in [x0 + 18, x1 - 24]:
		PixelPaint.rect(img, lx, y + 78, 7, 12, Color("5a3426"))
	PixelPaint.poly(img, PackedVector2Array([Vector2(x0 + 16, y), Vector2(x1 - 16, y), Vector2(x1, y + 40), Vector2(x0, y + 40)]), Color("fff0d0"))
	PixelPaint.rect(img, x0 + 16, y, x1 - x0 - 32, 2, Color("ffffff"))
	for x: int in range(x0, x1):
		var fold: int = (x - x0) % 28
		var c: Color = Color("c8433c") if fold < 20 else Color("a8323a")
		if fold < 4:
			c = Color("e05a4a")
		var drop: int = 38 + (3 if fold > 4 and fold < 24 else 0)
		PixelPaint.rect(img, x, y + 40, 1, drop, c)
		PixelPaint.rect(img, x, y + 40 + drop - 6, 1, 2, Color("f2c14e"))
		PixelPaint.rect(img, x, y + 40 + drop, 1, 1, SceneKit.INK)
	PixelPaint.rect(img, x0, y + 40, x1 - x0, 2, Color("fff8e8"))
	for x: int in range(x0 + 12, x1 - 12, 16):
		PixelPaint.rect(img, x, y + 54, 4, 4, Color("fff0d0", 0.8))

	_plate(img, 128, y + 26, &"pancit")
	_bottle(img, 166, y + 18, Color("e07a30"))
	_plate(img, 214, y + 16, &"lumpia")
	_cup(img, 244, y + 32)
	_album(img, 328, y + 4)
	_cup(img, 414, y + 32)
	_plate(img, 440, y + 17, &"spaghetti")
	_bottle(img, 478, y + 18, Color("7a2a30"))
	_cake(img, 526, y + 27)
	_plate(img, 192, y + 34, &"saging")
	_plate(img, 468, y + 34, &"mangga")
	for p: Array in [[258, y + 35, Color("4f8fe0")], [271, y + 30, Color("f2c14e")], [393, y + 36, Color("4caf6a")]]:
		_pog(img, p[0], p[1], p[2])
	return img


static func _pog(img: Image, x: int, y: int, c: Color) -> void:
	PixelPaint.ellipse(img, x, y, 4, 3, SceneKit.INK)
	PixelPaint.ellipse(img, x, y, 3, 2, c)
	PixelPaint.px(img, x - 1, y - 1, c.lightened(0.6))
	PixelPaint.px(img, x, y, c.lightened(0.55))


static func _plate(img: Image, x: int, y: int, food: StringName) -> void:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = x
	PixelPaint.ellipse(img, x + 1, y + 3, 22, 8, Color("c8a890", 0.6))
	PixelPaint.ellipse(img, x, y, 22, 8, Color("8a9ac0"))
	PixelPaint.ellipse(img, x, y - 1, 20, 7, Color("f4f6ff"))
	match food:
		&"pancit", &"spaghetti":
			var noodle: Color = Color("e8b848") if food == &"pancit" else Color("e8662c")
			PixelPaint.ellipse(img, x, y - 5, 15, 7, noodle.darkened(0.15))
			PixelPaint.ellipse(img, x - 1, y - 7, 11, 5, noodle)
			for i: int in range(30):
				var p: Vector2i = Vector2i(x + rng.randi_range(-12, 10), y - rng.randi_range(1, 11))
				PixelPaint.rect(img, p.x, p.y, 3, 1, noodle.lightened(0.35))
			for i: int in range(8):
				PixelPaint.rect(img, x + rng.randi_range(-9, 8), y - rng.randi_range(3, 10), 2, 2, [Color("4caf6a"), Color("d9534f"), Color("f4f0d0")][i % 3])
		&"lumpia":
			for row: int in range(2):
				for k: int in range(4 - row):
					var lx: int = x - 15 + k * 8 + row * 4
					var ly: int = y - 4 - row * 4
					PixelPaint.rect(img, lx, ly, 7, 5, Color("8a4a20"))
					PixelPaint.rect(img, lx + 1, ly + 1, 5, 3, Color("e09840"))
					PixelPaint.rect(img, lx + 1, ly + 1, 5, 1, Color("ffc870"))
		&"saging":
			for k: int in range(4):
				PixelPaint.sag(img, Vector2i(x - 13 + k * 3, y - 10 + k), Vector2i(x + 8 + k * 2, y - 6 + k), 6, Color("f2d040"), 3)
			PixelPaint.rect(img, x - 14, y - 11, 3, 3, Color("6a5a20"))
		_:
			for p: Vector2i in [Vector2i(-9, -4), Vector2i(2, -5), Vector2i(10, -2), Vector2i(-2, -10)]:
				PixelPaint.ellipse(img, x + p.x, y + p.y, 7, 5, Color("e8902c"))
				PixelPaint.ellipse(img, x + p.x - 1, y + p.y - 1, 5, 3, Color("ffc840"))
				PixelPaint.rect(img, x + p.x - 3, y + p.y - 3, 2, 1, Color("fff0a0"))


static func _bottle(img: Image, x: int, y: int, c: Color) -> void:
	PixelPaint.ellipse(img, x, y + 12, 8, 3, Color("a08878", 0.6))
	PixelPaint.rect(img, x - 6, y - 16, 12, 28, SceneKit.INK)
	PixelPaint.rect(img, x - 5, y - 15, 10, 26, c)
	PixelPaint.rect(img, x - 3, y - 24, 6, 9, SceneKit.INK)
	PixelPaint.rect(img, x - 2, y - 23, 4, 8, c)
	PixelPaint.rect(img, x - 3, y - 27, 6, 3, Color("d9534f"))
	PixelPaint.rect(img, x - 5, y - 8, 10, 8, Color("fff0d0"))
	PixelPaint.rect(img, x - 3, y - 5, 6, 2, Color("d9534f"))
	PixelPaint.rect(img, x - 4, y - 14, 2, 5, Color(1, 1, 1, 0.55))
	PixelPaint.rect(img, x - 4, y + 2, 2, 8, Color(1, 1, 1, 0.45))


static func _cup(img: Image, x: int, y: int) -> void:
	PixelPaint.rect(img, x - 5, y - 11, 11, 13, SceneKit.INK)
	PixelPaint.rect(img, x - 4, y - 10, 9, 11, Color("e05a4a"))
	PixelPaint.rect(img, x - 4, y - 10, 9, 2, Color("fff0d0"))
	PixelPaint.rect(img, x - 3, y - 7, 2, 7, Color(1, 1, 1, 0.4))


static func _cake(img: Image, x: int, y: int) -> void:
	PixelPaint.ellipse(img, x, y + 4, 24, 8, Color("8a9ac0"))
	PixelPaint.rect(img, x - 17, y - 13, 34, 17, SceneKit.INK)
	PixelPaint.rect(img, x - 16, y - 12, 32, 15, Color("f4a8c0"))
	PixelPaint.rect(img, x - 16, y - 3, 32, 3, Color("fff4e8"))
	PixelPaint.rect(img, x - 16, y - 14, 32, 4, Color("fff8f0"))
	for k: int in range(x - 15, x + 16, 6):
		PixelPaint.rect(img, k, y - 10, 3, 3, Color("fff8f0"))
	for k: int in [-9, 0, 9]:
		PixelPaint.rect(img, x + k, y - 22, 2, 9, Color("4f8fe0"))
		PixelPaint.rect(img, x + k, y - 26, 2, 4, Color("ffd040"))
		PixelPaint.glow(img, x + k + 1, y - 25, 7, Color("ffc050", 0.8), 0.8, 1.0, 4)


## The open album: two pages with all thirty pogs in place (3 rows of 5 on each), sparkling.
static func _album(img: Image, cx: int, y: int) -> void:
	PixelPaint.glow(img, cx, y + 18, 80, Color("ffe080"), 0.7, 0.55, 8)
	PixelPaint.poly(img, PackedVector2Array([Vector2(cx - 52, y - 1), Vector2(cx + 52, y - 1), Vector2(cx + 62, y + 36), Vector2(cx - 62, y + 36)]), SceneKit.INK)
	PixelPaint.poly(img, PackedVector2Array([Vector2(cx - 50, y + 1), Vector2(cx + 50, y + 1), Vector2(cx + 59, y + 34), Vector2(cx - 59, y + 34)]), Color("2f5a9a"))
	PixelPaint.poly(img, PackedVector2Array([Vector2(cx - 48, y + 2), Vector2(cx - 1, y + 3), Vector2(cx - 1, y + 31), Vector2(cx - 54, y + 31)]), Color("fff8e4"))
	PixelPaint.poly(img, PackedVector2Array([Vector2(cx + 1, y + 3), Vector2(cx + 48, y + 2), Vector2(cx + 54, y + 31), Vector2(cx + 1, y + 31)]), Color("fff0d4"))
	PixelPaint.rect(img, cx - 1, y + 2, 2, 31, Color("c8a878"))
	var cols: Array[Color] = [Color("d9534f"), Color("4f8fe0"), Color("4caf6a"), Color("f08a4b"), Color("3aa6a0"), Color("e8809a"), Color("f2c14e")]
	var n: int = 0
	for page: int in [-1, 1]:
		for row: int in range(3):
			for col: int in range(5):
				_pog(img, cx + page * (8 + col * 9 + row), y + 8 + row * 9, cols[(n * 3 + row) % cols.size()])
				n += 1
	for s: Vector2i in [Vector2i(-56, -2), Vector2i(60, 8), Vector2i(0, -8)]:
		var p: Vector2i = Vector2i(cx, y) + s
		for d: int in range(-4, 5):
			PixelPaint.px(img, p.x + d, p.y, Color("fff8c0", 1.0 - absi(d) * 0.18))
			PixelPaint.px(img, p.x, p.y + d, Color("fff8c0", 1.0 - absi(d) * 0.18))


## Additive lamp warmth over the table, plus drifting embers.
static func _warmth() -> Image:
	var img: Image = _blank()
	PixelPaint.glow(img, 328, 270, 260, Color("b06820", 0.35), 0.7, 0.5, 10)
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 2
	for i: int in range(40):
		PixelPaint.px(img, rng.randi_range(40, 600), rng.randi_range(150, 330), Color("ffd890", rng.randf_range(0.3, 0.9)))
	return img
