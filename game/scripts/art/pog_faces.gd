class_name PogFaces
extends RefCounted
## Code-generated 32x32 pixel-art pog faces for all 30 Kanto Life designs.
## Adapted from Laro, Pogs! (circular ink outline, rarity-colored rim, rare/legendary glint).

const SIZE: int = 32
const FIELD_RADIUS: float = 12.5
const RIM_RADIUS: float = 15.0

enum _Op { RECT, OVAL, POLY, LINE }

const RECT: int = _Op.RECT
const OVAL: int = _Op.OVAL
const POLY: int = _Op.POLY
const LINE: int = _Op.LINE

const INK: Color = PixelTextures.INK
const CHALK: Color = PixelTextures.CHALK
const CREAM: Color = PixelTextures.CREAM
const GREY: Color = PixelTextures.CONCRETE
const TAN: Color = PixelTextures.PAVEMENT
const ZINC: Color = PixelTextures.ZINC
const IRON: Color = PixelTextures.IRON
const WOOD: Color = PixelTextures.WOOD
const SOIL: Color = PixelTextures.SOIL
const RUST: Color = PixelTextures.RUST
const RED: Color = PixelTextures.RED
const GOLD: Color = PixelTextures.YELLOW
const BLUE: Color = PixelTextures.BLUE
const PINK: Color = PixelTextures.PINK
const LEAF: Color = PixelTextures.LEAF
const GREEN: Color = PixelTextures.GREEN

const RIM_COLORS: Array[Color] = [ZINC, GREEN, BLUE, GOLD]

const _BG_PALETTE: Array[Color] = [
	Color("f2e2b8"), Color("d8e6f2"), Color("f5d6cc"),
	Color("d8ecd8"), Color("e8d8ee"), Color("f0e0b0"),
]

static var _cache: Dictionary = {}
static var _back_tex: Texture2D = null
static var _locked_tex: Texture2D = null


## `detail` above 1 is for places that show a pog large: the same design at SIZE * detail pixels.
static func texture_for(design_id: int, rarity_idx: int = 0, detail: int = 1) -> Texture2D:
	var key: int = (design_id * 10 + clampi(rarity_idx, 0, 3)) * 10 + detail
	if not _cache.has(key):
		_cache[key] = ImageTexture.create_from_image(_draw_face(design_id, clampi(rarity_idx, 0, 3), detail))
	return _cache[key] as Texture2D


static func back_texture() -> Texture2D:
	if _back_tex == null:
		var img: Image = Image.create(SIZE, SIZE, false, Image.FORMAT_RGBA8)
		var mid: Vector2 = Vector2.ONE * SIZE * 0.5
		for y: int in range(SIZE):
			for x: int in range(SIZE):
				var d: float = (Vector2(x + 0.5, y + 0.5) - mid).length()
				if d > SIZE * 0.5:
					continue
				if d <= FIELD_RADIUS:
					img.set_pixel(x, y, WOOD if (x + y) % 4 == 0 else TAN)
				elif d <= RIM_RADIUS:
					img.set_pixel(x, y, RUST)
				else:
					img.set_pixel(x, y, INK)
		_back_tex = ImageTexture.create_from_image(img)
	return _back_tex


static func locked_texture() -> Texture2D:
	if _locked_tex == null:
		var img: Image = Image.create(SIZE, SIZE, false, Image.FORMAT_RGBA8)
		var mid: Vector2 = Vector2.ONE * SIZE * 0.5
		for y: int in range(SIZE):
			for x: int in range(SIZE):
				var d: float = (Vector2(x + 0.5, y + 0.5) - mid).length()
				if d > SIZE * 0.5:
					continue
				img.set_pixel(x, y, IRON if d <= RIM_RADIUS else INK)
		# Question mark pixels
		_paint(img, [
			[RECT, ZINC, 13, 9, 6, 2],
			[RECT, ZINC, 17, 11, 2, 3],
			[RECT, ZINC, 15, 14, 3, 2],
			[RECT, ZINC, 15, 16, 2, 2],
			[RECT, ZINC, 15, 20, 2, 2],
		])
		_locked_tex = ImageTexture.create_from_image(img)
	return _locked_tex


