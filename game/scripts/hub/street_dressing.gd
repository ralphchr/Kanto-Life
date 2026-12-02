extends Node3D
## Procedural placeholder set dressing for the Kanto street (BRIEF §3).
## Uses a fixed seed so house paint colors, sampayan laundry, and night-lit windows
## look identical on every load. Attach as a child of the Hub scene.

@export var layout_seed: int = 1998
@export var house_count: int = 5

const HOUSE_PAINTS: Array[Color] = [
	Color(0.86, 0.78, 0.62),
	Color(0.68, 0.80, 0.84),
	Color(0.85, 0.68, 0.65),
	Color(0.73, 0.82, 0.68),
	Color(0.88, 0.84, 0.68),
]

const LAUNDRY_COLORS: Array[Color] = [
	Color(0.95, 0.35, 0.35),
	Color(0.35, 0.65, 0.95),
	Color(0.95, 0.90, 0.35),
	Color(0.92, 0.92, 0.92),
	Color(0.45, 0.82, 0.55),
]

var _poste_lights: Array[OmniLight3D] = []
var _night_window_mats: Array[StandardMaterial3D] = []
var _is_night_lit: bool = false


func _ready() -> void:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = layout_seed
	_build_houses(rng)
	_build_street_props(rng)
	set_sunset_or_night(false)


func set_sunset_or_night(lights_on: bool) -> void:
	_is_night_lit = lights_on
	for light: OmniLight3D in _poste_lights:
		light.visible = lights_on
	for mat: StandardMaterial3D in _night_window_mats:
		mat.emission_enabled = lights_on
		mat.emission = Color(1.0, 0.85, 0.45) if lights_on else Color.BLACK


func _build_houses(rng: RandomNumberGenerator) -> void:
	for i: int in range(house_count):
		var x_pos: float = -12.0 + float(i) * 6.0
		var house: Node3D = Node3D.new()
		house.name = "House_%d" % i
		house.position = Vector3(x_pos, 0.0, -5.5)
		add_child(house)

		# Hollow-block / painted concrete wall
		var paint: Color = HOUSE_PAINTS[rng.randi_range(0, HOUSE_PAINTS.size() - 1)]
		var wall_tex: Texture2D = PixelTextures.hollow_block() if i == 1 else PixelTextures.painted_wall(paint)
		_add_box_tex(house, "Wall", Vector3(4.2, 2.8, 3.6), Vector3(0.0, 1.4, 0.0), wall_tex, Vector3(3.0, 2.0, 1.0))

		# Corrugated yero roof (rusty or fresh)
		var roof_tex: Texture2D = PixelTextures.yero_rusty() if rng.randf() < 0.6 else PixelTextures.yero_fresh()
		_add_box_tex(house, "YeroRoof", Vector3(4.6, 0.25, 4.0), Vector3(0.0, 2.95, 0.0), roof_tex, Vector3(4.0, 3.0, 1.0))

		# Capiz window (fixed-seed chance to be lit at night)
		var win_mat: StandardMaterial3D = PixelTextures.make_material(PixelTextures.capiz_window())
		var win: MeshInstance3D = _add_box_with_mat(
			house, "CapizWindow", Vector3(1.1, 0.9, 0.1), Vector3(0.0, 1.5, 1.82), win_mat
		)
		if rng.randf() < 0.65:
			_night_window_mats.append(win_mat)
		win.visible = true

		# Sampayan laundry line in front of alternating houses
		if i % 2 == 0:
			for c: int in range(3):
				var cloth_col: Color = LAUNDRY_COLORS[rng.randi_range(0, LAUNDRY_COLORS.size() - 1)]
				_add_box(
					house,
					"Sampayan_%d" % c,
					Vector3(0.4, 0.55, 0.06),
					Vector3(-0.8 + float(c) * 0.7, 1.3, 2.3),
					cloth_col
				)


