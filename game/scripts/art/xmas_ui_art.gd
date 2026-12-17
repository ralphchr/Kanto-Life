class_name XmasUiArt
extends RefCounted
## Christmas pictures for the 2D screens, all drawn in code (no image files):
## holly corner, parol icon and pin, gold star, ribbons, the paper map, string-light borders.
## Every picture is made once and cached.

const PAPER_EDGE: Color = Color("e2c994")
const MAP_GRASS: Color = Color("b9cf93")
const MAP_ROAD: Color = Color("7a6a5c")
const MAP_WALK: Color = Color("f0dcb0")

static var _cache: Dictionary = {}


## A holly cluster for the TOP-LEFT corner of a frame (flip it for the other corners).
static func holly_corner() -> ImageTexture:
	if _cache.has("holly"):
		return _cache["holly"]
	var image: Image = XmasArt._blank(44, 44)
	for leaf: Vector3 in [Vector3(8.0, 0.0, 34.0), Vector3(46.0, 0.0, 38.0), Vector3(82.0, 0.0, 34.0), Vector3(28.0, 0.0, 22.0), Vector3(64.0, 0.0, 22.0)]:
		_leaf(image, Vector2(2.0, 2.0), deg_to_rad(leaf.x), leaf.z)
	for berry: Vector2i in [Vector2i(5, 5), Vector2i(9, 3), Vector2i(3, 10)]:
		_disc(image, berry.x, berry.y, 2.6, XmasArt.DEEP_RED)
		_disc(image, berry.x, berry.y, 1.7, XmasArt.RED)
		_px(image, berry.x - 1, berry.y - 1, XmasArt.CREAM)
	return _remember("holly", image)


## A five-point parol lantern, 26 x 36 px, with a tassel tail. `color` is the capiz tint.
static func parol_icon(color: Color) -> ImageTexture:
	var key: String = "parol" + color.to_html(false)
	if _cache.has(key):
		return _cache[key]
	var image: Image = XmasArt._blank(26, 36)
	var points: PackedVector2Array = _star_points(Vector2(13.0, 13.0), 12.0, 5.2)
	for i: int in range(5):
		var facet: PackedVector2Array = PackedVector2Array([Vector2(13.0, 13.0), points[(i * 2 + 9) % 10], points[i * 2], points[(i * 2 + 1) % 10]])
		_poly(image, facet, color.lightened(0.28) if i % 2 == 0 else color)
	_outline(image, points, color.darkened(0.55))
	_disc(image, 13, 13, 2.4, XmasArt.BULB_WHITE)
	for x: int in [8, 13, 18]:
		for y: int in range(22, 33):
			_px(image, x, y, XmasArt.GOLD)
		_px(image, x, 33, XmasArt.RED)
	_px(image, 13, 25, XmasArt.DEEP_GOLD)
	return _remember(key, image)


## A gold five-point star with a dark outline and a bright highlight, 56 x 56 px ("You are here").
static func star() -> ImageTexture:
	if _cache.has("star"):
		return _cache["star"]
	var image: Image = XmasArt._blank(56, 56)
	var points: PackedVector2Array = _star_points(Vector2(28.0, 30.0), 26.0, 11.0)
	_poly(image, points, XmasArt.DEEP_GOLD)
	var inner: PackedVector2Array = _star_points(Vector2(28.0, 30.0), 21.0, 8.5)
	_poly(image, inner, XmasArt.GOLD)
	var shine: PackedVector2Array = _star_points(Vector2(26.0, 27.0), 12.0, 5.0)
	_poly(image, shine, XmasArt.BULB_WHITE)
	_outline(image, points, XmasArt.INK)
	return _remember("star", image)