## `detail` draws the same design with that many pixels per design pixel, so curves come out round.
static func _draw_face(design_id: int, rarity_idx: int, detail: int = 1) -> Image:
	var side: int = SIZE * detail
	var motif: Image = Image.create(side, side, false, Image.FORMAT_RGBA8)
	_paint(motif, _motif_for(design_id))
	_outline(motif, detail)

	var bg: Color = _BG_PALETTE[(design_id - 1) % _BG_PALETTE.size()]
	var bg_r: Array[Color] = PixelShade.paper_ramp(bg)
	var rim_r: Array[Color] = PixelShade.metal_ramp(RIM_COLORS[rarity_idx])
	var image: Image = Image.create(side, side, false, Image.FORMAT_RGBA8)
	var middle: Vector2 = Vector2.ONE * SIZE * 0.5
	for y: int in range(side):
		for x: int in range(side):
			var delta: Vector2 = Vector2(x + 0.5, y + 0.5) / float(detail) - middle
			var distance: float = delta.length()
			if distance > SIZE * 0.5:
				continue
			var color: Color = INK
			if distance <= FIELD_RADIUS:
				var painted: Color = motif.get_pixel(x, y)
				if painted.a > 0.0:
					color = painted
				elif motif.get_pixel(maxi(0, x - detail), maxi(0, y - 2 * detail)).a > 0.0:
					color = bg_r[0]  # the motif's shadow, light from the top left
				else:
					color = bg_r[3] if (delta.x + delta.y < -4.0) else (bg_r[1] if (delta.x + delta.y > 5.0) else bg_r[2])
			elif distance <= RIM_RADIUS:
				# Bevelled rim lit from top-left
				color = rim_r[3] if (delta.x + delta.y < 0.0) else rim_r[1]
			image.set_pixel(x, y, color)
	_shine(image, rarity_idx)
	return image


static func _shine(image: Image, rarity_idx: int) -> void:
	if rarity_idx < 2:
		return
	# foil beads set around the rim: eight on a rare, sixteen on a legendary
	var beads: int = 8 if rarity_idx == 2 else 16
	var detail: int = image.get_width() / SIZE
	for i: int in range(beads):
		var at: Vector2 = Vector2.ONE * SIZE * 0.5 + Vector2.from_angle(TAU * float(i) / float(beads)) * 13.8
		image.fill_rect(Rect2i(Vector2i(at.floor()) * detail, Vector2i.ONE * detail), CREAM)
	var glints: Array[Vector2i] = [
		Vector2i(4, 9), Vector2i(5, 8), Vector2i(5, 7), Vector2i(6, 6),
		Vector2i(7, 5), Vector2i(8, 5), Vector2i(9, 4), Vector2i(3, 12),
	]
	if rarity_idx == 3:
		var extra: Array[Vector2i] = [
			Vector2i(27, 22), Vector2i(26, 23), Vector2i(26, 24),
			Vector2i(25, 25), Vector2i(24, 26), Vector2i(23, 26),
			Vector2i(25, 4), Vector2i(25, 5), Vector2i(25, 6), Vector2i(25, 7), Vector2i(25, 8),
			Vector2i(23, 6), Vector2i(24, 6), Vector2i(26, 6), Vector2i(27, 6),
		]
		glints.append_array(extra)
	for at: Vector2i in glints:
		image.fill_rect(Rect2i(at * detail, Vector2i.ONE * detail), Color.WHITE)