func _build_street_props(_rng: RandomNumberGenerator) -> void:
	# Poste light + tangled wires
	for p_idx: int in range(2):
		var px: float = -6.0 + float(p_idx) * 12.0
		_add_box(self, "Poste_%d" % p_idx, Vector3(0.2, 4.5, 0.2), Vector3(px, 2.25, -2.5), Color(0.32, 0.30, 0.28))
		var lamp: OmniLight3D = OmniLight3D.new()
		lamp.position = Vector3(px, 4.3, -2.1)
		lamp.light_color = Color(1.0, 0.86, 0.55)
		lamp.light_energy = 2.2
		lamp.omni_range = 9.0
		add_child(lamp)
		_poste_lights.append(lamp)

	_add_box(self, "TangledWires", Vector3(14.0, 0.06, 0.06), Vector3(0.0, 4.2, -2.5), Color(0.1, 0.1, 0.1))

	# Poso, basketball ring, parked tricycle & jeepney, karinderya, videoke house
	_add_box(self, "Poso", Vector3(0.45, 1.1, 0.45), Vector3(-9.5, 0.55, -2.2), Color(0.25, 0.55, 0.35))
	_add_box(self, "BasketballBoard", Vector3(1.2, 0.9, 0.1), Vector3(6.0, 3.1, -2.35), Color(0.9, 0.9, 0.9))
	_add_box(self, "Tricycle", Vector3(1.8, 1.2, 1.1), Vector3(-10.5, 0.6, 2.6), Color(0.2, 0.45, 0.85))
	_add_box(self, "Jeepney", Vector3(3.6, 1.7, 1.6), Vector3(10.5, 0.85, 2.8), Color(0.85, 0.25, 0.25))
	_add_box_tex(self, "Karinderya", Vector3(2.8, 1.8, 1.6), Vector3(2.5, 0.9, -4.0), PixelTextures.wood_planks(), Vector3(2.0, 1.5, 1.0))
	_add_box_tex(self, "VideokeHouse", Vector3(3.6, 2.6, 3.2), Vector3(12.0, 1.3, -5.5), PixelTextures.painted_wall(Color("5a3a7a")), Vector3(2.5, 2.0, 1.0))

	# Banderitas overhead
	for b: int in range(10):
		var bx: float = -9.0 + float(b) * 2.0
		var b_col: Color = LAUNDRY_COLORS[b % LAUNDRY_COLORS.size()]
		_add_box(self, "Banderita_%d" % b, Vector3(0.35, 0.35, 0.05), Vector3(bx, 4.0, 0.0), b_col)

	# Aso, pusa, and ambient kids playing piko & teks
	_add_box(self, "Aso", Vector3(0.6, 0.4, 0.3), Vector3(-3.5, 0.2, 1.8), Color(0.62, 0.45, 0.28))
	_add_box(self, "Pusa", Vector3(0.35, 0.3, 0.25), Vector3(1.2, 0.15, -2.8), Color(0.85, 0.65, 0.40))
	_add_box(self, "AmbientKid_Piko", Vector3(0.45, 1.1, 0.45), Vector3(-1.5, 0.55, 1.4), Color(0.95, 0.55, 0.45))
	_add_box(self, "AmbientKid_Teks", Vector3(0.45, 1.1, 0.45), Vector3(4.2, 0.55, -1.6), Color(0.45, 0.75, 0.95))


func _add_box_tex(parent: Node3D, box_name: String, dims: Vector3, pos: Vector3, tex: Texture2D, uv_scale: Vector3) -> MeshInstance3D:
	return _add_box_with_mat(parent, box_name, dims, pos, PixelTextures.make_material(tex, uv_scale))


func _add_box(parent: Node3D, box_name: String, dims: Vector3, pos: Vector3, col: Color) -> MeshInstance3D:
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.albedo_color = col
	return _add_box_with_mat(parent, box_name, dims, pos, mat)


func _add_box_with_mat(parent: Node3D, box_name: String, dims: Vector3, pos: Vector3, mat: StandardMaterial3D) -> MeshInstance3D:
	var mesh_inst: MeshInstance3D = MeshInstance3D.new()
	mesh_inst.name = box_name
	var box: BoxMesh = BoxMesh.new()
	box.size = dims
	mesh_inst.mesh = box
	mesh_inst.material_override = mat
	mesh_inst.position = pos
	parent.add_child(mesh_inst)
	return mesh_inst
