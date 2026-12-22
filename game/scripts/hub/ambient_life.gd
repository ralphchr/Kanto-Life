class_name AmbientLife
extends Node3D
## Drives ambient street life: Aso & Pusa loops, wire birds, drifting cloud shadows,
## night moths/fireflies around poste lights, and Jeepney fade-out when characters walk behind it.
## It also lays the soft contact shadows under buildings, the curb and the vehicles.

## Same drift as the sky clouds (toward +x), in world units per second.
const WIND: float = 1.1
const CLOUD_SHADOW_ALPHA: float = 0.2
## Contact shadow rectangles: centre x, centre z, width, depth, height above the ground.
const CONTACTS: Array[Vector4] = [
	Vector4(7.4, 4.55, 5.8, 2.2), Vector4(-18.2, 4.4, 2.8, 1.5), Vector4(10.0, -2.4, 3.2, 1.2), Vector4(3.0, -2.2, 5.6, 1.4),
	# poso, belen, Christmas tree
	Vector4(-1.4, -2.45, 1.9, 1.1), Vector4(-3.2, -2.75, 1.8, 0.9), Vector4(18.9, -0.2, 3.2, 1.9),
	# poste
	Vector4(-19.8, -1.75, 0.8, 0.5), Vector4(-11.4, -1.75, 0.8, 0.5), Vector4(5.9, -1.75, 0.8, 0.5), Vector4(11.9, -2.4, 0.8, 0.5), Vector4(19.9, -1.75, 0.8, 0.5),
	# sampayan bamboo
	Vector4(-20.4, -2.6, 0.45, 0.3), Vector4(-17.8, -2.6, 0.45, 0.3), Vector4(-2.7, -2.6, 0.45, 0.3), Vector4(-0.4, -2.6, 0.45, 0.3),
	# potted plants
	Vector4(-20.8, -2.55, 0.8, 0.4), Vector4(-16.9, -2.5, 0.8, 0.4), Vector4(-11.8, -2.5, 0.8, 0.4), Vector4(-8.7, -2.5, 0.8, 0.4), Vector4(-3.6, -2.55, 0.8, 0.4),
	Vector4(0.7, -2.55, 0.8, 0.4), Vector4(8.4, -2.55, 0.8, 0.4), Vector4(12.4, -2.55, 0.8, 0.4), Vector4(19.0, -2.55, 0.8, 0.4),
]

var _aso: Node3D = null
var _aso_home: Vector3 = Vector3.ZERO
var _pusa: Node3D = null
var _pusa_home: Vector3 = Vector3.ZERO
var _aso_feet: Vector3 = Vector3.ZERO
var _pusa_feet: Vector3 = Vector3.ZERO
var _jeepney: Node3D = null
var _jeepney_mats: Array[StandardMaterial3D] = []
var _jeepney_alpha: float = 1.0

var _birds: Array[MeshInstance3D] = []
var _clouds: Array[MeshInstance3D] = []
var _cloud_material: StandardMaterial3D = null
var _cloud_mats: Array[StandardMaterial3D] = []
var _moths: MultiMeshInstance3D = null
var _moth_centers: Array[Vector3] = [
	Vector3(-11.4, 4.15, -0.65),
	Vector3(5.9, 4.15, -0.65),
	Vector3(19.9, 4.15, -0.65),
]
var _time: float = 0.0
var _is_night: bool = false


func _ready() -> void:
	add_to_group(&"ambient_life")


func setup(street_root: Node3D) -> void:
	_aso = street_root.get_node_or_null("Aso") as Node3D
	if _aso != null:
		_aso_home = _aso.position
		_aso_feet = _feet_of(_aso)
	_pusa = street_root.get_node_or_null("Pusa") as Node3D
	if _pusa != null:
		_pusa_home = _pusa.position
		_pusa_feet = _feet_of(_pusa)
	_jeepney = street_root.get_node_or_null("Jeepney") as Node3D
	if _jeepney != null:
		_collect_jeepney_materials()
	_build_birds()
	_build_clouds()
	_build_contact_shadows()
	_build_moths()


