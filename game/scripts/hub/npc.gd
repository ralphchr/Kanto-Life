class_name RoutineNpc
extends Node3D
## Neighborhood NPC with daily schedule waypoints, idle behaviors, positional footsteps,
## occasional KantoTheme speech bubbles, and player-proximity glancing. Visual/audio only.

const ACCEL: float = 6.0
const GLANCE_RADIUS: float = 2.8
const BUBBLE_INTERVAL_MIN: float = 10.0
const BUBBLE_INTERVAL_MAX: float = 18.0
const BUBBLE_DURATION: float = 3.2

var npc_id: StringName = &"aling_nena"
var walk_speed: float = 1.35
var home_pos: Vector3 = Vector3(-14.0, 0.0, -2.1)
var shelter_pos: Vector3 = Vector3(-6.0, 0.0, -1.9)
var schedule_blocks: Array[Dictionary] = []
var speech_lines: Array[String] = []

var _sprite: AnimatedSprite3D = null
var _prop: MeshInstance3D = null
var _bubble: Node3D = null
var _bubble_label: Label3D = null
var _bubble_bg: Sprite3D = null
var _step_player: AudioStreamPlayer3D = null
var _player_ref: Node3D = null

var _rng: RandomNumberGenerator = RandomNumberGenerator.new()
var _waypoints: Array[Vector3] = []
var _wp_idx: int = 0
var _idle_action: StringName = &"look"
var _pause_time: float = 1.5
var _wait_timer: float = 0.0
var _current_speed: float = 0.0
var _idle_time: float = 0.0
var _bubble_timer: float = 6.0
var _bubble_show_timer: float = 0.0
var _line_idx: int = 0
var _heading_home: bool = false
var _sheltering: bool = false
var _sheltered_hidden: bool = false
var _at_home_hidden: bool = false
var _active_block_idx: int = -1
var _last_footstep_frame: int = -1
var _left_foot: bool = true
var _base_sprite_y: float = 0.0
var _bounds: Rect2 = Rect2(-17.0, -2.4, 36.0, 5.8)


func setup(cfg: Dictionary, street_bounds: Rect2) -> void:
	npc_id = cfg.get("id", &"aling_nena")
	walk_speed = float(cfg.get("speed", 1.35))
	home_pos = _clamp_pos(cfg.get("home", Vector3(-14.0, 0.0, -2.1)), street_bounds)
	shelter_pos = _clamp_pos(cfg.get("shelter", Vector3(-6.0, 0.0, -1.9)), street_bounds)
	_bounds = street_bounds
	var raw_sched: Array = cfg.get("schedule", [])
	schedule_blocks.clear()
	for blk: Dictionary in raw_sched:
		schedule_blocks.append(blk)
	var raw_lines: Array = cfg.get("lines", [])
	speech_lines.clear()
	for line: Variant in raw_lines:
		speech_lines.append(String(line))
	_rng.seed = hash(String(npc_id))


func _ready() -> void:
	var look: CharacterLook = PixelSprites.preset_look(npc_id)
	var height_px: int = PixelSprites.ADULT_HEIGHT if look.is_adult else PixelSprites.KID_HEIGHT
	_sprite = AnimatedSprite3D.new()
	_sprite.sprite_frames = PixelSprites.character_frames(look)
	BlockKit.stand_up(_sprite, height_px, PixelSprites.PIXEL_SIZE)
	_base_sprite_y = _sprite.position.y
	BlockKit.add_shadow(self, height_px, PixelSprites.PIXEL_SIZE)
	_sprite.add_to_group(&"char_sprites")
	add_child(_sprite)
	_sprite.frame_changed.connect(_on_sprite_frame_changed)
	_sprite.play(&"idle_down")

	_step_player = AudioStreamPlayer3D.new()
	_step_player.bus = AudioBuses.SFX
	_step_player.volume_db = -18.0
	_step_player.max_distance = 10.0
	_step_player.unit_size = 2.5
	add_child(_step_player)

	_build_bubble()
	_bubble_timer = _rng.randf_range(4.0, BUBBLE_INTERVAL_MAX)
	apply_time_of_day(0.0, false)
	if not _waypoints.is_empty():
		position = _waypoints[0]


func set_shelter(on: bool) -> void:
	_sheltering = on
	if on:
		if _at_home_hidden:
			return
		_wait_timer = 0.0
		_set_prop_visible(false)
		if _bubble != null:
			_bubble.visible = false
	else:
		_sheltered_hidden = false
		if not _at_home_hidden and not _heading_home:
			visible = true
			_wait_timer = _rng.randf_range(0.2, 1.0)