static func _motif_for(design_id: int) -> Array:
	match design_id:
		1:  # Tsinelas
			return [[OVAL, BLUE, 12, 16, 3.5, 8], [OVAL, BLUE, 20, 16, 3.5, 8], [LINE, CHALK, 10, 14, 12, 11, 14, 14], [LINE, CHALK, 18, 14, 20, 11, 22, 14]]
		2:  # Jolen
			return [[OVAL, BLUE, 16, 16, 7.5, 7.5], [POLY, CHALK, 12, 14, 16, 10, 20, 18, 14, 20], [RECT, Color.WHITE, 12, 11, 2, 2]]
		3:  # Sipa
			return [[OVAL, IRON, 16, 20, 4, 2.5], [POLY, RED, 16, 18, 9, 8, 14, 10], [POLY, GOLD, 16, 18, 16, 7, 20, 10], [POLY, BLUE, 16, 18, 22, 9, 18, 14]]
		4:  # Teks
			return [[RECT, CHALK, 8, 9, 10, 14], [RECT, RED, 9, 10, 8, 5], [RECT, GOLD, 14, 11, 10, 14], [RECT, BLUE, 15, 12, 8, 5]]
		5:  # Turumpo
			return [[POLY, WOOD, 9, 13, 23, 13, 16, 24], [RECT, RED, 10, 13, 12, 3], [LINE, ZINC, 16, 24, 16, 27], [RECT, CHALK, 15, 9, 2, 4]]
		6:  # Saranggola
			return [[POLY, RED, 16, 6, 24, 15, 16, 24, 8, 15], [LINE, GOLD, 16, 6, 16, 24], [LINE, GOLD, 8, 15, 24, 15], [LINE, BLUE, 16, 24, 19, 27, 15, 28]]
		7:  # Fishball
			return [[LINE, CHALK, 7, 26, 25, 6], [OVAL, CREAM, 12, 20, 3.6, 3.6], [OVAL, CREAM, 17, 15, 3.6, 3.6], [OVAL, CREAM, 21, 10, 3.4, 3.4], [RECT, RUST, 11, 21, 3, 2]]
		8:  # Kwek-Kwek
			return [[LINE, WOOD, 16, 6, 16, 27], [OVAL, RUST, 16, 11, 4.5, 4], [OVAL, RUST, 16, 18, 4.5, 4], [OVAL, GOLD, 15, 10, 2, 1.5], [OVAL, GOLD, 15, 17, 2, 1.5]]
		9:  # Taho
			return [[POLY, ZINC, 9, 11, 23, 11, 20, 25, 12, 25], [OVAL, CHALK, 16, 11, 7, 3.5], [LINE, RUST, 11, 10, 16, 12, 21, 10], [LINE, RED, 19, 11, 23, 5]]
		10:  # Halo-Halo
			return [[POLY, ZINC, 10, 13, 22, 13, 19, 25, 13, 25], [OVAL, PINK, 16, 11, 6, 4], [RECT, GOLD, 13, 16, 3, 3], [RECT, GREEN, 16, 18, 3, 3], [RECT, RED, 14, 21, 4, 2]]
		11:  # Sorbetes
			return [[POLY, TAN, 12, 16, 20, 16, 16, 26], [OVAL, GOLD, 13, 13, 4, 3.5], [OVAL, PINK, 19, 13, 4, 3.5], [OVAL, GREEN, 16, 9, 4, 3.5]]
		12:  # Pandesal
			return [[OVAL, RUST, 16, 17, 9.5, 6.5], [OVAL, GOLD, 16, 16, 8.5, 5], [LINE, CREAM, 11, 17, 15, 14, 20, 13]]
		13:  # Jeepney
			return [[RECT, CHALK, 6, 10, 17, 2], [RECT, ZINC, 7, 12, 15, 8], [RECT, ZINC, 22, 16, 5, 4], [RECT, BLUE, 8, 13, 3, 3], [RECT, BLUE, 12, 13, 3, 3], [RECT, GOLD, 7, 18, 20, 1], [OVAL, INK, 11, 21, 2.5, 2.5], [OVAL, INK, 22, 21, 2.5, 2.5]]
		14:  # Tricycle
			return [[RECT, RED, 6, 9, 13, 2], [RECT, GOLD, 7, 11, 11, 9], [RECT, BLUE, 9, 12, 7, 4], [RECT, RED, 18, 15, 5, 3], [OVAL, INK, 11, 21, 2.5, 2.5], [OVAL, INK, 24, 21, 2.5, 2.5]]
		15:  # Banderitas
			return [[LINE, IRON, 5, 11, 27, 11], [POLY, RED, 6, 11, 11, 11, 8.5, 19], [POLY, GOLD, 11, 11, 16, 11, 13.5, 19], [POLY, BLUE, 16, 11, 21, 11, 18.5, 19], [POLY, GREEN, 21, 11, 26, 11, 23.5, 19]]
		16:  # Poso
			return [[RECT, GREEN, 13, 12, 6, 13], [RECT, ZINC, 11, 24, 10, 2], [LINE, IRON, 19, 14, 25, 10], [RECT, IRON, 9, 16, 4, 2], [RECT, BLUE, 10, 19, 2, 5]]
		17:  # Sari-Sari
			return [[RECT, RED, 7, 8, 18, 4], [RECT, WOOD, 8, 12, 16, 12], [RECT, CREAM, 10, 13, 12, 6], [RECT, GOLD, 11, 15, 3, 3], [RECT, PINK, 16, 15, 3, 3]]
		18:  # Karinderya
			return [[RECT, GOLD, 7, 9, 18, 3], [RECT, WOOD, 8, 12, 16, 11], [OVAL, ZINC, 12, 14, 3, 2], [OVAL, ZINC, 20, 14, 3, 2], [RECT, RED, 10, 18, 12, 3]]
		19:  # Capiz
			return [[RECT, WOOD, 8, 8, 16, 16], [RECT, CREAM, 10, 10, 5, 5], [RECT, CREAM, 17, 10, 5, 5], [RECT, CREAM, 10, 17, 5, 5], [RECT, CREAM, 17, 17, 5, 5]]
		20:  # Yero
			return [[RECT, ZINC, 7, 9, 18, 14], [RECT, IRON, 10, 9, 2, 14], [RECT, IRON, 16, 9, 2, 14], [RECT, IRON, 22, 9, 2, 14], [RECT, RUST, 12, 13, 5, 6]]
		21:  # Sampayan
			return [[LINE, IRON, 5, 10, 27, 10], [RECT, RED, 7, 11, 5, 8], [RECT, BLUE, 13, 11, 5, 9], [RECT, GOLD, 19, 11, 5, 7]]
		22:  # Patintero
			return [[RECT, CHALK, 8, 7, 16, 18], [RECT, GREY, 9, 8, 14, 16], [RECT, CHALK, 8, 15, 16, 1], [RECT, CHALK, 15, 7, 2, 18], [OVAL, RED, 12, 12, 2, 2], [OVAL, BLUE, 20, 19, 2, 2]]
		23:  # Luksong Baka
			return [[OVAL, WOOD, 16, 19, 7, 4], [RECT, BLUE, 11, 10, 10, 5], [OVAL, CREAM, 21, 11, 2.5, 2.5]]
		24:  # Aso sa Kanto
			return [[OVAL, WOOD, 16, 17, 6.5, 5], [RECT, WOOD, 10, 11, 3, 5], [RECT, WOOD, 19, 11, 3, 5], [RECT, INK, 13, 15, 2, 2], [RECT, INK, 17, 15, 2, 2], [RECT, INK, 15, 18, 2, 2]]
		25:  # Pusa sa Bubong
			return [[OVAL, IRON, 16, 18, 6, 5], [POLY, IRON, 10, 15, 11, 9, 14, 13], [POLY, IRON, 22, 15, 21, 9, 18, 13], [RECT, GOLD, 13, 16, 2, 2], [RECT, GOLD, 17, 16, 2, 2]]
		26:  # Videoke King
			return [[OVAL, ZINC, 16, 11, 4.5, 4.5], [RECT, IRON, 14, 15, 4, 10], [RECT, GOLD, 14, 15, 4, 2], [LINE, PINK, 9, 9, 11, 7], [LINE, BLUE, 23, 9, 21, 7]]
		27:  # Gintong Pamato
			return [[OVAL, GOLD, 16, 16, 8.5, 8.5], [OVAL, CREAM, 16, 16, 5.5, 5.5], [OVAL, GOLD, 16, 16, 2.5, 2.5]]
		28:  # Poste sa Takipsilim
			return [[RECT, IRON, 14, 8, 4, 18], [RECT, IRON, 10, 8, 12, 2], [OVAL, GOLD, 10, 11, 3, 3], [OVAL, CHALK, 10, 11, 1.5, 1.5]]
		29:  # Alamat ng Kanto
			return [[OVAL, GOLD, 16, 15, 6.5, 4.8], [POLY, CHALK, 16, 9, 18, 14, 23, 15, 18, 17, 16, 22, 14, 17, 9, 15, 14, 14]]
		30:  # Hari ng Pogs
			return [[POLY, GOLD, 6, 21, 6, 9, 11, 14, 16, 6, 21, 14, 26, 9, 26, 21], [RECT, CREAM, 6, 21, 20, 4], [RECT, RED, 15, 15, 3, 3], [RECT, BLUE, 9, 17, 2, 2], [RECT, BLUE, 21, 17, 2, 2]]
		_:
			return [[OVAL, GOLD, 16, 16, 6, 6]]