func set_night(night_on: bool) -> void:
	_is_night = night_on
	if _moths != null:
		_moths.visible = night_on


const ANIM_STEP: float = 1.0 / 25.0
var _anim_accum: float = 0.0


func _process(delta: float) -> void:
	_anim_accum += delta
	if _anim_accum < ANIM_STEP:
		return
	var step: float = _anim_accum * HubTime.speed
	_anim_accum = 0.0
	_time += step
	if PanelAnim.reduced_motion():
		_time = 0.0  # animals, birds and moths hold their resting pose
	_update_aso()
	_update_pusa()
	_update_birds()
	_update_clouds(step)
	if _is_night:
		_update_moths()
	_update_jeepney_fade(step)


## The middle of the bottom of a prop. Its boxes sit at street coordinates under a node at the origin,
## so scaling that node without this pivot would slide the animal across the street.
static func _feet_of(node: Node3D) -> Vector3:
	var bounds: AABB = AABB()
	var first: bool = true
	for child: Node in node.get_children():
		var mi: MeshInstance3D = child as MeshInstance3D
		if mi == null:
			continue
		var box: AABB = mi.transform * mi.get_aabb()
		bounds = box if first else bounds.merge(box)
		first = false
	var middle: Vector3 = bounds.get_center()
	return Vector3(middle.x, bounds.position.y, middle.z)


static func _pose(node: Node3D, home: Vector3, feet: Vector3, scaled: Vector3, offset: Vector3) -> void:
	node.scale = scaled
	node.position = home + offset + feet - feet * scaled


func _update_aso() -> void:
	if _aso == null:
		return
	var cycle: float = fposmod(_time, 14.0)
	var scaled: Vector3 = Vector3.ONE
	var offset: Vector3 = Vector3.ZERO
	if cycle < 6.0:
		# Sleeping / breathing
		scaled.y = 1.0 + sin(_time * 2.5) * 0.04
	elif cycle < 8.0:
		# Stretch
		var k: float = sin((cycle - 6.0) / 2.0 * PI)
		scaled = Vector3(1.0 + k * 0.14, 1.0 - k * 0.1, 1.0)
	else:
		# Short fixed walk along sidewalk and back, turned to face the way it goes
		var t: float = (cycle - 8.0) / 6.0
		if t > 0.5:
			scaled.x = -1.0
		offset = Vector3(sin(t * PI) * 1.4, absf(sin(t * TAU * 3.0)) * 0.03, 0.0)
	_pose(_aso, _aso_home, _aso_feet, scaled, offset)


func _update_pusa() -> void:
	if _pusa == null:
		return
	var cycle: float = fposmod(_time + 3.0, 12.0)
	var scaled: Vector3 = Vector3.ONE
	var offset: Vector3 = Vector3.ZERO
	if cycle < 7.0:
		scaled.y = 1.0 + sin(_time * 3.0) * 0.03
	elif cycle < 9.0:
		var k: float = sin((cycle - 7.0) / 2.0 * PI)
		scaled = Vector3(1.0, 1.0 + k * 0.15, 1.0 + k * 0.12)
	else:
		offset.x = sin((cycle - 9.0) / 3.0 * PI) * 1.1
	_pose(_pusa, _pusa_home, _pusa_feet, scaled, offset)


func _build_birds() -> void:
	var body_mat: StandardMaterial3D = BlockKit.flat(Color("3a3846"))
	var xs: Array[float] = [-15.2, -14.7, -4.5, 2.3, 8.8]
	for i: int in range(xs.size()):
		var bird: MeshInstance3D = BlockKit.box(self, Vector3(0.12, 0.1, 0.1), Vector3(xs[i], 4.62, -1.75), body_mat)
		bird.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_birds.append(bird)


func _update_birds() -> void:
	for i: int in range(_birds.size()):
		var hop: float = maxf(0.0, sin(_time * 3.2 + float(i) * 1.7))
		var base_y: float = 4.62
		_birds[i].position.y = base_y + (hop * 0.06 if hop > 0.85 else 0.0)