## A red ribbon banner with swallow tails (the map title and the album corner use it).
static func ribbon(width: int, height: int, color: Color = XmasArt.RED) -> ImageTexture:
	var key: String = "ribbon%d_%d_%s" % [width, height, color.to_html(false)]
	if _cache.has(key):
		return _cache[key]
	var image: Image = XmasArt._blank(width, height)
	var tail_w: int = int(height * 0.6)
	var top: int = int(height * 0.1)
	var body_h: int = int(height * 0.72)
	var tail_top: int = top + int(height * 0.16)
	var dark: Color = color.darkened(0.35)
	for side: int in range(2):
		var x0: int = 0 if side == 0 else width - tail_w
		_rect(image, x0, tail_top, tail_w, body_h, dark)
		@warning_ignore("integer_division")
		var notch: int = body_h / 3
		for i: int in range(notch):
			var nx: int = x0 + i if side == 0 else x0 + tail_w - 1 - i
			@warning_ignore("integer_division")
			_rect(image, nx, tail_top + body_h / 2 - (notch - i), 1, (notch - i) * 2, XmasArt.CLEAR)
	var left: int = tail_w - 8
	var inner_w: int = width - 2 * tail_w + 16
	_rect(image, left, top, inner_w, body_h, color)
	_rect(image, left, top, inner_w, 3, color.lightened(0.3))
	_rect(image, left, top + body_h - 3, inner_w, 3, dark)
	for x: int in range(left + 8, left + inner_w - 8, 6):
		_rect(image, x, top + 7, 3, 1, XmasArt.GOLD)
		_rect(image, x, top + body_h - 9, 3, 1, XmasArt.GOLD)
	# the folds where the tails tuck behind the body
	_rect(image, left, top + body_h, 8, int(height * 0.16), dark.darkened(0.25))
	_rect(image, left + inner_w - 8, top + body_h, 8, int(height * 0.16), dark.darkened(0.25))
	_outline_alpha(image, XmasArt.INK)
	return _remember(key, image)


## The hand-drawn paper for the map screen: same size as the old page, cream, with a red ribbon down the
## left, a bow, and a string of colored bulbs around the edge.
static func map_page() -> ImageTexture:
	if _cache.has("map_page"):
		return _cache["map_page"]
	var w: int = 1248
	var h: int = 810
	var image: Image = XmasArt._blank(w, h)
	var paper: Rect2i = Rect2i(39, 45, 1170, 745)
	_rect(image, paper.position.x + 10, paper.position.y + 14, paper.size.x, paper.size.y + 6, Color(XmasArt.INK, 0.4))
	_rect(image, paper.position.x - 4, paper.position.y - 4, paper.size.x + 8, paper.size.y + 8, XmasArt.INK)
	_rect(image, paper.position.x, paper.position.y, paper.size.x, paper.size.y, XmasArt.CREAM)
	# a darker, slightly aged rim and some paper fibre
	for i: int in range(10):
		var tint: Color = XmasArt.CREAM.lerp(PAPER_EDGE, 1.0 - float(i) / 10.0)
		_frame(image, Rect2i(paper.position.x + i, paper.position.y + i, paper.size.x - i * 2, paper.size.y - i * 2), tint)
	for y: int in range(paper.position.y + 12, paper.end.y - 12):
		for x: int in range(paper.position.x + 12, paper.end.x - 12):
			if _hash(x, y) > 0.9965:
				_px(image, x, y, PAPER_EDGE)
	# the red ribbon down the left side
	var rx: int = paper.position.x + 76
	_rect(image, rx, paper.position.y + 4, 30, paper.size.y - 8, XmasArt.RED)
	_rect(image, rx, paper.position.y + 4, 4, paper.size.y - 8, XmasArt.RED.lightened(0.3))
	_rect(image, rx + 26, paper.position.y + 4, 4, paper.size.y - 8, XmasArt.DEEP_RED)
	for y: int in range(paper.position.y + 10, paper.end.y - 10, 8):
		_rect(image, rx + 6, y, 1, 4, XmasArt.GOLD)
		_rect(image, rx + 23, y, 1, 4, XmasArt.GOLD)
	_bow(image, Vector2i(rx + 15, paper.end.y - 84))
	_bulb_border(image, Rect2i(paper.position.x + 22, paper.position.y + 22, paper.size.x - 44, paper.size.y - 44), 40)
	return _remember("map_page", image)


