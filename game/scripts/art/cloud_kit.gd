class_name CloudKit
extends RefCounted
## Pixel-art clouds built from overlapping round puffs on a flat base: a lit top edge, a shaded
## underside, four tones with dithered steps between them, and a few wisps. Seeded and cached.
## Used by the title and story backdrops (TitleArt.clouds) and the hub sky.

enum Kind { CUMULUS, STRATUS, CIRRUS, SUNSET }
enum Tone { DAY, SUNSET, NIGHT }

## Per tone: lit edge, light body, mid shade, underside.
const TONES: Dictionary = {
	Tone.DAY: [Color("ffffff"), Color("e6eefa"), Color("bccce6"), Color("9a9cc8")],
	Tone.SUNSET: [Color("ffe9b4"), Color("ffb48e"), Color("d8687e"), Color("8c4a8e")],
	Tone.NIGHT: [Color("9fb0dc"), Color("62709f"), Color("424d82"), Color("2e3668")],
}
## Light direction (x right, y down, z toward the viewer), already normalized enough for a dot product.
const LIGHT: Vector3 = Vector3(-0.3, -0.8, 0.5)
const BAYER: Array[int] = [0, 8, 2, 10, 12, 4, 14, 6, 3, 11, 1, 9, 15, 7, 13, 5]

static var _cache: Dictionary = {}


## One cloud on a transparent background. `seed_value` picks the puff layout.
static func sprite(kind: Kind, width: int, height: int, seed_value: int, tone: Tone) -> Image:
	var key: String = "s%d_%d_%d_%d_%d" % [kind, width, height, seed_value, tone]
	if _cache.has(key):
		return _cache[key] as Image
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = seed_value
	var img: Image = Image.create_empty(width, height, false, Image.FORMAT_RGBA8)
	var tones: Array = TONES[Tone.SUNSET if kind == Kind.SUNSET else tone]
	if kind == Kind.CIRRUS:
		_cirrus(img, rng, tones)
	else:
		var puffs: Array[Vector4] = _stratus_puffs(width, height, rng) if kind == Kind.STRATUS else _cumulus_puffs(width, height, rng)
		_shade(img, puffs, height - 4, tones, kind == Kind.SUNSET)
		_wisps(img, rng, height - 4, width, tones)
	_cache[key] = img
	return img


## The same cloud as a flat dark shape for the ground (the colour is solid, the alpha is the cloud's outline).
static func shadow(kind: Kind, width: int, height: int, seed_value: int) -> Image:
	var key: String = "w%d_%d_%d_%d" % [kind, width, height, seed_value]
	if not _cache.has(key):
		var img: Image = sprite(kind, width, height, seed_value, Tone.DAY).duplicate() as Image
		for y: int in range(height):
			for x: int in range(width):
				img.set_pixel(x, y, Color(1, 1, 1, img.get_pixel(x, y).a))
		_cache[key] = img
	return _cache[key] as Image


## A layer that wraps horizontally: `count` clouds of `kind` scattered between two heights.
static func layer(size: Vector2i, kind: Kind, count: int, seed_value: int, tone: Tone, y_min: int, y_max: int, cloud_width: int = 90) -> Image:
	var key: String = "l%d_%d_%d_%d_%d_%d_%d_%d_%d" % [size.x, size.y, kind, count, seed_value, tone, y_min, y_max, cloud_width]
	if _cache.has(key):
		return _cache[key] as Image
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = seed_value
	var img: Image = Image.create_empty(size.x, size.y, false, Image.FORMAT_RGBA8)
	for i: int in range(count):
		var w: int = int(cloud_width * rng.randf_range(0.7, 1.3))
		var h: int = maxi(8, int(w * (0.18 if kind == Kind.STRATUS else 0.45)))
		var cloud: Image = sprite(kind, w, h, seed_value * 31 + i, tone)
		var x: int = int((i + rng.randf_range(0.0, 0.7)) * size.x / float(count))
		var y: int = rng.randi_range(y_min, y_max) - h
		for wrap: int in [-size.x, 0, size.x]:
			img.blend_rect(cloud, Rect2i(0, 0, w, h), Vector2i(x + wrap, y))
	_cache[key] = img
	return img


## Every variant in day and sunset tones on a plain sky, for looking at.
static func sheet() -> Image:
	var img: Image = Image.create_empty(560, 300, false, Image.FORMAT_RGBA8)
	img.fill_rect(Rect2i(0, 0, 560, 150), Color("78a8e0"))
	img.fill_rect(Rect2i(0, 150, 560, 150), Color("3a2a64"))
	var kinds: Array[Kind] = [Kind.CUMULUS, Kind.STRATUS, Kind.CIRRUS, Kind.SUNSET]
	for row: int in range(2):
		for index: int in range(kinds.size()):
			var tone: Tone = Tone.DAY if row == 0 else Tone.SUNSET
			var cloud: Image = sprite(kinds[index], 120, 54, 7 + index, tone)
			img.blend_rect(cloud, Rect2i(0, 0, 120, 54), Vector2i(index * 138 + 4, row * 150 + 40))
	return img


# ---------------------------------------------------------------- puff layouts