func _build_clouds() -> void:
	_cloud_material = StandardMaterial3D.new()
	_cloud_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_cloud_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_cloud_material.albedo_color = Color(0.08, 0.1, 0.22, CLOUD_SHADOW_ALPHA)
	_cloud_material.cull_mode = BaseMaterial3D.CULL_DISABLED
	# x, z, world width, kind: cumulus puffs and one long streak, in the same shapes as the sky clouds
	var spec: Array[Vector4] = [Vector4(-24.0, 1.5, 11.0, 0.0), Vector4(-2.0, -0.5, 15.0, 1.0), Vector4(20.0, 3.2, 9.0, 0.0)]
	for i: int in range(spec.size()):
		var kind: CloudKit.Kind = CloudKit.Kind.STRATUS if spec[i].w > 0.5 else CloudKit.Kind.CUMULUS
		var mask: Image = CloudKit.shadow(kind, 72, 12 if kind == CloudKit.Kind.STRATUS else 30, 40 + i)
		var mat: StandardMaterial3D = _cloud_material.duplicate() as StandardMaterial3D
		mat.albedo_texture = ImageTexture.create_from_image(mask)
		var depth: float = spec[i].z * mask.get_height() / mask.get_width()
		var c: MeshInstance3D = BlockKit.quad(self, Vector2(spec[i].z, depth), Vector3(spec[i].x, 0.025, spec[i].y), mat, Vector3(-90.0, 0.0, 0.0))
		c.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_clouds.append(c)
		_cloud_mats.append(mat)


func _update_clouds(delta: float) -> void:
	for c: MeshInstance3D in _clouds:
		c.position.x += delta * WIND
		if c.position.x > 30.0:
			c.position.x = -30.0


## Cloud shadows fade as the light goes (t in [0, 1] over 24h); there is no sun to cast them at night.
func set_time_of_day(t: float) -> void:
	var hour: float = clampf(t, 0.0, 1.0) * 24.0
	var fade: float = smoothstep(5.5, 7.0, hour) * (1.0 - smoothstep(17.5, 19.0, hour))
	for i: int in range(_clouds.size()):
		_cloud_mats[i].albedo_color.a = CLOUD_SHADOW_ALPHA * fade
		_clouds[i].visible = fade > 0.01


## Soft dark strips along the house fronts and both kerbs, and a pad under each thing that stands on the ground.
func _build_contact_shadows() -> void:
	var strip: Image = Image.create_empty(4, 16, false, Image.FORMAT_RGBA8)
	var pad: Image = Image.create_empty(16, 16, false, Image.FORMAT_RGBA8)
	for y: int in range(16):
		var edge: float = 1.0 - absf((y + 0.5) / 8.0 - 1.0)
		for x: int in range(4):
			strip.set_pixel(x, y, Color(1, 1, 1, edge * edge))
		for x: int in range(16):
			var d: float = Vector2((x + 0.5) / 8.0 - 1.0, (y + 0.5) / 8.0 - 1.0).length()
			pad.set_pixel(x, y, Color(1, 1, 1, clampf(1.0 - d, 0.0, 1.0)))
	# One merged mesh each for the strips and the pads, however many there are.
	var strips: SurfaceTool = SurfaceTool.new()
	strips.begin(Mesh.PRIMITIVE_TRIANGLES)
	for line: Vector3 in [Vector3(StreetKit.FACADE_Z + 0.05, 0.9, 0.047), Vector3(-1.25, 0.5, 0.047), Vector3(4.75, 0.5, 0.017)]:
		_add_flat_quad(strips, Vector2(60.0, line.y), Vector3(0.0, line.z, line.x))
	var pads: SurfaceTool = SurfaceTool.new()
	pads.begin(Mesh.PRIMITIVE_TRIANGLES)
	for rect: Vector4 in CONTACTS:
		var on_sidewalk: bool = rect.y < -1.45
		_add_flat_quad(pads, Vector2(rect.z, rect.w), Vector3(rect.x, 0.05 if on_sidewalk else 0.019, rect.y))
	for pair: Array in [[strips, _contact_material(strip, 0.5)], [pads, _contact_material(pad, 0.55)]]:
		var shade: MeshInstance3D = MeshInstance3D.new()
		shade.mesh = (pair[0] as SurfaceTool).commit()
		shade.material_override = pair[1] as StandardMaterial3D
		shade.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(shade)