func apply_time_of_day(t: float, is_night: bool) -> void:
	if is_night:
		_heading_home = true
		return
	_heading_home = false
	_at_home_hidden = false
	if not _sheltered_hidden:
		visible = true
	for i: int in range(schedule_blocks.size()):
		var blk: Dictionary = schedule_blocks[i]
		if t >= float(blk.get("from", 0.0)) and t < float(blk.get("to", 1.0)):
			if i != _active_block_idx:
				_active_block_idx = i
				_waypoints.clear()
				var raw_wps: Array = blk.get("waypoints", [home_pos])
				for wp: Variant in raw_wps:
					_waypoints.append(_clamp_pos(wp as Vector3, _bounds))
				_wp_idx = 0
				_idle_action = blk.get("idle", &"look")
				_pause_time = float(blk.get("pause", 2.0))
				_wait_timer = _rng.randf_range(0.0, 0.8)
				_rebuild_idle_prop()
			break


func _process(delta: float) -> void:
	if _at_home_hidden or _sheltered_hidden:
		return
	_idle_time += delta
	_update_bubble(delta)

	var dest: Vector3 = home_pos if _heading_home else (shelter_pos if _sheltering else _current_waypoint())
	var to_target: Vector3 = dest - position
	var dist: float = to_target.length()
	var target_speed: float = walk_speed * (1.45 if _sheltering else 1.0)
	var arrive_eps: float = maxf(_current_speed * delta, 0.04)

	if _wait_timer > 0.0 and not _heading_home and not _sheltering:
		_wait_timer -= delta
		_current_speed = 0.0
		_play_idle(delta)
		return

	if dist <= arrive_eps:
		position = dest
		_current_speed = 0.0
		if _heading_home:
			_at_home_hidden = true
			visible = false
			return
		if _sheltering:
			_sheltered_hidden = true
			visible = false
			if _bubble != null:
				_bubble.visible = false
			return
		if _waypoints.size() > 1:
			_wp_idx = (_wp_idx + 1) % _waypoints.size()
			_wait_timer = _pause_time
		_play_idle(delta)
		return

	_set_prop_visible(false)
	_current_speed = move_toward(_current_speed, minf(target_speed, sqrt(2.0 * ACCEL * dist)), ACCEL * delta)
	position += to_target.normalized() * _current_speed * delta
	position = _clamp_pos(position, _bounds)
	var anim: StringName = _walk_anim(to_target)
	if _sprite.animation != anim:
		_sprite.play(anim)
	_sprite.speed_scale = HubPlayer.walk_scale(_current_speed)


func _current_waypoint() -> Vector3:
	if _waypoints.is_empty():
		return home_pos
	return _waypoints[clampi(_wp_idx, 0, _waypoints.size() - 1)]


func _walk_anim(dir: Vector3) -> StringName:
	if absf(dir.x) >= absf(dir.z):
		return &"walk_right" if dir.x >= 0.0 else &"walk_left"
	return &"walk_down" if dir.z >= 0.0 else &"walk_up"


func _play_idle(_delta: float) -> void:
	_sprite.speed_scale = 1.0
	var glance: StringName = _glance_dir()
	if glance != &"":
		if _sprite.animation != glance:
			_sprite.play(glance)
		_set_prop_visible(false)
		return

	match _idle_action:
		&"look":
			var phase: int = int(floorf(_idle_time * 0.6)) % 3
			var anim: StringName = [&"idle_down", &"idle_left", &"idle_right"][phase]
			if _sprite.animation != anim:
				_sprite.play(anim)
			_set_prop_visible(false)
		&"wave":
			if _sprite.animation != &"idle_down":
				_sprite.play(&"idle_down")
			_sprite.position.y = _base_sprite_y + absf(sin(_idle_time * 4.5)) * 0.025
			_set_prop_visible(false)
		&"sit":
			if _sprite.animation != &"idle_down":
				_sprite.play(&"idle_down")
			_sprite.scale.y = 0.88
			_set_prop_visible(false)
		&"bounce":
			if _sprite.animation != &"idle_down":
				_sprite.play(&"idle_down")
			_set_prop_visible(true)
			if _prop != null:
				_prop.position = Vector3(0.28, 0.14 + absf(sin(_idle_time * 5.0)) * 0.34, 0.08)
		&"sweep":
			var sw: StringName = &"idle_left" if fmod(_idle_time, 1.6) < 0.8 else &"idle_right"
			if _sprite.animation != sw:
				_sprite.play(sw)
			_set_prop_visible(true)
			if _prop != null:
				_prop.position = Vector3(sin(_idle_time * 4.0) * 0.22, 0.25, 0.1)
				_prop.rotation.z = sin(_idle_time * 4.0) * 0.25
		_:
			if _sprite.animation != &"idle_down":
				_sprite.play(&"idle_down")
			_set_prop_visible(false)


