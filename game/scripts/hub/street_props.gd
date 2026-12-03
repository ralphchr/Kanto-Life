class_name StreetProps
extends RefCounted
## Builds the street furniture: poles and tangled wires, banderitas, poso, the basketball ring,
## sampayan, the tricycle and jeepney, aso and pusa, potted plants, the chalk on the road.
## Everything is a block or one merged line/triangle mesh, built once.

const F: float = StreetKit.FACADE_Z
const S: float = StreetKit.SIDEWALK_TOP
const POLE_Z: float = -1.75

var k: StreetKit
var _poles: Array[Vector3] = []


func _init(kit: StreetKit) -> void:
	k = kit


func build(court_center: Vector3) -> void:
	_poles_and_wires()
	_banderitas()
	_chalk(court_center)
	_hoop(Vector3(11.9, 0.0, -2.4))
	_poso(Vector3(-1.5, S, -2.5))
	_sampayan(-20.4, -2.6, 2.6)
	_sampayan(-2.7, -2.6, 2.3)
	_tricycle(Vector3(-18.2, 0.0, 4.4))
	_jeepney(Vector3(7.4, 0.0, 4.55))
	_dog(Vector3(-3.1, S, -1.95))
	_cat(Vector3(9.0, 2.02, F - 0.15))
	_plants()
	_foreground()


# ---------------------------------------------------------------- poles and wires

func _poles_and_wires() -> void:
	k.begin_group("Poles")
	var spots: Array[Vector3] = [Vector3(-19.8, 0.0, POLE_Z), Vector3(-11.4, 0.0, POLE_Z), Vector3(5.9, 0.0, POLE_Z),
		Vector3(11.9, 0.0, -2.4), Vector3(19.9, 0.0, POLE_Z)]
	for at: Vector3 in spots:
		_poles.append(at)
		k.cylinder(0.12, 5.2, at + Vector3(0.0, 2.6, 0.0), k.dark_wood)
		for arm_y: float in [4.75, 4.25]:
			k.box(Vector3(0.1, 0.1, 1.5), at + Vector3(0.0, arm_y, 0.0), k.dark_wood)
		for post: float in [-0.6, 0.6]:
			k.cylinder(0.05, 0.12, at + Vector3(0.0, 4.85, post), BlockKit.flat(Color("c8c0b0")))
	# A transformer can on the second pole.
	k.cylinder(0.26, 0.7, Vector3(-11.4, 4.05, POLE_Z - 0.3), BlockKit.flat(Color("55585e")))
	# Poste lamps that come on at sunset: an arm over the road, a bulb and a real light.
	for lamp_pole: Vector3 in [spots[1], spots[2], spots[4]]:
		k.box(Vector3(0.08, 0.08, 1.1), lamp_pole + Vector3(0.0, 4.55, 0.55), k.iron)
		k.box(Vector3(0.3, 0.12, 0.3), lamp_pole + Vector3(0.0, 4.5, 1.05), k.iron)
		k.box(Vector3(0.2, 0.1, 0.2), lamp_pole + Vector3(0.0, 4.42, 1.05), k.bulb(Color("ffe0a0"), 3.0))
		var light: OmniLight3D = OmniLight3D.new()
		light.light_color = Color(1.0, 0.86, 0.55)
		light.light_energy = 4.0
		light.omni_range = 12.0
		light.position = lamp_pole + Vector3(0.0, 4.2, 1.1)
		light.visible = false
		k.root.add_child(light)
		k.lamps.append(light)
	_build_wires()
	k.end_group()


