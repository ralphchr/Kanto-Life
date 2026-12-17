class_name XmasArt
extends RefCounted
## Code-drawn Christmas art (see docs/assets/christmas.md): the palette, the parol star mesh,
## dithered glow halos and the small pixel sprites (wreath, garland, banner, window tree).
## Everything is made from code at start-up; nothing is loaded from a file.

const MIDNIGHT: Color = Color("0b1233")
const NIGHT_BLUE: Color = Color("16224f")
const GOLD: Color = Color("ffc857")
const DEEP_GOLD: Color = Color("c98a1b")
const RED: Color = Color("d62839")
const DEEP_RED: Color = Color("8e1b2b")
const GREEN: Color = Color("1f6b45")
const DARK_GREEN: Color = Color("134a30")
const CREAM: Color = Color("fff1d6")
const BULB_WHITE: Color = Color("ffe2a0")
const BULB_GREEN: Color = Color("3fbf6e")
const VIOLET: Color = Color("6b63d6")
const INK: Color = Color("2b1d14")

const CLEAR: Color = Color(0.0, 0.0, 0.0, 0.0)

static var _stars: Dictionary = {}


## A 5-point parol: a flat 3D star made of 20 triangles that alternate light and dark, like capiz
## panels. Radius 1, tips on the x/y plane, the front tip points up. Tint it with the material.
## `depth` is how thick the star is (half-height of the two points on the z axis); a thicker star
## still reads as a star when it spins edge-on.
static func parol_mesh(depth: float = 0.3) -> ArrayMesh:
	if _stars.has(depth):
		return _stars[depth]
	var ring: Array[Vector3] = []
	for k: int in range(10):
		var angle: float = deg_to_rad(90.0 + 36.0 * k)
		var radius: float = 1.0 if k % 2 == 0 else 0.46
		ring.append(Vector3(cos(angle) * radius, sin(angle) * radius, 0.0))
	var tool: SurfaceTool = SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k: int in range(10):
		var light: Color = Color(1.0, 1.0, 1.0) if k % 2 == 0 else Color(0.66, 0.66, 0.74)
		var a: Vector3 = ring[k]
		var b: Vector3 = ring[(k + 1) % 10]
		for side: float in [1.0, -1.0]:
			var apex: Vector3 = Vector3(0.0, 0.0, depth * side)
			var shade: Color = light if side > 0.0 else light.darkened(0.12)
			var first: Vector3 = a if side > 0.0 else b
			var second: Vector3 = b if side > 0.0 else a
			for corner: Vector3 in [apex, first, second]:
				tool.set_color(shade)
				tool.add_vertex(corner)
	tool.generate_normals()
	_stars[depth] = tool.commit()
	return _stars[depth]


## A soft round glow, dithered so it stays in the pixel-art look. White-ish core, color at the rim.
static func halo(color: Color, size: int = 48) -> ImageTexture:
	var image: Image = _blank(size, size)
	@warning_ignore("integer_division")
	PixelPaint.glow(image, size / 2, size / 2, size / 2 - 1, Color(color.r, color.g, color.b, 1.0), 1.0, 1.0, 5)
	return ImageTexture.create_from_image(image)


## Three tassel strings that hang under a parol (16 x 22).
static func parol_tail(color: Color) -> ImageTexture:
	var image: Image = _blank(16, 22)
	var strings: Array[Vector2i] = [Vector2i(8, 17), Vector2i(4, 11), Vector2i(12, 11)]
	for end: Vector2i in strings:
		for y: int in range(0, end.y):
			PixelPaint.px(image, end.x, y, DEEP_GOLD)
		PixelPaint.px(image, end.x, end.y, GOLD)
		PixelPaint.rect(image, end.x - 1, end.y + 1, 3, 2, color)
		PixelPaint.px(image, end.x, end.y + 3, color.lightened(0.3))
	return ImageTexture.create_from_image(image)


## A small holly wreath with a red bow and berries (16 x 16).
static func wreath() -> ImageTexture:
	var image: Image = _blank(16, 16)
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 1225
	for y: int in range(16):
		for x: int in range(16):
			var d: float = Vector2(x - 7.5, y - 7.5).length()
			if d >= 3.6 and d <= 7.4:
				var leaf: Color = GREEN if rng.randf() < 0.6 else (BULB_GREEN.darkened(0.25) if rng.randf() < 0.5 else DARK_GREEN)
				PixelPaint.px(image, x, y, leaf)
	for berry: Vector2i in [Vector2i(3, 4), Vector2i(12, 5), Vector2i(2, 9), Vector2i(13, 10), Vector2i(8, 1), Vector2i(5, 12)]:
		PixelPaint.px(image, berry.x, berry.y, RED)
	PixelPaint.rect(image, 5, 12, 6, 3, DEEP_RED)
	PixelPaint.rect(image, 6, 12, 4, 2, RED)
	PixelPaint.rect(image, 7, 13, 2, 3, DEEP_RED)
	PixelPaint.px(image, 7, 12, GOLD)
	PixelPaint.px(image, 8, 12, GOLD)
	return ImageTexture.create_from_image(image)