static func _paint(image: Image, shapes: Array) -> void:
	var detail: int = image.get_width() / SIZE
	for shape: Array in shapes:
		var color: Color = shape[1]
		match int(shape[0]):
			_Op.RECT:
				image.fill_rect(Rect2i(int(shape[2]) * detail, int(shape[3]) * detail,
						int(shape[4]) * detail, int(shape[5]) * detail), color)
			_Op.OVAL:
				_oval(image, Vector2(float(shape[2]), float(shape[3])), Vector2(float(shape[4]), float(shape[5])), color)
			_Op.POLY:
				_polygon(image, _points(shape), color)
			_Op.LINE:
				var points: PackedVector2Array = _points(shape)
				for i: int in range(points.size() - 1):
					_line(image, points[i], points[i + 1], color)


static func _points(shape: Array) -> PackedVector2Array:
	var points: PackedVector2Array = PackedVector2Array()
	for i: int in range(2, shape.size(), 2):
		points.append(Vector2(float(shape[i]), float(shape[i + 1])))
	return points


static func _oval(image: Image, center: Vector2, radius: Vector2, color: Color) -> void:
	var detail: float = float(image.get_width() / SIZE)
	var area: Rect2i = _pixels(image, Rect2(center - radius, radius * 2.0))
	for y: int in range(area.position.y, area.end.y):
		for x: int in range(area.position.x, area.end.x):
			if ((Vector2(x + 0.5, y + 0.5) / detail - center) / radius).length_squared() <= 1.0:
				image.set_pixel(x, y, color)


