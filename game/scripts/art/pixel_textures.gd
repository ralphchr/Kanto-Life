class_name PixelTextures
extends RefCounted
## Code-generated neighborhood pixel textures (16 px = 1 m, shared limited palette).
## Adapted from Laro, Pogs! with Kanto Life material helpers.

const TILE: int = 16

const INK: Color = Color("1a1020")
const CHALK: Color = Color("f4ecd8")
const CREAM: Color = Color("f2e2b8")
const CONCRETE: Color = Color("9c9288")
const PAVEMENT: Color = Color("bcae9a")
const BLOCK: Color = Color("a9a49a")
const SOIL: Color = Color("857058")
const LEAF: Color = Color("4e8a3c")
const WOOD: Color = Color("8a5a34")
const RUST: Color = Color("a8542c")
const ZINC: Color = Color("a8b4bc")
const IRON: Color = Color("4a4450")
const RED: Color = Color("c23a2e")
const YELLOW: Color = Color("f0b838")
const BLUE: Color = Color("2f5a9a")
const PINK: Color = Color("e8809a")
const GREEN: Color = Color("3f8a62")


static func make_material(tex: Texture2D, uv_scale: Vector3 = Vector3.ONE) -> StandardMaterial3D:
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.albedo_texture = tex
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	mat.uv1_scale = uv_scale
	return mat


static func road() -> ImageTexture:
	return _finish(_road())


static func sidewalk() -> ImageTexture:
	var image: Image = _speckled(PAVEMENT, 0.04, 21)
	_rect(image, Rect2i(0, 0, TILE, 1), PAVEMENT.darkened(0.2))
	_rect(image, Rect2i(0, 0, 1, TILE), PAVEMENT.darkened(0.2))
	return _finish(image)


static func grass() -> ImageTexture:
	var image: Image = _speckled(LEAF, 0.08, 41)
	var rng: RandomNumberGenerator = _rng(42)
	for _blade: int in range(14):
		var at: Vector2i = Vector2i(rng.randi_range(0, 15), rng.randi_range(1, 15))
		image.set_pixelv(at, LEAF.lightened(0.25))
		image.set_pixelv(at + Vector2i(0, -1), LEAF.lightened(0.15))
	_scatter(image, SOIL, 4, 43)
	return _finish(image)


static func hollow_block() -> ImageTexture:
	var image: Image = _speckled(BLOCK, 0.05, 51)
	var mortar: Color = BLOCK.darkened(0.28)
	for y: int in range(TILE):
		var row: int = y / 4
		for x: int in range(TILE):
			if y % 4 == 3 or (x + row * 4) % 8 == 0:
				image.set_pixel(x, y, mortar)
			elif y % 4 == 0:
				image.set_pixel(x, y, BLOCK.lightened(0.1))
	return _finish(image)


static func painted_wall(paint: Color) -> ImageTexture:
	var image: Image = _speckled(paint, 0.025, 61)
	var rng: RandomNumberGenerator = _rng(62)
	for _chip: int in range(3):
		var at: Vector2i = Vector2i(rng.randi_range(0, 13), rng.randi_range(0, 14))
		_rect(image, Rect2i(at, Vector2i(rng.randi_range(1, 2), 1)), BLOCK)
	return _finish(image)


static func yero_rusty() -> ImageTexture:
	var image: Image = _yero(ZINC.darkened(0.15))
	var rng: RandomNumberGenerator = _rng(71)
	for x: int in range(TILE):
		var start: int = rng.randi_range(0, TILE - 1)
		for step: int in range(rng.randi_range(2, 11)):
			var y: int = (start + step) % TILE
			image.set_pixel(x, y, image.get_pixel(x, y).lerp(RUST, rng.randf_range(0.35, 0.7)))
	return _finish(image)


static func yero_fresh() -> ImageTexture:
	return _finish(_yero(ZINC))