## The street drawn like a pencil map on parchment: pale grass, a sidewalk of tiles, a road with a gold dashed
## line, tiny trees and a string-light rim. 982 x 435, the same bands as the old board so the pins still fit.
static func map_board() -> ImageTexture:
	if _cache.has("map_board"):
		return _cache["map_board"]
	var w: int = 982
	var h: int = 435
	var image: Image = XmasArt._blank(w, h)
	_rect(image, 0, 0, w, h, XmasArt.INK)
	_rect(image, 4, 4, w - 8, h - 8, Color("f3e3bd"))
	_rect(image, 14, 14, w - 28, 76, MAP_GRASS)
	_rect(image, 14, 90, w - 28, 98, MAP_WALK)
	_rect(image, 14, 188, w - 28, 150, MAP_ROAD)
	_rect(image, 14, 338, w - 28, h - 352, MAP_GRASS)
	# hand-drawn ink lines between the bands (they wobble a little)
	for edge_y: int in [90, 188, 338]:
		for x: int in range(14, w - 14):
			_px(image, x, edge_y + int(round(sin(float(x) * 0.07 + edge_y) * 1.2)), XmasArt.INK)
	# pencil hatching on the grass and tile lines on the sidewalk
	for x: int in range(18, w - 18, 9):
		for band: int in [30, 350]:
			_line(image, Vector2i(x, band + 40), Vector2i(x + 5, band + 28), MAP_GRASS.darkened(0.22), 1)
	for x: int in range(14, w - 14, 70):
		_rect(image, x, 91, 2, 96, MAP_WALK.darkened(0.12))
	# the road line: gold dashes
	for x: int in range(24, w - 40, 56):
		_rect(image, x, 260, 32, 5, XmasArt.GOLD)
	# tiny evergreens with a gold star, top and bottom strips
	for x: int in [90, 250, 420, 600, 760, 900]:
		_tree(image, Vector2i(x, 20), 44)
	for x: int in [160, 340, 520, 700, 850]:
		_tree(image, Vector2i(x, 346), 40)
	_bulb_border(image, Rect2i(9, 9, w - 18, h - 18), 36)
	return _remember("map_board", image)


## A button picture with a soft warm glow spread into its empty margin (hover and pressed states).
## Same size as the source, so nothing moves. Works on a quarter-size copy, so it is cheap.
static func glow_texture(source: Texture2D, color: Color = XmasArt.GOLD) -> Texture2D:
	if source == null:
		return null
	var key: String = "glow%s%s" % [source.resource_path, color.to_html(false)]
	if _cache.has(key):
		return _cache[key]
	var full: Image = source.get_image()
	if full == null:
		return source
	full.convert(Image.FORMAT_RGBA8)
	var small: Image = full.duplicate()
	@warning_ignore("integer_division")
	small.resize(maxi(full.get_width() / 4, 1), maxi(full.get_height() / 4, 1), Image.INTERPOLATE_BILINEAR)
	var spread: Image = XmasArt._blank(small.get_width(), small.get_height())
	for y: int in range(small.get_height()):
		for x: int in range(small.get_width()):
			var best: float = 0.0
			for dy: int in range(-1, 2):
				for dx: int in range(-1, 2):
					var nx: int = x + dx
					var ny: int = y + dy
					if nx >= 0 and ny >= 0 and nx < small.get_width() and ny < small.get_height():
						best = maxf(best, small.get_pixel(nx, ny).a)
			spread.set_pixel(x, y, Color(color, best * 0.85))
	spread.resize(full.get_width(), full.get_height(), Image.INTERPOLATE_BILINEAR)
	spread.blend_rect(full, Rect2i(Vector2i.ZERO, full.get_size()), Vector2i.ZERO)
	return _remember(key, spread)


## A red sash across the top-left corner of a pog card, like the ribbon on a Christmas card (64 x 64 px).
static func card_ribbon() -> ImageTexture:
	if _cache.has("card_ribbon"):
		return _cache["card_ribbon"]
	var image: Image = XmasArt._blank(64, 64)
	var band: PackedVector2Array = PackedVector2Array([Vector2(0, 22), Vector2(22, 0), Vector2(44, 0), Vector2(0, 44)])
	_poly(image, band, XmasArt.RED)
	_poly(image, PackedVector2Array([Vector2(0, 22), Vector2(22, 0), Vector2(28, 0), Vector2(0, 28)]), XmasArt.RED.lightened(0.25))
	_line(image, Vector2i(0, 30), Vector2i(30, 0), XmasArt.GOLD, 1)
	_line(image, Vector2i(0, 38), Vector2i(38, 0), XmasArt.GOLD, 1)
	_outline(image, band, XmasArt.INK)
	_bow(image, Vector2i(16, 16))
	return _remember("card_ribbon", image)


