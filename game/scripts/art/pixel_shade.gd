class_name PixelShade
extends RefCounted
## Single source of truth for Kanto Life color ramps, cel shading, dither, sel-out
## outlines, and pixel cleanup. Light direction is top-left, slightly in front.

const BAYER_2X2: Array[int] = [0, 2, 3, 1]


## Builds a 5-step hue-shifted ramp: [deep_shadow, shadow, base, light, highlight].
## Shadows shift cool (purple/blue); lights shift warm (yellow/cream).
static func ramp(base: Color, steps: int = 5) -> Array[Color]:
	var out: Array[Color] = []
	var cool_target: Color = Color(0.14, 0.10, 0.24)
	var warm_target: Color = Color(1.0, 0.94, 0.76)

	var deep: Color = base.darkened(0.46).lerp(cool_target, 0.34)
	deep.s = maxf(0.0, deep.s * 0.88)
	var shad: Color = base.darkened(0.22).lerp(cool_target, 0.18)
	var lit: Color = base.lightened(0.18).lerp(warm_target, 0.16)
	var hi: Color = base.lightened(0.38).lerp(warm_target, 0.32)

	if steps <= 4:
		out = [deep, shad, base, lit]
	else:
		out = [deep, shad, base, lit, hi]
	return out


static func skin_ramp(base: Color) -> Array[Color]:
	# Warm reddish-umber shadows (never gray) + warm peach highlights
	var cool_warm_shadow: Color = Color(0.42, 0.16, 0.14)
	var deep: Color = base.darkened(0.42).lerp(cool_warm_shadow, 0.35)
	var shad: Color = base.darkened(0.20).lerp(cool_warm_shadow, 0.20)
	var lit: Color = base.lightened(0.14).lerp(Color(1.0, 0.92, 0.80), 0.20)
	var hi: Color = base.lightened(0.28).lerp(Color(1.0, 0.95, 0.88), 0.30)
	return [deep, shad, base, lit, hi]


static func hair_ramp(base: Color) -> Array[Color]:
	# Black/dark hair gets a subtle cool blue-ish sheen in the highlight
	if base.v < 0.22:
		var deep: Color = Color(0.06, 0.04, 0.10)
		var shad: Color = Color(0.10, 0.08, 0.16)
		var lit: Color = base.lerp(Color(0.28, 0.34, 0.48), 0.35)
		var hi: Color = base.lerp(Color(0.45, 0.54, 0.72), 0.45)
		return [deep, shad, base, lit, hi]
	return ramp(base, 5)


static func cloth_ramp(base: Color) -> Array[Color]:
	return ramp(base, 5)


static func denim_ramp(base: Color) -> Array[Color]:
	return ramp(base.lerp(Color("2b4870"), 0.25), 5)


static func metal_ramp(base: Color) -> Array[Color]:
	var deep: Color = base.darkened(0.50).lerp(Color(0.12, 0.16, 0.28), 0.35)
	var shad: Color = base.darkened(0.24).lerp(Color(0.18, 0.24, 0.38), 0.20)
	var lit: Color = base.lightened(0.24)
	var hi: Color = Color(0.95, 0.97, 1.0)
	return [deep, shad, base, lit, hi]


static func wood_ramp(base: Color) -> Array[Color]:
	return ramp(base, 5)


static func concrete_ramp(base: Color) -> Array[Color]:
	return ramp(base, 5)


static func yero_ramp(base: Color) -> Array[Color]:
	return metal_ramp(base)


static func foliage_ramp(base: Color) -> Array[Color]:
	var deep: Color = base.darkened(0.48).lerp(Color(0.10, 0.18, 0.26), 0.35)
	var shad: Color = base.darkened(0.24).lerp(Color(0.14, 0.24, 0.28), 0.20)
	var lit: Color = base.lightened(0.18).lerp(Color(0.92, 0.96, 0.42), 0.18)
	var hi: Color = base.lightened(0.32).lerp(Color(0.98, 0.98, 0.62), 0.28)
	return [deep, shad, base, lit, hi]


static func glass_ramp(base: Color) -> Array[Color]:
	return metal_ramp(base.lerp(Color("78c8e0"), 0.35))


static func rubber_ramp(base: Color) -> Array[Color]:
	return ramp(base, 4)


static func paper_ramp(base: Color) -> Array[Color]:
	return ramp(base, 4)


## Cel-shaded cylinder (vertical axis, top-left lit + 1px bounce light on right).
static func shade_cylinder(img: Image, rect: Rect2i, r: Array[Color]) -> void:
	if rect.size.x <= 0 or rect.size.y <= 0:
		return
	var w: int = rect.size.x
	for y: int in range(rect.position.y, rect.end.y):
		for x: int in range(rect.position.x, rect.end.x):
			var u: float = float(x - rect.position.x) / float(maxi(1, w - 1))
			var col: Color = r[2]
			if u < 0.22:
				col = r[3]
			elif u > 0.85 and w >= 4:
				col = r[2]  # subtle bounce light on far shadow edge
			elif u > 0.62:
				col = r[1]
			img.set_pixel(x, y, col)