static func wood_planks() -> ImageTexture:
	var image: Image = _speckled(WOOD, 0.05, 81)
	var rng: RandomNumberGenerator = _rng(82)
	for plank: int in range(4):
		var top: int = plank * 4
		_rect(image, Rect2i(0, top, TILE, 1), WOOD.lightened(0.15))
		_rect(image, Rect2i(0, top + 3, TILE, 1), WOOD.darkened(0.35))
		_rect(image, Rect2i(rng.randi_range(1, 8), top + rng.randi_range(1, 2), rng.randi_range(3, 6), 1), WOOD.darkened(0.18))
		image.set_pixel((plank * 7 + 2) % TILE, top + 1, IRON)
	return _finish(image)


static func capiz_window() -> ImageTexture:
	var image: Image = _blank(TILE, TILE)
	var rng: RandomNumberGenerator = _rng(91)
	var shells: Array[Color] = [CREAM, CREAM.lightened(0.3), Color("e8d8c8"), Color("d8e0c8")]
	for row: int in range(4):
		for column: int in range(4):
			_rect(image, Rect2i(column * 4, row * 4, 4, 4), shells[rng.randi_range(0, 3)])
			image.set_pixel(column * 4 + 1, row * 4 + 1, Color.WHITE)
	for y: int in range(TILE):
		for x: int in range(TILE):
			if x % 4 == 0 or y % 4 == 0 or x == 15 or y == 15:
				image.set_pixel(x, y, WOOD.darkened(0.2))
	return _finish(image)


static func outline(image: Image, color: Color) -> void:
	var source: Image = image.duplicate() as Image
	var bounds: Rect2i = Rect2i(Vector2i.ZERO, source.get_size())
	for y: int in range(bounds.size.y):
		for x: int in range(bounds.size.x):
			if source.get_pixel(x, y).a > 0.0:
				continue
			for step: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
				var next: Vector2i = Vector2i(x, y) + step
				if bounds.has_point(next) and source.get_pixelv(next).a > 0.0:
					image.set_pixel(x, y, color)
					break


static func _road() -> Image:
	var image: Image = _speckled(CONCRETE, 0.04, 11)
	_rect(image, Rect2i(0, 0, TILE, 1), CONCRETE.darkened(0.12))
	return image


static func _yero(base: Color) -> Image:
	var image: Image = _blank(TILE, TILE)
	var ridges: Array[Color] = [base.lightened(0.25), base, base.darkened(0.28), base]
	for x: int in range(TILE):
		_rect(image, Rect2i(x, 0, 1, TILE), ridges[x % 4])
	_rect(image, Rect2i(0, 15, TILE, 1), base.darkened(0.4))
	for x: int in range(0, TILE, 8):
		image.set_pixel(x, 13, IRON)
	return image


static func _blank(width: int, height: int) -> Image:
	return Image.create(width, height, false, Image.FORMAT_RGBA8)


static func _speckled(base: Color, spread: float, seed_value: int, width: int = TILE, height: int = TILE) -> Image:
	var image: Image = _blank(width, height)
	var rng: RandomNumberGenerator = _rng(seed_value)
	var tones: Array[Color] = [base, base, base.lightened(spread), base.darkened(spread)]
	for y: int in range(height):
		for x: int in range(width):
			image.set_pixel(x, y, tones[rng.randi_range(0, 3)])
	return image


static func _scatter(image: Image, color: Color, count: int, seed_value: int) -> void:
	var rng: RandomNumberGenerator = _rng(seed_value)
	for _pebble: int in range(count):
		image.set_pixel(rng.randi_range(0, image.get_width() - 1), rng.randi_range(0, image.get_height() - 1), color)


static func _rng(seed_value: int) -> RandomNumberGenerator:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = seed_value
	return rng


static func _rect(image: Image, rect: Rect2i, color: Color) -> void:
	image.fill_rect(rect, color)


static func _finish(image: Image) -> ImageTexture:
	return ImageTexture.create_from_image(image)
