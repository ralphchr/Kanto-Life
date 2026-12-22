class_name XmasStreet
extends Node3D
## The Christmas dressing of the kanto street (docs/assets/christmas.md): string lights, parols, a
## big spinning parol, a tree, a belen, wreaths, a banner, gifts and the Noche Buena on the store
## counter. Presentation only. It lives under StreetDressing, joins the group "xmas_street", and
## DayLighting calls set_hour() every frame so the lights come on gradually from 17:30.
##
## Real lights: only three OmniLights (landmark parol, tree, belen). Everything else that glows is
## an emissive material, a shader or an additive glow sprite, so it costs almost nothing.

const F: float = StreetKit.FACADE_Z
const S: float = StreetKit.SIDEWALK_TOP
const POLE_Z: float = -1.75
const LANDMARK: Vector3 = Vector3(0.05, 0.0, -1.6)
const TREE_AT: Vector3 = Vector3(18.9, 0.0, -0.6)
const BELEN_AT: Vector3 = Vector3(-3.2, S, -2.8)
const SPRITE_SHADER: String = "res://scripts/hub/xmas_sprite.gdshader"
const PUDDLES: Array[Vector2] = [Vector2(-10.5, 1.2), Vector2(-4.2, 0.4), Vector2(2.8, 1.8), Vector2(9.4, 0.7), Vector2(14.8, 1.5)]

const STEADY: int = XmasLights.Pattern.STEADY
const ALTERNATE: int = XmasLights.Pattern.ALTERNATE
const CHASE: int = XmasLights.Pattern.CHASE

## Hanging parols: x, hang height, z, size (star radius), color. The cord and tassels hang from it.
const PAROLS: Array[Array] = [
	[-19.8, 4.2, -1.15, 0.38, XmasArt.BULB_GREEN], [-11.4, 4.2, -1.15, 0.38, XmasArt.RED],
	[5.9, 4.2, -1.15, 0.42, XmasArt.GOLD], [19.9, 4.2, -1.15, 0.38, XmasArt.RED],
	[-18.9, 2.75, -2.62, 0.30, XmasArt.RED], [-16.6, 2.72, -2.45, 0.34, XmasArt.GOLD],
	[-13.4, 2.72, -2.45, 0.30, XmasArt.BULB_GREEN], [-11.0, 3.2, -2.9, 0.32, XmasArt.VIOLET],
	[-8.45, 4.25, -2.85, 0.42, XmasArt.RED], [-3.55, 4.25, -2.85, 0.42, XmasArt.GOLD],
	[-2.9, 2.62, -2.62, 0.28, XmasArt.CREAM], [5.75, 2.72, -1.1, 0.30, XmasArt.RED],
	[6.3, 2.45, -2.62, 0.30, XmasArt.GOLD], [8.3, 2.45, -2.62, 0.30, XmasArt.BULB_GREEN],
	[14.2, 2.95, -2.62, 0.34, XmasArt.BULB_GREEN], [17.8, 2.95, -2.62, 0.34, XmasArt.RED],
	[20.0, 2.75, -2.62, 0.30, XmasArt.GOLD],
]
## Door wreaths (x of the door, y, z of the door face).
const WREATHS: Array[Vector3] = [
	Vector3(-20.0, 1.75, F + 0.16), Vector3(-15.3, 1.7, F + 0.16), Vector3(-4.05, 1.7, F + 0.12),
	Vector3(-0.6, 1.75, F + 0.16), Vector3(6.4, 1.75, F + 0.16), Vector3(14.05, 1.75, F + 0.16), Vector3(20.4, 1.75, F + 0.16),
]
## Windows that show a lit Christmas tree at night.
const TREE_WINDOWS: Array[float] = [-18.05, -12.95, 7.35, 19.85]

var _strength: float = -1.0
var _wet_target: float = 0.0
var _wet: float = 0.0
var _time: float = 0.0
var _lights: XmasLights = XmasLights.new()
var _parols: Array[Dictionary] = []
var _glows: Array[Dictionary] = []
var _streaks: Array[Dictionary] = []
var _sprite_mats: Array[ShaderMaterial] = []
var _sprite_cache: Dictionary = {}
var _flat_cache: Dictionary = {}
var _halo_cache: Dictionary = {}
var _omnis: Array[OmniLight3D] = []
var _omni_energy: Array[float] = []