## Several sagging strands between every pair of poles, and drops across to the roofs.
func _build_wires() -> void:
	var xs: Array[float] = [-32.0]
	for pole: Vector3 in _poles:
		xs.append(pole.x)
	xs.append(32.0)
	var surface: SurfaceTool = SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_LINES)
	for span: int in range(xs.size() - 1):
		for _strand: int in range(4):
			var from: Vector3 = Vector3(xs[span], 4.75 - k.rng.randf() * 0.6, POLE_Z + k.rng.randf_range(-0.6, 0.6))
			var to: Vector3 = Vector3(xs[span + 1], 4.75 - k.rng.randf() * 0.6, POLE_Z + k.rng.randf_range(-0.6, 0.6))
			_wire(surface, from, to, k.rng.randf_range(0.15, 0.8))
	for pole: Vector3 in _poles:
		for side: float in [-1.0, 1.0]:
			_wire(surface, pole + Vector3(0.0, 4.3, 0.0), Vector3(pole.x + side * k.rng.randf_range(1.5, 3.5), 3.2, -3.9), k.rng.randf_range(0.2, 0.5))
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_color = Color("141018")
	var wires: MeshInstance3D = MeshInstance3D.new()
	wires.name = "TangledWires"
	wires.mesh = surface.commit()
	wires.material_override = material
	wires.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	k.root.add_child(wires)


func _wire(surface: SurfaceTool, from: Vector3, to: Vector3, sag: float) -> void:
	var previous: Vector3 = from
	for step: int in range(1, 13):
		var part: float = step / 12.0
		var next: Vector3 = from.lerp(to, part) - Vector3(0.0, sag * 4.0 * part * (1.0 - part), 0.0)
		surface.add_vertex(previous)
		surface.add_vertex(next)
		previous = next


## Flags on strings between the poles, one triangle every 0.55 m, all in one mesh.
func _banderitas() -> void:
	var colors: Array[Color] = [PixelTextures.RED, PixelTextures.YELLOW, PixelTextures.BLUE, PixelTextures.GREEN, PixelTextures.PINK, Color.WHITE]
	var flags: SurfaceTool = SurfaceTool.new()
	flags.begin(Mesh.PRIMITIVE_TRIANGLES)
	var strings: SurfaceTool = SurfaceTool.new()
	strings.begin(Mesh.PRIMITIVE_LINES)
	var runs: Array[Vector2] = [Vector2(-11.4, 5.9), Vector2(5.9, 11.9)]
	for run: Vector2 in runs:
		var from: Vector3 = Vector3(run.x, 4.3, POLE_Z + 0.2)
		var to: Vector3 = Vector3(run.y, 4.3, POLE_Z + 0.2)
		var count: int = int((run.y - run.x) / 0.55)
		var previous: Vector3 = from
		for index: int in range(1, count + 1):
			var part: float = float(index) / count
			var next: Vector3 = from.lerp(to, part) - Vector3(0.0, 1.0 * 4.0 * part * (1.0 - part), 0.0)
			strings.add_vertex(previous)
			strings.add_vertex(next)
			var color: Color = colors[index % colors.size()]
			for corner: Vector3 in [previous, next, (previous + next) / 2.0 - Vector3(0.0, 0.42, 0.0)]:
				flags.set_color(color)
				flags.add_vertex(corner)
			previous = next
	var flag_material: StandardMaterial3D = StandardMaterial3D.new()
	flag_material.vertex_color_use_as_albedo = true
	flag_material.cull_mode = BaseMaterial3D.CULL_DISABLED
	flag_material.roughness = 1.0
	var mesh: MeshInstance3D = MeshInstance3D.new()
	mesh.name = "Banderitas"
	flags.generate_normals()
	mesh.mesh = flags.commit()
	mesh.material_override = flag_material
	mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	k.root.add_child(mesh)
	var rope: StandardMaterial3D = StandardMaterial3D.new()
	rope.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	rope.albedo_color = Color("141018")
	var line: MeshInstance3D = MeshInstance3D.new()
	line.name = "BanderitaStrings"
	line.mesh = strings.commit()
	line.material_override = rope
	line.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	k.root.add_child(line)


# ---------------------------------------------------------------- the road

## Patintero court in chalk (BRIEF section 7 grid) and a piko grid, both painted on the road.
func _chalk(court_center: Vector3) -> void:
	k.begin_group("Chalk")
	var flat: Vector3 = Vector3(-90.0, 0.0, 0.0)
	k.quad(Vector2(7.8, 4.2), Vector3(court_center.x, 0.014, court_center.z), k.sign_mat(PixelTextures.chalk_patintero(), 0.6), flat)
	k.quad(Vector2(4.0, 2.0), Vector3(-10.5, 0.016, 2.0), k.sign_mat(PixelTextures.piko_grid(), 0.6), flat)
	k.quad(Vector2(0.4, 0.2), Vector3(7.5, S + 0.004, -2.1), BlockKit.picture(PixelTextures.teks_pile()), flat)
	k.end_group()