# ---------------------------------------------------------------- pieces

static func _tree(image: Image, top: Vector2i, height: int) -> void:
	var cx: int = top.x
	for row: int in range(height):
		var half: int = 2 + int(float(row) / float(height) * 13.0)
		_rect(image, cx - half, top.y + row, half * 2, 1, XmasArt.GREEN if row % 7 < 5 else XmasArt.DARK_GREEN)
		_px(image, cx - half, top.y + row, XmasArt.INK)
		_px(image, cx + half - 1, top.y + row, XmasArt.INK)
	_rect(image, cx - 2, top.y + height, 5, 5, Color("6b4a2f"))
	_disc(image, cx, top.y, 3.0, XmasArt.GOLD)


static func _bow(image: Image, at: Vector2i) -> void:
	for side: int in [-1, 1]:
		_poly(image, PackedVector2Array([Vector2(at.x, at.y), Vector2(at.x + side * 30, at.y - 18), Vector2(at.x + side * 34, at.y + 12)]), XmasArt.RED)
		_poly(image, PackedVector2Array([Vector2(at.x, at.y), Vector2(at.x + side * 30, at.y - 18), Vector2(at.x + side * 22, at.y - 4)]), XmasArt.RED.lightened(0.3))
		_outline(image, PackedVector2Array([Vector2(at.x, at.y), Vector2(at.x + side * 30, at.y - 18), Vector2(at.x + side * 34, at.y + 12)]), XmasArt.DEEP_RED)
	_disc(image, at.x, at.y, 7.0, XmasArt.DEEP_GOLD)
	_disc(image, at.x, at.y, 5.0, XmasArt.GOLD)


## Bulbs every `gap` px around a rectangle: colored glass, a dark cap, a sagging wire between.
static func _bulb_border(image: Image, rect: Rect2i, gap: int) -> void:
	var colors: Array[Color] = [XmasArt.RED, XmasArt.GOLD, XmasArt.BULB_GREEN, XmasArt.BULB_WHITE]
	var index: int = 0
	var wire: Color = XmasArt.INK
	for x: int in range(rect.position.x, rect.end.x, gap):
		for y: int in [rect.position.y, rect.end.y]:
			_bulb(image, Vector2i(x, y + (3 if y == rect.position.y else -3)), colors[index % 4])
			index += 1
		for sag_x: int in range(gap):
			var sag: int = int(round(sin(float(sag_x) / float(gap) * PI) * 4.0))
			_px(image, x + sag_x, rect.position.y - 1 + sag, wire)
			_px(image, x + sag_x, rect.end.y - 1 + sag, wire)
	@warning_ignore("integer_division")
	for y: int in range(rect.position.y + gap, rect.end.y - gap / 2, gap):
		for x: int in [rect.position.x, rect.end.x]:
			_bulb(image, Vector2i(x, y), colors[index % 4])
			index += 1
		_line(image, Vector2i(rect.position.x, y - gap), Vector2i(rect.position.x, y), wire, 1)
		_line(image, Vector2i(rect.end.x, y - gap), Vector2i(rect.end.x, y), wire, 1)


static func _bulb(image: Image, at: Vector2i, color: Color) -> void:
	_rect(image, at.x - 2, at.y - 7, 5, 3, XmasArt.INK)
	_disc(image, at.x, at.y, 5.0, XmasArt.INK)
	_disc(image, at.x, at.y, 4.0, color)
	_px(image, at.x - 1, at.y - 2, XmasArt.CREAM)


