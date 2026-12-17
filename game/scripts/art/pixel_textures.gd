class_name PixelTextures
extends RefCounted
## Code-generated neighborhood pixel textures (16 px = 1 m, shared limited palette).
## Adapted from Laro, Pogs! with Kanto Life material helpers.
## Mipmaps are generated so BlockKit's NEAREST_WITH_MIPMAPS materials stay crisp at a distance.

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
		@warning_ignore("integer_division")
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


## The same road with a crack running across it, so neighbouring tiles join up.
static func road_cracked() -> ImageTexture:
	var image: Image = _road()
	var rows: Array[int] = [8, 8, 9, 9, 9, 10, 9, 8, 7, 7, 6, 7, 7, 8, 8, 8]
	for x: int in range(TILE):
		image.set_pixel(x, rows[x], CONCRETE.darkened(0.28))
	return _finish(image)


## Packed dirt with pebbles.
static func dirt() -> ImageTexture:
	var image: Image = _speckled(SOIL, 0.07, 31)
	_scatter(image, SOIL.lightened(0.2), 7, 32)
	_scatter(image, SOIL.darkened(0.25), 7, 33)
	return _finish(image)


## Dense leaves for trees and bushes.
static func leaves() -> ImageTexture:
	var image: Image = _speckled(LEAF.darkened(0.15), 0.1, 111)
	var rng: RandomNumberGenerator = _rng(112)
	for _leaf: int in range(16):
		var at: Vector2i = Vector2i(rng.randi_range(0, 13), rng.randi_range(0, 14))
		_rect(image, Rect2i(at, Vector2i(3, 1)), LEAF.lightened(rng.randf_range(0.05, 0.3)))
		image.set_pixelv(at + Vector2i(1, 1), LEAF.darkened(0.35))
	return _finish(image)


## Open drain (kanal): a dark, damp concrete channel with a lip and a little moss. 16x16 tile.
static func drain() -> ImageTexture:
	var image: Image = _speckled(Color("3a3640"), 0.12, 131)
	_rect(image, Rect2i(0, 0, TILE, 2), CONCRETE.darkened(0.15))
	_rect(image, Rect2i(0, 2, TILE, 1), Color("1e1a22"))
	_scatter(image, LEAF.darkened(0.3), 5, 132)
	return _finish(image)


## Dashed centre line, transparent around it. 32x16 = 2 m, dash 1 m long.
static func road_dash() -> ImageTexture:
	var image: Image = _blank(32, TILE)
	_rect(image, Rect2i(2, 7, 14, 2), YELLOW)
	_rect(image, Rect2i(2, 7, 14, 1), YELLOW.lightened(0.25))
	return _finish(image)


## Iron window grille on a transparent background.
static func window_grille() -> ImageTexture:
	var image: Image = _blank(TILE, TILE)
	for x: int in range(1, TILE, 4):
		_rect(image, Rect2i(x, 0, 1, TILE), IRON)
	for y: int in [0, 8, 15]:
		_rect(image, Rect2i(0, y, TILE, 1), IRON)
	return _finish(image)


## What shows behind the sari-sari store grille: shelves of jars and hanging sachets. 32x16.
static func store_shelves() -> ImageTexture:
	var image: Image = _blank(32, TILE)
	image.fill(Color("3a2418"))
	var rng: RandomNumberGenerator = _rng(95)
	var goods: Array[Color] = [RED, YELLOW, BLUE, PINK, GREEN, CREAM]
	for x: int in range(1, 31, 2):
		_rect(image, Rect2i(x, 0, 1, rng.randi_range(2, 4)), goods[rng.randi_range(0, 5)])
	for shelf: int in [9, 15]:
		_rect(image, Rect2i(0, shelf, 32, 1), WOOD)
		for x: int in range(1, 29, 4):
			var color: Color = goods[rng.randi_range(0, 5)]
			var height: int = rng.randi_range(3, 4)
			_rect(image, Rect2i(x, shelf - height, 3, height), color)
			_rect(image, Rect2i(x, shelf - height, 3, 1), color.lightened(0.45))
	return _finish(image)


