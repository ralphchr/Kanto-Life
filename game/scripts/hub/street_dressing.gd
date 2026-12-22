extends Node3D
## The kanto street (BRIEF section 3), built once from textured blocks: ground, buildings,
## props, ambient kids. A fixed seed (1998) makes paint colors, laundry and lit windows look
## identical on every load. Spot buildings are placed at the Spot nodes under ../Spots.
## DayLighting calls set_sunset_or_night() to switch the lamps and lit windows.

const NIGHT_SPRITE: Color = Color(0.62, 0.66, 0.9)
const DAY_SPRITE: Color = Color(1.0, 0.93, 0.86)

@export var layout_seed: int = 1998

var _kit: StreetKit
var _is_night_lit: bool = false
var _night_known: bool = false
var _ambient_life: AmbientLife = null
var _ambient_audio: AmbientAudio = null
var _xmas: XmasStreet = null


func _ready() -> void:
	_kit = StreetKit.new(self)
	_kit.rng.seed = layout_seed
	var spots: Node = get_node_or_null("../Spots")
	var court: Node3D = spots.get_node("Court") as Node3D
	var buildings: StreetBuildings = StreetBuildings.new(_kit)
	buildings.build(_spot_x(spots, &"bahay"), _spot_x(spots, &"store"), _spot_x(spots, &"shed"), _spot_x(spots, &"bench"))
	StreetProps.new(_kit).build(court.position)
	_ambient_kids()
	_spawn_tambay(_spot_x(spots, &"bench"))
	StreetMerger.merge_static(self, [&"Aso", &"Pusa", &"Jeepney", &"AmbientKids", &"AmbientLife", &"AmbientAudio"])

	_ambient_life = AmbientLife.new()
	_ambient_life.name = "AmbientLife"
	add_child(_ambient_life)
	_ambient_life.setup(self)

	_ambient_audio = AmbientAudio.new()
	_ambient_audio.name = "AmbientAudio"
	add_child(_ambient_audio)

	# Added after the merge so its animated parols and lights stay separate nodes.
	_xmas = XmasStreet.new()
	_xmas.name = "Christmas"
	add_child(_xmas)
	# Wear and motion, also after the merge: the grime is plain quads, the steam and leaves are particles.
	add_child(StreetGrime.new())
	add_child(StreetMotion.new())
	var carolers: XmasCarolers = XmasCarolers.new()
	carolers.name = "XmasCarolers"
	add_child(carolers)
	carolers.setup(_spot_x(spots, &"store"))

	set_sunset_or_night(false)
	await get_tree().process_frame
	_tint_sprites()


var _base_lamp_energy: Array[float] = []
var _base_mat_emission: Array[float] = []


func set_lamp_strength(strength: float) -> void:
	var s: float = clampf(strength, 0.0, 1.0)
	set_sunset_or_night(s > 0.02)
	if _kit == null:
		return
	if _base_lamp_energy.size() != _kit.lamps.size():
		_base_lamp_energy.clear()
		for light: OmniLight3D in _kit.lamps:
			_base_lamp_energy.append(light.light_energy)
	if _base_mat_emission.size() != _kit.night_mats.size():
		_base_mat_emission.clear()
		for mat: StandardMaterial3D in _kit.night_mats:
			_base_mat_emission.append(mat.emission_energy_multiplier)
	for i: int in range(_kit.lamps.size()):
		_kit.lamps[i].light_energy = _base_lamp_energy[i] * s
	for i: int in range(_kit.night_mats.size()):
		_kit.night_mats[i].emission_energy_multiplier = _base_mat_emission[i] * s


## Switches poste lights, lit windows, signs and bulbs. Safe to call every frame.
func set_sunset_or_night(lights_on: bool) -> void:
	if _kit == null or (_night_known and lights_on == _is_night_lit):
		return
	_is_night_lit = lights_on
	_night_known = true
	for light: OmniLight3D in _kit.lamps:
		light.visible = lights_on
	for material: StandardMaterial3D in _kit.night_mats:
		material.emission_enabled = lights_on
	if _ambient_life != null:
		_ambient_life.set_night(lights_on)
	if _ambient_audio != null:
		_ambient_audio.set_night(lights_on)
	_tint_sprites()