func _ready() -> void:
	add_to_group(&"xmas_street")
	_build_strings()
	_build_parols()
	_build_landmark()
	_build_tree()
	_build_belen()
	_build_noche_buena()
	_build_wreaths_and_windows()
	_build_banner_and_garlands()
	_build_gifts()
	_build_puddle_streaks()
	_lights.build(self)
	set_hour(12.0)


## DayLighting calls this with the hour of the day (0..24). Day: lights are dull and off. They come on
## a few at a time from 17:30 and are fully on by 19:00. In the morning they fade out between 5:00 and 6:00.
func set_hour(hour: float) -> void:
	var value: float = 1.0 - smoothstep(5.0, 6.0, hour) if hour < 12.0 else smoothstep(17.5, 19.0, hour)
	if is_equal_approx(value, _strength):
		return
	_strength = value
	_lights.set_strength(value)
	for material: ShaderMaterial in _sprite_mats:
		material.set_shader_parameter("strength", value)
	for i: int in range(_omnis.size()):
		_omnis[i].light_energy = _omni_energy[i] * value
		_omnis[i].visible = value > 0.02


## The weather calls this when rain starts or stops: wet ground reflects the lights.
func set_raining(on: bool) -> void:
	_wet_target = 1.0 if on else 0.0


const ANIM_STEP: float = 1.0 / 25.0
var _anim_accum: float = 0.0
var _day_dimmed: bool = false


func _process(delta: float) -> void:
	_anim_accum += delta
	if _anim_accum < ANIM_STEP:
		return
	var step: float = _anim_accum
	_anim_accum = 0.0
	_time += step
	_wet = move_toward(_wet, _wet_target, step * 0.7)
	var night: float = maxf(_strength, 0.0)
	var is_lit: bool = night > 0.01
	var calm: bool = PanelAnim.reduced_motion()  # no spinning, pulsing or blinking
	_lights.set_calm(calm)
	for material: ShaderMaterial in _sprite_mats:
		material.set_shader_parameter("calm", calm)
	for parol: Dictionary in _parols:
		var phase: float = parol["phase"]
		var pulse: float = 1.0 if calm else 0.85 + 0.15 * sin(_time * TAU * 0.6 + phase)
		(parol["swing"] as Node3D).rotation.z = sin(_time * 0.8 + phase) * 0.05
		var star: MeshInstance3D = parol["star"]
		if bool(parol["spin"]):
			# Turns back and forth, so the star never ends up edge-on for long.
			star.rotation.y = 0.0 if calm else sin(_time * 0.9 + phase) * 1.15
		if is_lit or not _day_dimmed:
			(star.material_override as StandardMaterial3D).emission_energy_multiplier = lerpf(0.12, 1.9 * pulse, night)
			var halo: StandardMaterial3D = parol["halo"]
			halo.albedo_color.a = night * pulse * 0.9
	if is_lit or not _day_dimmed:
		for glow: Dictionary in _glows:
			var material: StandardMaterial3D = glow["mat"]
			var pulse: float = 1.0 if calm else 0.85 + 0.15 * sin(_time * TAU * 0.6 + float(glow["phase"]))
			material.albedo_color.a = night * pulse * float(glow["alpha"]) * (1.0 + 0.6 * _wet)
	if (is_lit and _wet > 0.01) or not _day_dimmed:
		for streak: Dictionary in _streaks:
			var material: StandardMaterial3D = streak["mat"]
			var flicker: float = 0.85 if calm else 0.7 + 0.3 * sin(_time * 2.1 + float(streak["phase"]))
			material.albedo_color.a = night * _wet * flicker * 0.9
			(streak["node"] as Node3D).visible = material.albedo_color.a > 0.01
	_day_dimmed = not is_lit and _wet <= 0.01


# ---------------------------------------------------------------- string lights