## A painted sign: border, background, a line of text at `scale`, and an optional small 1x line.
static func sign_plate(text: String, back: Color, ink: Color, border: Color, scale: int = 1, small: String = "") -> ImageTexture:
	var wide: int = PixelFont.width(text) * scale + 8
	var high: int = PixelFont.GLYPH_HEIGHT * scale + 6
	if small != "":
		wide = maxi(wide, PixelFont.width(small) + 8)
		high += PixelFont.GLYPH_HEIGHT + 2
	var image: Image = _blank(wide, high)
	image.fill(border)
	_rect(image, Rect2i(1, 1, wide - 2, high - 2), back)
	@warning_ignore("integer_division")
	var left: int = (wide - PixelFont.width(text) * scale) / 2
	PixelFont.draw_scaled(image, text, Vector2i(left, 3), ink, scale)
	if small != "":
		@warning_ignore("integer_division")
		var small_left: int = (wide - PixelFont.width(small)) / 2
		PixelFont.draw(image, small, Vector2i(small_left, 3 + PixelFont.GLYPH_HEIGHT * scale + 2), ink)
	return _finish(image)


## Striped store awning, vertical stripes 4 px wide; 16x16 tile.
static func awning_stripes(stripe: Color, cloth: Color) -> ImageTexture:
	var image: Image = _blank(TILE, TILE)
	for x: int in range(TILE):
		@warning_ignore("integer_division")
		_rect(image, Rect2i(x, 0, 1, TILE), stripe if (x / 4) % 2 == 0 else cloth)
	_rect(image, Rect2i(0, 15, TILE, 1), INK.lightened(0.2))
	return _finish(image)


static func _poster(paper: Color, border: Color) -> Image:
	var image: Image = _blank(32, 32)
	image.fill(border)
	_rect(image, Rect2i(1, 1, 30, 30), paper)
	return image


## Poster for an invented soft drink. 32x32.
static func soda_poster() -> ImageTexture:
	var image: Image = _poster(YELLOW, BLUE)
	PixelFont.draw_centered(image, "SINAG", 4, RED)
	PixelFont.draw_centered(image, "SODA", 11, BLUE)
	_rect(image, Rect2i(15, 18, 2, 3), GREEN.darkened(0.2))
	_rect(image, Rect2i(13, 21, 6, 8), GREEN)
	_rect(image, Rect2i(13, 23, 6, 3), CREAM)
	return _finish(image)


## The wall warning every barangay has. 32x32.
static func bawal_sign() -> ImageTexture:
	var image: Image = _poster(CHALK, RED)
	PixelFont.draw_centered(image, "BAWAL", 5, RED)
	PixelFont.draw_centered(image, "UMIHI", 13, RED)
	PixelFont.draw_centered(image, "DITO!", 21, INK)
	return _finish(image)


## Poster for the barangay fiesta, with little flags. 32x32.
static func fiesta_poster() -> ImageTexture:
	var image: Image = _poster(PINK, CREAM)
	var flags: Array[Color] = [YELLOW, BLUE, GREEN, RED]
	for index: int in range(6):
		var x: int = 3 + index * 5
		_rect(image, Rect2i(x, 3, 3, 2), flags[index % 4])
		image.set_pixel(x + 1, 5, flags[index % 4])
	PixelFont.draw_centered(image, "PIYESTA", 10, INK)
	PixelFont.draw_centered(image, "NA!", 17, Color.WHITE)
	PixelFont.draw_centered(image, "1998", 24, INK)
	return _finish(image)


## The painted side panel of the jeepney. 64x16.
static func jeepney_side() -> ImageTexture:
	var image: Image = _speckled(ZINC.lightened(0.25), 0.02, 101, 64, TILE)
	_rect(image, Rect2i(0, 1, 64, 3), RED)
	_rect(image, Rect2i(0, 4, 64, 1), YELLOW)
	_rect(image, Rect2i(0, 12, 64, 2), BLUE)
	_rect(image, Rect2i(0, 14, 64, 2), IRON)
	for step: int in range(5):
		_rect(image, Rect2i(step * 3, 5 + step, 2, 7 - step), GREEN)
		_rect(image, Rect2i(62 - step * 3, 5 + step, 2, 7 - step), GREEN)
	PixelFont.draw_centered(image, "SINTA", 6, RED.darkened(0.2))
	return _finish(image)


