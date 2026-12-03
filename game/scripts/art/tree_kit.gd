class_name TreeKit
extends RefCounted
## Tropical Filipino street trees and foliage built from crossed pixel-art quads
## and slim trunks, replacing chunky leaf cubes (BRIEF §3). Meshes and materials are cached.

static var _mat_coconut: StandardMaterial3D = null
static var _mat_mango: StandardMaterial3D = null
static var _mat_banana: StandardMaterial3D = null
static var _mat_bamboo: StandardMaterial3D = null
static var _mat_backdrop: StandardMaterial3D = null
static var _mat_stem: StandardMaterial3D = null


static func _ensure_materials() -> void:
	if _mat_coconut != null:
		return
	_mat_coconut = _foliage_mat(_coconut_frond_tex())
	_mat_mango = _foliage_mat(_mango_canopy_tex())
	_mat_banana = _foliage_mat(_banana_leaf_tex())
	_mat_bamboo = _foliage_mat(_bamboo_leaf_tex())
	_mat_backdrop = _foliage_mat(_backdrop_tex(), Color(0.68, 0.78, 0.68))
	_mat_stem = BlockKit.flat(PixelTextures.GREEN.darkened(0.15))


static func _foliage_mat(tex: Texture2D, tint: Color = Color.WHITE) -> StandardMaterial3D:
	var mat: StandardMaterial3D = BlockKit.picture(tex)
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.albedo_color = tint
	return mat


## Tall coconut palm with slightly curved trunk, coconuts, and 6 radiating frond quads.
static func coconut_palm(k: StreetKit, at: Vector3, scale: float = 1.0) -> void:
	_ensure_materials()
	var h: float = 3.8 * scale
	# Curved 3-segment trunk
	for seg: int in range(3):
		var y: float = (seg + 0.5) * (h / 3.0)
		var lean_x: float = seg * 0.14 * scale
		k.cylinder(0.14 * scale * (1.0 - seg * 0.12), h / 3.0 + 0.05,
			at + Vector3(lean_x, y, 0.0), k.dark_wood, Vector3(0.0, 0.0, -5.0 * seg))
	var crown: Vector3 = at + Vector3(0.28 * scale, h, 0.0)
	# Coconuts under the crown
	for c: int in range(3):
		var ang: float = TAU * c / 3.0
		k.box(Vector3.ONE * 0.22 * scale, crown + Vector3(cos(ang) * 0.18, -0.15, sin(ang) * 0.18) * scale, k.wood)
	# 6 radiating palm fronds
	for i: int in range(6):
		var yaw: float = i * 60.0 + k.rng.randf_range(-10.0, 10.0)
		var dir: Vector3 = Vector3(cos(deg_to_rad(yaw)), 0.0, sin(deg_to_rad(yaw)))
		k.quad(Vector2(2.2 * scale, 1.1 * scale), crown + dir * (1.0 * scale) + Vector3(0.0, 0.1 * scale, 0.0),
			_mat_coconut, Vector3(-22.0, -yaw + 90.0, 0.0))


## Broad mango tree with crossed pixel-art canopy planes.
static func mango_tree(k: StreetKit, at: Vector3, scale: float = 1.0) -> void:
	_ensure_materials()
	k.cylinder(0.22 * scale, 2.2 * scale, at + Vector3(0.0, 1.1 * scale, 0.0), k.dark_wood)
	var top: Vector3 = at + Vector3(0.0, 2.7 * scale, 0.0)
	for i: int in range(3):
		var yaw: float = i * 60.0 + k.rng.randf_range(-8.0, 8.0)
		k.quad(Vector2(3.2 * scale, 2.4 * scale), top + Vector3(0.0, (i - 1) * 0.18 * scale, 0.0),
			_mat_mango, Vector3(0.0, yaw, 0.0))
	# Horizontal crown cap so it reads full from the 30-degree camera
	k.quad(Vector2(2.8 * scale, 2.4 * scale), top + Vector3(0.0, 0.4 * scale, 0.0),
		_mat_mango, Vector3(-70.0, 0.0, 0.0))


## Banana plant: green pseudostem + 5 drooping broad leaf quads.
static func banana_plant(k: StreetKit, at: Vector3, scale: float = 1.0) -> void:
	_ensure_materials()
	k.cylinder(0.11 * scale, 1.1 * scale, at + Vector3(0.0, 0.55 * scale, 0.0), _mat_stem)
	var top: Vector3 = at + Vector3(0.0, 1.1 * scale, 0.0)
	for i: int in range(5):
		var yaw: float = i * 72.0 + 18.0
		var dir: Vector3 = Vector3(cos(deg_to_rad(yaw)), 0.0, sin(deg_to_rad(yaw)))
		k.quad(Vector2(1.35 * scale, 0.68 * scale), top + dir * (0.55 * scale),
			_mat_banana, Vector3(-12.0, -yaw + 90.0, 0.0))