func _build_strings() -> void:
	var multi: Array[Color] = XmasLights.MULTI
	var warm: Array[Color] = XmasLights.WARM
	var red_gold: Array[Color] = XmasLights.RED_GOLD
	var green_gold: Array[Color] = XmasLights.GREEN_GOLD
	# Between the poles, above the banderitas.
	_lights.add_string(Vector3(-19.8, 4.65, -1.2), Vector3(-11.4, 4.65, -1.2), 0.55, multi, CHASE, 0.1)
	_lights.add_string(Vector3(-11.4, 4.65, -1.2), Vector3(5.9, 4.65, -1.2), 0.9, multi, ALTERNATE, 0.5)
	_lights.add_string(Vector3(5.9, 4.1, -1.2), Vector3(11.9, 4.1, -1.2), 0.25, green_gold, CHASE, 0.3, 0.38)
	_lights.add_string(Vector3(11.9, 4.65, -1.7), Vector3(19.9, 4.65, -1.2), 0.55, multi, ALTERNATE, 0.8)
	# Along the eaves of the houses.
	_lights.add_string(Vector3(-20.9, 2.55, -2.66), Vector3(-16.9, 2.55, -2.66), 0.12, warm, STEADY, 0.2)
	_lights.add_string(Vector3(-16.4, 2.55, -2.45), Vector3(-11.6, 2.55, -2.45), 0.15, multi, CHASE, 0.7)
	_lights.add_string(Vector3(-3.3, 2.45, -2.66), Vector3(0.3, 2.45, -2.66), 0.12, red_gold, ALTERNATE, 0.4)
	_lights.add_string(Vector3(0.5, 2.64, -1.04), Vector3(5.5, 2.64, -1.04), 0.14, multi, CHASE, 0.0)
	_lights.add_string(Vector3(5.5, 2.35, -2.66), Vector3(8.5, 2.35, -2.66), 0.12, warm, ALTERNATE, 0.9)
	_lights.add_string(Vector3(13.5, 2.88, -2.66), Vector3(18.5, 2.88, -2.66), 0.15, multi, STEADY, 0.6)
	_lights.add_string(Vector3(18.7, 2.55, -2.66), Vector3(21.3, 2.55, -2.66), 0.1, green_gold, CHASE, 0.45)
	# The store outlined like a marquee.
	_lights.add_string(Vector3(-8.6, 4.42, -3.0), Vector3(-3.4, 4.42, -3.0), 0.12, red_gold, CHASE, 0.15, 0.36)
	_lights.add_string(Vector3(-8.55, 4.3, -3.0), Vector3(-8.55, 3.25, -3.0), 0.0, red_gold, CHASE, 0.65, 0.36)
	_lights.add_string(Vector3(-3.45, 4.3, -3.0), Vector3(-3.45, 3.25, -3.0), 0.0, red_gold, CHASE, 0.95, 0.36)


# ---------------------------------------------------------------- parols

func _build_parols() -> void:
	for row: Array in PAROLS:
		var size: float = row[3]
		var cord: float = 0.22
		var center: Vector3 = Vector3(row[0], float(row[1]) - cord - size, row[2])
		_parol(center, size, row[4], cord, false, true, float(row[0]) * 0.7)
		if size >= 0.4 and center.z < -2.0:
			_ground_glow(Vector3(center.x, S + 0.02, -2.2), 1.5, row[4], 0.28)


