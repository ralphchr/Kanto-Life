class_name BlockKit
extends RefCounted
## Shorthand for building the street out of textured blocks. Ported from Laro, Pogs!.
## Tiled materials are nearest-filtered and world-aligned (one repeat per metre), so every
## wall, roof and road stays crisp whatever size or angle the block has.

const PIXEL_SIZE := 1.0 / 16.0


## A material that tiles a texture over any block at one repeat per metre, aligned to the world.
static func tiled(texture: Texture2D, tint: Color = Color.WHITE) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_texture = texture
	material.albedo_color = tint
	material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
	material.uv1_triplanar = true
	material.uv1_world_triplanar = true
	material.uv1_triplanar_sharpness = 8.0
	material.roughness = 1.0
	return material


## A material for a flat picture on a quad: signs, windows, chalk. Transparent pixels are cut out.
static func picture(texture: Texture2D, repeat: Vector2 = Vector2.ONE, glow: float = 0.0) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_texture = texture
	material.uv1_scale = Vector3(repeat.x, repeat.y, 1.0)
	material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	material.roughness = 1.0
	if glow > 0.0:
		material.emission_enabled = true
		material.emission_texture = texture
		material.emission_energy_multiplier = glow
	return material


## A plain colour. A glow above zero makes it emit light that blooms.
static func flat(color: Color, glow: float = 0.0) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.8
	if glow > 0.0:
		material.emission_enabled = true
		material.emission = color
		material.emission_energy_multiplier = glow
	return material


static func box(parent: Node3D, size: Vector3, center: Vector3, material: Material, degrees: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	return _place(parent, mesh, center, material, degrees)


static func cylinder(parent: Node3D, radius: float, height: float, center: Vector3, material: Material, degrees: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = height
	mesh.radial_segments = 10
	mesh.rings = 1
	return _place(parent, mesh, center, material, degrees)


## An upright quad facing the camera (+z) until rotated.
static func quad(parent: Node3D, size: Vector2, center: Vector3, material: Material, degrees: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var mesh := QuadMesh.new()
	mesh.size = size
	return _place(parent, mesh, center, material, degrees)


## A triangular prism: base along x, apex at the top, extruded along z. For gable ends.
static func prism(parent: Node3D, size: Vector3, center: Vector3, material: Material, degrees: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var mesh := PrismMesh.new()
	mesh.size = size
	return _place(parent, mesh, center, material, degrees)


static func ring(parent: Node3D, inner: float, outer: float, center: Vector3, material: Material, degrees: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var mesh := TorusMesh.new()
	mesh.inner_radius = inner
	mesh.outer_radius = outer
	mesh.rings = 16
	mesh.ring_segments = 6
	return _place(parent, mesh, center, material, degrees)


## A basketball ring nailed to a post standing at `post_at`, its backboard toward the back wall (-z).
static func hoop(parent: Node3D, post_at: Vector3) -> void:
	var rim := flat(Color("e86a28"))
	var paint := flat(PixelTextures.RED)
	var x := post_at.x
	var z := post_at.z
	box(parent, Vector3(0.24, 3.4, 0.24), Vector3(x, 1.7, z), tiled(PixelTextures.wood_planks(), Color(0.65, 0.55, 0.5)))
	box(parent, Vector3(1.4, 0.95, 0.08), Vector3(x, 3.0, z + 0.17), tiled(PixelTextures.painted_wall(PixelTextures.CREAM)))
	for edge: float in [-1.0, 1.0]:
		box(parent, Vector3(0.6, 0.06, 0.02), Vector3(x, 2.93 + edge * 0.2, z + 0.22), paint)
		box(parent, Vector3(0.06, 0.44, 0.02), Vector3(x + edge * 0.28, 2.93, z + 0.22), paint)
	ring(parent, 0.24, 0.3, Vector3(x, 2.68, z + 0.53), rim)
	for strand: int in 8:
		var offset := Vector2.from_angle(TAU * strand / 8.0) * 0.22
		box(parent, Vector3(0.025, 0.36, 0.025), Vector3(x + offset.x, 2.5, z + 0.53 + offset.y), flat(PixelTextures.CHALK))


## Sets a sprite up as a pixel-art cut-out standing on its parent's origin. It faces the camera
## squarely, so its pixels never skew, and is raised so its bottom edge lines up with the ground
## while its top leans back only half a height into whatever is behind.
static func stand_up(sprite: SpriteBase3D, height_px: int, px_size: float = PIXEL_SIZE) -> void:
	sprite.pixel_size = px_size
	sprite.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	sprite.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	# Cut out, not blended, so the sprite writes depth and depth of field treats it correctly.
	sprite.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	sprite.alpha_scissor_threshold = 0.5
	sprite.shaded = false
	sprite.modulate = Color(1.0, 0.93, 0.86)
	# A camera-facing quad throws a detached shadow; add_shadow() gives characters a proper one.
	sprite.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	sprite.position.y = height_px * px_size / 2.0 / cos(deg_to_rad(StreetCamera.PITCH_DEGREES))


## An unseen body that throws a character's shadow from its feet (the sun and the poste lamps shape it),
## plus a small soft blob under the feet so the character always stands on the ground.
static func add_shadow(character: Node3D, height_px: int, px_size: float = PIXEL_SIZE) -> void:
	var mesh := CapsuleMesh.new()
	mesh.radius = 0.22
	mesh.height = height_px * px_size * 0.85
	var body := MeshInstance3D.new()
	body.mesh = mesh
	body.position.y = mesh.height / 2.0
	body.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	character.add_child(body)
	var plate := QuadMesh.new()
	plate.size = Vector2(0.8, 0.4)
	var blob := MeshInstance3D.new()
	blob.name = "ShadowBlob"
	blob.mesh = plate
	blob.material_override = blob_material()
	blob.rotation_degrees.x = -90.0
	blob.position.y = 0.045
	blob.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	character.add_child(blob)


static var _blob_material: StandardMaterial3D = null


## The one material every foot blob shares: a pixel ellipse in two soft bands, cool dark.
static func blob_material() -> StandardMaterial3D:
	if _blob_material == null:
		var img := Image.create_empty(16, 8, false, Image.FORMAT_RGBA8)
		for y: int in range(8):
			for x: int in range(16):
				var d: float = pow((x + 0.5 - 8.0) / 8.0, 2.0) + pow((y + 0.5 - 4.0) / 4.0, 2.0)
				if d <= 1.0:
					img.set_pixel(x, y, Color(1, 1, 1, 0.55 if d < 0.45 else 0.3))
		_blob_material = StandardMaterial3D.new()
		_blob_material.albedo_texture = ImageTexture.create_from_image(img)
		_blob_material.albedo_color = Color(0.1, 0.07, 0.2, 0.7)
		_blob_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_blob_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_blob_material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	return _blob_material


## How dark the foot blobs are, 0 to 1 (DayLighting fades them at night).
static func set_blob_strength(strength: float) -> void:
	var material: StandardMaterial3D = blob_material()
	material.albedo_color.a = clampf(strength, 0.0, 1.0)


static func _place(parent: Node3D, mesh: PrimitiveMesh, center: Vector3, material: Material, degrees: Vector3) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	mesh.material = material
	instance.mesh = mesh
	instance.position = center
	instance.rotation_degrees = degrees
	parent.add_child(instance)
	return instance
