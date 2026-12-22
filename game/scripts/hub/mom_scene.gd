class_name MomScene
extends Node
## 10:00 PM curfew sequence: Mom walks in from the street edge, drags the player home,
## runs the sleep-to-dawn transition, and delivers the morning line.

const ScreenFlow = preload("res://scripts/flow/screen_flow.gd")

var _skip: bool = false
var _banner_label: Label = null
var _ui_layer: CanvasLayer = null
var _mom: Node3D = null  # stands on the ground; holds the sprite and its shadow
var _mom_sprite: AnimatedSprite3D = null
var _banner_root: Control = null


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_accept") or event.is_action_pressed("ui_cancel") or event.is_action_pressed("interact"):
		_skip = true
		get_viewport().set_input_as_handled()


func request_skip() -> void:
	_skip = true


func play(hub: Node, player: Node3D, bahay_pos: Vector3, game_state: Object, day_lighting: Node) -> void:
	SoundBank.duck_music(-10.0, 5.0)
	_play_mom_sting()
	_build_banner()
	_set_line("Mom: There you are! It's late, and Noche Buena prep starts early.")

	var start_x: float = -17.5 if player.global_position.x < 0.0 else 17.5
	var start_pos := Vector3(start_x, 0.0, player.global_position.z)
	_spawn_mom(hub, start_pos, player)

	# 1. Mom walks quickly from the nearest street edge to the player.
	var approach_x: float = player.global_position.x + (-0.8 if start_x < 0.0 else 0.8)
	var meet_pos := Vector3(approach_x, 0.0, player.global_position.z)
	await _walk_mom_to(meet_pos, 5.5)

	# 2. Mom grabs the player and drags them toward Bahay.
	_set_line("Mom: Bed. Now. The parols will still be here tomorrow.")
	await _wait_skippable(0.75)
	_set_line("Kid: Five more minutes of the lights...")

	var door_pos := Vector3(bahay_pos.x, 0.0, bahay_pos.z + 0.4)
	await _walk_pair_to(player, door_pos, 3.6)

	# 3. Fade to house and sleep to dawn (no peso/pog penalty).
	if is_instance_valid(_ui_layer):
		_ui_layer.visible = false
	SoundBank.play_sfx(&"sleep_chime", hub)
	var fx: TransitionFx = ScreenFlow.new_fx(get_tree())
	await fx.play_in(&"fade", "Pasko is almost here!")

	if is_instance_valid(_mom):
		_mom.queue_free()
		_mom = null
		_mom_sprite = null
	player.rotation.z = 0.0

	if game_state != null:
		game_state.call("sleep_to_dawn")
		SaveStore.save(game_state)
		if day_lighting != null and day_lighting.has_method("apply_time_of_day"):
			day_lighting.call("apply_time_of_day", float(game_state.call("get_time_of_day")))
	if hub.has_method("_refresh_hud"):
		hub.call("_refresh_hud")

	SoundBank.play_sfx(&"dawn_chime", hub)
	await fx.play_out(&"fade")
	fx.queue_free()

	# 4. Morning line. On a game-over morning the hub plays the champion scene instead.
	if game_state != null and bool(game_state.call("is_game_over")):
		_ui_layer.queue_free()
		_ui_layer = null
		return
	_skip = false
	if is_instance_valid(_ui_layer):
		_ui_layer.visible = true
		_fade_banner_in()
	_set_line("Mom: Good morning! Pasko is almost here, so no more staying out late, okay?")
	await _wait_skippable(1.8)

	if is_instance_valid(_ui_layer):
		_ui_layer.queue_free()
		_ui_layer = null


func _build_banner() -> void:
	_ui_layer = CanvasLayer.new()
	_ui_layer.layer = 30
	add_child(_ui_layer)

	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	KantoTheme.apply(root)
	_ui_layer.add_child(root)
	_banner_root = root
	_fade_banner_in()

	var panel := PanelContainer.new()
	panel.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	panel.offset_left = 260.0
	panel.offset_right = -260.0
	panel.offset_top = -156.0
	panel.offset_bottom = -32.0
	panel.add_theme_stylebox_override("panel", KantoTheme.box(KantoTheme.PAPER, 4, 16))
	root.add_child(panel)

	var vb := VBoxContainer.new()
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_theme_constant_override("separation", 6)
	panel.add_child(vb)

	_banner_label = Label.new()
	_banner_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_banner_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_banner_label.add_theme_font_override("font", KantoTheme.font_bold())
	_banner_label.add_theme_font_size_override("font_size", 34)
	_banner_label.add_theme_color_override("font_color", KantoTheme.INK)
	vb.add_child(_banner_label)

	var skip_hint := Label.new()
	skip_hint.text = "Press Space / Enter / Esc to skip"
	skip_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	skip_hint.add_theme_font_override("font", KantoTheme.font_read())
	skip_hint.add_theme_font_size_override("font_size", KantoTheme.FS_BODY)
	skip_hint.add_theme_color_override("font_color", Color("#7a5634"))
	vb.add_child(skip_hint)


func _fade_banner_in() -> void:
	_banner_root.modulate.a = 0.0
	_banner_root.create_tween().tween_property(_banner_root, "modulate:a", 1.0, 0.18)


func _set_line(text: String) -> void:
	if _banner_label != null:
		_banner_label.text = text


