class_name StreetBacklot
extends Node3D
## Everything behind the row of houses: the back-lane lots (chapel, water tank, roof decks), a second
## row of roofs, hillside houses and hazy hills, plus their cheap motion (windows lighting one by one,
## the chapel parol, birds, cooking smoke, a cat's tail, fireworks). Static blocks go into the street
## kit's current group and are merged; moving things are MultiMeshes so the merger leaves them alone.
## Uses its own fixed-seed generator, so the street's sequence is untouched. Nothing here can be reached.

## Lane lights and hills stay behind this line, out of the player's world.
const LANE_Z: float = -8.3
const CHAPEL_X: float = 3.0
## Ridge layers, nearest first: z, mean height, swing, haze toward the sky.
const HILLS: Array[Vector4] = [Vector4(-27.0, 2.6, 0.7, 0.14), Vector4(-36.0, 4.6, 1.3, 0.34), Vector4(-47.0, 7.6, 1.8, 0.56)]
const HILL_GREENS: Array[Color] = [Color("3d6b38"), Color("47725a"), Color("55708a")]
const BIRDS: int = 6
const PUFFS: int = 9
const SPARKS: int = 36
const BURSTS: int = 3

const WINDOW_SHADER: String = """
shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled;
uniform float dusk;
uniform vec3 daylight;
varying float threshold;

void vertex() {
	threshold = INSTANCE_CUSTOM.r;
}

void fragment() {
	bool frame = UV.x < 0.08 || UV.x > 0.92 || UV.y < 0.1 || UV.y > 0.9 || abs(UV.x - 0.5) < 0.05;
	vec3 glass = mix(vec3(0.05, 0.09, 0.16), vec3(0.12, 0.2, 0.3), step(UV.y, UV.x)) * daylight;
	vec3 glow = mix(vec3(1.0, 0.5, 0.15), vec3(1.0, 0.82, 0.45), fract(threshold * 7.0)) * 1.3;
	vec3 col = dusk > threshold ? glow : glass;
	ALBEDO = frame ? vec3(0.07, 0.04, 0.03) * (daylight + 0.3) : col;
}
"""

var _k: StreetKit
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()
var _windows: Array[Transform3D] = []
var _mats: Dictionary = {}

var _window_material: ShaderMaterial
var _hill_mats: Array[StandardMaterial3D] = []
var _house_mat: StandardMaterial3D
var _star_mat: StandardMaterial3D
var _parol: MultiMeshInstance3D
var _parol_glow: StandardMaterial3D
var _tail: MultiMeshInstance3D
var _birds: MultiMeshInstance3D
var _smoke: MultiMeshInstance3D
var _smoke_at: Vector3 = Vector3(14.4, 2.9, -9.2)
var _sparks: MultiMeshInstance3D
var _burst_origin: PackedVector3Array = PackedVector3Array()
var _burst_age: PackedFloat32Array = PackedFloat32Array()
var _burst_hue: PackedColorArray = PackedColorArray()
var _time: float = 0.0
var _hour: float = 9.0


func _init(kit: StreetKit) -> void:
	_k = kit
	_rng.seed = 2412
	name = "Backlot"


func _ready() -> void:
	add_to_group(&"sky_backdrop")  # DayLighting's clock, and paused with the sky during activities


# ---------------------------------------------------------------- back-lane lots

## One lot of the first back row. `x`, `z` and `height` come from the street's own generator.
func lot(index: int, x: float, z: float, height: float) -> void:
	match index:
		4:
			_tank_house(x, z)
		5:
			_roof_deck(x, z)
		7:
			_chapel(CHAPEL_X, z)
		9:
			_house(x, z, height - 0.3, index)
			_cooking_shed(_smoke_at)
		_:
			_house(x, z, height - 0.25, index)
			if index == 8:
				_cat(Vector3(x - 0.6, height + 0.55, z + 0.9))
			elif index == 10:
				_rooster(Vector3(x - 1.2, height + 0.55, z + 0.9))


## Where the street's tree beside a lot goes, so none stands in front of the chapel or the tank.
func tree_offset(index: int) -> float:
	return {3: 1.9, 4: 2.6, 6: 1.6, 7: 8.2}.get(index, 3.0)