## 3 to 7 round puffs, tallest in the middle, all sitting on the flat base.
static func _cumulus_puffs(width: int, height: int, rng: RandomNumberGenerator) -> Array[Vector4]:
	var puffs: Array[Vector4] = []
	var base: float = height - 4.0
	var count: int = rng.randi_range(3, 7)
	var max_r: float = minf(height * 0.62, width * 0.26)
	for i: int in range(count):
		var f: float = (i + 0.5) / count
		var hump: float = 1.0 - absf(f - 0.5) * 1.1
		var r: float = maxf(4.0, max_r * hump * rng.randf_range(0.45, 1.0))
		var cx: float = lerpf(max_r * 0.9, width - max_r * 0.9, f) + rng.randf_range(-3.0, 3.0)
		puffs.append(Vector4(cx, base - r * rng.randf_range(0.45, 0.8), r, r))
	# a low, wide skirt that gives the cloud its flat bottom
	puffs.append(Vector4(width * 0.5, base - 2.0, width * 0.4, 5.0))
	return puffs


## Long, flat streaks: wide thin ellipses stacked a little off each other.
static func _stratus_puffs(width: int, height: int, rng: RandomNumberGenerator) -> Array[Vector4]:
	var puffs: Array[Vector4] = []
	var base: float = height - 4.0
	for i: int in range(4):
		var rx: float = width * rng.randf_range(0.18, 0.4)
		var cx: float = rng.randf_range(rx, width - rx)
		var ry: float = rng.randf_range(2.5, maxf(3.0, height * 0.32))
		puffs.append(Vector4(cx, base - ry * 0.5 - float(i % 2) * 2.0, rx, ry))
	return puffs


# ---------------------------------------------------------------- shading

## Fills the union of the puffs: sphere lighting from the top left plus a darker underside, quantised to
## four tones with a dithered step, then a lit rim on the top edge and a dark line along the flat base.
static func _shade(img: Image, puffs: Array[Vector4], base: int, tones: Array, rim_glow: bool) -> void:
	var w: int = img.get_width()
	var h: int = img.get_height()
	var light: Vector3 = LIGHT.normalized()
	var lit: PackedFloat32Array = PackedFloat32Array()
	lit.resize(w * h)
	lit.fill(-1.0)
	var top: int = h
	for y: int in range(h):
		if y > base:
			break
		for x: int in range(w):
			# the puff this pixel sits deepest in lights it, so each puff reads as its own bump
			var best: float = -1.0
			var deepest: float = 2.0
			for p: Vector4 in puffs:
				var dx: float = (x + 0.5 - p.x) / p.z
				var dy: float = (y + 0.5 - p.y) / p.w
				var d2: float = dx * dx + dy * dy
				if d2 <= 1.0 and d2 < deepest:
					deepest = d2
					best = Vector3(dx, dy, sqrt(1.0 - d2)).dot(light) * 0.5 + 0.5
			if best >= 0.0:
				lit[y * w + x] = best
				top = mini(top, y)
	var span: float = maxf(1.0, float(base - top))
	for y: int in range(top, base + 1):
		for x: int in range(w):
			var l: float = lit[y * w + x]
			if l < 0.0:
				continue
			var up_free: bool = y == 0 or lit[(y - 1) * w + x] < 0.0
			var v: float = (l * 0.7 + (1.0 - float(y - top) / span) * 0.3 - 0.3) / 0.45
			var level: float = clampf(v, 0.0, 0.999) * 3.0
			var lo: int = int(level)
			var frac: float = clampf((level - lo - 0.3) / 0.4, 0.0, 1.0)
			var step: int = lo - (1 if frac < (BAYER[(y % 4) * 4 + (x % 4)] + 0.5) / 16.0 and lo > 0 and frac > 0.0 else 0)
			# tones: 0 lit edge, 1 body, 2 mid shade, 3 underside
			var tone_index: int = 3 - step
			var col: Color = tones[tone_index]
			if up_free:
				col = tones[0]
			elif rim_glow and y >= 2 and lit[(y - 2) * w + x] < 0.0:
				col = tones[0]
			elif y == base:
				col = tones[3]
			img.set_pixel(x, y, col)


## Thin streaks drifting off the lower edge, half transparent.
static func _wisps(img: Image, rng: RandomNumberGenerator, base: int, width: int, tones: Array) -> void:
	for i: int in range(rng.randi_range(2, 4)):
		@warning_ignore("integer_division")
		var len: int = rng.randi_range(6, maxi(8, width / 4))
		var x0: int = rng.randi_range(0, maxi(0, width - len))
		var y: int = clampi(base + rng.randi_range(1, 3), 0, img.get_height() - 1)
		var col: Color = tones[2]
		for k: int in range(len):
			if (k + i) % 5 != 4:
				img.set_pixel(x0 + k, y, Color(col, 0.7 - 0.5 * float(k) / len))


## Small scattered dashes and curved streaks, one or two pixels thick.
static func _cirrus(img: Image, rng: RandomNumberGenerator, tones: Array) -> void:
	var w: int = img.get_width()
	var h: int = img.get_height()
	for i: int in range(rng.randi_range(3, 5)):
		@warning_ignore("integer_division")
		var len: int = rng.randi_range(w / 6, w / 3)
		var x0: int = rng.randi_range(0, maxi(0, w - len))
		var y0: float = rng.randf_range(4.0, h - 6.0)
		var bend: float = rng.randf_range(-0.12, 0.12)
		for k: int in range(len):
			var y: int = clampi(int(y0 + bend * k + sin(k * 0.3) * 1.2), 0, h - 2)
			var fade: float = 1.0 - absf(k / float(len) - 0.4) * 1.2
			img.set_pixel(x0 + k, y, Color(tones[1], clampf(fade, 0.15, 0.95)))
			if k % 3 != 0:
				img.set_pixel(x0 + k, y + 1, Color(tones[2], clampf(fade * 0.7, 0.1, 0.7)))