## A basketball ring nailed to a pole, backboard toward the street.
func _hoop(pole_at: Vector3) -> void:
	k.begin_group("Hoop")
	var rim: StandardMaterial3D = BlockKit.flat(Color("e86a28"))
	var paint: StandardMaterial3D = BlockKit.flat(PixelTextures.RED)
	var x: float = pole_at.x
	var z: float = pole_at.z + 0.2
	k.box(Vector3(1.4, 0.95, 0.07), Vector3(x, 3.1, z), k.painted(PixelTextures.CREAM))
	for edge: float in [-1.0, 1.0]:
		k.box(Vector3(0.6, 0.06, 0.02), Vector3(x, 3.03 + edge * 0.2, z + 0.04), paint)
		k.box(Vector3(0.06, 0.44, 0.02), Vector3(x + edge * 0.28, 3.03, z + 0.04), paint)
	k.box(Vector3(0.12, 0.05, 0.4), Vector3(x, 2.78, z + 0.2), k.iron)
	BlockKit.ring(k.root, 0.24, 0.3, Vector3(x, 2.78, z + 0.55), rim)
	for strand: int in range(8):
		var offset: Vector2 = Vector2.from_angle(TAU * strand / 8.0) * 0.22
		k.box(Vector3(0.025, 0.36, 0.025), Vector3(x + offset.x, 2.6, z + 0.55 + offset.y), BlockKit.flat(PixelTextures.CHALK))
	k.end_group()


## The hand water pump on its concrete slab, with a pail.
func _poso(at: Vector3) -> void:
	k.begin_group("Poso")
	var green: StandardMaterial3D = BlockKit.flat(PixelTextures.GREEN.darkened(0.1))
	k.box(Vector3(1.4, 0.1, 1.0), at + Vector3(0.1, 0.05, 0.0), k.curb)
	k.cylinder(0.11, 0.8, at + Vector3(0.0, 0.5, 0.0), green)
	k.cylinder(0.18, 0.4, at + Vector3(0.0, 1.0, 0.0), green)
	k.cylinder(0.07, 0.35, at + Vector3(0.28, 0.95, 0.0), green, Vector3(0.0, 0.0, 75.0))
	k.box(Vector3(0.75, 0.08, 0.08), at + Vector3(-0.35, 1.32, 0.0), k.iron, Vector3(0.0, 0.0, -25.0))
	k.cylinder(0.2, 0.34, at + Vector3(0.52, 0.27, 0.0), k.chrome)
	k.cylinder(0.17, 0.02, at + Vector3(0.52, 0.45, 0.0), BlockKit.flat(Color("4a7ab0")))
	k.end_group()


## A clothesline between two bamboo poles with the day's laundry, on the sidewalk by a house.
func _sampayan(x: float, z: float, length: float) -> void:
	k.begin_group("Sampayan")
	var colors: Array[Color] = [PixelTextures.RED, PixelTextures.BLUE, PixelTextures.YELLOW, Color("e8e8e8"), PixelTextures.GREEN, PixelTextures.PINK]
	for end: float in [0.0, length]:
		k.cylinder(0.04, 2.5, Vector3(x + end, S + 1.25, z), k.wood)
	k.box(Vector3(length, 0.015, 0.015), Vector3(x + length / 2.0, S + 2.2, z), k.black)
	var cloth_count: int = int(length / 0.55)
	for cloth: int in range(cloth_count):
		var tone: Color = colors[k.rng.randi_range(0, colors.size() - 1)]
		var drop: float = k.rng.randf_range(0.4, 0.6)
		k.box(Vector3(0.36, drop, 0.03), Vector3(x + 0.4 + cloth * 0.55, S + 2.2 - drop / 2.0, z), BlockKit.flat(tone))
	k.end_group()