func _house(x: float, z: float, height: float, index: int) -> void:
	var walls: Array[Color] = [Color("e0b890"), Color("8fc0b8"), Color("c4a0c8"), Color("e8cc78"), Color("d89080"), Color("a8c078")]
	var roofs: Array[Material] = [_k.rusty, _k.zinc, _yero(Color("8fc0a0")), _yero(Color("d8786a"))]
	var wall: Material = _k.painted(walls[index % walls.size()])
	var roof: Material = roofs[index % roofs.size()]
	var front: float = z + 1.4
	_k.box(Vector3(4.2, height, 2.8), Vector3(x, height / 2.0, z), wall)
	_k.box(Vector3(4.24, 0.12, 2.84), Vector3(x, height - 0.06, z), _flat(Color("4a3428")))
	match index % 3:
		0:  # gable to the street
			_k.prism(Vector3(4.5, 1.0, 3.1), Vector3(x, height + 0.5, z), roof)
			_k.prism(Vector3(3.5, 0.72, 0.1), Vector3(x, height + 0.34, z + 1.54), wall)
		1:  # lean-to yero with a ridge cap
			_k.box(Vector3(4.6, 0.1, 3.4), Vector3(x, height + 0.34, z), roof, Vector3(15.0, 0.0, 0.0))
			_k.box(Vector3(4.6, 0.1, 0.18), Vector3(x, height + 0.78, z - 1.62), _k.zinc)
			_antenna(Vector3(x + 1.4, height + 0.6, z - 0.6))
		_:  # flat roof with a parapet, a drum and a potted plant
			_k.box(Vector3(4.4, 0.28, 0.16), Vector3(x, height + 0.14, front), _k.curb)
			_k.box(Vector3(4.4, 0.1, 3.0), Vector3(x, height + 0.03, z), _k.block)
			_k.cylinder(0.34, 0.7, Vector3(x - 1.3, height + 0.44, z), _flat(Color("3f6fa8")))
			_plant(Vector3(x + 0.7, height + 0.28, front))
			_antenna(Vector3(x + 1.6, height, z - 0.4))
	for side: float in [-1.05, 1.05]:
		_window(Vector3(x + side, height - 0.62, front + 0.03), 0.8, 0.66)


func _antenna(at: Vector3) -> void:
	_k.box(Vector3(0.05, 1.5, 0.05), at + Vector3(0.0, 0.75, 0.0), _k.iron)
	for bar: int in range(3):
		_k.box(Vector3(0.7 - bar * 0.16, 0.04, 0.04), at + Vector3(0.0, 1.05 + bar * 0.2, 0.0), _k.iron)


func _plant(at: Vector3) -> void:
	_k.cylinder(0.13, 0.22, at + Vector3(0.0, 0.11, 0.0), _flat(Color("b8603c")))
	_k.box(Vector3(0.34, 0.24, 0.24), at + Vector3(0.0, 0.34, 0.0), _k.leaves)
	_k.box(Vector3(0.08, 0.08, 0.08), at + Vector3(0.1, 0.46, 0.1), _flat(PixelTextures.RED))


## A water tank on a braced steel tower, over a low house.
func _tank_house(x: float, z: float) -> void:
	_house(x + 0.3, z, 2.0, 3)
	var at: Vector3 = Vector3(x - 1.0, 0.0, z + 1.9)
	var steel: Material = _flat(Color("6a6e7c"))
	for dx: float in [-0.6, 0.6]:
		for dz: float in [-0.4, 0.4]:
			_k.box(Vector3(0.09, 3.1, 0.09), at + Vector3(dx, 1.55, dz), steel)
		for dz: float in [-0.4, 0.4]:
			_k.box(Vector3(0.05, 1.6, 0.05), at + Vector3(0.0, 2.35, dz), steel, Vector3(0.0, 0.0, 48.0 if dx > 0.0 else -48.0))
	_k.box(Vector3(1.6, 0.1, 1.1), at + Vector3(0.0, 3.1, 0.0), steel)
	_k.cylinder(0.72, 0.95, at + Vector3(0.0, 3.62, 0.0), _flat(Color("4a86c0")))
	for band: float in [3.3, 3.92]:
		_k.cylinder(0.75, 0.08, at + Vector3(0.0, band, 0.0), _flat(Color("2f5a8a")))
	_k.cylinder(0.3, 0.14, at + Vector3(0.0, 4.16, 0.0), _flat(Color("8fc0e8")))