## Bamboo clump: 5 slender culms + wispy leaf sprays.
static func bamboo_clump(k: StreetKit, at: Vector3, scale: float = 1.0) -> void:
	_ensure_materials()
	for i: int in range(5):
		var off: Vector3 = Vector3(k.rng.randf_range(-0.35, 0.35), 0.0, k.rng.randf_range(-0.25, 0.25)) * scale
		var h: float = k.rng.randf_range(2.8, 4.0) * scale
		var tilt: float = k.rng.randf_range(-6.0, 6.0)
		k.cylinder(0.055 * scale, h, at + off + Vector3(0.0, h * 0.5, 0.0), _mat_stem, Vector3(0.0, 0.0, tilt))
		k.quad(Vector2(1.4 * scale, 1.0 * scale), at + off + Vector3(0.0, h - 0.2 * scale, 0.0),
			_mat_bamboo, Vector3(0.0, i * 36.0, 0.0))


## Overlapping pixel-art tree silhouette quads replacing the flat backdrop block wall.
static func backdrop_foliage(k: StreetKit) -> void:
	_ensure_materials()
	for i: int in range(18):
		var x: float = -54.0 + i * 6.4
		var h: float = 9.0 + (i % 3) * 1.6
		k.quad(Vector2(8.0, h), Vector3(x, h * 0.42, -16.8 - (i % 2) * 0.6), _mat_backdrop)


# ---------------------------------------------------------------- pixel-art textures

static func _coconut_frond_tex() -> ImageTexture:
	var img: Image = Image.create(32, 16, false, Image.FORMAT_RGBA8)
	var mid: Color = PixelTextures.LEAF
	var dark: Color = PixelTextures.LEAF.darkened(0.28)
	var light: Color = PixelTextures.LEAF.lightened(0.22)
	# Central arching spine
	for x: int in range(1, 31):
		var y: int = 3 + int(float(x * x) / 110.0)
		if y < 15:
			img.set_pixel(x, y, light)
			for len_y: int in range(1, 5 + (x % 3)):
				if y + len_y < 16:
					img.set_pixel(x, y + len_y, mid if x % 2 == 0 else dark)
	PixelTextures.outline(img, PixelTextures.INK)
	return ImageTexture.create_from_image(img)


static func _mango_canopy_tex() -> ImageTexture:
	var img: Image = Image.create(32, 24, false, Image.FORMAT_RGBA8)
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 303
	var tones: Array[Color] = [PixelTextures.LEAF, PixelTextures.LEAF.darkened(0.25), PixelTextures.LEAF.lightened(0.18)]
	var center: Vector2 = Vector2(16.0, 12.0)
	for y: int in range(1, 23):
		for x: int in range(1, 31):
			var d: float = ((Vector2(x, y) - center) / Vector2(14.0, 10.0)).length()
			if d + rng.randf_range(-0.18, 0.18) <= 0.92:
				img.set_pixel(x, y, tones[rng.randi_range(0, 2)])
	# A few small golden mangoes
	for at: Vector2i in [Vector2i(10, 14), Vector2i(21, 11), Vector2i(16, 17)]:
		img.fill_rect(Rect2i(at, Vector2i(2, 2)), PixelTextures.YELLOW)
	PixelTextures.outline(img, PixelTextures.INK)
	return ImageTexture.create_from_image(img)


static func _banana_leaf_tex() -> ImageTexture:
	var img: Image = Image.create(24, 12, false, Image.FORMAT_RGBA8)
	var light: Color = PixelTextures.LEAF.lightened(0.24)
	var mid: Color = PixelTextures.LEAF.lightened(0.08)
	for x: int in range(1, 23):
		var half_h: int = 4 if (x > 4 and x < 19) else 2
		for dy: int in range(-half_h, half_h + 1):
			if x % 6 == 0 and dy > 1:
				continue  # natural leaf tear
			img.set_pixel(x, 6 + dy, light if dy == 0 else mid)
	PixelTextures.outline(img, PixelTextures.INK)
	return ImageTexture.create_from_image(img)


static func _bamboo_leaf_tex() -> ImageTexture:
	var img: Image = Image.create(24, 16, false, Image.FORMAT_RGBA8)
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 404
	for _s: int in range(16):
		var sx: int = rng.randi_range(3, 20)
		var sy: int = rng.randi_range(2, 13)
		for dx: int in range(4):
			if sx + dx < 23:
				img.set_pixel(sx + dx, sy, PixelTextures.LEAF.lightened(0.2) if dx < 2 else PixelTextures.GREEN)
	PixelTextures.outline(img, PixelTextures.INK)
	return ImageTexture.create_from_image(img)


static func _backdrop_tex() -> ImageTexture:
	var img: Image = Image.create(64, 32, false, Image.FORMAT_RGBA8)
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 505
	var tones: Array[Color] = [PixelTextures.LEAF, PixelTextures.LEAF.darkened(0.22), PixelTextures.GREEN]
	for y: int in range(32):
		for x: int in range(64):
			var wave: float = 8.0 + sin(x * 0.22) * 4.0 + cos(x * 0.45) * 2.5
			if float(y) >= wave:
				img.set_pixel(x, y, tones[rng.randi_range(0, 2)])
	return ImageTexture.create_from_image(img)