static func _polygon(image: Image, points: PackedVector2Array, color: Color) -> void:
	var detail: float = float(image.get_width() / SIZE)
	var bounds: Rect2 = Rect2(points[0], Vector2.ZERO)
	for point: Vector2 in points:
		bounds = bounds.expand(point)
	var area: Rect2i = _pixels(image, bounds)
	for y: int in range(area.position.y, area.end.y):
		for x: int in range(area.position.x, area.end.x):
			if Geometry2D.is_point_in_polygon(Vector2(x + 0.5, y + 0.5) / detail, points):
				image.set_pixel(x, y, color)


## An ink border `width` pixels wide. Stamps the shape at each offset, which the engine does far
## faster than a script can walk the pixels of a large face.
static func _outline(image: Image, width: int) -> void:
	var whole: Rect2i = Rect2i(Vector2i.ZERO, image.get_size())
	var ink: Image = Image.create(whole.size.x, whole.size.y, false, Image.FORMAT_RGBA8)
	ink.fill(INK)
	var bordered: Image = Image.create(whole.size.x, whole.size.y, false, Image.FORMAT_RGBA8)
	for dy: int in range(-width, width + 1):
		var reach: int = width - absi(dy)
		for dx: int in range(-reach, reach + 1):
			bordered.blit_rect_mask(ink, image, whole, Vector2i(dx, dy))
	bordered.blit_rect_mask(image, image, whole, Vector2i.ZERO)
	image.copy_from(bordered)


## The image pixels that a box in design coordinates can touch.
static func _pixels(image: Image, box: Rect2) -> Rect2i:
	var detail: float = float(image.get_width() / SIZE)
	var from: Vector2i = Vector2i((box.position * detail).floor())
	var to: Vector2i = Vector2i((box.end * detail).ceil())
	return Rect2i(from, to - from).intersection(Rect2i(Vector2i.ZERO, image.get_size()))


static func _line(image: Image, from: Vector2, to: Vector2, color: Color) -> void:
	var detail: int = image.get_width() / SIZE
	var steps: int = int(maxf(absf(to.x - from.x), absf(to.y - from.y))) * detail
	for step: int in range(steps + 1):
		var at: Vector2 = from.lerp(to, float(step) / float(maxi(steps, 1))) * detail
		image.fill_rect(Rect2i(Vector2i(at.round()), Vector2i.ONE * detail), color)  # clips at the edges