# ---------------------------------------------------------------- vehicles

## A parked tricycle, nose toward +x: motorcycle at the back, sidecar toward the camera, one canopy.
func _tricycle(at: Vector3) -> void:
	k.begin_group("Tricycle")
	var paint: StandardMaterial3D = BlockKit.flat(PixelTextures.BLUE)
	var trim: StandardMaterial3D = BlockKit.flat(PixelTextures.YELLOW)
	var tire: StandardMaterial3D = k.black
	# Motorcycle: two wheels, frame, tank, seat, handlebar, headlight.
	for wheel_x: float in [-0.6, 0.65]:
		k.cylinder(0.3, 0.12, at + Vector3(wheel_x, 0.3, -0.5), tire, Vector3(90.0, 0.0, 0.0))
		k.cylinder(0.12, 0.14, at + Vector3(wheel_x, 0.3, -0.5), k.chrome, Vector3(90.0, 0.0, 0.0))
	k.box(Vector3(1.3, 0.22, 0.2), at + Vector3(0.0, 0.5, -0.5), k.iron)
	k.box(Vector3(0.45, 0.24, 0.26), at + Vector3(0.3, 0.74, -0.5), trim)
	k.box(Vector3(0.55, 0.1, 0.3), at + Vector3(-0.3, 0.72, -0.5), k.black)
	k.box(Vector3(0.1, 0.06, 0.6), at + Vector3(0.62, 1.0, -0.5), k.iron)
	k.box(Vector3(0.06, 0.5, 0.06), at + Vector3(0.6, 0.75, -0.5), k.chrome, Vector3(0.0, 0.0, 15.0))
	k.box(Vector3(0.14, 0.16, 0.16), at + Vector3(0.78, 0.88, -0.5), k.bulb(Color("ffe8a0"), 2.0, Color("fff0c0")))
	# Sidecar: painted body with a nose, a seat, its own wheel.
	k.box(Vector3(1.3, 0.5, 0.78), at + Vector3(-0.1, 0.55, 0.45), paint)
	k.box(Vector3(0.55, 0.36, 0.7), at + Vector3(0.7, 0.45, 0.45), paint)
	k.box(Vector3(1.32, 0.07, 0.8), at + Vector3(-0.1, 0.82, 0.45), trim)
	k.box(Vector3(0.7, 0.3, 0.5), at + Vector3(-0.3, 0.95, 0.45), BlockKit.flat(PixelTextures.RED.darkened(0.3)))
	k.cylinder(0.27, 0.11, at + Vector3(-0.2, 0.27, 0.95), tire, Vector3(90.0, 0.0, 0.0))
	k.cylinder(0.11, 0.13, at + Vector3(-0.2, 0.27, 0.95), k.chrome, Vector3(90.0, 0.0, 0.0))
	var plate: ImageTexture = PixelTextures.sign_plate("TODA 07", Color("f2e2b8"), PixelTextures.BLUE, Color("2a1a1a"))
	k.quad(Vector2(0.62, 0.26), at + Vector3(-0.1, 0.58, 0.86), BlockKit.picture(plate))
	# Canopy over both seats, on four posts.
	k.box(Vector3(1.9, 0.07, 1.6), at + Vector3(-0.1, 1.75, -0.02), trim)
	k.box(Vector3(1.8, 0.05, 1.5), at + Vector3(-0.1, 1.79, -0.02), paint)
	for post_x: float in [-0.9, 0.7]:
		for post_z: float in [-0.65, 0.8]:
			k.box(Vector3(0.05, 0.85, 0.05), at + Vector3(post_x, 1.32, post_z), k.chrome)
	k.end_group()