## Cel-shaded box (top & left edge lit, bottom & right shaded).
static func shade_box(img: Image, rect: Rect2i, r: Array[Color]) -> void:
	if rect.size.x <= 0 or rect.size.y <= 0:
		return
	img.fill_rect(rect, r[2])
	img.fill_rect(Rect2i(rect.position.x, rect.position.y, rect.size.x, 1), r[3])
	img.fill_rect(Rect2i(rect.position.x, rect.position.y, 1, rect.size.y), r[3])
	img.fill_rect(Rect2i(rect.position.x, rect.end.y - 1, rect.size.x, 1), r[1])
	img.fill_rect(Rect2i(rect.end.x - 1, rect.position.y, 1, rect.size.y), r[1])


## 4-band cel-shaded sphere with top-left highlight & specular dot.
static func shade_sphere(img: Image, center: Vector2, radius: float, r: Array[Color], glossy: bool = false) -> void:
	var light_dir: Vector2 = Vector2(-0.6, -0.7).normalized()
	for y: int in range(img.get_height()):
		for x: int in range(img.get_width()):
			var d: Vector2 = (Vector2(x + 0.5, y + 0.5) - center) / radius
			if d.length_squared() > 1.0:
				continue
			var ndotl: float = d.dot(light_dir)
			var col: Color = r[2]
			if ndotl > 0.45:
				col = r[4] if (glossy and ndotl > 0.72 and r.size() > 4) else r[3]
			elif ndotl < -0.35:
				col = r[0]
			elif ndotl < 0.0:
				col = r[1]
			img.set_pixel(x, y, col)


static func specular_dot(img: Image, at: Vector2i, color: Color = Color("fffaf0")) -> void:
	if Rect2i(Vector2i.ZERO, img.get_size()).has_point(at):
		img.set_pixelv(at, color)


## Soft 2x2 dithered contact shadow under an object resting on the ground.
static func contact_shadow(img: Image, y: int, x0: int, x1: int, col: Color = Color(0.10, 0.08, 0.18, 0.45)) -> void:
	if y < 0 or y >= img.get_height():
		return
	for x: int in range(maxi(0, x0), mini(img.get_width(), x1 + 1)):
		if (x + y) % 2 == 0:
			img.set_pixel(x, y, col)


## Ordered 2x2 Bayer dither band between col_a and col_b.
static func dither_edge(img: Image, rect: Rect2i, col_a: Color, col_b: Color, ratio: float = 0.5) -> void:
	for y: int in range(maxi(0, rect.position.y), mini(img.get_height(), rect.end.y)):
		for x: int in range(maxi(0, rect.position.x), mini(img.get_width(), rect.end.x)):
			var threshold: float = float(BAYER_2X2[(y % 2) * 2 + (x % 2)] + 1) / 5.0
			img.set_pixel(x, y, col_b if ratio >= threshold else col_a)


## Colored selective outline using a darkened shade of the neighboring pixel.
static func sel_out(img: Image, darken_amount: float = 0.48) -> void:
	var source: Image = img.duplicate() as Image
	var bounds: Rect2i = Rect2i(Vector2i.ZERO, source.get_size())
	for y: int in range(bounds.size.y):
		for x: int in range(bounds.size.x):
			if source.get_pixel(x, y).a > 0.0:
				continue
			for step: Vector2i in [Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP]:
				var next: Vector2i = Vector2i(x, y) + step
				if bounds.has_point(next):
					var neighbor: Color = source.get_pixelv(next)
					if neighbor.a > 0.0:
						var r: Array[Color] = ramp(neighbor, 5)
						var line_col: Color = r[0].darkened(darken_amount * 0.25)
						line_col.a = 1.0
						img.set_pixel(x, y, line_col)
						break


## Removes isolated 1px orphan pixels with zero orthogonal opaque neighbors.
static func cleanup(img: Image) -> void:
	var source: Image = img.duplicate() as Image
	var bounds: Rect2i = Rect2i(Vector2i.ZERO, source.get_size())
	for y: int in range(bounds.size.y):
		for x: int in range(bounds.size.x):
			if source.get_pixel(x, y).a <= 0.0:
				continue
			var neighbors: int = 0
			for step: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
				var next: Vector2i = Vector2i(x, y) + step
				if bounds.has_point(next) and source.get_pixelv(next).a > 0.0:
					neighbors += 1
			if neighbors == 0:
				img.set_pixel(x, y, Color(0, 0, 0, 0))