## One parol: a spinning/pulsing 3D star, a halo that glows at night, a cord and (optionally) tassels.
## `center` is the middle of the star. The whole thing sways gently from the top of the cord.
func _parol(center: Vector3, size: float, color: Color, cord: float, spin: bool, tail: bool, phase: float, depth: float = 0.3) -> Dictionary:
	var root: Node3D = Node3D.new()
	root.position = center + Vector3(0.0, size + cord, 0.0)
	add_child(root)
	var swing: Node3D = Node3D.new()
	root.add_child(swing)
	var star: MeshInstance3D = MeshInstance3D.new()
	star.mesh = XmasArt.parol_mesh(depth)
	star.scale = Vector3.ONE * size
	star.position = Vector3(0.0, -(size + cord), 0.0)
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.vertex_color_use_as_albedo = true
	material.albedo_color = color.lerp(Color.WHITE, 0.1)
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	material.roughness = 0.3
	material.metallic_specular = 0.9
	material.emission_enabled = true
	material.emission = color
	material.emission_energy_multiplier = 0.12
	star.material_override = material
	star.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	swing.add_child(star)
	if cord > 0.0:
		var thread: MeshInstance3D = MeshInstance3D.new()
		var box: BoxMesh = BoxMesh.new()
		box.size = Vector3(0.02, cord, 0.02)
		thread.mesh = box
		thread.material_override = _flat(Color("e8d8a8"))
		thread.position = Vector3(0.0, -cord * 0.5, 0.0)
		thread.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		swing.add_child(thread)
	if tail:
		var height: float = size * 1.5
		var key: String = "tail_" + color.to_html(false)
		var tex: Texture2D = XmasArt.parol_tail(color)
		var tassel: MeshInstance3D = _quad(Vector2(height * 16.0 / 22.0, height), _sprite_material(key, tex, 1.0, 1.1))
		tassel.position = Vector3(0.0, -(size + cord) - size * 0.46 - height * 0.5, 0.0)
		swing.add_child(tassel)
	var halo_material: StandardMaterial3D = _halo_material(color)
	var halo: MeshInstance3D = _quad(Vector2.ONE * size * 4.6, halo_material)
	halo.position = Vector3(0.0, -(size + cord), -0.25 * size)
	swing.add_child(halo)
	var data: Dictionary = {"swing": swing, "star": star, "halo": halo_material, "phase": phase, "spin": spin}
	_parols.append(data)
	return data


## A big soft glow lying on the ground under a parol, so the street picks up its color at night.
func _ground_glow(at: Vector3, radius: float, color: Color, alpha: float) -> void:
	var material: StandardMaterial3D = _halo_material(color, false)
	var glow: MeshInstance3D = _quad(Vector2.ONE * radius * 2.0, material)
	glow.position = at
	glow.rotation_degrees = Vector3(-90.0, 0.0, 0.0)
	add_child(glow)
	_glows.append({"mat": material, "alpha": alpha, "phase": at.x})


## The street's landmark: a mast with a big spinning, pulsing parol over the road.
func _build_landmark() -> void:
	var wood: StandardMaterial3D = _flat(Color("5b3a28"))
	BlockKit.cylinder(self, 0.09, 5.2, LANDMARK + Vector3(0.0, 2.6, 0.0), wood)
	BlockKit.box(self, Vector3(0.08, 0.08, 1.5), LANDMARK + Vector3(0.0, 5.0, 0.75), wood)
	BlockKit.box(self, Vector3(0.1, 0.1, 0.1), LANDMARK + Vector3(0.0, 5.04, 1.5), _flat(XmasArt.GOLD, 1.2))
	var center: Vector3 = Vector3(LANDMARK.x, 3.55, LANDMARK.z + 1.5)
	_parol(center, 0.8, XmasArt.RED, 0.45, true, true, 0.0, 0.5)
	_ground_glow(Vector3(center.x, 0.04, center.z + 0.6), 3.0, Color("ff6a3a"), 0.35)
	_omni(center, Color(1.0, 0.55, 0.35), 2.4, 8.5)


func _omni(at: Vector3, color: Color, energy: float, range_m: float) -> void:
	var light: OmniLight3D = OmniLight3D.new()
	light.position = at
	light.light_color = color
	light.light_energy = 0.0
	light.omni_range = range_m
	light.shadow_enabled = false
	light.distance_fade_enabled = true
	light.distance_fade_begin = 26.0
	light.distance_fade_length = 8.0
	light.visible = false
	add_child(light)
	_omnis.append(light)
	_omni_energy.append(energy)


# ---------------------------------------------------------------- tree