## A parked jeepney, nose toward +x: chrome, stripes, a roof rack with sacks, little horses on the hood.
func _jeepney(at: Vector3) -> void:
	k.begin_group("Jeepney")
	var red: StandardMaterial3D = BlockKit.flat(PixelTextures.RED)
	var glass: StandardMaterial3D = BlockKit.flat(Color("7ab0c8"))
	k.box(Vector3(3.4, 0.75, 1.5), at + Vector3(-0.5, 0.82, 0.0), k.chrome)
	k.quad(Vector2(3.4, 0.75), at + Vector3(-0.5, 0.82, 0.76), BlockKit.picture(PixelTextures.jeepney_side()))
	k.box(Vector3(3.2, 0.62, 1.2), at + Vector3(-0.6, 1.5, -0.1), k.black)
	for post_x: float in [-2.14, -1.35, -0.55, 0.25, 1.14]:
		k.box(Vector3(0.09, 0.7, 0.09), at + Vector3(post_x, 1.52, 0.7), k.chrome)
		k.box(Vector3(0.09, 0.7, 0.09), at + Vector3(post_x, 1.52, -0.7), k.chrome)
	k.box(Vector3(3.9, 0.16, 1.6), at + Vector3(-0.45, 1.94, 0.0), red)
	k.box(Vector3(3.5, 0.08, 1.35), at + Vector3(-0.45, 2.06, 0.0), BlockKit.flat(PixelTextures.YELLOW))
	for rail: float in [-0.62, 0.62]:
		k.box(Vector3(3.4, 0.06, 0.06), at + Vector3(-0.5, 2.22, rail), k.chrome)
	for stripe: float in [-0.2, 0.2]:
		k.box(Vector3(3.5, 0.02, 0.1), at + Vector3(-0.45, 2.11, stripe), BlockKit.flat(PixelTextures.BLUE))
	var sack: StandardMaterial3D = k.painted(PixelTextures.CREAM.darkened(0.2))
	k.box(Vector3(0.7, 0.36, 0.6), at + Vector3(-1.6, 2.28, 0.1), sack, Vector3(0.0, 15.0, 0.0))
	k.box(Vector3(0.5, 0.28, 0.5), at + Vector3(-0.9, 2.24, -0.2), sack, Vector3(0.0, -20.0, 0.0))
	k.box(Vector3(0.08, 0.62, 1.4), at + Vector3(1.22, 1.52, 0.0), glass)
	k.box(Vector3(1.15, 0.55, 1.15), at + Vector3(1.75, 0.76, 0.0), red)
	k.box(Vector3(0.1, 0.5, 1.0), at + Vector3(2.36, 0.74, 0.0), k.chrome)
	for bar: float in [-0.3, -0.1, 0.1, 0.3]:
		k.box(Vector3(0.04, 0.4, 0.05), at + Vector3(2.43, 0.74, bar), k.iron)
	k.box(Vector3(0.18, 0.16, 1.6), at + Vector3(2.45, 0.42, 0.0), k.chrome)
	var lamp: StandardMaterial3D = k.bulb(Color("ffe8a0"), 1.5, Color("fff0c0"))
	for lamp_z: float in [-0.5, 0.5]:
		k.box(Vector3(0.12, 0.18, 0.18), at + Vector3(2.4, 0.9, lamp_z), lamp)
	for horse: float in [1.6, 2.05]:
		k.box(Vector3(0.22, 0.12, 0.05), at + Vector3(horse, 1.14, 0.3), k.chrome)
		k.box(Vector3(0.07, 0.16, 0.05), at + Vector3(horse + 0.1, 1.24, 0.3), k.chrome)
	for wheel_x: float in [-1.55, 1.7]:
		for wheel_z: float in [-0.74, 0.8]:
			k.cylinder(0.4, 0.26, at + Vector3(wheel_x, 0.4, wheel_z), k.black, Vector3(90.0, 0.0, 0.0))
			k.cylinder(0.16, 0.3, at + Vector3(wheel_x, 0.4, wheel_z), k.chrome, Vector3(90.0, 0.0, 0.0))
	k.end_group()


# ---------------------------------------------------------------- animals and plants

