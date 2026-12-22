class_name XmasCarolers
extends Node3D
## Christmas-break street people. Decoration only: no collision, nothing to interact with.
##  - three kids singing near the store at dusk (one shakes a tin-can tambourine), music notes float up
##  - a neighbor on a small ladder hanging lights, in the afternoon
##  - a kid with a sparkler late at night
## Each group shows only in its own hours (set_hour, called by DayLighting through the group "xmas_street").

const CAROL_FROM: float = 17.75
const CAROL_TO: float = 20.5
const LADDER_FROM: float = 14.5
const LADDER_TO: float = 18.0
const SPARKLER_FROM: float = 19.5
const SPARKLER_TO: float = 22.5
const SING_GAP: float = 9.0
const NOTE_COUNT: int = 4

var _carolers: Node3D = Node3D.new()
var _hanger: Node3D = Node3D.new()
var _sparkler: Node3D = Node3D.new()
var _kids: Array[AmbientKid] = []
var _can: MeshInstance3D = null
var _notes: Array[Sprite3D] = []
var _hanger_kid: AmbientKid = null
var _sparks: Array[MeshInstance3D] = []
var _clock: float = 0.0
var _sing_in: float = 1.0
var _hour: float = 12.0
var _ambient_in: float = 12.0


## store_x: the store's spot, the carolers stand to its right, the sparkler kid beside the court.
func setup(store_x: float) -> void:
	add_to_group(&"xmas_street")
	var y: float = StreetKit.SIDEWALK_TOP
	var z: float = -2.05
	add_child(_carolers)
	_carolers.position = Vector3(store_x + 3.8, y, z)
	var shirts: Array[Color] = [XmasArt.RED, XmasArt.GREEN, XmasArt.GOLD]
	var caroler_sheets: Array[int] = [1, 7, 10]
	for i: int in range(3):
		var kid: AmbientKid = _make_kid(Vector3(i * 0.62, 0.0, 0.0 if i != 1 else 0.18), shirts[i], caroler_sheets[i], i)
		_carolers.add_child(kid)
		_kids.append(kid)
	_build_can(_kids[2])
	_build_notes()

	add_child(_hanger)
	_hanger.position = Vector3(store_x - 6.2, y, z)
	_build_ladder()
	_hanger_kid = _make_kid(Vector3(0.0, 0.62, 0.0), XmasArt.GREEN, 13, 3)
	_hanger.add_child(_hanger_kid)

	add_child(_sparkler)
	_sparkler.position = Vector3(store_x + 8.2, y, -1.45)
	var sparkler_kid: AmbientKid = _make_kid(Vector3.ZERO, XmasArt.RED, 5, 4)
	_sparkler.add_child(sparkler_kid)
	_build_sparks()
	set_hour(12.0)


func set_hour(hour: float) -> void:
	if _hour < 17.5 and hour >= 17.5 and hour < 19.0:
		SoundBank.play_sfx(&"xmas_chime", self)  # the lights come on
	_hour = hour
	_carolers.visible = hour >= CAROL_FROM and hour < CAROL_TO
	_hanger.visible = hour >= LADDER_FROM and hour < LADDER_TO
	_sparkler.visible = hour >= SPARKLER_FROM and hour < SPARKLER_TO


const ANIM_STEP: float = 1.0 / 25.0
var _anim_accum: float = 0.0


func _process(delta: float) -> void:
	_anim_accum += delta
	if _anim_accum < ANIM_STEP:
		return
	var step: float = _anim_accum * HubTime.speed
	_anim_accum = 0.0
	_clock += step
	if _carolers.visible:
		_animate_carolers(step)
	if _hanger.visible:
		var sway: float = 0.0 if PanelAnim.reduced_motion() else 1.0
		_hanger_kid.position.y = 0.62 + maxf(0.0, sin(_clock * 1.3)) * 0.05 * sway
		_hanger_kid.position.x = sin(_clock * 0.9) * 0.05 * sway
	if _sparkler.visible:
		_animate_sparks()
	_ambient_in -= step
	if _ambient_in <= 0.0 and _hour >= 17.5 and _hour < 22.5:
		_ambient_in = 22.0 + float(randi() % 20)
		_ambient_sound()


## Something far away on the street at dusk: carolers in the next barangay, a radio, a few firecrackers.
func _ambient_sound() -> void:
	var pool: Array[StringName] = [&"xmas_far_carol"]
	if _hour >= 18.5:
		pool.append(&"xmas_radio")
	if _hour < 21.0:
		pool.append(&"xmas_firecracker")
	SoundBank.play_sfx(pool[randi() % pool.size()], self)


func _make_kid(at: Vector3, shirt: Color, cast_idx: int, index: int) -> AmbientKid:
	var skins: Array[Color] = [Color("c68a5a"), Color("a86a42"), Color("d9a679"), Color("8a5a38")]
	var kid: AmbientKid = AmbientKid.new()
	kid.look = CharacterLook.make(skins[index % 4], Color("1e1612"), shirt, Color("2f4a7a"), index % 3)
	kid.look.sheet_path = CastSheets.kid_path(cast_idx)
	kid.act = AmbientKid.Act.WAIT
	kid.path = PackedVector3Array([at])
	kid.name = "XmasKid%d" % index
	return kid