## A two-storey house with the washing out on its roof.
func _roof_deck(x: float, z: float) -> void:
	_house(x, z, 2.7, 2)
	var front: float = z + 1.2
	for dx: float in [-1.9, 1.9]:
		_k.box(Vector3(0.09, 1.2, 0.09), Vector3(x + dx, 3.3, front), _k.dark_wood)
	_k.box(Vector3(3.8, 0.025, 0.025), Vector3(x, 3.82, front), _k.black)
	var cloth: Array[Color] = [Color("f4ecd8"), PixelTextures.RED, PixelTextures.BLUE, PixelTextures.YELLOW, PixelTextures.PINK]
	for i: int in range(5):
		var tall: float = 0.62 if i % 2 == 0 else 0.44
		_k.box(Vector3(0.46, tall, 0.04), Vector3(x - 1.4 + i * 0.68, 3.8 - tall / 2.0, front), _flat(cloth[i]))


## A small stone chapel with a bell tower; its parol hangs from the gable and sways.
func _chapel(x: float, z: float) -> void:
	var stone: Material = _tiled(&"stone", PixelTextures.hollow_block(), Color(1.22, 1.14, 0.98))
	var trim: Material = _flat(Color("f2e6c8"))
	var tiles: Material = _yero(Color("c8604a"))
	var front: float = z + 1.3
	var nave: float = x - 0.5
	_k.box(Vector3(3.2, 2.7, 2.6), Vector3(nave, 1.35, z), stone)
	_k.box(Vector3(3.4, 0.14, 2.8), Vector3(nave, 2.74, z), trim)
	_k.prism(Vector3(3.5, 1.3, 2.9), Vector3(nave, 3.45, z), tiles)
	_k.prism(Vector3(2.8, 1.0, 0.1), Vector3(nave, 3.28, z + 1.46), stone)
	_cross(Vector3(nave, 4.1, z + 1.42), trim)
	_k.box(Vector3(0.9, 1.5, 0.08), Vector3(nave, 0.75, front + 0.02), _k.dark_wood)
	_k.cylinder(0.45, 0.08, Vector3(nave, 1.5, front + 0.02), _k.dark_wood, Vector3(90.0, 0.0, 0.0))
	for side: float in [-1.0, 1.0]:
		var wx: float = nave + side * 1.0
		_k.box(Vector3(0.6, 0.9, 0.06), Vector3(wx, 1.85, front + 0.02), trim)
		_k.cylinder(0.3, 0.06, Vector3(wx, 2.3, front + 0.02), trim, Vector3(90.0, 0.0, 0.0))
		var glass: Material = _k.bulb(Color("ffc060"), 1.6, Color("4a6a9a"))
		_k.box(Vector3(0.42, 0.74, 0.04), Vector3(wx, 1.85, front + 0.07), glass)
		_k.cylinder(0.21, 0.04, Vector3(wx, 2.24, front + 0.07), glass, Vector3(90.0, 0.0, 0.0))
	# Bell tower: shaft, open belfry, bell, pointed roof and cross.
	var tower: float = x + 1.7
	_k.box(Vector3(1.3, 3.8, 1.3), Vector3(tower, 1.9, z + 0.6), stone)
	_k.box(Vector3(1.5, 0.14, 1.5), Vector3(tower, 3.85, z + 0.6), trim)
	for dx: float in [-0.52, 0.52]:
		for dz: float in [-0.52, 0.52]:
			_k.box(Vector3(0.22, 1.0, 0.22), Vector3(tower + dx, 4.42, z + 0.6 + dz), stone)
	_k.box(Vector3(1.0, 0.06, 0.06), Vector3(tower, 4.82, z + 0.6), _k.dark_wood)
	var brass: Material = _flat(Color("c89030"))
	_k.cylinder(0.2, 0.34, Vector3(tower, 4.55, z + 0.6), brass)
	_k.cylinder(0.27, 0.08, Vector3(tower, 4.37, z + 0.6), brass)
	_k.box(Vector3(1.5, 0.14, 1.5), Vector3(tower, 4.98, z + 0.6), trim)
	for turn: float in [0.0, 90.0]:
		_k.prism(Vector3(1.4, 0.9, 1.4), Vector3(tower, 5.5, z + 0.6), tiles, Vector3(0.0, turn, 0.0))
	_cross(Vector3(tower, 6.0, z + 0.6), trim)
	_window(Vector3(tower, 3.05, z + 1.29), 0.45, 0.6)
	_build_parol(Vector3(nave, 3.55, z + 1.75))


func _cross(at: Vector3, material: Material) -> void:
	_k.box(Vector3(0.09, 0.6, 0.09), at + Vector3(0.0, 0.2, 0.0), material)
	_k.box(Vector3(0.36, 0.09, 0.09), at + Vector3(0.0, 0.3, 0.0), material)


