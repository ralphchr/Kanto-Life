class_name StreetMotion
extends Node3D
## Small things that move on the street so it is never a still picture:
##  - steam curling up from the three pots at the karinderya
##  - a few leaves drifting down past the player, blown a little to one side
## Decoration only: particles, no collision. CPU particles keep the cost small (about 30 quads).

const POTS_AT: Vector3 = Vector3(-10.0, 1.34, StreetKit.FACADE_Z + 0.32)
const LEAF_COUNT: int = 12

var _leaves: CPUParticles3D = null
var _player_ref: Node3D = null


func _ready() -> void:
	add_child(_make_steam())
	_leaves = _make_leaves()
	add_child(_leaves)


## The leaf cloud follows the player along the street, so leaves are always in view.
func _process(_delta: float) -> void:
	if _player_ref == null:
		_player_ref = get_tree().get_first_node_in_group(&"player") as Node3D
	if _player_ref != null:
		_leaves.global_position.x = _player_ref.global_position.x


func _make_steam() -> CPUParticles3D:
	var steam: CPUParticles3D = CPUParticles3D.new()
	steam.name = "PotSteam"
	steam.position = POTS_AT
	steam.amount = 14
	steam.lifetime = 2.4
	steam.explosiveness = 0.0
	steam.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	steam.emission_box_extents = Vector3(0.85, 0.0, 0.04)
	steam.direction = Vector3(0.0, 1.0, 0.0)
	steam.spread = 10.0
	steam.gravity = Vector3(0.12, 0.0, 0.0)  # a faint breeze pushes it sideways as it rises
	steam.initial_velocity_min = 0.3
	steam.initial_velocity_max = 0.45
	steam.scale_amount_min = 0.9
	steam.scale_amount_max = 1.4
	steam.scale_amount_curve = _curve(0.5, 1.6)
	steam.color_ramp = _fade(Color(0.9, 0.9, 0.88))
	steam.mesh = _soft_quad(0.35, XmasArt.halo(Color.WHITE, 24))
	steam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return steam


func _make_leaves() -> CPUParticles3D:
	var leaves: CPUParticles3D = CPUParticles3D.new()
	leaves.name = "Leaves"
	leaves.position = Vector3(0.0, 4.5, 1.2)
	leaves.amount = LEAF_COUNT
	leaves.lifetime = 9.0
	leaves.preprocess = 9.0
	leaves.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	leaves.emission_box_extents = Vector3(7.0, 0.3, 2.4)
	leaves.direction = Vector3(1.0, -0.3, 0.0)
	leaves.spread = 25.0
	leaves.gravity = Vector3(0.0, -0.22, 0.0)
	leaves.initial_velocity_min = 0.3
	leaves.initial_velocity_max = 0.7
	leaves.angle_min = 0.0
	leaves.angle_max = 360.0
	leaves.angular_velocity_min = -90.0
	leaves.angular_velocity_max = 90.0
	leaves.mesh = _leaf_quad()
	leaves.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return leaves


## A soft round picture that only adds light, so it needs no alpha edge. The particle color fades it.
func _soft_quad(size: float, texture: Texture2D) -> QuadMesh:
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	material.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	material.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	material.vertex_color_use_as_albedo = true
	material.albedo_texture = texture
	var mesh: QuadMesh = QuadMesh.new()
	mesh.size = Vector2(size, size)
	mesh.material = material
	return mesh


## A 6 x 4 pixel leaf, green with a lighter vein, cut out so it stays crisp.
func _leaf_quad() -> QuadMesh:
	var image: Image = Image.create(6, 4, false, Image.FORMAT_RGBA8)
	image.fill(Color(0.0, 0.0, 0.0, 0.0))
	var body: Color = Color("6aa84f")
	for x: int in range(1, 5):
		for y: int in range(1, 3):
			image.set_pixel(x, y, body)
	image.set_pixel(0, 2, body)
	image.set_pixel(5, 1, body)
	for x: int in range(1, 5):
		image.set_pixel(x, 2, Color("a8d070"))
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	material.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	material.albedo_texture = ImageTexture.create_from_image(image)
	var mesh: QuadMesh = QuadMesh.new()
	mesh.size = Vector2(0.24, 0.16)
	mesh.material = material
	return mesh


func _curve(from: float, to: float) -> Curve:
	var curve: Curve = Curve.new()
	curve.add_point(Vector2(0.0, from))
	curve.add_point(Vector2(1.0, to))
	return curve


## Invisible at birth and death, soft in the middle. Black adds nothing under additive blending.
func _fade(color: Color) -> Gradient:
	var gradient: Gradient = Gradient.new()
	gradient.offsets = PackedFloat32Array([0.0, 0.3, 1.0])
	gradient.colors = PackedColorArray([Color.BLACK, color * 0.8, Color.BLACK])
	return gradient
