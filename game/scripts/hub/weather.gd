class_name StreetWeather
extends Node3D
## Daytime rain showers (pixel streaks, wet puddles & ripples, synthesized rain & thunder audio)
## and night fireflies near plants and the Patintero court. Visual & audio only; pauses with tree.

signal rain_changed(active: bool)

const FIREFLY_COUNT: int = 20
const RIPPLE_COUNT: int = 12
const PUDDLE_SPOTS: Array[Vector3] = [
	Vector3(-10.5, 0.015, 1.2),
	Vector3(-4.2, 0.015, 0.4),
	Vector3(2.8, 0.015, 1.8),
	Vector3(9.4, 0.015, 0.7),
	Vector3(14.8, 0.015, 1.5),
]
const FIREFLY_ZONES: Array[Vector3] = [
	Vector3(-12.5, 1.0, -2.0),
	Vector3(-3.0, 1.1, -2.0),
	Vector3(7.0, 1.0, -2.0),
	Vector3(15.5, 1.1, 1.6),
	Vector3(13.0, 0.9, -1.8),
]

var _rng: RandomNumberGenerator = RandomNumberGenerator.new()
var _rain_target: bool = false
var _rain_amount: float = 0.0
var _overcast_amount: float = 0.0
var _forced_rain: bool = false
var _thunder_timer: float = 10.0
var _blocked: bool = false
var _is_night: bool = false
var _time: float = 0.0

var _rain_particles: GPUParticles3D = null
var _rain_mat: StandardMaterial3D = null
var _puddles: Array[MeshInstance3D] = []
var _puddle_mat: StandardMaterial3D = null
var _ripples: MultiMeshInstance3D = null
var _ripple_mat: StandardMaterial3D = null
var _ripple_phases: Array[float] = []
var _ripple_pos: Array[Vector3] = []

var _fireflies: MultiMeshInstance3D = null
var _firefly_seeds: Array[Vector4] = []

var _rain_audio: AudioStreamPlayer = null
var _thunder_stream: AudioStreamWAV = null
var _day_lighting: Node = null
var _ambient_audio: Node = null


func setup(day_lighting: Node, ambient_audio: Node) -> void:
	_day_lighting = day_lighting
	_ambient_audio = ambient_audio


func _ready() -> void:
	_rng.seed = 2027
	_build_rain_particles()
	_build_puddles_and_ripples()
	_build_fireflies()
	_build_audio()


func set_blocked(blocked: bool) -> void:
	_blocked = blocked
	if _rain_audio == null:
		return
	if blocked:
		_rain_audio.stop()
	elif _rain_amount > 0.01 and not _rain_audio.playing:
		_rain_audio.play()  # the shower outlasted the activity


func set_night(night_on: bool) -> void:
	_is_night = night_on
	if _fireflies != null:
		_fireflies.visible = night_on
	if night_on and _rain_target:
		_set_rain(false)


func force_rain(on: bool, instant: bool = false) -> void:
	_forced_rain = on
	_set_rain(on)
	if instant:
		_rain_amount = 1.0 if on else 0.0
		_overcast_amount = _rain_amount
		_apply_rain_visuals()


func is_raining() -> bool:
	return _rain_target


func apply_schedule(raining: bool, rain_amt: float, overcast_amt: float) -> void:
	if _forced_rain:
		return
	_set_rain(raining)
	_rain_amount = clampf(rain_amt, 0.0, 1.0)
	_overcast_amount = clampf(overcast_amt, 0.0, 1.0)
	_apply_rain_visuals()


func _set_rain(on: bool) -> void:
	if _rain_target == on:
		return
	_rain_target = on
	rain_changed.emit(on)
	if on:
		_thunder_timer = _rng.randf_range(6.0, 14.0)
		SoundBank.duck_music(-4.5, 45.0)
		if _rain_audio != null and not _blocked and not _rain_audio.playing:
			_rain_audio.play()
	else:
		SoundBank.duck_music(0.0, 0.5)


const ANIM_STEP: float = 1.0 / 25.0
var _anim_accum: float = 0.0
var _last_vis_rain: float = -1.0
var _last_vis_overcast: float = -1.0


func _process(delta: float) -> void:
	if _blocked:
		return
	_anim_accum += delta
	if _anim_accum < ANIM_STEP:
		return
	var step: float = _anim_accum
	_anim_accum = 0.0
	_time += step
	_apply_rain_visuals()

	if _rain_target:
		_thunder_timer -= step
		if _thunder_timer <= 0.0:
			_thunder_timer = _rng.randf_range(10.0, 20.0)
			_play_thunder()

	if _is_night and _fireflies != null:
		_update_fireflies()


