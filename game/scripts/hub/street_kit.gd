class_name StreetKit
extends RefCounted
## Shared state for the street builders: the one set of materials, the fixed-seed random
## generator, and the night registry (lit windows, bulbs, lamps) that StreetDressing toggles.
## Materials are made once and reused, so the whole street is a handful of materials.

## The plane the house fronts stand on. The road, sidewalk and kerb are measured from it.
const FACADE_Z: float = -3.2
## Level with the road (the player walks at y = 0), just enough above it to hide the seam.
const SIDEWALK_TOP: float = 0.03
const WARM: Color = Color("ffb050")

var root: Node3D
var rng: RandomNumberGenerator = RandomNumberGenerator.new()

var concrete: StandardMaterial3D = BlockKit.tiled(PixelTextures.road(), Color(0.86, 0.86, 0.9))
var curb: StandardMaterial3D = BlockKit.tiled(PixelTextures.road(), Color(1.15, 1.12, 1.05))
var block: StandardMaterial3D = BlockKit.tiled(PixelTextures.hollow_block())
var wood: StandardMaterial3D = BlockKit.tiled(PixelTextures.wood_planks())
var dark_wood: StandardMaterial3D = BlockKit.tiled(PixelTextures.wood_planks(), Color(0.65, 0.55, 0.5))
var worn_wood: StandardMaterial3D = BlockKit.tiled(PixelTextures.wood_planks(), Color(0.78, 0.7, 0.62))
var rusty: StandardMaterial3D = BlockKit.tiled(PixelTextures.yero_rusty())
var zinc: StandardMaterial3D = BlockKit.tiled(PixelTextures.yero_fresh())
var leaves: StandardMaterial3D = BlockKit.tiled(PixelTextures.leaves())
var iron: StandardMaterial3D = BlockKit.flat(PixelTextures.IRON)
var black: StandardMaterial3D = BlockKit.flat(Color("221c26"))
var chrome: StandardMaterial3D = BlockKit.flat(Color("d4d8de"))
var capiz_dark: StandardMaterial3D = BlockKit.picture(PixelTextures.capiz_window())
var capiz_lit: StandardMaterial3D = BlockKit.picture(PixelTextures.capiz_window())

var _painted: Dictionary = {}
## Materials that glow only at night (lit windows, bulbs). Emission is switched by StreetDressing.
var night_mats: Array[StandardMaterial3D] = []
var lamps: Array[OmniLight3D] = []

var _parent: Node3D


func _init(p_root: Node3D) -> void:
	root = p_root
	_parent = p_root
	rng.seed = 1998
	capiz_lit.emission_texture = PixelTextures.capiz_window()
	capiz_lit.emission = Color(1.0, 0.8, 0.45)
	capiz_lit.emission_energy_multiplier = 1.4
	night_mats.append(capiz_lit)


## A painted-concrete tiled material, made once per colour.
func painted(color: Color) -> StandardMaterial3D:
	var key: String = color.to_html()
	if not _painted.has(key):
		_painted[key] = BlockKit.tiled(PixelTextures.painted_wall(color))
	return _painted[key] as StandardMaterial3D


## A solid colour that glows only at night. The albedo is what shows in daylight.
func bulb(emit: Color, energy: float = 3.0, albedo: Color = Color(0, 0, 0, 0)) -> StandardMaterial3D:
	var material: StandardMaterial3D = BlockKit.flat(emit if albedo.a == 0.0 else albedo)
	material.emission = emit
	material.emission_energy_multiplier = energy
	night_mats.append(material)
	return material


## A flat painted picture (sign, poster, shelves) that glows softly at night.
func sign_mat(texture: Texture2D, glow: float = 0.45, repeat: Vector2 = Vector2.ONE) -> StandardMaterial3D:
	var material: StandardMaterial3D = BlockKit.picture(texture, repeat)
	material.emission_texture = texture
	material.emission_energy_multiplier = glow
	night_mats.append(material)
	return material


## Starts a named group under the street; everything built until end_group() goes inside it.
func begin_group(group_name: String) -> Node3D:
	var group: Node3D = Node3D.new()
	group.name = group_name
	root.add_child(group)
	_parent = group
	return group


## Closes the group and returns it.
func end_group() -> Node3D:
	var group: Node3D = _parent
	_parent = root
	return group


func box(size: Vector3, center: Vector3, material: Material, degrees: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	return BlockKit.box(_parent, size, center, material, degrees)


func cylinder(radius: float, height: float, center: Vector3, material: Material, degrees: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	return BlockKit.cylinder(_parent, radius, height, center, material, degrees)


func quad(size: Vector2, center: Vector3, material: Material, degrees: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	return BlockKit.quad(_parent, size, center, material, degrees)


func prism(size: Vector3, center: Vector3, material: Material, degrees: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	return BlockKit.prism(_parent, size, center, material, degrees)


## A capiz (or dark) window on a house front: frame, panes and sill. Windows lit at night glow.
func window(x: float, y: float, width: float, height: float, lit: bool) -> void:
	box(Vector3(width + 0.22, height + 0.22, 0.08), Vector3(x, y, FACADE_Z + 0.03), dark_wood)
	var panes: StandardMaterial3D = capiz_lit if lit else capiz_dark
	quad(Vector2(width, height), Vector3(x, y, FACADE_Z + 0.08), panes)
	box(Vector3(width + 0.34, 0.08, 0.2), Vector3(x, y - height / 2.0 - 0.1, FACADE_Z + 0.1), wood)


## A warm bulb with a small light, both on only at night.
func lamp(at: Vector3, light_range: float = 4.5, energy: float = 1.6) -> void:
	box(Vector3(0.18, 0.22, 0.18), at, bulb(Color("ffd080")))
	box(Vector3(0.32, 0.06, 0.32), at + Vector3(0.0, 0.15, 0.0), iron)
	var light: OmniLight3D = OmniLight3D.new()
	light.light_color = WARM
	light.light_energy = energy
	light.omni_range = light_range
	light.position = at + Vector3(0.0, -0.1, 0.4)
	light.distance_fade_enabled = true
	light.distance_fade_begin = 26.0
	light.distance_fade_length = 8.0
	light.visible = false
	_parent.add_child(light)
	lamps.append(light)