## A simple Christmas tree by the court: three green cones, a spiral of lights, bottle-cap ornaments,
## a gold star and a pile of gifts. Warm light on the road in front of it.
func _build_tree() -> void:
	var root: Node3D = Node3D.new()
	root.name = "ChristmasTree"
	root.position = TREE_AT
	add_child(root)
	BlockKit.cylinder(root, 0.16, 0.6, Vector3(0.0, 0.3, 0.0), _flat(Color("5b3a28")))
	var tiers: Array[Vector3] = [Vector3(1.25, 1.3, 1.1), Vector3(0.95, 1.15, 2.0), Vector3(0.65, 1.05, 2.85)]
	var greens: Array[Color] = [XmasArt.GREEN, XmasArt.GREEN.lightened(0.08), XmasArt.GREEN.lightened(0.16)]
	for i: int in range(tiers.size()):
		var cone: CylinderMesh = CylinderMesh.new()
		cone.top_radius = 0.0
		cone.bottom_radius = tiers[i].x
		cone.height = tiers[i].y
		cone.radial_segments = 8
		cone.rings = 1
		var mesh_instance: MeshInstance3D = MeshInstance3D.new()
		mesh_instance.mesh = cone
		mesh_instance.material_override = _flat(greens[i])
		mesh_instance.position = Vector3(0.0, tiers[i].z, 0.0)
		root.add_child(mesh_instance)
	# Spiral of colored lights that twinkle (a string that does not sway).
	var spiral: PackedVector3Array = PackedVector3Array()
	for step: int in range(0, 97):
		var u: float = float(step) / 96.0
		var radius: float = lerpf(1.18, 0.12, u) * 0.96
		var angle: float = u * TAU * 3.4
		spiral.append(TREE_AT + Vector3(cos(angle) * radius, 0.75 + u * 2.55, sin(angle) * radius + 0.12))
	_lights.add_path(spiral, XmasLights.MULTI, ALTERNATE, 0.35, false, 0.3)
	# Bottle-cap ornaments: little discs in red, gold, green and silver.
	var caps: Array[Color] = [XmasArt.RED, XmasArt.GOLD, XmasArt.BULB_GREEN, Color("d8e4f0")]
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 1225
	for i: int in range(14):
		var u: float = rng.randf_range(0.08, 0.9)
		var angle: float = rng.randf_range(-1.2, 1.2) + PI * 0.5
		var radius: float = lerpf(1.18, 0.12, u) * 0.9
		var disc: MeshInstance3D = BlockKit.cylinder(root, 0.07, 0.025, Vector3(cos(angle) * radius, 0.75 + u * 2.55, sin(angle) * radius + 0.1), _flat(caps[i % 4]), Vector3(90.0, 0.0, 0.0))
		disc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# The star on top.
	var star_center: Vector3 = TREE_AT + Vector3(0.0, 3.55, 0.0)
	_parol(star_center, 0.3, XmasArt.GOLD, 0.0, true, false, 1.3, 0.4)
	_ground_glow(Vector3(TREE_AT.x, 0.04, TREE_AT.z + 1.0), 2.8, Color("ffc857"), 0.3)
	_omni(star_center + Vector3(0.0, -0.8, 1.2), Color(1.0, 0.85, 0.5), 1.8, 6.5)
	# Gifts under the tree.
	_gift(root, Vector3(-0.9, 0.0, 0.95), Vector3(0.4, 0.3, 0.4), XmasArt.RED, XmasArt.GOLD)
	_gift(root, Vector3(-0.35, 0.0, 1.05), Vector3(0.3, 0.26, 0.3), XmasArt.GOLD, XmasArt.RED)
	_gift(root, Vector3(0.35, 0.0, 1.0), Vector3(0.42, 0.34, 0.34), Color("2f7fd0"), XmasArt.CREAM)
	_gift(root, Vector3(0.95, 0.0, 0.9), Vector3(0.34, 0.24, 0.34), XmasArt.BULB_GREEN, XmasArt.RED)


# ---------------------------------------------------------------- belen