func _apply_rain_visuals() -> void:
	var active: bool = _rain_amount > 0.01
	var changed: bool = not is_equal_approx(_rain_amount, _last_vis_rain) or not is_equal_approx(_overcast_amount, _last_vis_overcast)
	if changed:
		_last_vis_rain = _rain_amount
		_last_vis_overcast = _overcast_amount
		if _day_lighting != null and _day_lighting.has_method("set_weather_tint"):
			_day_lighting.call("set_weather_tint", maxf(_rain_amount, _overcast_amount * 0.65))
		if _rain_particles != null:
			_rain_particles.emitting = _rain_target
			_rain_particles.visible = active
		if _rain_mat != null:
			_rain_mat.albedo_color = Color(0.76, 0.86, 0.98, 0.55 * _rain_amount)
		if _puddle_mat != null:
			_puddle_mat.albedo_color = Color(0.32, 0.44, 0.58, 0.34 * _rain_amount)
		for p: MeshInstance3D in _puddles:
			p.visible = active
		if _ripples != null:
			_ripples.visible = active
		if _rain_audio != null:
			if active:
				_rain_audio.volume_db = lerpf(-34.0, -9.0, _rain_amount)
			elif _rain_audio.playing:
				_rain_audio.stop()
		if _ambient_audio != null and _ambient_audio.has_method("set_rain_duck"):
			_ambient_audio.call("set_rain_duck", _rain_amount)
	if active and _ripples != null:
		_update_ripples()


func _update_ripples() -> void:
	var mm: MultiMesh = _ripples.multimesh
	for i: int in range(RIPPLE_COUNT):
		var ph: float = fposmod(_time * 1.4 + _ripple_phases[i], 1.0)
		var base: Vector3 = _ripple_pos[i]
		var s: float = lerpf(0.15, 0.9, ph)
		var t: Transform3D = Transform3D(Basis().scaled(Vector3(s, 1.0, s * 0.7)), base)
		mm.set_instance_transform(i, t)
	if _ripple_mat != null:
		_ripple_mat.albedo_color = Color(0.82, 0.92, 1.0, 0.42 * _rain_amount)


func _update_fireflies() -> void:
	var mm: MultiMesh = _fireflies.multimesh
	for i: int in range(FIREFLY_COUNT):
		var seed_v: Vector4 = _firefly_seeds[i]
		var base: Vector3 = FIREFLY_ZONES[int(seed_v.w) % FIREFLY_ZONES.size()]
		var px: float = base.x + sin(_time * seed_v.x + seed_v.z) * 1.4
		var py: float = base.y + sin(_time * seed_v.y * 1.3 + seed_v.z) * 0.35
		var pz: float = base.z + cos(_time * seed_v.x * 0.8 + seed_v.z) * 0.7
		var pulse: float = 0.8 if PanelAnim.reduced_motion() else 0.55 + 0.45 * sin(_time * 3.5 + seed_v.z * 2.0)
		var xf: Transform3D = Transform3D(Basis().scaled(Vector3.ONE * pulse), Vector3(px, py, pz))
		mm.set_instance_transform(i, xf)


func _build_rain_particles() -> void:
	var img: Image = Image.create(2, 12, false, Image.FORMAT_RGBA8)
	img.fill(Color(1.0, 1.0, 1.0, 0.9))
	var tex: ImageTexture = ImageTexture.create_from_image(img)

	_rain_mat = StandardMaterial3D.new()
	_rain_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_rain_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_rain_mat.billboard_mode = BaseMaterial3D.BILLBOARD_FIXED_Y
	_rain_mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	_rain_mat.albedo_texture = tex
	_rain_mat.albedo_color = Color(0.76, 0.86, 0.98, 0.0)

	var quad: QuadMesh = QuadMesh.new()
	quad.size = Vector2(0.035, 0.42)
	quad.material = _rain_mat

	var pm: ParticleProcessMaterial = ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(18.0, 0.5, 5.0)
	pm.direction = Vector3(-0.18, -1.0, 0.0)
	pm.spread = 4.0
	pm.initial_velocity_min = 12.0
	pm.initial_velocity_max = 16.0
	pm.gravity = Vector3.ZERO

	_rain_particles = GPUParticles3D.new()
	_rain_particles.position = Vector3(1.0, 8.5, 0.5)
	_rain_particles.amount = 180
	_rain_particles.lifetime = 0.75
	_rain_particles.preprocess = 0.5
	_rain_particles.emitting = false
	_rain_particles.visible = false
	_rain_particles.process_material = pm
	_rain_particles.draw_pass_1 = quad
	add_child(_rain_particles)


