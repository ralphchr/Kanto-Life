class_name XmasLights
extends RefCounted
## All the string lights of the street (bulb garlands) in three meshes: the wires, the bulbs and
## their soft halos. The shaders (xmas_lights.gdshader, xmas_halo.gdshader) do the swaying, the three
## twinkle patterns and the switch-on, so a hundred bulbs cost three draw calls and no real lights.
## Add strings with add_string()/add_path(), call build() once, then set_strength() as the day goes.

enum Pattern { STEADY, ALTERNATE, CHASE }

const BULB_SIZE: float = 0.17
const HALO_SIZE: float = 0.6
const WIRE_WIDTH: float = 0.03
const WIRE_SAMPLES: int = 20

const MULTI: Array[Color] = [XmasArt.BULB_WHITE, XmasArt.RED, XmasArt.BULB_GREEN, XmasArt.GOLD]
const WARM: Array[Color] = [XmasArt.BULB_WHITE, XmasArt.GOLD]
const RED_GOLD: Array[Color] = [XmasArt.RED, XmasArt.GOLD]
const GREEN_GOLD: Array[Color] = [XmasArt.BULB_GREEN, XmasArt.GOLD, XmasArt.BULB_WHITE]

var bulb_count: int = 0

var _wire: SurfaceTool = SurfaceTool.new()
var _bulbs: SurfaceTool = SurfaceTool.new()
var _halos: SurfaceTool = SurfaceTool.new()
var _glow_materials: Array[ShaderMaterial] = []


func _init() -> void:
	_wire.begin(Mesh.PRIMITIVE_TRIANGLES)
	_bulbs.begin(Mesh.PRIMITIVE_TRIANGLES)
	_halos.begin(Mesh.PRIMITIVE_TRIANGLES)


## A string that sags between two points (sag is the drop of the middle, in meters).
func add_string(from: Vector3, to: Vector3, sag: float, palette: Array[Color], pattern: int, phase: float, spacing: float = 0.45) -> void:
	var points: PackedVector3Array = PackedVector3Array()
	for step: int in range(WIRE_SAMPLES + 1):
		var part: float = float(step) / WIRE_SAMPLES
		points.append(from.lerp(to, part) - Vector3(0.0, sag * 4.0 * part * (1.0 - part), 0.0))
	add_path(points, palette, pattern, phase, true, spacing)


## A string that follows any line of points (a spiral round the tree, a border round the banner).
## sways = false pins the whole string still.
func add_path(points: PackedVector3Array, palette: Array[Color], pattern: int, phase: float, sways: bool = true, spacing: float = 0.45) -> void:
	var lengths: PackedFloat32Array = PackedFloat32Array([0.0])
	for i: int in range(1, points.size()):
		lengths.append(lengths[i - 1] + points[i].distance_to(points[i - 1]))
	var total: float = lengths[lengths.size() - 1]
	if total < 0.01:
		return
	for i: int in range(points.size() - 1):
		var side: Vector3 = _wire_side(points[i], points[i + 1])
		var t0: float = lengths[i] / total if sways else 0.0
		var t1: float = lengths[i + 1] / total if sways else 0.0
		var dark: Color = Color(0.1, 0.1, 0.1)
		_quad_strip(_wire, points[i], points[i + 1], side, dark, t0, t1, phase)
	var count: int = maxi(int(total / spacing), 1)
	var at: int = 1
	for index: int in range(count):
		var distance: float = total * (index + 0.5) / count
		while at < points.size() - 1 and lengths[at] < distance:
			at += 1
		var span: float = maxf(lengths[at] - lengths[at - 1], 0.0001)
		var local: float = clampf((distance - lengths[at - 1]) / span, 0.0, 1.0)
		var center: Vector3 = points[at - 1].lerp(points[at], local) + Vector3(0.0, -0.08, 0.02)
		var t: float = distance / total if sways else 0.0
		var color: Color = palette[index % palette.size()]
		var uv2: Vector2 = Vector2(float(index) + 100.0 * pattern, phase)
		_quad(_bulbs, center, BULB_SIZE, color, t, uv2)
		_quad(_halos, center, HALO_SIZE, color, t, uv2)
		bulb_count += 1


## Makes the three meshes under the parent. Call once, after every add_string().
func build(parent: Node3D) -> void:
	var wire_mat: ShaderMaterial = ShaderMaterial.new()
	wire_mat.shader = load("res://scripts/hub/xmas_lights.gdshader") as Shader
	wire_mat.set_shader_parameter("is_wire", true)
	var bulb_mat: ShaderMaterial = ShaderMaterial.new()
	bulb_mat.shader = wire_mat.shader
	var halo_mat: ShaderMaterial = ShaderMaterial.new()
	halo_mat.shader = load("res://scripts/hub/xmas_halo.gdshader") as Shader
	_glow_materials = [bulb_mat, halo_mat]
	var layers: Array[Array] = [["StringWires", _wire, wire_mat], ["StringBulbs", _bulbs, bulb_mat], ["StringHalos", _halos, halo_mat]]
	for layer: Array in layers:
		var mesh_instance: MeshInstance3D = MeshInstance3D.new()
		mesh_instance.name = layer[0]
		mesh_instance.mesh = (layer[1] as SurfaceTool).commit()
		mesh_instance.material_override = layer[2] as Material
		mesh_instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mesh_instance.extra_cull_margin = 1.0
		parent.add_child(mesh_instance)


## 0 = daytime (bulbs dull and off), 1 = full night glow.
func set_strength(value: float) -> void:
	for material: ShaderMaterial in _glow_materials:
		material.set_shader_parameter("strength", value)


## Reduced motion: the bulbs stay lit instead of blinking and chasing.
func set_calm(on: bool) -> void:
	for material: ShaderMaterial in _glow_materials:
		material.set_shader_parameter("calm", on)


func _wire_side(a: Vector3, b: Vector3) -> Vector3:
	var along: Vector3 = b - a
	var normal: Vector2 = Vector2(-along.y, along.x)
	if normal.length() < 0.0001:
		return Vector3(WIRE_WIDTH * 0.5, 0.0, 0.0)
	normal = normal.normalized() * WIRE_WIDTH * 0.5
	return Vector3(normal.x, normal.y, 0.0)


func _quad_strip(tool: SurfaceTool, a: Vector3, b: Vector3, side: Vector3, color: Color, t0: float, t1: float, phase: float) -> void:
	var corners: Array[Vector3] = [a - side, a + side, b + side, b - side]
	var ts: Array[float] = [t0, t0, t1, t1]
	for index: int in [0, 1, 2, 0, 2, 3]:
		tool.set_color(Color(color.r, color.g, color.b, ts[index]))
		tool.set_uv(Vector2.ZERO)
		tool.set_uv2(Vector2(0.0, phase))
		tool.add_vertex(corners[index])


func _quad(tool: SurfaceTool, center: Vector3, size: float, color: Color, t: float, uv2: Vector2) -> void:
	var half: float = size * 0.5
	var corners: Array[Vector3] = [center + Vector3(-half, half, 0.0), center + Vector3(half, half, 0.0),
		center + Vector3(half, -half, 0.0), center + Vector3(-half, -half, 0.0)]
	var uvs: Array[Vector2] = [Vector2(0.0, 0.0), Vector2(1.0, 0.0), Vector2(1.0, 1.0), Vector2(0.0, 1.0)]
	for index: int in [0, 1, 2, 0, 2, 3]:
		tool.set_color(Color(color.r, color.g, color.b, t))
		tool.set_uv(uvs[index])
		tool.set_uv2(uv2)
		tool.add_vertex(corners[index])
