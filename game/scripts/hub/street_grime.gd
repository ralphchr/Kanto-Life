class_name StreetGrime
extends Node3D
## Dirt and wear painted over the street so the plain tiles stop looking brand new: grime at the foot of
## the house walls, dark gutters along both kerbs, tire tracks, oil stains, tar patches and two manholes.
## Everything is a flat quad with a small code-drawn picture. Decoration only: no collision.

const S: float = StreetKit.SIDEWALK_TOP
const F: float = StreetKit.FACADE_Z
const ROAD_Y: float = 0.02
const STREET_X: float = 21.0
const NEAR_CURB_Z: float = 4.9
const FAR_CURB_Z: float = -1.45
const SOOT: Color = Color(0.09, 0.07, 0.06)


func _ready() -> void:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 1218
	_wall_base(rng)
	_gutters(rng)
	_tire_tracks(rng)
	_stains(rng)
	_patches()
	_manholes()


## A dark, streaky band along the bottom of every house front, fading upwards.
func _wall_base(rng: RandomNumberGenerator) -> void:
	var image: Image = _image(16, 24)
	for x: int in range(16):
		var streak: float = 0.55 + 0.45 * rng.randf()
		for y: int in range(24):
			var alpha: float = pow(float(y) / 23.0, 2.2) * 0.5 * streak
			image.set_pixel(x, y, Color(SOOT, _step(alpha)))
	_quad(Vector2(STREET_X * 2.0, 0.9), Vector3(0.0, S + 0.45, F + 0.04), Vector3.ZERO, image, Vector2(STREET_X * 2.0 / 1.2, 1.0))


## Dirt that collects against the kerbs: dark at the kerb, gone half a meter out.
func _gutters(rng: RandomNumberGenerator) -> void:
	var image: Image = _image(64, 10)
	for x: int in range(64):
		for y: int in range(10):
			var alpha: float = pow(1.0 - float(y) / 9.0, 1.6) * 0.42
			if rng.randf() < 0.08:
				alpha += 0.12
			image.set_pixel(x, y, Color(SOOT, _step(alpha)))
	# The texture's top edge points at -z, so the near kerb uses a flipped copy.
	var flipped: Image = image.duplicate()
	flipped.flip_y()
	var repeat: Vector2 = Vector2(STREET_X * 2.0 / 4.0, 1.0)
	_quad(Vector2(STREET_X * 2.0, 0.6), Vector3(0.0, ROAD_Y, FAR_CURB_Z + 0.4), Vector3(-90.0, 0.0, 0.0), image, repeat)
	_quad(Vector2(STREET_X * 2.0, 0.6), Vector3(0.0, ROAD_Y, NEAR_CURB_Z - 0.4), Vector3(-90.0, 0.0, 0.0), flipped, repeat)


## Two pairs of worn strips where the wheels run, broken up so they read as tires and not paint.
func _tire_tracks(rng: RandomNumberGenerator) -> void:
	var lane_z: Array[float] = [0.55, 1.15, 2.65, 3.25]
	for z: float in lane_z:
		var x: float = -19.0 + rng.randf() * 3.0
		while x < 17.0:
			var length: float = 4.0 + rng.randf() * 5.0
			_quad(Vector2(length, 0.3), Vector3(x + length / 2.0, ROAD_Y, z), Vector3(-90.0, 0.0, 0.0), _track_image(int(length * 16.0), rng), Vector2.ONE)
			x += length + 2.0 + rng.randf() * 5.0


func _track_image(width: int, rng: RandomNumberGenerator) -> Image:
	var image: Image = _image(width, 5)
	for x: int in range(width):
		var fade: float = minf(1.0, minf(float(x), float(width - 1 - x)) / 14.0)
		var gap: float = 0.0 if rng.randf() < 0.06 else 1.0
		for y: int in range(5):
			var edge: float = 0.6 if y == 0 or y == 4 else 1.0
			image.set_pixel(x, y, Color(SOOT, _step(0.2 * fade * gap * edge)))
	return image