func _build_puddles_and_ripples() -> void:
	_puddle_mat = StandardMaterial3D.new()
	_puddle_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_puddle_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_puddle_mat.albedo_color = Color(0.32, 0.44, 0.58, 0.0)

	var pmesh: CylinderMesh = CylinderMesh.new()
	pmesh.top_radius = 1.15
	pmesh.bottom_radius = 1.15
	pmesh.height = 0.008
	pmesh.radial_segments = 12
	pmesh.material = _puddle_mat

	for pos: Vector3 in PUDDLE_SPOTS:
		var m: MeshInstance3D = MeshInstance3D.new()
		m.mesh = pmesh
		m.position = pos
		m.scale = Vector3(1.2, 1.0, 0.55)
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		m.visible = false
		add_child(m)
		_puddles.append(m)

	var r_img: Image = Image.create(16, 16, false, Image.FORMAT_RGBA8)
	r_img.fill(Color(0, 0, 0, 0))
	for y: int in range(16):
		for x: int in range(16):
			var d: float = Vector2(float(x) - 7.5, float(y) - 7.5).length()
			if d >= 5.5 and d <= 7.2:
				r_img.set_pixel(x, y, Color(1, 1, 1, 1))
	_ripple_mat = StandardMaterial3D.new()
	_ripple_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_ripple_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_ripple_mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	_ripple_mat.albedo_texture = ImageTexture.create_from_image(r_img)
	_ripple_mat.albedo_color = Color(0.82, 0.92, 1.0, 0.0)

	var r_quad: PlaneMesh = PlaneMesh.new()
	r_quad.size = Vector2(0.45, 0.45)
	r_quad.material = _ripple_mat

	var mm: MultiMesh = MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.instance_count = RIPPLE_COUNT
	mm.mesh = r_quad
	_ripples = MultiMeshInstance3D.new()
	_ripples.multimesh = mm
	_ripples.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_ripples.visible = false
	add_child(_ripples)

	for i: int in range(RIPPLE_COUNT):
		_ripple_phases.append(_rng.randf())
		var p: Vector3 = PUDDLE_SPOTS[i % PUDDLE_SPOTS.size()]
		_ripple_pos.append(p + Vector3(_rng.randf_range(-0.6, 0.6), 0.012, _rng.randf_range(-0.25, 0.25)))


func _build_fireflies() -> void:
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	mat.albedo_color = Color(0.95, 0.98, 0.52, 0.9)

	var q: QuadMesh = QuadMesh.new()
	q.size = Vector2(0.08, 0.08)
	q.material = mat

	var mm: MultiMesh = MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.instance_count = FIREFLY_COUNT
	mm.mesh = q

	_fireflies = MultiMeshInstance3D.new()
	_fireflies.multimesh = mm
	_fireflies.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_fireflies.visible = false
	add_child(_fireflies)

	for i: int in range(FIREFLY_COUNT):
		_firefly_seeds.append(Vector4(
			_rng.randf_range(0.6, 1.3),
			_rng.randf_range(0.8, 1.6),
			_rng.randf_range(0.0, TAU),
			float(i)
		))


func _build_audio() -> void:
	_rain_audio = AudioStreamPlayer.new()
	_rain_audio.bus = AudioBuses.AMBIENT
	_rain_audio.stream = _make_rain_loop()
	_rain_audio.volume_db = -34.0
	add_child(_rain_audio)
	_thunder_stream = _make_thunder_sfx()


func _play_thunder() -> void:
	if _thunder_stream == null:
		return
	var p: AudioStreamPlayer = AudioStreamPlayer.new()
	p.bus = AudioBuses.AMBIENT
	p.stream = _thunder_stream
	p.volume_db = -14.0
	p.pitch_scale = _rng.randf_range(0.85, 1.1)
	p.finished.connect(p.queue_free)
	add_child(p)
	p.play()


func _make_rain_loop() -> AudioStreamWAV:
	var rate: int = 22050
	var count: int = rate * 2
	var bytes: PackedByteArray = PackedByteArray()
	bytes.resize(count * 2)
	var lp: float = 0.0
	for i: int in range(count):
		var n: float = _rng.randf_range(-1.0, 1.0)
		lp = lp * 0.82 + n * 0.18
		var drop: float = n * 0.12 if _rng.randf() < 0.015 else 0.0
		var s: int = clampi(int((lp * 0.45 + drop) * 32767.0), -32767, 32767)
		bytes.encode_s16(i * 2, s)
	var wav: AudioStreamWAV = AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = rate
	wav.data = bytes
	wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
	wav.loop_begin = 0
	wav.loop_end = count
	return wav


func _make_thunder_sfx() -> AudioStreamWAV:
	var rate: int = 22050
	var count: int = int(rate * 2.2)
	var bytes: PackedByteArray = PackedByteArray()
	bytes.resize(count * 2)
	var lp: float = 0.0
	for i: int in range(count):
		var t: float = float(i) / float(count)
		var env: float = sin(minf(t * 4.0, 1.0) * PI * 0.5) * pow(1.0 - t, 1.4)
		var n: float = _rng.randf_range(-1.0, 1.0)
		lp = lp * 0.96 + n * 0.04
		var s: int = clampi(int(lp * env * 2.4 * 32767.0), -32767, 32767)
		bytes.encode_s16(i * 2, s)
	var wav: AudioStreamWAV = AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = rate
	wav.data = bytes
	return wav
