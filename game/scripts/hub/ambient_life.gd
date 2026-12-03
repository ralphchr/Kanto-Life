class_name AmbientLife
extends Node3D
## Drives ambient street life: Aso & Pusa loops, wire birds, drifting cloud shadows,
## night moths/fireflies around poste lights, and Jeepney fade-out when characters walk behind it.

var _aso: Node3D = null
var _aso_home: Vector3 = Vector3.ZERO
var _pusa: Node3D = null
var _pusa_home: Vector3 = Vector3.ZERO
var _jeepney: Node3D = null
var _jeepney_mats: Array[StandardMaterial3D] = []
var _jeepney_alpha: float = 1.0

var _birds: Array[MeshInstance3D] = []
var _clouds: Array[MeshInstance3D] = []
var _moths: MultiMeshInstance3D = null
var _moth_centers: Array[Vector3] = [
	Vector3(-11.4, 4.15, -0.65),
	Vector3(5.9, 4.15, -0.65),
	Vector3(19.9, 4.15, -0.65),
]
var _time: float = 0.0
var _is_night: bool = false


func setup(street_root: Node3D) -> void:
	_aso = street_root.get_node_or_null("Aso") as Node3D
	if _aso != null:
		_aso_home = _aso.position
	_pusa = street_root.get_node_or_null("Pusa") as Node3D
	if _pusa != null:
		_pusa_home = _pusa.position
	_jeepney = street_root.get_node_or_null("Jeepney") as Node3D
	if _jeepney != null:
		_collect_jeepney_materials()
	_build_birds()
	_build_clouds()
	_build_moths()


func set_night(night_on: bool) -> void:
	_is_night = night_on
	if _moths != null:
		_moths.visible = night_on


func _process(delta: float) -> void:
	_time += delta
	_update_aso()
	_update_pusa()
	_update_birds()
	_update_clouds(delta)
	if _is_night:
		_update_moths()
	_update_jeepney_fade(delta)


func _update_aso() -> void:
	if _aso == null:
		return
	var cycle: float = fposmod(_time, 14.0)
	if cycle < 6.0:
		# Sleeping / breathing
		_aso.position = _aso_home
		_aso.scale = Vector3(1.0, 1.0 + sin(_time * 2.5) * 0.04, 1.0)
	elif cycle < 8.0:
		# Stretch
		var k: float = sin((cycle - 6.0) / 2.0 * PI)
		_aso.scale = Vector3(1.0 + k * 0.14, 1.0 - k * 0.1, 1.0)
	else:
		# Short fixed walk along sidewalk and back
		_aso.scale = Vector3.ONE
		var t: float = (cycle - 8.0) / 6.0
		var offset_x: float = sin(t * PI) * 1.4
		_aso.position = _aso_home + Vector3(offset_x, absf(sin(t * TAU * 3.0)) * 0.03, 0.0)


func _update_pusa() -> void:
	if _pusa == null:
		return
	var cycle: float = fposmod(_time + 3.0, 12.0)
	if cycle < 7.0:
		_pusa.position = _pusa_home
		_pusa.scale = Vector3(1.0, 1.0 + sin(_time * 3.0) * 0.03, 1.0)
	elif cycle < 9.0:
		var k: float = sin((cycle - 7.0) / 2.0 * PI)
		_pusa.scale = Vector3(1.0, 1.0 + k * 0.15, 1.0 + k * 0.12)
	else:
		_pusa.scale = Vector3.ONE
		var t: float = (cycle - 9.0) / 3.0
		_pusa.position = _pusa_home + Vector3(sin(t * PI) * 1.1, 0.0, 0.0)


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
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color(0.08, 0.10, 0.16, 0.16)
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	for i: int in range(2):
		var c: MeshInstance3D = BlockKit.quad(self, Vector2(9.0, 5.5), Vector3(-24.0 + i * 28.0, 0.025, 1.5), mat, Vector3(-90.0, 0.0, 0.0))
		c.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_clouds.append(c)


func _update_clouds(delta: float) -> void:
	for c: MeshInstance3D in _clouds:
		c.position.x += delta * 1.1
		if c.position.x > 30.0:
			c.position.x = -30.0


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
			dup.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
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
	_jeepney_alpha = lerpf(_jeepney_alpha, target_alpha, minf(1.0, delta * 10.0))
	for mat: StandardMaterial3D in _jeepney_mats:
		var col: Color = mat.albedo_color
		col.a = _jeepney_alpha
		mat.albedo_color = col
