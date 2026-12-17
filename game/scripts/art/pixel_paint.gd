class_name PixelPaint
extends RefCounted
## Painter's helpers on Image for the title and story pictures: dithered gradients, glows, polygons,
## wires, soft shadows, sprite stamps. Everything is deterministic (no randomness unless a seed is passed).

const BAYER: Array[int] = [0, 8, 2, 10, 12, 4, 14, 6, 3, 11, 1, 9, 15, 7, 13, 5]
const CLEAR := Color(0, 0, 0, 0)


## One pixel, alpha-blended, clipped to the image.
static func px(img: Image, x: int, y: int, c: Color) -> void:
	if x < 0 or y < 0 or x >= img.get_width() or y >= img.get_height():
		return
	if c.a >= 1.0:
		img.set_pixel(x, y, c)
	elif c.a > 0.0:
		img.set_pixel(x, y, img.get_pixel(x, y).blend(c))


## Rectangle (x, y, w, h), alpha-blended when c.a < 1.
static func rect(img: Image, x: int, y: int, w: int, h: int, c: Color) -> void:
	if c.a >= 1.0:
		img.fill_rect(Rect2i(x, y, w, h), c)
		return
	for yy: int in range(maxi(y, 0), mini(y + h, img.get_height())):
		for xx: int in range(maxi(x, 0), mini(x + w, img.get_width())):
			px(img, xx, yy, c)


## Vertical gradient across `r` through `stops` (evenly spaced), quantized to `bands` colors with ordered
## dithering between bands, like a painted sky in a pixel game.
static func vgrad(img: Image, r: Rect2i, stops: Array[Color], bands: int = 14) -> void:
	var cols: Array[Color] = []
	for i: int in range(bands + 1):
		cols.append(_sample(stops, float(i) / bands))
	var span: float = maxf(r.size.y - 1, 1)
	for y: int in range(r.position.y, r.end.y):
		var u: float = float(y - r.position.y) / span * bands
		var base: int = int(u)
		var frac: float = u - base
		var row_a: Color = cols[clampi(base, 0, bands)]
		var row_b: Color = cols[clampi(base + 1, 0, bands)]
		img.fill_rect(Rect2i(r.position.x, y, r.size.x, 1), row_a)
		if row_a != row_b:
			for x: int in range(r.position.x, r.end.x):
				if frac > BAYER[(y & 3) * 4 + (x & 3)] / 16.0:
					img.set_pixel(x, y, row_b)


static func _sample(stops: Array[Color], t: float) -> Color:
	var f: float = clampf(t, 0.0, 1.0) * (stops.size() - 1)
	var i: int = int(f)
	return stops[i].lerp(stops[mini(i + 1, stops.size() - 1)], f - i)


## Soft radial light: `levels` dithered rings fading to nothing at `radius`. Squash flattens it (horizon haze).
static func glow(img: Image, cx: int, cy: int, radius: int, c: Color, strength: float = 1.0,
		squash: float = 1.0, levels: int = 6) -> void:
	var ry: int = int(radius * squash)
	for y: int in range(maxi(cy - ry, 0), mini(cy + ry + 1, img.get_height())):
		for x: int in range(maxi(cx - radius, 0), mini(cx + radius + 1, img.get_width())):
			var d: float = sqrt(pow(float(x - cx) / radius, 2.0) + pow(float(y - cy) / (radius * squash), 2.0))
			if d >= 1.0:
				continue
			var a: float = pow(1.0 - d, 1.8) * strength
			var th: float = BAYER[(y & 3) * 4 + (x & 3)] / 16.0
			var q: float = floorf(a * levels + th) / levels
			if q > 0.0:
				px(img, x, y, Color(c, minf(q, 1.0) * c.a))


static func disc(img: Image, cx: int, cy: int, r: int, c: Color) -> void:
	for y: int in range(-r, r + 1):
		for x: int in range(-r, r + 1):
			@warning_ignore("integer_division")
			if x * x + y * y <= r * r + r / 2:
				px(img, cx + x, cy + y, c)


static func ellipse(img: Image, cx: int, cy: int, rx: int, ry: int, c: Color) -> void:
	for y: int in range(-ry, ry + 1):
		for x: int in range(-rx, rx + 1):
			if pow(float(x) / rx, 2.0) + pow(float(y) / ry, 2.0) <= 1.0:
				px(img, cx + x, cy + y, c)


static func line(img: Image, a: Vector2i, b: Vector2i, c: Color, thick: int = 1) -> void:
	var dx: int = absi(b.x - a.x)
	var dy: int = -absi(b.y - a.y)
	var sx: int = 1 if a.x < b.x else -1
	var sy: int = 1 if a.y < b.y else -1
	var err: int = dx + dy
	var p: Vector2i = a
	while true:
		rect(img, p.x, p.y, thick, thick, c)
		if p == b:
			break
		var e2: int = 2 * err
		if e2 >= dy:
			err += dy
			p.x += sx
		if e2 <= dx:
			err += dx
			p.y += sy