func _animate_carolers(delta: float) -> void:
	var calm: bool = PanelAnim.reduced_motion()  # they still sing; bobbing, shaking and floating stop
	for i: int in range(_kids.size()):
		var kid: AmbientKid = _kids[i]
		# each kid sways to the song, a little out of step with the others
		kid.position.y = 0.0 if calm else absf(sin(_clock * 3.1 + i * 1.7)) * 0.05
	_can.rotation.z = 0.0 if calm else sin(_clock * 17.0) * 0.5
	for i: int in range(_notes.size()):
		var t: float = (i + 0.5) / NOTE_COUNT if calm else fposmod(_clock * 0.45 + float(i) / NOTE_COUNT, 1.0)
		var note: Sprite3D = _notes[i]
		note.position = Vector3(0.1 + float(i) * 0.5 + sin(t * 6.0 + i) * 0.12, 1.25 + t * 0.9, 0.2)
		note.modulate.a = sin(t * PI)
	_sing_in -= delta
	if _sing_in <= 0.0:
		_sing_in = SING_GAP + float(randi() % 4)
		_sing()


## One verse of humming and the tambourine, quieter the farther the player is.
func _sing() -> void:
	var player: Node3D = get_tree().get_first_node_in_group(&"player") as Node3D
	var distance: float = 0.0
	if player != null:
		distance = absf(player.global_position.x - _carolers.global_position.x)
	var db: float = clampf(-distance * 1.4, -40.0, 0.0)
	for id: StringName in [&"xmas_caroling", &"xmas_tambourine"]:
		var voice: AudioStreamPlayer = SoundBank.play_sfx(id, self)
		if voice != null:
			voice.volume_db = db


func _build_can(holder: AmbientKid) -> void:
	var mesh: CylinderMesh = CylinderMesh.new()
	mesh.top_radius = 0.07
	mesh.bottom_radius = 0.07
	mesh.height = 0.11
	_can = MeshInstance3D.new()
	_can.mesh = mesh
	_can.material_override = BlockKit.flat(XmasArt.GOLD, 0.6)
	_can.position = Vector3(0.28, 0.62, 0.15)
	_can.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	holder.add_child(_can)


func _build_notes() -> void:
	var tex: ImageTexture = _note_texture()
	for i: int in range(NOTE_COUNT):
		var note: Sprite3D = Sprite3D.new()
		note.texture = tex
		note.pixel_size = 0.045
		note.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		note.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
		note.shaded = false
		note.transparent = true
		note.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_carolers.add_child(note)
		_notes.append(note)


## An 8 x 10 pixel eighth note in warm gold with a dark outline.
func _note_texture() -> ImageTexture:
	var image: Image = Image.create(8, 10, false, Image.FORMAT_RGBA8)
	for x: int in range(2, 6):
		for y: int in range(7, 10):
			image.set_pixel(x, y, XmasArt.INK)
	for x: int in range(3, 5):
		for y: int in range(7, 9):
			image.set_pixel(x, y, XmasArt.GOLD)
	for y: int in range(1, 8):
		image.set_pixel(5, y, XmasArt.INK)
	image.set_pixel(6, 1, XmasArt.INK)
	image.set_pixel(7, 2, XmasArt.INK)
	image.set_pixel(6, 2, XmasArt.GOLD)
	return ImageTexture.create_from_image(image)


func _build_ladder() -> void:
	var wood: StandardMaterial3D = BlockKit.flat(Color("8a5a38"))
	for side: float in [-0.28, 0.28]:
		_add_box(_hanger, Vector3(0.06, 1.2, 0.06), Vector3(side, 0.6, 0.0), wood)
	for rung: int in range(4):
		_add_box(_hanger, Vector3(0.56, 0.05, 0.05), Vector3(0.0, 0.2 + rung * 0.28, 0.0), wood)
	_add_box(_hanger, Vector3(0.7, 0.05, 0.3), Vector3(0.0, 0.58, 0.0), wood)


func _add_box(parent: Node3D, size: Vector3, at: Vector3, material: Material) -> void:
	var mesh: BoxMesh = BoxMesh.new()
	mesh.size = size
	var box: MeshInstance3D = MeshInstance3D.new()
	box.mesh = mesh
	box.material_override = material
	box.position = at
	box.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(box)


## The sparkler: a bright tip and a handful of small sparks that fly out and fade.
func _build_sparks() -> void:
	for i: int in range(9):
		var mesh: QuadMesh = QuadMesh.new()
		mesh.size = Vector2(0.1, 0.1) if i > 0 else Vector2(0.6, 0.6)
		var spark: MeshInstance3D = MeshInstance3D.new()
		spark.mesh = mesh
		spark.material_override = _spark_material(XmasArt.BULB_WHITE if i % 2 == 0 else XmasArt.GOLD)
		spark.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_sparkler.add_child(spark)
		_sparks.append(spark)


func _spark_material(color: Color) -> StandardMaterial3D:
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	material.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	material.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	material.albedo_texture = XmasArt.halo(color, 16)
	material.albedo_color = Color(1.0, 1.0, 1.0, 1.0)
	return material


func _animate_sparks() -> void:
	var calm: bool = PanelAnim.reduced_motion()  # a steady glowing tip, no flickering or flying sparks
	var still: float = 0.0 if calm else 1.0
	var tip: Vector3 = Vector3(0.32 + sin(_clock * 2.0) * 0.04 * still, 0.72 + sin(_clock * 2.6) * 0.04 * still, 0.1)
	_sparks[0].position = tip
	_sparks[0].scale = Vector3.ONE * (1.0 if calm else 0.85 + 0.3 * absf(sin(_clock * 31.0)))
	for i: int in range(1, _sparks.size()):
		_sparks[i].visible = not calm
		var t: float = fposmod(_clock * 2.2 + float(i) * 0.37, 1.0)
		var angle: float = float(i) * 2.39996 + floorf(_clock * 2.2 + float(i) * 0.37) * 1.7
		_sparks[i].position = tip + Vector3(cos(angle), sin(angle), 0.0) * t * 0.45 + Vector3(0.0, -t * t * 0.25, 0.0)
		_sparks[i].scale = Vector3.ONE * (1.0 - t)