func set_raining(on: bool) -> void:
	if _xmas != null:
		_xmas.set_raining(on)
	var kids: Node3D = get_node_or_null("AmbientKids") as Node3D
	if kids != null:
		kids.visible = not on
		kids.process_mode = Node.PROCESS_MODE_DISABLED if on else Node.PROCESS_MODE_INHERIT


func _spawn_tambay(bench_x: float) -> void:
	var npcs: Node = get_node_or_null("../Npcs")
	if npcs == null:
		return
	var npc_script: Script = load("res://scripts/hub/npc_patrol.gd") as Script
	if npc_script == null:
		return
	var tambay: Node3D = Node3D.new()
	tambay.name = "TambayNpc"
	tambay.set_script(npc_script)
	tambay.set("npc_id", &"tambay")
	var pos: Vector3 = Vector3(bench_x + 1.15, StreetKit.SIDEWALK_TOP, StreetKit.FACADE_Z + 0.55)
	tambay.set("point_a", pos)
	tambay.set("point_b", pos)
	tambay.set("speed", 0.0)
	npcs.add_child(tambay)


func _tint_sprites() -> void:
	var tint: Color = NIGHT_SPRITE if _is_night_lit else DAY_SPRITE
	for sprite: Node in get_tree().get_nodes_in_group(&"char_sprites"):
		(sprite as SpriteBase3D).modulate = tint


func _spot_x(spots: Node, id: StringName) -> float:
	for node: Node in spots.get_children():
		var spot: Spot = node as Spot
		if spot != null and spot.spot_id == id:
			return spot.position.x
	return 0.0


## One kid playing piko on the chalk grid, one watching, and two hanging out by the sidewalk.
func _ambient_kids() -> void:
	var group: Node3D = Node3D.new()
	group.name = "AmbientKids"
	add_child(group)
	# Just before the first square, the six columns of PixelTextures.piko_grid() (the pairs are the
	# third and fifth), and just past the last: 0.625 apart.
	var stops: PackedVector3Array = PackedVector3Array()
	for i: int in range(8):
		stops.append(Vector3(-12.72 + 0.625 * i, 0.0, 2.03))
	var player_kid: AmbientKid = _kid(group, AmbientKid.Act.PIKO, PackedVector3Array([stops[0]]), 0, 0.0)
	var piko: PikoPlayer = PikoPlayer.new()
	piko.body = player_kid
	piko.sprite = player_kid.sprite
	piko.stops = stops
	piko.landings = PackedStringArray(["jump", "hop", "hop", "jump", "hop", "jump", "hop", "jump"])
	player_kid.add_child(piko)
	var watcher: AmbientKid = _kid(group, AmbientKid.Act.WAIT, PackedVector3Array([Vector3(-13.3, 0.0, 2.5)]), 1, 0.0)
	watcher.rest_anim = &"idle_right"
	_kid(group, AmbientKid.Act.WAIT, PackedVector3Array([Vector3(6.7, StreetKit.SIDEWALK_TOP, -2.2)]), 2, 0.0)
	_kid(group, AmbientKid.Act.WAIT, PackedVector3Array([Vector3(8.3, StreetKit.SIDEWALK_TOP, -2.25)]), 3, 0.0)


func _kid(parent: Node3D, act: AmbientKid.Act, points: PackedVector3Array, index: int, head_start: float, prop: Texture2D = null) -> AmbientKid:
	var skins: Array[Color] = [Color("c68a5a"), Color("a86a42"), Color("d9a679"), Color("8a5a38")]
	var shirts: Array[Color] = [PixelTextures.YELLOW, PixelTextures.GREEN, PixelTextures.PINK, PixelTextures.BLUE]
	var cast_indices: Array[int] = [9, 13, 7, 5]  # kid_10 plays piko, kid_14 watches
	var kid: AmbientKid = AmbientKid.new()
	kid.look = CharacterLook.make(skins[index % 4], Color("1e1612"), shirts[index % 4], Color("2f4a7a"), index % 3)
	kid.look.sheet_path = CastSheets.kid_path(cast_indices[index % cast_indices.size()])
	kid.act = act
	kid.path = points
	kid.head_start = head_start
	kid.prop_texture = prop
	kid.name = "AmbientKid%d" % index
	parent.add_child(kid)
	return kid