## A hanging wire / string: parabola from a to b sagging `sag` pixels in the middle.
static func sag(img: Image, a: Vector2i, b: Vector2i, sag_px: int, c: Color, thick: int = 1) -> Array[Vector2i]:
	var pts: Array[Vector2i] = []
	var n: int = maxi(absi(b.x - a.x), 1)
	var prev: Vector2i = a
	for i: int in range(n + 1):
		var t: float = float(i) / n
		var p: Vector2i = Vector2i(roundi(lerpf(a.x, b.x, t)), roundi(lerpf(a.y, b.y, t) + sag_px * 4.0 * t * (1.0 - t)))
		line(img, prev, p, c, thick)
		pts.append(p)
		prev = p
	return pts


## Filled polygon (even-odd scanline), alpha-blended.
static func poly(img: Image, pts: PackedVector2Array, c: Color) -> void:
	var y_min: int = 100000
	var y_max: int = -100000
	for p: Vector2 in pts:
		y_min = mini(y_min, floori(p.y))
		y_max = maxi(y_max, ceili(p.y))
	var n: int = pts.size()
	for y: int in range(maxi(y_min, 0), mini(y_max + 1, img.get_height())):
		var xs: Array[float] = []
		var fy: float = y + 0.5
		for i: int in range(n):
			var p0: Vector2 = pts[i]
			var p1: Vector2 = pts[(i + 1) % n]
			if (p0.y <= fy and p1.y > fy) or (p1.y <= fy and p0.y > fy):
				xs.append(p0.x + (fy - p0.y) / (p1.y - p0.y) * (p1.x - p0.x))
		xs.sort()
		for k: int in range(0, xs.size() - 1, 2):
			for x: int in range(roundi(xs[k]), roundi(xs[k + 1])):
				px(img, x, y, c)


## Darkens (or tints) a rectangle without touching transparent pixels.
static func tint(img: Image, r: Rect2i, c: Color) -> void:
	for y: int in range(maxi(r.position.y, 0), mini(r.end.y, img.get_height())):
		for x: int in range(maxi(r.position.x, 0), mini(r.end.x, img.get_width())):
			var o: Color = img.get_pixel(x, y)
			if o.a > 0.0:
				img.set_pixel(x, y, o.lerp(Color(c, 1.0), c.a))


static func speckle(img: Image, r: Rect2i, c: Color, count: int, seed_value: int) -> void:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = seed_value
	for i: int in range(count):
		px(img, rng.randi_range(r.position.x, r.end.x - 1), rng.randi_range(r.position.y, r.end.y - 1), c)


## Long cast shadow of a thing standing on the ground: base spans x0..x1 at ground_y, the shadow
## leans by `lean` pixels sideways and `depth` pixels toward the viewer.
static func cast_shadow(img: Image, x0: int, x1: int, ground_y: int, lean: int, depth: int, c: Color) -> void:
	poly(img, PackedVector2Array([Vector2(x0, ground_y), Vector2(x1, ground_y),
		Vector2(x1 + lean, ground_y + depth), Vector2(x0 + lean, ground_y + depth)]), c)


static func stamp(img: Image, src: Image, at: Vector2i) -> void:
	img.blend_rect(src, Rect2i(Vector2i.ZERO, src.get_size()), at)


static func scaled(src: Image, zoom: int) -> Image:
	var out: Image = src.duplicate() as Image
	out.convert(Image.FORMAT_RGBA8)
	if zoom > 1:
		out.resize(out.get_width() * zoom, out.get_height() * zoom, Image.INTERPOLATE_NEAREST)
	return out


static var _frame_cache: Dictionary = {}


## One character frame (`idle_down`, `idle_up`...) as an Image, cached.
static func character(look: CharacterLook, anim: StringName = &"idle_down", frame: int = 0) -> Image:
	var key: String = "%d_%s_%d" % [look.get_instance_id(), anim, frame]
	if not _frame_cache.has(key):
		var tex: Texture2D = PixelSprites.character_frames(look).get_frame_texture(anim, frame)
		var img: Image = tex.get_image()
		img.clear_mipmaps()
		img.convert(Image.FORMAT_RGBA8)
		_frame_cache[key] = img
	return _frame_cache[key]


## Stamps a character with feet centred on `feet`. `shade` tints the sprite (rim light / dusk), `flip` mirrors.
static func person(img: Image, look: CharacterLook, feet: Vector2i, zoom: int = 1, anim: StringName = &"idle_down",
		shade: Color = CLEAR, flip: bool = false, frame: int = 0) -> Image:
	var spr: Image = scaled(character(look, anim, frame), zoom)
	if flip:
		spr.flip_x()
	if shade.a > 0.0:
		tint(spr, Rect2i(Vector2i.ZERO, spr.get_size()), shade)
	@warning_ignore("integer_division")
	stamp(img, spr, feet - Vector2i(spr.get_width() / 2, spr.get_height()))
	return spr