## Aso, asleep on the sidewalk: blocky and brown.
func _dog(at: Vector3) -> void:
	k.begin_group("Aso")
	var fur: StandardMaterial3D = BlockKit.flat(Color("a8743c"))
	var dark: StandardMaterial3D = BlockKit.flat(Color("5a3a1e"))
	k.box(Vector3(0.6, 0.26, 0.26), at + Vector3(0.0, 0.17, 0.0), fur)
	k.box(Vector3(0.24, 0.22, 0.22), at + Vector3(0.38, 0.2, 0.0), fur)
	k.box(Vector3(0.12, 0.1, 0.14), at + Vector3(0.53, 0.15, 0.0), dark)
	k.box(Vector3(0.06, 0.12, 0.06), at + Vector3(0.34, 0.34, 0.1), dark)
	k.box(Vector3(0.06, 0.12, 0.06), at + Vector3(0.34, 0.34, -0.1), dark)
	k.box(Vector3(0.28, 0.07, 0.07), at + Vector3(-0.42, 0.22, 0.0), fur, Vector3(0.0, 0.0, 30.0))
	for leg: float in [0.18, -0.2]:
		k.box(Vector3(0.1, 0.1, 0.07), at + Vector3(leg, 0.05, 0.14), fur)
	k.end_group()


## Pusa, sitting on the wall.
func _cat(at: Vector3) -> void:
	k.begin_group("Pusa")
	var fur: StandardMaterial3D = BlockKit.flat(Color("d89a50"))
	k.box(Vector3(0.26, 0.28, 0.3), at + Vector3(0.0, 0.14, 0.0), fur)
	k.box(Vector3(0.2, 0.18, 0.2), at + Vector3(0.0, 0.37, 0.06), fur)
	for ear: float in [-0.07, 0.07]:
		k.box(Vector3(0.05, 0.08, 0.05), at + Vector3(ear, 0.5, 0.06), fur)
	k.box(Vector3(0.06, 0.06, 0.4), at + Vector3(0.0, 0.05, -0.28), fur)
	k.end_group()


## Potted plants in tin cans along the house fronts and at the kerb.
func _plants() -> void:
	var cans: Array[ImageTexture] = [PixelTextures.plant_in_can(PixelTextures.RUST), PixelTextures.plant_in_can(PixelTextures.BLUE), PixelTextures.plant_in_can(PixelTextures.RED)]
	var spots: Array[Vector3] = [Vector3(-16.9, S, F + 0.5), Vector3(-11.8, S, F + 0.5), Vector3(-8.7, S, F + 0.5), Vector3(-3.6, S, F + 0.4),
		Vector3(0.7, S, F + 0.4), Vector3(8.4, S, F + 0.4), Vector3(12.4, S, F + 0.4), Vector3(19.0, S, F + 0.4), Vector3(-20.8, S, F + 0.4)]
	var group: Node3D = Node3D.new()
	group.name = "Plants"
	k.root.add_child(group)
	for index: int in range(spots.size()):
		var plant: Sprite3D = Sprite3D.new()
		BlockKit.stand_up(plant, PixelTextures.TILE)
		plant.texture = cans[index % cans.size()]
		plant.position += spots[index]
		group.add_child(plant)


## Fences and bushes at the front edge, close to the camera.
func _foreground() -> void:
	k.begin_group("Foreground")
	for start: float in [-24.0, -15.0, -4.0, 5.0, 14.0]:
		for post: int in range(5):
			k.box(Vector3(0.12, 0.85, 0.12), Vector3(start + post * 0.7, 0.4, 6.4), k.wood)
		for rail_y: float in [0.35, 0.68]:
			k.box(Vector3(2.9, 0.09, 0.06), Vector3(start + 1.4, rail_y, 6.46), k.wood)
	for x: float in [-20.0, -11.0, -1.0, 11.0, 19.5]:
		var size: float = k.rng.randf_range(0.9, 1.3)
		for lump: int in range(4):
			var offset: Vector3 = Vector3(k.rng.randf_range(-0.6, 0.6), 0.3 + lump * 0.2, k.rng.randf_range(-0.3, 0.3)) * size
			var side: float = (1.0 - lump * 0.14) * size
			k.box(Vector3(side, side * 0.7, side), Vector3(x, 0.0, 6.9) + offset, k.leaves, Vector3(0.0, k.rng.randf_range(0.0, 45.0), 0.0))
	k.end_group()