## Oil drips, in the lanes where cars stop.
func _stains(rng: RandomNumberGenerator) -> void:
	for at: Vector2 in [Vector2(-14.0, 0.9), Vector2(5.5, 2.9), Vector2(14.5, 0.7), Vector2(-7.5, 3.1)]:
		var image: Image = _image(24, 24)
		for x: int in range(24):
			for y: int in range(24):
				var d: float = Vector2(x - 11.5, y - 11.5).length() / 11.5
				var wobble: float = 0.28 * sin(float(x) * 0.9 + at.x) * cos(float(y) * 0.7 + at.y)
				var alpha: float = clampf(1.0 - d + wobble, 0.0, 1.0)
				image.set_pixel(x, y, Color(0.05, 0.04, 0.05, _step(alpha * 0.5)))
		_quad(Vector2(1.1, 1.1), Vector3(at.x, ROAD_Y, at.y), Vector3(-90.0, rng.randf_range(-20.0, 20.0), 0.0), image, Vector2.ONE)


## Tar patches over old holes: a darker rectangle with a thin edge.
func _patches() -> void:
	var image: Image = _image(28, 20)
	for x: int in range(28):
		for y: int in range(20):
			var edge: bool = x == 0 or y == 0 or x == 27 or y == 19
			image.set_pixel(x, y, Color(0.08, 0.08, 0.1, 0.45 if edge else 0.27))
	for at: Vector3 in [Vector3(-9.0, 2.5, 4.0), Vector3(3.0, 0.4, -6.0), Vector3(16.5, 3.2, 8.0)]:
		_quad(Vector2(1.75, 1.25), Vector3(at.x, ROAD_Y + 0.001, at.y), Vector3(-90.0, at.z, 0.0), image, Vector2.ONE)


## A round iron cover: rim, face and cross grooves.
func _manholes() -> void:
	var image: Image = _image(20, 20)
	for x: int in range(20):
		for y: int in range(20):
			var d: float = Vector2(x - 9.5, y - 9.5).length()
			if d > 9.5:
				continue
			var color: Color = Color(0.62, 0.62, 0.66, 1.0) if d > 8.0 else Color(0.42, 0.42, 0.46, 1.0)
			if d <= 8.0 and (x % 5 == 2 or y % 5 == 2):
				color = Color(0.3, 0.3, 0.34, 1.0)
			image.set_pixel(x, y, color)
	for at: Vector2 in [Vector2(-11.5, 3.3), Vector2(12.5, 0.8)]:
		_quad(Vector2(1.1, 1.1), Vector3(at.x, ROAD_Y + 0.002, at.y), Vector3(-90.0, 0.0, 0.0), image, Vector2.ONE)


# ---------------------------------------------------------------- helpers

## Alpha in a few flat steps, so the dirt looks like pixel art and not a smooth gradient.
static func _step(alpha: float) -> float:
	return roundf(clampf(alpha, 0.0, 1.0) * 6.0) / 6.0


static func _image(width: int, height: int) -> Image:
	var image: Image = Image.create(width, height, false, Image.FORMAT_RGBA8)
	image.fill(Color(0.0, 0.0, 0.0, 0.0))
	return image


## A flat picture that darkens what is under it. Unshaded (it only holds color), blended, and it never
## writes depth, so it cannot hide anything or flicker against the surface below.
func _quad(size: Vector2, center: Vector3, degrees: Vector3, image: Image, repeat: Vector2) -> void:
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	material.albedo_texture = ImageTexture.create_from_image(image)
	material.uv1_scale = Vector3(repeat.x, repeat.y, 1.0)
	var mesh: QuadMesh = QuadMesh.new()
	mesh.size = size
	var instance: MeshInstance3D = MeshInstance3D.new()
	instance.mesh = mesh
	instance.material_override = material
	instance.position = center
	instance.rotation_degrees = degrees
	instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(instance)