## A lean-to with a clay stove and a pot on the boil, roofed just below the smoke.
func _cooking_shed(smoke: Vector3) -> void:
	var at: Vector3 = Vector3(smoke.x, 0.0, smoke.z)
	for dx: float in [-0.8, 0.8]:
		_k.box(Vector3(0.1, 2.2, 0.1), at + Vector3(dx, 1.1, 0.5), _k.dark_wood)
	_k.box(Vector3(2.0, 0.08, 1.3), at + Vector3(-0.35, 2.3, 0.1), _k.rusty, Vector3(10.0, 0.0, 0.0))
	_k.box(Vector3(0.5, 2.6, 0.5), at + Vector3(0.0, 1.3, -0.5), _k.block)
	_k.cylinder(0.26, 0.2, at + Vector3(0.0, 2.7, -0.3), _k.black)


func _cat(at: Vector3) -> void:
	var fur: Material = _flat(Color("e89848"))
	_k.box(Vector3(0.42, 0.24, 0.24), at + Vector3(0.0, 0.12, 0.0), fur)
	_k.box(Vector3(0.24, 0.22, 0.22), at + Vector3(0.28, 0.3, 0.02), fur)
	for ear: float in [-0.07, 0.07]:
		_k.prism(Vector3(0.09, 0.1, 0.06), at + Vector3(0.28 + ear, 0.46, 0.02), fur)
	_tail = _multi(_box(Vector3(0.07, 0.4, 0.07), Vector3(0.0, 0.2, 0.0)), _flat(Color("c87830")), 1)
	_tail.position = at + Vector3(-0.2, 0.14, 0.0)
	_tail.multimesh.set_instance_transform(0, Transform3D.IDENTITY)


func _rooster(at: Vector3) -> void:
	_k.box(Vector3(0.38, 0.28, 0.2), at + Vector3(0.0, 0.3, 0.0), _flat(Color("a8401c")))
	_k.box(Vector3(0.18, 0.34, 0.16), at + Vector3(0.18, 0.5, 0.0), _flat(Color("e8a030")))
	_k.box(Vector3(0.1, 0.1, 0.05), at + Vector3(0.2, 0.72, 0.0), _flat(PixelTextures.RED))
	_k.box(Vector3(0.1, 0.06, 0.06), at + Vector3(0.32, 0.56, 0.0), _flat(PixelTextures.YELLOW))
	for feather: int in range(3):
		_k.box(Vector3(0.09, 0.42, 0.06), at + Vector3(-0.22 - feather * 0.06, 0.5 - feather * 0.07, 0.0), _flat(Color("1f4a3a")), Vector3(0.0, 0.0, 25.0 + feather * 20.0))
	for leg: float in [-0.08, 0.08]:
		_k.box(Vector3(0.04, 0.18, 0.04), at + Vector3(leg, 0.08, 0.0), _flat(PixelTextures.YELLOW))


# ---------------------------------------------------------------- everything further back

## The lane lights, the second row, the palms, the hills and the moving things. Call once, after the lots.
func build_far() -> void:
	_lane_lights()
	_second_row()
	_palms()
	_hills()
	_hill_houses()
	_hill_star()
	_build_windows()
	_birds = _multi(_bird_mesh(), _unshaded(Color("2a2438")), BIRDS)
	_build_smoke()
	_build_sparks()
	set_time_of_day(0.375)


func _lane_lights() -> void:
	var colors: Array[Color] = [Color("ff5a4a"), Color("ffd040"), Color("50d878"), Color("60b0ff")]
	var bulbs: Array[Material] = []
	for color: Color in colors:
		bulbs.append(_k.bulb(color, 2.6, color.darkened(0.25)))
	for span: int in range(8):
		var from: float = -28.0 + span * 7.0
		_k.box(Vector3(0.12, 3.5, 0.12), Vector3(from, 1.75, LANE_Z), _k.dark_wood)
		for i: int in range(14):
			var u: float = (i + 0.5) / 14.0
			var y: float = 3.45 - 4.0 * u * (1.0 - u) * 0.55
			_k.box(Vector3(0.11, 0.13, 0.11), Vector3(from + u * 7.0, y, LANE_Z), bulbs[(span * 14 + i) % 4])
			_k.box(Vector3(0.52, 0.02, 0.02), Vector3(from + u * 7.0, y + 0.08, LANE_Z), _k.black, Vector3(0.0, 0.0, rad_to_deg(atan(-2.2 * (1.0 - 2.0 * u) / 7.0))))