## The Patintero court in chalk, on the BRIEF section 7 grid: 13 rows x 7 columns of 8 px cells.
## Rows run along x. Frame, defender lines on rows 3, 6 and 9, and the centre-column line.
## Worn: a few chalk pixels are missing. 104x56.
static func chalk_patintero() -> ImageTexture:
	var image: Image = _blank(104, 56)
	_frame(image, Rect2i(0, 0, 104, 56), CHALK)
	_frame(image, Rect2i(1, 1, 102, 54), CHALK)
	for row: int in [3, 6, 9]:
		_rect(image, Rect2i(row * 8 + 3, 0, 2, 56), CHALK)
	_rect(image, Rect2i(0, 27, 104, 2), CHALK)
	var rng: RandomNumberGenerator = _rng(151)
	for _wear: int in range(60):
		image.set_pixel(rng.randi_range(0, 103), rng.randi_range(0, 55), Color(0, 0, 0, 0))
	return _finish(image)


## Chalk piko grid, hopped from left to right: single, single, double, single, double, single. 64x32.
static func piko_grid() -> ImageTexture:
	var image: Image = _blank(64, 32)
	var number: int = 1
	for column: int in range(6):
		var left: int = 1 + column * 10
		var tops: Array[int] = [11]
		if column == 2 or column == 4:
			tops = [6, 16]
		for top: int in tops:
			_frame(image, Rect2i(left, top, 11, 11), CHALK)
			PixelFont.draw(image, str(number), Vector2i(left + 4, top + 3), CHALK)
			number += 1
	return _finish(image)


## A plant growing in an old tin can, on a transparent background.
static func plant_in_can(can: Color) -> ImageTexture:
	var image: Image = _blank(TILE, TILE)
	var rng: RandomNumberGenerator = _rng(121)
	for _leaf: int in range(9):
		var at: Vector2i = Vector2i(rng.randi_range(4, 9), rng.randi_range(5, 9))
		_rect(image, Rect2i(at, Vector2i(3, 2)), LEAF.lightened(rng.randf_range(-0.1, 0.3)))
	for flower: Vector2i in [Vector2i(5, 6), Vector2i(9, 8)]:
		image.set_pixelv(flower, RED)
	_rect(image, Rect2i(5, 11, 6, 4), can)
	_rect(image, Rect2i(5, 11, 6, 1), ZINC)
	_rect(image, Rect2i(5, 13, 6, 1), can.lightened(0.3))
	_rect(image, Rect2i(9, 12, 2, 3), can.darkened(0.25))
	outline(image, INK)
	return _finish(image)


## A teks card lying on the ground, face up. 8x10, transparent corners.
static func teks_card() -> ImageTexture:
	var image: Image = _blank(8, 10)
	_rect(image, Rect2i(1, 1, 6, 8), CREAM)
	_rect(image, Rect2i(2, 2, 4, 4), RED)
	_rect(image, Rect2i(3, 3, 2, 2), YELLOW)
	outline(image, INK)
	return _finish(image)


## A little pile of teks cards. 16x8.
static func teks_pile() -> ImageTexture:
	var image: Image = _blank(16, 8)
	var colors: Array[Color] = [BLUE, GREEN, PINK, YELLOW, RED]
	for index: int in range(5):
		_rect(image, Rect2i(2 + index * 2, 2 + (index % 2), 5, 4), colors[index])
		_rect(image, Rect2i(2 + index * 2, 2 + (index % 2), 5, 1), colors[index].lightened(0.4))
	outline(image, INK)
	return _finish(image)


static func _frame(image: Image, rect: Rect2i, color: Color) -> void:
	_rect(image, Rect2i(rect.position, Vector2i(rect.size.x, 1)), color)
	_rect(image, Rect2i(rect.position.x, rect.end.y - 1, rect.size.x, 1), color)
	_rect(image, Rect2i(rect.position, Vector2i(1, rect.size.y)), color)
	_rect(image, Rect2i(rect.end.x - 1, rect.position.y, 1, rect.size.y), color)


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
	image.generate_mipmaps()
	return ImageTexture.create_from_image(image)