func _spawn_mom(hub: Node, pos: Vector3, player: Node3D) -> void:
	var look: CharacterLook = PixelSprites.preset_look(&"mom")
	var height_px: int = PixelSprites.frame_height(look)
	_mom = Node3D.new()
	_mom.position = pos
	hub.add_child(_mom)
	_mom_sprite = AnimatedSprite3D.new()
	_mom_sprite.sprite_frames = PixelSprites.character_frames(look)
	BlockKit.stand_up(_mom_sprite, height_px, PixelSprites.PIXEL_SIZE)
	BlockKit.add_shadow(_mom, height_px, PixelSprites.PIXEL_SIZE)
	_mom_sprite.add_to_group(&"char_sprites")
	var kid: SpriteBase3D = player.get_node_or_null("AnimatedSprite3D") as SpriteBase3D
	if kid != null:
		_mom_sprite.modulate = kid.modulate  # the same evening tint as everyone else
	_mom.add_child(_mom_sprite)

	var excl := Label3D.new()
	excl.text = "!"
	excl.font_size = 56
	excl.outline_size = 10
	excl.modulate = Color("#ffd447")
	excl.outline_modulate = Color("#2b1d14")
	excl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	excl.position = Vector3(0.0, 1.9, 0.0)
	_mom.add_child(excl)


static func _walk_anim(dir: Vector3) -> StringName:
	if absf(dir.x) >= absf(dir.z):
		return &"walk_right" if dir.x >= 0.0 else &"walk_left"
	return &"walk_down" if dir.z >= 0.0 else &"walk_up"


func _walk_mom_to(target: Vector3, speed: float) -> void:
	if _mom == null:
		return
	_mom_sprite.speed_scale = HubPlayer.walk_scale(speed)
	while not _skip and _mom.position.distance_to(target) > 0.08:
		var dt: float = get_process_delta_time()
		HubPlayer.play_keeping_stride(_mom_sprite, _walk_anim(target - _mom.position))
		_mom.position = _mom.position.move_toward(target, speed * dt)
		await get_tree().process_frame
	_mom.position = target
	_mom_sprite.speed_scale = 1.0
	_mom_sprite.play(&"idle_down")


func _walk_pair_to(player: Node3D, target: Vector3, speed: float) -> void:
	if _mom == null:
		return
	var player_anim: AnimatedSprite3D = player.get_node_or_null("AnimatedSprite3D") as AnimatedSprite3D
	var elapsed: float = 0.0
	# Mom leads; she slides round to that side instead of jumping there.
	var lead: float = 0.65 if target.x >= player.global_position.x else -0.65
	var offset_x: float = _mom.position.x - player.global_position.x
	_mom_sprite.speed_scale = HubPlayer.walk_scale(speed)
	if player_anim != null:
		player_anim.speed_scale = HubPlayer.walk_scale(speed, player_anim.sprite_frames)
	while not _skip and player.global_position.distance_to(target) > 0.12:
		var dt: float = get_process_delta_time()
		elapsed += dt
		var walk_anim: StringName = _walk_anim(target - player.global_position)
		HubPlayer.play_keeping_stride(_mom_sprite, walk_anim)
		if player_anim != null:
			HubPlayer.play_keeping_stride(player_anim, walk_anim)
		player.global_position = player.global_position.move_toward(target, speed * dt)
		player.rotation.z = 0.0 if PanelAnim.reduced_motion() else sin(elapsed * 18.0) * 0.14
		offset_x = move_toward(offset_x, lead, 4.0 * dt)
		_mom.position = player.global_position + Vector3(offset_x, 0.0, 0.0)
		await get_tree().process_frame
	player.global_position = target
	player.rotation.z = 0.0
	if player_anim != null:
		player_anim.speed_scale = 1.0
		player_anim.play(&"idle_down")
	_mom.position = target + Vector3(lead if _skip else offset_x, 0.0, 0.0)
	_mom_sprite.speed_scale = 1.0
	_mom_sprite.play(&"idle_down")


func _wait_skippable(seconds: float) -> void:
	var rem: float = seconds
	while not _skip and rem > 0.0:
		rem -= get_process_delta_time()
		await get_tree().process_frame


func _play_mom_sting() -> void:
	var rate: int = 22050
	var notes: Array = [
		[0.00, 0.14, 587.33],
		[0.16, 0.30, 440.00],
		[0.32, 0.56, 392.00],
	]
	var total_sec: float = 0.62
	var count: int = int(rate * total_sec)
	var bytes := PackedByteArray()
	bytes.resize(count * 2)
	for i: int in range(count):
		var t: float = float(i) / float(rate)
		var v: float = 0.0
		for n: Array in notes:
			var t0: float = float(n[0])
			var t1: float = float(n[1])
			if t >= t0 and t <= t1:
				var k: float = (t - t0) / (t1 - t0)
				var env: float = sin(minf(k * 6.0, 1.0) * PI * 0.5) * (1.0 - k * 0.35)
				v += sin(t * TAU * float(n[2])) * env * 0.45
		bytes.encode_s16(i * 2, clampi(int(v * 32767.0), -32767, 32767))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = rate
	wav.data = bytes
	var p := AudioStreamPlayer.new()
	p.bus = AudioBuses.SFX
	p.stream = wav
	p.volume_db = -4.0
	p.finished.connect(p.queue_free)
	add_child(p)
	p.play()