func _second_row() -> void:
	var walls: Array[Color] = [Color("d8b888"), Color("88b0c0"), Color("d8a0a0"), Color("b0c898"), Color("c8c0b0")]
	var roofs: Array[Material] = [_k.rusty, _yero(Color("d8786a")), _k.zinc, _yero(Color("8fc0a0")), _yero(Color("8aa8e0"))]
	var x: float = -42.0
	while x < 46.0:
		var z: float = _rng.randf_range(-19.0, -14.5)
		var height: float = _rng.randf_range(1.4, 3.3)
		var width: float = _rng.randf_range(2.4, 3.8)
		var wall: Material = _k.painted(walls[_rng.randi_range(0, walls.size() - 1)])
		var roof: Material = roofs[_rng.randi_range(0, roofs.size() - 1)]
		_k.box(Vector3(width, height, 2.4), Vector3(x, height / 2.0, z), wall)
		if _rng.randf() < 0.6:
			_k.prism(Vector3(width + 0.3, 0.9, 2.6), Vector3(x, height + 0.45, z), roof)
		else:
			_k.box(Vector3(width + 0.3, 0.1, 2.8), Vector3(x, height + 0.22, z), roof, Vector3(12.0, 0.0, 0.0))
		for side: float in [-0.25, 0.25]:
			_window(Vector3(x + side * width, height - 0.55, z + 1.23), 0.55, 0.5)
		x += width + _rng.randf_range(0.3, 1.6)


## Painted coconut palms standing between the second row and the hills.
func _palms() -> void:
	var variants: Array[Material] = []
	var sizes: Array[Vector2] = []
	for i: int in range(3):
		var picture: Image = SceneKit.palm(70 + i * 10, [-12, 7, 15][i], Color("3f7038"), Color(0.75, 0.9, 0.45, 0.7), 5 + i)
		sizes.append(Vector2(picture.get_size()) / 16.0)
		variants.append(BlockKit.picture(ImageTexture.create_from_image(picture)))
	for i: int in range(13):
		var x: float = -38.0 + i * 6.3 + _rng.randf_range(-1.8, 1.8)
		var v: int = _rng.randi_range(0, 2)
		_k.quad(sizes[v], Vector3(x, sizes[v].y / 2.0 - 0.15, _rng.randf_range(-24.0, -20.5)), variants[v])


## Height of a ridge at x, stepped to quarter metres so the skyline stays pixel-crisp.
func _ridge(layer: int, x: float) -> float:
	var hill: Vector4 = HILLS[layer]
	var wave: float = sin(x * 0.085 + layer * 2.1) + 0.5 * sin(x * 0.23 + layer * 4.7) + 0.18 * sin(x * 0.9)
	return snappedf(hill.y + wave * hill.z, 0.25)


func _hills() -> void:
	for layer: int in range(HILLS.size()):
		var z: float = HILLS[layer].x
		var st: SurfaceTool = _surface()
		for column: int in range(300):
			var x: float = -75.0 + column * 0.5
			# Every few columns a tree crown breaks the ridge line.
			var top: float = _ridge(layer, x) + (0.25 if (column * 7 + layer) % 11 < 3 else 0.0)
			_quad(st, x, x + 0.5, top - 0.25, top, z, Color(1.3, 1.3, 1.15))
			_quad(st, x, x + 0.5, top * 0.55, top - 0.25, z, Color.WHITE)
			_quad(st, x, x + 0.5, -0.2, top * 0.55, z, Color(0.82, 0.84, 0.9))
			if (column * 13 + layer * 5) % 7 < 3:  # darker tree clumps on the slope
				var y: float = snappedf(top * (0.3 + 0.55 * fposmod(column * 0.381, 1.0)), 0.25)
				_quad(st, x, x + 0.75, y, y + 0.5, z + 0.02, Color(0.74, 0.8, 0.78))
		var material: StandardMaterial3D = _unshaded(Color.WHITE)
		_hill_mats.append(material)
		_mesh(st, material)