func _add_flat_quad(surface: SurfaceTool, size: Vector2, at: Vector3) -> void:
	var quad: QuadMesh = QuadMesh.new()
	quad.size = size
	surface.append_from(quad, 0, Transform3D(Basis(Vector3.RIGHT, -PI / 2.0), at))


func _contact_material(mask: Image, strength: float) -> StandardMaterial3D:
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.albedo_texture = ImageTexture.create_from_image(mask)
	mat.albedo_color = Color(0.08, 0.05, 0.16, strength)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	return mat


func _build_moths() -> void:
	var mm: MultiMesh = MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.instance_count = 18
	var quad: BoxMesh = BoxMesh.new()
	quad.size = Vector3(0.06, 0.06, 0.06)
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color(1.0, 0.92, 0.65)
	mat.emission_enabled = true
	mat.emission = Color(1.0, 0.88, 0.5)
	mat.emission_energy_multiplier = 2.0
	quad.material = mat
	mm.mesh = quad

	_moths = MultiMeshInstance3D.new()
	_moths.multimesh = mm
	_moths.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_moths.visible = false
	add_child(_moths)


func _update_moths() -> void:
	if _moths == null:
		return
	var mm: MultiMesh = _moths.multimesh
	for i: int in range(mm.instance_count):
		var lamp: Vector3 = _moth_centers[i % _moth_centers.size()]
		var ang: float = _time * (1.8 + float(i % 3) * 0.4) + float(i) * 1.1
		var r: float = 0.35 + float(i % 3) * 0.14
		var pos: Vector3 = lamp + Vector3(cos(ang) * r, sin(ang * 1.7) * 0.18, sin(ang) * r)
		mm.set_instance_transform(i, Transform3D(Basis.IDENTITY, pos))


func _collect_jeepney_materials() -> void:
	var seen: Dictionary = {}
	for child: Node in _jeepney.get_children():
		var mi: MeshInstance3D = child as MeshInstance3D
		if mi == null or mi.mesh == null or mi.mesh.get_surface_count() == 0:
			continue
		var orig: StandardMaterial3D = mi.mesh.surface_get_material(0) as StandardMaterial3D
		if orig == null:
			continue
		var key: int = orig.get_instance_id()
		if not seen.has(key):
			var dup: StandardMaterial3D = orig.duplicate() as StandardMaterial3D
			dup.set_meta(&"solid_transparency", orig.transparency)
			seen[key] = dup
			_jeepney_mats.append(dup)
		mi.material_override = seen[key] as StandardMaterial3D


func _update_jeepney_fade(delta: float) -> void:
	if _jeepney == null or _jeepney_mats.is_empty():
		return
	var occluded: bool = false
	var jx: float = 7.4
	var jz: float = 4.55
	var chars: Array[Node] = []
	var player: Node3D = get_tree().get_first_node_in_group(&"player") as Node3D
	if player != null:
		chars.append(player)
	var street_root: Node = get_parent()
	if street_root != null and street_root.get_parent() != null:
		var npcs: Node = street_root.get_parent().get_node_or_null("Npcs")
		if npcs != null:
			chars.append_array(npcs.get_children())
	for c: Node in chars:
		var n3: Node3D = c as Node3D
		if n3 != null and n3.global_position.z < jz - 0.1 and absf(n3.global_position.x - jx) < 2.8:
			occluded = true
			break
	var target_alpha: float = 0.40 if occluded else 1.0
	if is_equal_approx(_jeepney_alpha, target_alpha):
		return
	_jeepney_alpha = move_toward(_jeepney_alpha, target_alpha, delta * 3.0)
	for mat: StandardMaterial3D in _jeepney_mats:
		# blended only while see-through: a solid jeepney keeps its faces in the right order
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA if _jeepney_alpha < 1.0 else int(mat.get_meta(&"solid_transparency")) as BaseMaterial3D.Transparency
		var col: Color = mat.albedo_color
		col.a = _jeepney_alpha
		mat.albedo_color = col