## A small nativity scene on a table in front of the house next to the store.
func _build_belen() -> void:
	var root: Node3D = Node3D.new()
	root.name = "Belen"
	root.position = BELEN_AT
	root.scale = Vector3.ONE * 0.82
	add_child(root)
	var wood: StandardMaterial3D = _flat(Color("7a4a2a"))
	var thatch: StandardMaterial3D = _flat(Color("c9a24a"))
	var hay: StandardMaterial3D = _flat(Color("e8c850"))
	BlockKit.box(root, Vector3(1.3, 0.32, 0.5), Vector3(0.0, 0.16, 0.0), wood)
	BlockKit.box(root, Vector3(1.2, 0.04, 0.44), Vector3(0.0, 0.34, 0.0), hay)
	for x: float in [-0.52, 0.52]:
		for z: float in [-0.17, 0.17]:
			BlockKit.box(root, Vector3(0.05, 0.62, 0.05), Vector3(x, 0.67, z), wood)
	BlockKit.box(root, Vector3(1.3, 0.04, 0.34), Vector3(0.0, 1.04, 0.1), thatch, Vector3(26.0, 0.0, 0.0))
	BlockKit.box(root, Vector3(1.3, 0.04, 0.34), Vector3(0.0, 1.04, -0.1), thatch, Vector3(-26.0, 0.0, 0.0))
	BlockKit.box(root, Vector3(1.3, 0.04, 0.5), Vector3(0.0, 0.6, -0.2), _flat(Color("a8703c")))
	var skin: StandardMaterial3D = _flat(Color("c68a5a"))
	var figures: Array[Array] = [[-0.2, Color("2f6fb0"), 0.22], [0.2, Color("8a5a34"), 0.24]]
	for figure: Array in figures:
		BlockKit.box(root, Vector3(0.11, figure[2], 0.08), Vector3(figure[0], 0.36 + float(figure[2]) / 2.0, 0.06), _flat(figure[1]))
		BlockKit.box(root, Vector3(0.07, 0.07, 0.07), Vector3(figure[0], 0.36 + float(figure[2]) + 0.04, 0.06), skin)
	BlockKit.box(root, Vector3(0.2, 0.07, 0.11), Vector3(0.0, 0.41, 0.1), wood)
	BlockKit.box(root, Vector3(0.14, 0.05, 0.07), Vector3(0.0, 0.47, 0.1), _flat(Color("fff6e0"), 1.0))
	BlockKit.box(root, Vector3(0.13, 0.08, 0.08), Vector3(-0.45, 0.4, 0.14), _flat(Color("f4f0e8")))
	BlockKit.box(root, Vector3(0.16, 0.11, 0.08), Vector3(0.45, 0.42, 0.14), _flat(Color("8a8a90")))
	var star_center: Vector3 = BELEN_AT + Vector3(0.0, 1.25, 0.12)
	_parol(star_center, 0.16, XmasArt.GOLD, 0.0, false, false, 2.1, 0.4)
	_omni(BELEN_AT + Vector3(0.0, 0.8, 0.8), Color(1.0, 0.8, 0.5), 1.2, 3.5)


# ---------------------------------------------------------------- Noche Buena

## The feast on the store's counter: queso de bola, ham, spaghetti, bibingka and puto bumbong.
func _build_noche_buena() -> void:
	var root: Node3D = Node3D.new()
	root.name = "NocheBuena"
	root.position = Vector3(-6.4, 1.0, F + 0.3)
	add_child(root)
	_ball(root, 0.11, Vector3(-0.4, 0.11, 0.0), _flat(Color("d62839")), Vector3.ONE)
	BlockKit.cylinder(root, 0.06, 0.03, Vector3(-0.4, 0.22, 0.0), _flat(Color("fff1d6")))
	_ball(root, 0.11, Vector3(-0.15, 0.1, 0.02), _flat(Color("d9826c")), Vector3(1.4, 0.9, 0.9))
	BlockKit.box(root, Vector3(0.3, 0.05, 0.2), Vector3(0.14, 0.025, 0.0), _flat(Color("c8ccd4")))
	BlockKit.box(root, Vector3(0.26, 0.04, 0.16), Vector3(0.14, 0.07, 0.0), _flat(Color("e0562a")))
	BlockKit.box(root, Vector3(0.2, 0.02, 0.1), Vector3(0.14, 0.1, 0.0), _flat(Color("f4d060")))
	BlockKit.box(root, Vector3(0.24, 0.015, 0.24), Vector3(0.42, 0.01, 0.0), _flat(Color("3f8a4a")))
	BlockKit.cylinder(root, 0.1, 0.045, Vector3(0.42, 0.04, 0.0), _flat(Color("d8a860")))
	for x: float in [-0.04, 0.03, 0.1]:
		BlockKit.cylinder(root, 0.03, 0.12, Vector3(x, 0.06, -0.15), _flat(Color("7a3a8a")))
		BlockKit.cylinder(root, 0.034, 0.02, Vector3(x, 0.13, -0.15), _flat(Color("fff6e0")))