## Houses clustered up the near hill, in one vertex-coloured mesh.
func _hill_houses() -> void:
	var walls: Array[Color] = [Color("e8d0a8"), Color("a8c8d0"), Color("e0a898"), Color("c8d8a8")]
	var roofs: Array[Color] = [Color("a8503c"), Color("8898a8"), Color("5a8868")]
	var z: float = HILLS[0].x + 0.3
	var st: SurfaceTool = _surface()
	for cluster: int in range(11):
		var centre: float = -40.0 + cluster * 8.2 + _rng.randf_range(-2.0, 2.0)
		# Higher houses first, so nearer (lower) ones overlap them.
		for i: int in range(7):
			var x: float = centre + _rng.randf_range(-2.6, 2.6)
			var y: float = maxf(0.0, _ridge(0, x) * (0.72 - i * 0.11))
			var width: float = _rng.randf_range(0.9, 1.5)
			var tall: float = _rng.randf_range(0.6, 0.95)
			var depth: float = z + i * 0.03
			var wall: Color = walls[_rng.randi_range(0, 3)]
			var roof: Color = roofs[_rng.randi_range(0, 2)]
			_quad(st, x - width / 2.0, x + width / 2.0, y, y + tall, depth, wall)
			_quad(st, x + width / 2.0 - 0.25, x + width / 2.0, y, y + tall, depth + 0.005, wall.darkened(0.2))
			var eave: float = width / 2.0 + 0.15
			for point: Vector2 in [Vector2(-eave, 0.0), Vector2(0.0, 0.5), Vector2(eave, 0.0)]:
				st.set_color(roof)
				st.add_vertex(Vector3(x + point.x, y + tall + point.y, depth + 0.01))
			_window(Vector3(x - 0.1, y + tall * 0.5, depth + 0.02), 0.32, 0.32)
	_house_mat = _unshaded(Color.WHITE)
	_mesh(st, _house_mat)


## A big Christmas star on a pole on the middle ridge, lit at night.
func _hill_star() -> void:
	var z: float = HILLS[1].x + 0.4
	var base: float = _ridge(1, 21.0)
	_k.box(Vector3(0.15, 1.6, 0.15), Vector3(21.0, base + 0.5, z - 0.1), _k.dark_wood)
	var st: SurfaceTool = _surface()
	_star(st, Vector3(21.0, base + 1.9, z), 1.2, Color.WHITE)
	_star(st, Vector3(21.0, base + 1.9, z + 0.02), 0.55, Color(1.0, 0.95, 0.75))
	_star_mat = _unshaded(Color("ffd860"))
	_mesh(st, _star_mat)


# ---------------------------------------------------------------- moving things

func _build_windows() -> void:
	var shader: Shader = Shader.new()
	shader.code = WINDOW_SHADER
	_window_material = ShaderMaterial.new()
	_window_material.shader = shader
	var quad: QuadMesh = QuadMesh.new()
	quad.size = Vector2.ONE
	var node: MultiMeshInstance3D = _multi(quad, _window_material, _windows.size(), false, true)
	for i: int in range(_windows.size()):
		node.multimesh.set_instance_transform(i, _windows[i])
		# Golden-ratio spacing: neighbours never light together.
		node.multimesh.set_instance_custom_data(i, Color(0.02 + 0.96 * fposmod(i * 0.618034, 1.0), 0.0, 0.0))


func _build_parol(at: Vector3) -> void:
	var st: SurfaceTool = _surface()
	_star(st, Vector3(0.0, -0.75, 0.0), 0.66, Color(1.0, 0.82, 0.25))
	_star(st, Vector3(0.0, -0.75, 0.02), 0.42, Color(0.92, 0.2, 0.18))
	_star(st, Vector3(0.0, -0.75, 0.04), 0.18, Color(1.0, 0.95, 0.7))
	_quad(st, -0.015, 0.015, -0.15, 0.0, 0.0, Color(0.25, 0.18, 0.14))
	for side: float in [-0.28, 0.28]:
		for i: int in range(3):
			_quad(st, side - 0.04, side + 0.04, -1.45 - i * 0.14, -1.35 - i * 0.14, 0.0, Color(1.0, 0.45, 0.6) if i % 2 == 0 else Color(1.0, 0.85, 0.3))
	_parol_glow = _unshaded(Color.WHITE)
	_parol_glow.vertex_color_use_as_albedo = true
	_parol = _multi(st.commit(), _parol_glow, 1)
	_parol.position = at
	_parol.multimesh.set_instance_transform(0, Transform3D.IDENTITY)


func _build_smoke() -> void:
	var quad: QuadMesh = QuadMesh.new()
	quad.size = Vector2.ONE
	var img: Image = Image.create_empty(8, 8, false, Image.FORMAT_RGBA8)
	PixelPaint.disc(img, 3, 3, 3, Color.WHITE)
	var material: StandardMaterial3D = _unshaded(Color(1, 1, 1, 0.5))
	material.albedo_texture = ImageTexture.create_from_image(img)
	material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	material.billboard_keep_scale = true
	material.vertex_color_use_as_albedo = true
	_smoke = _multi(quad, material, PUFFS, true)