func _glance_dir() -> StringName:
	var p: Node3D = _find_player()
	if p == null:
		return &""
	var diff: Vector3 = p.global_position - global_position
	if diff.length() > GLANCE_RADIUS:
		return &""
	if absf(diff.x) > absf(diff.z):
		return &"idle_right" if diff.x >= 0.0 else &"idle_left"
	return &"idle_down" if diff.z >= 0.0 else &"idle_up"


func _find_player() -> Node3D:
	if _player_ref != null and is_instance_valid(_player_ref):
		return _player_ref
	_player_ref = get_tree().get_first_node_in_group(&"player") as Node3D
	return _player_ref


func _on_sprite_frame_changed() -> void:
	if _sprite == null or _at_home_hidden or _sheltered_hidden:
		return
	var anim: String = String(_sprite.animation)
	if not anim.begins_with("walk_"):
		_sprite.scale.y = 1.0 if _idle_action != &"sit" else 0.88
		_sprite.position.y = _base_sprite_y
		return
	_sprite.scale.y = 1.0
	_sprite.position.y = _base_sprite_y
	if _sprite.frame != 0 and _sprite.frame != 2:
		return
	if _sprite.frame == _last_footstep_frame:
		return
	_last_footstep_frame = _sprite.frame
	var sid: StringName = Footsteps.surface_id(position.z)
	var stream: AudioStreamWAV = SfxSynth.make(sid)
	if stream != null and _step_player != null:
		_step_player.stream = stream
		_step_player.pitch_scale = (1.03 if _left_foot else 0.97) * _rng.randf_range(0.95, 1.05)
		_left_foot = not _left_foot
		_step_player.play()


func _rebuild_idle_prop() -> void:
	if _prop != null:
		_prop.queue_free()
		_prop = null
	if _idle_action == &"bounce":
		_prop = BlockKit.box(self, Vector3(0.18, 0.18, 0.18), Vector3(0.28, 0.14, 0.08), BlockKit.flat(Color("d96b27")))
		_prop.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	elif _idle_action == &"sweep":
		_prop = BlockKit.box(self, Vector3(0.06, 0.55, 0.06), Vector3(0.2, 0.25, 0.1), BlockKit.flat(Color("8a5a36")))
		_prop.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _set_prop_visible(on: bool) -> void:
	if _prop != null:
		_prop.visible = on


func _build_bubble() -> void:
	_bubble = Node3D.new()
	_bubble.position = Vector3(0.0, 2.05, 0.0)
	add_child(_bubble)

	_bubble_bg = Sprite3D.new()
	_bubble_bg.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_bubble_bg.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	_bubble_bg.pixel_size = 0.015
	_bubble_bg.shaded = false
	_bubble_bg.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_bubble_bg.render_priority = 10
	var img: Image = Image.create(64, 20, false, Image.FORMAT_RGBA8)
	img.fill(KantoTheme.CREAM)
	for x: int in range(64):
		img.set_pixel(x, 0, KantoTheme.INK)
		img.set_pixel(x, 19, KantoTheme.INK)
	for y: int in range(20):
		img.set_pixel(0, y, KantoTheme.INK)
		img.set_pixel(63, y, KantoTheme.INK)
	_bubble_bg.texture = ImageTexture.create_from_image(img)
	_bubble.add_child(_bubble_bg)

	_bubble_label = Label3D.new()
	_bubble_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_bubble_label.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	_bubble_label.pixel_size = 0.0075
	_bubble_label.font = KantoTheme.font_read()
	_bubble_label.font_size = 28
	_bubble_label.modulate = KantoTheme.INK
	_bubble_label.outline_size = 0
	_bubble_label.shaded = false
	_bubble_label.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_bubble_label.render_priority = 11
	_bubble.add_child(_bubble_label)
	_bubble.visible = false


func _update_bubble(delta: float) -> void:
	if speech_lines.is_empty():
		return
	if _bubble_show_timer > 0.0:
		_bubble_show_timer -= delta
		if _bubble_show_timer <= 0.0:
			_bubble.visible = false
		return
	_bubble_timer -= delta
	if _bubble_timer <= 0.0:
		_bubble_timer = _rng.randf_range(BUBBLE_INTERVAL_MIN, BUBBLE_INTERVAL_MAX)
		var text: String = speech_lines[_line_idx % speech_lines.size()]
		_line_idx += 1
		_bubble_label.text = text
		var width_px: float = maxf(68.0, float(text.length()) * 8.6 + 16.0)
		_bubble_bg.scale = Vector3(width_px / 64.0, 1.0, 1.0)
		_bubble.visible = true
		_bubble_show_timer = BUBBLE_DURATION


static func _clamp_pos(p: Vector3, b: Rect2) -> Vector3:
	var cz: float = clampf(p.z, b.position.y, b.end.y)
	var gy: float = StreetKit.SIDEWALK_TOP if cz < -1.45 else 0.0
	return Vector3(clampf(p.x, b.position.x, b.end.x), gy, cz)