func _ball(parent: Node3D, radius: float, at: Vector3, material: Material, squash: Vector3) -> void:
	var mesh: SphereMesh = SphereMesh.new()
	mesh.radius = radius
	mesh.height = radius * 2.0
	mesh.radial_segments = 10
	mesh.rings = 6
	var mesh_instance: MeshInstance3D = MeshInstance3D.new()
	mesh_instance.mesh = mesh
	mesh_instance.material_override = material
	mesh_instance.position = at
	mesh_instance.scale = squash
	parent.add_child(mesh_instance)


# ---------------------------------------------------------------- wreaths, windows, banner, garlands, gifts

func _build_wreaths_and_windows() -> void:
	var wreath: Material = _sprite_material("wreath", XmasArt.wreath(), 1.0, 0.85, false, 0.5)
	for at: Vector3 in WREATHS:
		var sprite: MeshInstance3D = _quad(Vector2(0.55, 0.55), wreath)
		sprite.position = at
		add_child(sprite)
	var window_tree: Material = _sprite_material("window_tree", XmasArt.window_tree(), 1.0, 1.35, true, 0.7)
	for x: float in TREE_WINDOWS:
		var sprite: MeshInstance3D = _quad(Vector2(0.5, 0.75), window_tree)
		sprite.position = Vector3(x, 1.57, F + 0.13)
		add_child(sprite)


func _build_banner_and_garlands() -> void:
	# The "Merry Christmas" banner hangs from the string between the poles at 5.9 and 11.9.
	var banner_mat: ShaderMaterial = _sprite_material("banner", XmasArt.banner(), 1.0, 0.95)
	var left: float = 6.3
	var right: float = 11.5
	var segments: int = 16
	var tool: SurfaceTool = SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var height: float = (right - left) * 24.0 / 176.0
	for i: int in range(segments):
		var corners: Array[Vector3] = []
		var uvs: Array[Vector2] = []
		for edge: int in [0, 1]:
			var part: float = float(i + edge) / segments
			var x: float = lerpf(left, right, part)
			# The same sag as the string it hangs from (5.9 to 11.9, sag 0.25), a little below it.
			var along: float = (x - 5.9) / 6.0
			var top: float = 4.1 - 0.25 * 4.0 * along * (1.0 - along) - 0.06
			corners.append(Vector3(x, top, -1.15))
			corners.append(Vector3(x, top - height, -1.15))
			uvs.append(Vector2(part, 0.0))
			uvs.append(Vector2(part, 1.0))
		for index: int in [0, 2, 1, 1, 2, 3]:
			tool.set_uv(uvs[index])
			tool.add_vertex(corners[index])
	var banner: MeshInstance3D = MeshInstance3D.new()
	banner.name = "MerryChristmasBanner"
	banner.mesh = tool.commit()
	banner.material_override = banner_mat
	banner.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(banner)
	# Garlands draped on the shed fascia and the store parapet.
	var garland_tex: Texture2D = XmasArt.garland()
	for row: Array in [[3.0, 2.86, -1.02, 5.8], [-6.0, 4.18, -2.98, 5.2]]:
		var material: ShaderMaterial = _sprite_material("garland_%d" % int(row[3] * 10.0), garland_tex, 1.0, 0.8)
		material.set_shader_parameter("repeat", Vector2(float(row[3]) / 2.0, 1.0))
		var drape: MeshInstance3D = _quad(Vector2(row[3], 0.4), material)
		drape.position = Vector3(row[0], row[1], row[2])
		add_child(drape)


func _build_gifts() -> void:
	var root: Node3D = Node3D.new()
	root.name = "Gifts"
	add_child(root)
	var piles: Array[Array] = [
		[Vector3(-4.6, S, -2.55), XmasArt.RED, XmasArt.GOLD], [Vector3(-13.0, S, -2.75), XmasArt.GOLD, XmasArt.RED],
		[Vector3(-11.9, S, -2.7), XmasArt.BULB_GREEN, XmasArt.CREAM], [Vector3(2.1, S, -2.9), Color("2f7fd0"), XmasArt.GOLD],
		[Vector3(7.5, S, -2.6), XmasArt.RED, XmasArt.CREAM], [Vector3(-0.3, S, -2.5), XmasArt.VIOLET, XmasArt.GOLD],
	]
	for pile: Array in piles:
		_gift(root, pile[0], Vector3(0.34, 0.28, 0.34), pile[1], pile[2])
		_gift(root, (pile[0] as Vector3) + Vector3(0.32, 0.0, 0.1), Vector3(0.24, 0.2, 0.24), pile[2], pile[1])