func _build_sparks() -> void:
	var quad: QuadMesh = QuadMesh.new()
	quad.size = Vector2.ONE * 0.44
	var material: StandardMaterial3D = _unshaded(Color.WHITE)
	material.vertex_color_use_as_albedo = true
	_sparks = _multi(quad, material, SPARKS * BURSTS, true)
	for i: int in range(BURSTS):
		_burst_origin.append(Vector3.ZERO)
		_burst_age.append(-0.8 - i * 1.7)
		_burst_hue.append(Color.WHITE)


## Same clock as the sky: t in [0, 1] across 24 hours.
func set_time_of_day(t: float) -> void:
	_hour = clampf(t, 0.0, 1.0) * 24.0
	if _window_material == null:
		return
	var tint: Color = SkyBackdrop.color_at(SkyBackdrop.CLOUD_TINT, _hour)
	var horizon: Color = SkyBackdrop.color_at(SkyBackdrop.HORIZON, _hour)
	for layer: int in range(_hill_mats.size()):
		_hill_mats[layer].albedo_color = (HILL_GREENS[layer] * tint).lerp(horizon, HILLS[layer].w)
	_house_mat.albedo_color = (Color(0.86, 0.86, 0.86) * tint).lerp(horizon, HILLS[0].w)
	var dusk: float = smoothstep(17.5, 20.0, _hour) if _hour >= 12.0 else 1.0 - smoothstep(5.0, 6.5, _hour)
	_window_material.set_shader_parameter(&"dusk", dusk)
	_window_material.set_shader_parameter(&"daylight", Vector3(tint.r, tint.g, tint.b))
	_star_mat.albedo_color = Color("b88838").lerp(Color(1.6, 1.3, 0.6), dusk)
	if _parol_glow != null:
		_parol_glow.albedo_color = Color.WHITE.lerp(Color(1.7, 1.6, 1.4), dusk) * Color(1, 1, 1).lerp(tint, (1.0 - dusk) * 0.6)
	_animate(0.0)


func _process(delta: float) -> void:
	_time += delta
	_animate(delta)


func _animate(delta: float) -> void:
	if _parol != null:
		_parol.rotation.z = sin(_time * 1.1) * 0.11
	if _tail != null:
		_tail.rotation.z = 0.5 + sin(_time * 1.7) * 0.35
	_animate_birds()
	_animate_smoke()
	_animate_sparks(delta)


## A loose flock crosses the whole street every half minute or so, in daylight only.
func _animate_birds() -> void:
	_birds.visible = _hour > 5.75 and _hour < 17.75
	if not _birds.visible:
		return
	var lead: float = fposmod(_time * 2.6, 90.0) - 45.0
	for i: int in range(BIRDS):
		var flap: float = 0.6 if PanelAnim.reduced_motion() else sin(_time * 9.0 + i * 1.9)
		var at: Vector3 = Vector3(lead - absf(i - 2.5) * 0.9, 3.55 + sin(_time * 0.7 + i) * 0.15 + (i % 3) * 0.16, -11.6 - i * 0.35)
		_birds.multimesh.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3(1.0, flap, 1.0)), at))


func _animate_smoke() -> void:
	_smoke.visible = _hour > 5.0 and _hour < 21.0
	if not _smoke.visible:
		return
	for i: int in range(PUFFS):
		var age: float = fposmod(_time * 0.16 + float(i) / PUFFS, 1.0)
		var at: Vector3 = _smoke_at + Vector3(age * age * 1.3 + sin(_time * 0.9 + i) * 0.1, 0.1 + age * 2.4, -0.3)
		_smoke.multimesh.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * (0.25 + age * 0.75)), at))
		_smoke.multimesh.set_instance_color(i, Color(0.86, 0.84, 0.88, minf(1.0, age * 6.0) * (1.0 - age)))


## Far-off fireworks over the hills once it is dark.
func _animate_sparks(delta: float) -> void:
	_sparks.visible = (_hour >= 19.5 or _hour < 1.0) and not PanelAnim.reduced_motion()  # no flashes
	if not _sparks.visible:
		return
	var hues: Array[Color] = [Color(1.6, 0.5, 0.4), Color(1.6, 1.3, 0.4), Color(0.5, 1.4, 0.7), Color(0.6, 0.9, 1.7), Color(1.5, 0.6, 1.4)]
	for burst: int in range(BURSTS):
		var age: float = _burst_age[burst] + delta
		if age > 2.0 or _burst_hue[burst] == Color.WHITE:
			_burst_origin[burst] = Vector3(_rng.randf_range(-16.0, 34.0), _rng.randf_range(9.0, 12.5), -44.0)
			_burst_hue[burst] = hues[_rng.randi_range(0, hues.size() - 1)]
			age = age - 2.0 - _rng.randf_range(0.6, 3.0) if age > 2.0 else age
		_burst_age[burst] = age
		var reach: float = 2.8 * (1.0 - exp(-3.0 * maxf(0.0, age)))
		var fade: float = 0.0 if age < 0.0 else clampf(1.6 - age, 0.0, 1.0)
		for i: int in range(SPARKS):
			var around: float = TAU * i / SPARKS
			var spread: float = 0.35 + 0.65 * fposmod(i * 0.618034, 1.0)
			var out: Vector3 = Vector3(cos(around), sin(around), 0.0) * reach * spread
			var at: Vector3 = _burst_origin[burst] + out + Vector3(0.0, -0.7 * age * age, 0.0)
			var index: int = burst * SPARKS + i
			_sparks.multimesh.set_instance_transform(index, Transform3D(Basis.from_scale(Vector3.ONE * fade), at))
			_sparks.multimesh.set_instance_color(index, _burst_hue[burst])