static func _leaf(image: Image, origin: Vector2, angle: float, length: float) -> void:
	var dir: Vector2 = Vector2(cos(angle), sin(angle))
	var perp: Vector2 = Vector2(-dir.y, dir.x)
	for step: int in range(int(length * 2.0)):
		var t: float = float(step) / (length * 2.0)
		var half: float = sin(PI * pow(t, 0.75)) * 4.2
		var centre: Vector2 = origin + dir * (t * length)
		for k: int in range(int(-half * 2.0) - 1, int(half * 2.0) + 2):
			var across: float = float(k) * 0.5
			if absf(across) > half:
				continue
			var color: Color = XmasArt.GREEN
			if absf(across) > half - 1.1:
				color = XmasArt.DARK_GREEN
			elif k == 0:
				color = XmasArt.BULB_GREEN
			var p: Vector2 = centre + perp * across
			_px(image, int(round(p.x)), int(round(p.y)), color)


static func _star_points(center: Vector2, outer: float, inner: float) -> PackedVector2Array:
	var points: PackedVector2Array = PackedVector2Array()
	for i: int in range(10):
		var radius: float = outer if i % 2 == 0 else inner
		var angle: float = -PI / 2.0 + float(i) * PI / 5.0
		points.append(center + Vector2(cos(angle), sin(angle)) * radius)
	return points


# ---------------------------------------------------------------- pixel helpers

static func _remember(key: String, image: Image) -> ImageTexture:
	var texture: ImageTexture = ImageTexture.create_from_image(image)
	_cache[key] = texture
	return texture


static func _hash(x: int, y: int) -> float:
	return fposmod(sin(float(x) * 12.9898 + float(y) * 78.233) * 43758.5453, 1.0)


static func _px(image: Image, x: int, y: int, color: Color) -> void:
	if x >= 0 and y >= 0 and x < image.get_width() and y < image.get_height():
		image.set_pixel(x, y, color)


static func _rect(image: Image, x: int, y: int, w: int, h: int, color: Color) -> void:
	image.fill_rect(Rect2i(x, y, w, h), color)


static func _frame(image: Image, rect: Rect2i, color: Color) -> void:
	_rect(image, rect.position.x, rect.position.y, rect.size.x, 1, color)
	_rect(image, rect.position.x, rect.end.y - 1, rect.size.x, 1, color)
	_rect(image, rect.position.x, rect.position.y, 1, rect.size.y, color)
	_rect(image, rect.end.x - 1, rect.position.y, 1, rect.size.y, color)


static func _disc(image: Image, cx: int, cy: int, radius: float, color: Color) -> void:
	var r: int = int(ceil(radius))
	for y: int in range(cy - r, cy + r + 1):
		for x: int in range(cx - r, cx + r + 1):
			if Vector2(x - cx, y - cy).length() <= radius:
				_px(image, x, y, color)


static func _line(image: Image, a: Vector2i, b: Vector2i, color: Color, thick: int) -> void:
	var steps: int = maxi(absi(b.x - a.x), absi(b.y - a.y))
	for i: int in range(steps + 1):
		var p: Vector2 = Vector2(a).lerp(Vector2(b), float(i) / float(maxi(steps, 1)))
		_rect(image, int(round(p.x)), int(round(p.y)), thick, thick, color)


static func _poly(image: Image, points: PackedVector2Array, color: Color) -> void:
	var low: Vector2 = points[0]
	var high: Vector2 = points[0]
	for p: Vector2 in points:
		low = low.min(p)
		high = high.max(p)
	for y: int in range(int(low.y), int(high.y) + 1):
		for x: int in range(int(low.x), int(high.x) + 1):
			if Geometry2D.is_point_in_polygon(Vector2(x + 0.5, y + 0.5), points):
				_px(image, x, y, color)


static func _outline(image: Image, points: PackedVector2Array, color: Color) -> void:
	for i: int in range(points.size()):
		_line(image, Vector2i(points[i]), Vector2i(points[(i + 1) % points.size()]), color, 1)


## A 1px dark outline around every opaque area, drawn on the transparent pixels that touch one.
static func _outline_alpha(image: Image, color: Color) -> void:
	var source: Image = image.duplicate()
	for y: int in range(image.get_height()):
		for x: int in range(image.get_width()):
			if source.get_pixel(x, y).a > 0.0:
				continue
			for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				var nx: int = x + d.x
				var ny: int = y + d.y
				if nx >= 0 and ny >= 0 and nx < image.get_width() and ny < image.get_height() and source.get_pixel(nx, ny).a > 0.0:
					image.set_pixel(x, y, color)
					break