## A wrapped box with a ribbon cross on top. `at` is the middle of the bottom.
func _gift(parent: Node3D, at: Vector3, size: Vector3, wrap: Color, ribbon: Color) -> void:
	var top: float = size.y
	BlockKit.box(parent, size, at + Vector3(0.0, size.y * 0.5, 0.0), _flat(wrap))
	BlockKit.box(parent, Vector3(size.x * 0.2, size.y + 0.01, size.z + 0.01), at + Vector3(0.0, size.y * 0.5, 0.0), _flat(ribbon))
	BlockKit.box(parent, Vector3(size.x + 0.01, size.y + 0.01, size.z * 0.2), at + Vector3(0.0, size.y * 0.5, 0.0), _flat(ribbon))
	BlockKit.box(parent, Vector3(size.x * 0.3, 0.06, size.z * 0.12), at + Vector3(0.0, top + 0.03, 0.0), _flat(ribbon))


# ---------------------------------------------------------------- rain

## Colored streaks on the wet road, under the street's lights. They only show in rain, after dusk starts.
func _build_puddle_streaks() -> void:
	var colors: Array[Color] = [XmasArt.RED, XmasArt.GOLD, XmasArt.BULB_GREEN]
	for puddle: Vector2 in PUDDLES:
		for i: int in range(3):
			var material: StandardMaterial3D = _halo_material(colors[(i + int(absf(puddle.x))) % 3], false)
			var streak: MeshInstance3D = _quad(Vector2(0.55, 1.5), material)
			streak.position = Vector3(puddle.x + (i - 1) * 0.5, 0.03, puddle.y + 0.1 * i)
			streak.rotation_degrees = Vector3(-90.0, 0.0, 0.0)
			add_child(streak)
			_streaks.append({"mat": material, "node": streak, "phase": puddle.x + i * 2.0})


# ---------------------------------------------------------------- helpers

func _flat(color: Color, glow: float = 0.0) -> StandardMaterial3D:
	var key: String = "%s_%.1f" % [color.to_html(false), glow]
	if not _flat_cache.has(key):
		_flat_cache[key] = BlockKit.flat(color, glow)
	return _flat_cache[key]


func _quad(size: Vector2, material: Material) -> MeshInstance3D:
	var mesh: QuadMesh = QuadMesh.new()
	mesh.size = size
	var mesh_instance: MeshInstance3D = MeshInstance3D.new()
	mesh_instance.mesh = mesh
	mesh_instance.material_override = material
	mesh_instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mesh_instance


## An additive glow picture. billboard = true turns it to face the camera (a parol's halo).
func _halo_material(color: Color, billboard: bool = true) -> StandardMaterial3D:
	var key: String = color.to_html(false)
	if not _halo_cache.has(key):
		_halo_cache[key] = XmasArt.halo(color.lightened(0.15))
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	material.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	material.albedo_texture = _halo_cache[key]
	material.albedo_color = Color(1.0, 1.0, 1.0, 0.0)
	material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	if billboard:
		material.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	return material


## A flat picture shaded by xmas_sprite.gdshader. Made once per key.
func _sprite_material(key: String, tex: Texture2D, day_gain: float, night_gain: float, fade_in: bool = false, twinkle: float = 0.0) -> ShaderMaterial:
	if _sprite_cache.has(key):
		return _sprite_cache[key]
	var material: ShaderMaterial = ShaderMaterial.new()
	material.shader = load(SPRITE_SHADER) as Shader
	material.set_shader_parameter("tex", tex)
	material.set_shader_parameter("day_gain", day_gain)
	material.set_shader_parameter("night_gain", night_gain)
	material.set_shader_parameter("fade_in", fade_in)
	material.set_shader_parameter("twinkle", twinkle)
	_sprite_mats.append(material)
	_sprite_cache[key] = material
	return material