# ---------------------------------------------------------------- helpers

## A lit-at-dusk window; drawn later, all in one MultiMesh.
func _window(at: Vector3, width: float, height: float) -> void:
	_windows.append(Transform3D(Basis.from_scale(Vector3(width, height, 1.0)), at))


func _flat(color: Color) -> StandardMaterial3D:
	var key: StringName = StringName(color.to_html())
	if not _mats.has(key):
		_mats[key] = BlockKit.flat(color)
	return _mats[key] as StandardMaterial3D


func _tiled(key: StringName, texture: Texture2D, tint: Color) -> StandardMaterial3D:
	if not _mats.has(key):
		_mats[key] = BlockKit.tiled(texture, tint)
	return _mats[key] as StandardMaterial3D


func _yero(tint: Color) -> StandardMaterial3D:
	return _tiled(StringName("yero" + tint.to_html()), PixelTextures.yero_fresh(), tint)


func _unshaded(color: Color) -> StandardMaterial3D:
	var material: StandardMaterial3D = BlockKit.flat(color)
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	return material


func _surface() -> SurfaceTool:
	var st: SurfaceTool = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	return st


func _quad(st: SurfaceTool, x0: float, x1: float, y0: float, y1: float, z: float, color: Color) -> void:
	for point: Vector2 in [Vector2(x0, y0), Vector2(x0, y1), Vector2(x1, y1), Vector2(x0, y0), Vector2(x1, y1), Vector2(x1, y0)]:
		st.set_color(color)
		st.add_vertex(Vector3(point.x, point.y, z))


func _star(st: SurfaceTool, centre: Vector3, radius: float, color: Color) -> void:
	for i: int in range(10):
		for point: int in [-1, i, i + 1]:
			var r: float = 0.0 if point < 0 else (radius if point % 2 == 0 else radius * 0.46)
			var angle: float = PI / 2.0 + TAU * point / 10.0
			st.set_color(color)
			st.add_vertex(centre + Vector3(cos(angle), sin(angle), 0.0) * r)


func _mesh(st: SurfaceTool, material: StandardMaterial3D) -> void:
	material.vertex_color_use_as_albedo = true
	var instance: MeshInstance3D = MeshInstance3D.new()
	instance.mesh = st.commit()
	instance.material_override = material
	instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(instance)


func _multi(mesh: Mesh, material: Material, count: int, colors: bool = false, custom: bool = false) -> MultiMeshInstance3D:
	var multi: MultiMesh = MultiMesh.new()
	multi.transform_format = MultiMesh.TRANSFORM_3D
	multi.use_colors = colors
	multi.use_custom_data = custom
	multi.mesh = mesh
	multi.instance_count = count
	var node: MultiMeshInstance3D = MultiMeshInstance3D.new()
	node.multimesh = multi
	node.material_override = material
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
	return node


func _box(size: Vector3, offset: Vector3) -> ArrayMesh:
	var box: BoxMesh = BoxMesh.new()
	box.size = size
	var st: SurfaceTool = _surface()
	st.append_from(box, 0, Transform3D(Basis.IDENTITY, offset))
	return st.commit()


## A pixel "v": two wings from the body, tips raised. Flapping scales it upside down and back.
func _bird_mesh() -> ArrayMesh:
	var st: SurfaceTool = _surface()
	for side: float in [-1.0, 1.0]:
		for i: int in range(3):
			var x0: float = minf(side * i * 0.1, side * (i + 1) * 0.1)
			_quad(st, x0, x0 + 0.1, i * 0.06, i * 0.06 + 0.07, 0.0, Color.WHITE)
	return st.commit()