## A small lit Christmas tree seen through a window: dark green shape, colored lights (16 x 24).
static func window_tree() -> ImageTexture:
	var image: Image = _blank(16, 24)
	# Four tiers, each wider than the one above: (top row, tier height, half width at the bottom).
	var tiers: Array[Vector3i] = [Vector3i(2, 5, 3), Vector3i(6, 6, 5), Vector3i(11, 6, 6), Vector3i(16, 6, 7)]
	for tier: Vector3i in tiers:
		for row: int in range(tier.y):
			var half: int = 1 + int(float(tier.z - 1) * float(row) / float(tier.y - 1))
			PixelPaint.rect(image, 8 - half, tier.x + row, half * 2, 1, DARK_GREEN)
	PixelPaint.rect(image, 7, 22, 2, 2, DEEP_GOLD)
	PixelPaint.rect(image, 7, 0, 2, 2, GOLD)
	var lights: Array[Vector3i] = [Vector3i(7, 5, 0), Vector3i(5, 9, 1), Vector3i(10, 10, 2), Vector3i(4, 14, 3), Vector3i(8, 13, 0),
		Vector3i(11, 17, 1), Vector3i(6, 19, 2), Vector3i(9, 21, 3)]
	var colors: Array[Color] = [RED, GOLD, BULB_WHITE, BULB_GREEN]
	for light: Vector3i in lights:
		PixelPaint.px(image, light.x, light.y, colors[light.z])
	return ImageTexture.create_from_image(image)


## A green garland that drapes along an edge, with berries and gold beads (32 x 8). Tiles sideways.
static func garland() -> ImageTexture:
	var image: Image = _blank(32, 8)
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 24
	for x: int in range(32):
		var depth: int = 4 + int(round(2.0 * sin(float(x) / 32.0 * TAU * 2.0)))
		for y: int in range(depth):
			var leaf: Color = GREEN if rng.randf() < 0.65 else DARK_GREEN
			if y == 0 and rng.randf() < 0.4:
				leaf = BULB_GREEN.darkened(0.3)
			PixelPaint.px(image, x, y, leaf)
		if x % 8 == 3:
			PixelPaint.px(image, x, depth - 1, RED)
			PixelPaint.px(image, x, depth, RED)
		elif x % 8 == 7:
			PixelPaint.px(image, x, depth - 1, GOLD)
	return ImageTexture.create_from_image(image)


## The "Merry Christmas" banner hung across the street (144 x 24): cream cloth, red trim, holly.
static func banner() -> ImageTexture:
	var image: Image = _blank(176, 24)
	PixelPaint.rect(image, 0, 0, 176, 24, DEEP_RED)
	PixelPaint.rect(image, 2, 2, 172, 20, RED)
	PixelPaint.rect(image, 4, 4, 168, 16, CREAM)
	for x: int in range(6, 170, 4):
		PixelPaint.px(image, x, 5, GOLD)
		PixelPaint.px(image, x, 18, GOLD)
	var text: String = "MERRY CHRISTMAS"
	@warning_ignore("integer_division")
	var left: int = (176 - PixelFont.width(text) * 2) / 2
	PixelFont.draw_scaled(image, text, Vector2i(left + 1, 8), DEEP_GOLD, 2)
	PixelFont.draw_scaled(image, text, Vector2i(left, 7), RED, 2)
	for side: int in [0, 1]:
		var x0: int = 8 if side == 0 else 160
		PixelPaint.rect(image, x0, 8, 8, 8, GREEN)
		PixelPaint.rect(image, x0 + 1, 9, 6, 6, DARK_GREEN)
		PixelPaint.px(image, x0 + 3, 11, RED)
		PixelPaint.px(image, x0 + 4, 12, RED)
		PixelPaint.px(image, x0 + 3, 12, GOLD)
	return ImageTexture.create_from_image(image)


static func _blank(width: int, height: int) -> Image:
	var image: Image = Image.create(width, height, false, Image.FORMAT_RGBA8)
	image.fill(CLEAR)
	return image
