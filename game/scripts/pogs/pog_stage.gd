class_name PogStage
extends SubViewportContainer
## Low-res 3D pixel-art diorama for the Pogs stack, slammer drop, hit-stop, dust,
## camera shake, parabolic flip/scatter, tidy restack, and winner collection.
## Ported from Laro, Pogs! StackView. Purely cosmetic; C++ PogsSession decides outcomes.

signal outcome_finished

enum Landing { STAYED, FLIPPED, EDGE, KNOCKED_AWAY }

const POG_RADIUS: float = 0.20
const POG_HEIGHT: float = 0.20 * 0.18  # 0.18 x radius so the stack reads clearly
const MAX_MISS: float = POG_RADIUS * 1.45
const DROP_HEIGHT: float = 0.85
const LOOK_AT: Vector3 = Vector3(0.0, 0.09, 0.0)
const FRAMED_POGS: int = 6
const REBOUND_HEIGHT: float = 1.55
const YAW_JITTER: float = 0.15

const BAND_COLORS: Array[Color] = [
	Color("f0884a"), Color("38a8a2"), Color("f6c445"),
	Color("d9453a"), Color("8a5ec4"), Color("4f8fe0"),
]

const ANTICIPATION_TIME: float = 0.20
const ANTICIPATION_LIFT: float = 0.14
const DROP_TIME: float = 0.32
const STAGGER_TIME: float = 0.22
const FLIGHT_TIME: float = 0.78
const POST_LAND_BEAT: float = 0.28
const COLLECT_TIME: float = 0.40
const COLLECT_STAGGER: float = 0.055
const HIT_STOP_TIME: float = 0.11
const FOV_RETURN_TIME: float = 0.38
const FAST_FORWARD_SCALE: float = 2.4
const FACE_DETAIL: int = 4  # pog pictures at 128 px: the disc is about 270 px wide on screen
const PLAYBACK_SPEED: float = 0.8  # the slam and collect play 20% slower than the times above

const NEAR_RING: Vector2 = Vector2(0.50, 0.80)
const FAR_RING: Vector2 = Vector2(1.22, 1.48)
const FAR_SPREAD: float = 0.55
const DEPTH_SQUASH: float = 0.65
const EDGE_TILT: float = PI * 5.0 / 12.0
const EDGE_YAW: float = PI * 7.0 / 18.0

const SHAKE_BASE: float = 0.006
const SHAKE_PER_FLIP: float = 0.004
const SHAKE_MAX: float = 0.032
const SHAKE_TIME: float = 0.28
const SQUASH_SCALE_Y: float = 0.80
const SQUASH_TIME: float = 0.18

const POG_SHADER: Shader = preload("res://scripts/pogs/pog.gdshader")

var rng: RandomNumberGenerator = RandomNumberGenerator.new()

var _viewport: SubViewport
var _stage: Node3D
var _camera: Camera3D
var _pogs_root: Node3D
var _slammer: MeshInstance3D
var _aim_guide: AimGuide
var _dust: CPUParticles3D
var _sparks: CPUParticles3D
var _camera_home: Vector3 = Vector3.ZERO
var _camera_start: Vector3 = Vector3.ZERO  # where the scene puts it, framing up to FRAMED_POGS

var _pog_mesh: CylinderMesh = null
var _pog_back_tex: Texture2D = null
var _outline_mat: StandardMaterial3D = null
var _chalk_decal: Decal = null
var _shadow_mesh: QuadMesh = null
var _shadow_mat: StandardMaterial3D = null
var _mat_cache: Dictionary = {}

var _tween: Tween = null
var _fx_tween: Tween = null
var _slow_tween: Tween = null
var _fov_tween: Tween = null
var _settle_tween: Tween = null
var _fast_forward: bool = false


func _ready() -> void:
	rng.seed = 2026
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	stretch = true
	stretch_shrink = 1  # full resolution: at a third of it the pogs looked blocky

	_viewport = $SubViewport as SubViewport
	_viewport.msaa_3d = Viewport.MSAA_4X  # smooth disc edges
	_stage = $SubViewport/Stage3D as Node3D
	_camera = $SubViewport/Stage3D/Camera3D as Camera3D
	_pogs_root = $SubViewport/Stage3D/Pogs as Node3D
	_slammer = $SubViewport/Stage3D/Slammer as MeshInstance3D
	_aim_guide = $SubViewport/AimGuide as AimGuide
	_camera.fov = 30.0
	_camera.look_at(LOOK_AT, Vector3.UP)
	_camera_home = _camera.position
	_camera_start = _camera.position

	_setup_table()
	_setup_vignette()
	_setup_shared_meshes()
	_setup_chalk_and_slammer()
	_dust = _make_dust()
	_stage.add_child(_dust)
	_sparks = _make_sparks()
	_stage.add_child(_sparks)
	_slammer.visible = false
	if _aim_guide != null:
		_aim_guide.camera = _camera
		_aim_guide.pog_radius = POG_RADIUS
		_aim_guide.hide()

	# Standalone F6 demo
	if get_parent() == get_tree().root:
		demo()


func demo() -> void:
	var ids: PackedInt32Array = PackedInt32Array([1, 2, 3, 16, 24, 29])
	show_stack(ids, null)
	await get_tree().create_timer(0.5).timeout
	play_slam(ids, PackedInt32Array([1, 16, 29]), 0.85, 0.90, &"bigat", true, null)


func set_fast_forward(fast: bool) -> void:
	_fast_forward = fast
	var spd: float = _playback_speed()
	if _tween != null and _tween.is_valid():
		_tween.set_speed_scale(spd)
	if _fx_tween != null and _fx_tween.is_valid():
		_fx_tween.set_speed_scale(spd)


func _playback_speed() -> float:
	return FAST_FORWARD_SCALE if _fast_forward else PLAYBACK_SPEED


func _top_face_center() -> Vector3:
	if _pogs_root != null and _pogs_root.get_child_count() > 0:
		var top_pog := _pogs_root.get_child(0) as Node3D
		if top_pog != null:
			return top_pog.position + Vector3(0.0, POG_HEIGHT * 0.5, 0.0)
	return _top_center()


func start_aim_guide() -> void:
	if _aim_guide == null:
		return
	_aim_guide.top_center = _top_face_center()
	_aim_guide.reset()


func update_aim_guide(needle: float, zone_center: float, in_zone: bool) -> void:
	if _aim_guide == null:
		return
	var aim_offset_x: float = (needle - zone_center) / 0.5 * 0.9 * POG_RADIUS
	_aim_guide.offset = Vector2(aim_offset_x, 0.0)
	_aim_guide.state = AimGuide.State.ZONE if in_zone else AimGuide.State.SWEEP


func lock_aim_guide() -> void:
	if _aim_guide != null:
		_aim_guide.lock()


func hide_aim_guide() -> void:
	if _aim_guide != null:
		_aim_guide.hide()


## A tall stack (a big bet) moves the camera up and back at the same angle, so its top stays in view.
## Only on a rebuild, so the camera never jumps between turns.
func _frame_stack(count: int) -> void:
	var extra: float = float(maxi(0, count - FRAMED_POGS))
	_camera_home = LOOK_AT + (_camera_start - LOOK_AT) * (1.0 + extra * 0.08) + Vector3.UP * (extra * POG_HEIGHT * 0.75)
	_camera.position = _camera_home


## Rebuilds the visible stack. ids[0] = top of stack (matches PogsSession.get_stack_ids).
## The pogs left over from the last slam are kept where they settled, so nothing jumps between turns.
func show_stack(ids: PackedInt32Array, session: Object = null) -> void:
	_kill_tweens()
	_reset_feel()
	_fast_forward = false
	_slammer.visible = false
	if _camera != null:
		_camera.fov = 30.0
	if _shows(ids):
		return

	_frame_stack(ids.size())
	for old: Node in _pogs_root.get_children():
		_pogs_root.remove_child(old)
		old.queue_free()

	var n: int = ids.size()
	var drop: bool = n > 0 and is_visible_in_tree() and not PanelAnim.reduced_motion()
	if drop:
		_settle_tween = create_tween().set_parallel(true)
	for i: int in range(n):
		var design_id: int = ids[i]
		var pog: MeshInstance3D = MeshInstance3D.new()
		pog.mesh = _pog_mesh
		pog.material_override = _material_for(design_id, i % BAND_COLORS.size(), session)
		pog.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		pog.rotation = Vector3(0.0, rng.randf_range(-YAW_JITTER, YAW_JITTER), 0.0)
		var ox: float = rng.randf_range(-0.04, 0.04) * POG_RADIUS
		var oz: float = rng.randf_range(-0.04, 0.04) * POG_RADIUS
		pog.position = Vector3(ox, _level_height(n - 1 - i), oz)
		pog.set_meta(&"design", design_id)

		var shadow: MeshInstance3D = MeshInstance3D.new()
		shadow.name = "Shadow"
		shadow.top_level = true  # stays flat on the table while the pog tumbles
		shadow.mesh = _shadow_mesh
		shadow.material_override = _shadow_mat
		shadow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		pog.add_child(shadow)

		_pogs_root.add_child(pog)
		if drop:
			_settle_tween.tween_property(pog, ^"position:y", pog.position.y, 0.22) \
				.from(pog.position.y + 0.16).set_delay(0.02 * float(n - 1 - i)).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
			pog.position.y += 0.16


func _shows(ids: PackedInt32Array) -> bool:
	if ids.size() != _pogs_root.get_child_count():
		return false
	for i: int in range(ids.size()):
		if int(_pogs_root.get_child(i).get_meta(&"design", 0)) != ids[i]:
			return false
	return true


func _process(_delta: float) -> void:
	for i: int in range(_pogs_root.get_child_count()):
		var pog: Node3D = _pogs_root.get_child(i) as Node3D
		var shadow: Node3D = pog.get_node(^"Shadow") as Node3D
		var at: Vector3 = pog.position
		# only the bottom pog of the stack touches the table; stacked blobs would add up to black
		shadow.visible = not (Vector2(at.x, at.z).length() < 0.05 and at.y > POG_HEIGHT)
		var size_k: float = 1.0 / (1.0 + maxf(0.0, at.y - POG_HEIGHT) * 2.5)
		shadow.transform = Transform3D(Basis.from_scale(Vector3(size_k, 1.0, size_k)),
			Vector3(at.x + 0.025, 0.003 + float(i) * 0.0002, at.z + 0.025))


func play_slam(stack_before: PackedInt32Array, flipped_ids: PackedInt32Array,
		aim_accuracy: float, power_accuracy: float, slammer_kind: StringName,
		_by_player: bool, session: Object = null, is_winning_slam: bool = false) -> void:
	if _settle_tween != null and _settle_tween.is_valid():
		_settle_tween.custom_step(10.0)
	show_stack(stack_before, session)
	_configure_slammer(slammer_kind)

	var hit: Vector3 = _slam_point(aim_accuracy)
	# Both sides throw toward the far side: the camera sits on the near side, where a pog crosses the
	# view much faster.
	var side_z: float = -0.45
	var start_pos: Vector3 = hit + Vector3(0.0, DROP_HEIGHT, side_z * 0.5)
	var rebound_pos: Vector3 = hit + Vector3(0.0, REBOUND_HEIGHT, side_z)

	var landings: Array[int] = _assign_landings(stack_before, flipped_ids)
	var ends: Array[Transform3D] = _plan_landings(landings)

	var antic_pos: Vector3 = start_pos + Vector3(0.0, ANTICIPATION_LIFT, 0.0)
	var impact_at: float = ANTICIPATION_TIME + DROP_TIME
	_slammer.position = start_pos
	_slammer.visible = true
	hide_aim_guide()
	if _camera != null and UiSettings.screen_shake:
		_camera.fov = 30.0
		_fov_tween = create_tween()
		var fov_tw: Tween = _fov_tween
		fov_tw.set_speed_scale(PLAYBACK_SPEED)
		fov_tw.tween_property(_camera, ^"fov", 31.2, ANTICIPATION_TIME).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		fov_tw.tween_property(_camera, ^"fov", 24.5, DROP_TIME * 0.9).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		fov_tw.tween_property(_camera, ^"fov", 30.0, FOV_RETURN_TIME).set_delay(HIT_STOP_TIME).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

	_tween = create_tween().set_parallel(true)
	_tween.set_speed_scale(_playback_speed())

	_tween.tween_property(_slammer, ^"position", antic_pos, ANTICIPATION_TIME) \
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_tween.tween_property(_slammer, ^"position", hit, DROP_TIME) \
		.from(antic_pos).set_delay(ANTICIPATION_TIME).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	_tween.tween_property(_slammer, ^"position", rebound_pos, FLIGHT_TIME * 0.68) \
		.from(hit).set_delay(impact_at).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

	var flipped_count: int = flipped_ids.size()
	var heavy: bool = is_winning_slam or flipped_count >= 3
	_tween.tween_callback(_play_slam_impact.bind(heavy)).set_delay(impact_at)

	var strength: float = _shake_strength(power_accuracy, flipped_count, is_winning_slam)
	_tween.tween_callback(_on_hit.bind(hit, strength, flipped_count == 0, is_winning_slam)).set_delay(impact_at)

	if flipped_count > 0:
		_tween.tween_callback(_play_sfx.bind(&"flip")).set_delay(impact_at + STAGGER_TIME * 0.5)

	var total_pogs: int = ends.size()
	for i: int in range(total_pogs):
		var pog: Node3D = _pogs_root.get_child(i) as Node3D
		var land_kind: int = landings[i]
		var arc: float = 0.10 if land_kind == Landing.STAYED else (0.16 if land_kind == Landing.KNOCKED_AWAY else 0.56)
		var delay: float = impact_at + (STAGGER_TIME * float(i) / float(maxi(1, total_pogs)))
		var flight: float = FLIGHT_TIME
		if land_kind == Landing.STAYED:
			# survivors hop together and drop only after the flipped pogs have left, so none pass through each other
			delay = impact_at + STAGGER_TIME
			flight = FLIGHT_TIME - STAGGER_TIME
			arc = 0.20
		_tween.tween_method(_fly.bind(pog, pog.transform, ends[i], arc), 0.0, 1.0, flight) \
			.set_delay(delay)

	_tween.finished.connect(_on_flight_finished.bind(landings))


func _on_flight_finished(landings: Array[int]) -> void:
	_slammer.visible = false
	var won_nodes: Array[Node3D] = []
	for i: int in range(landings.size()):
		if landings[i] != Landing.STAYED:
			won_nodes.append(_pogs_root.get_child(i) as Node3D)

	if won_nodes.is_empty():
		await get_tree().create_timer(POST_LAND_BEAT / _playback_speed()).timeout
		if is_instance_valid(self):
			outcome_finished.emit()
		return

	_play_sfx(&"win_pog")
	var target_z: float = -1.65
	_tween = create_tween().set_parallel(true)
	_tween.set_speed_scale(_playback_speed())
	for idx: int in range(won_nodes.size()):
		var pog: Node3D = won_nodes[idx]
		var dest: Vector3 = Vector3(lerpf(-0.4, 0.4, float(idx) / float(maxi(1, won_nodes.size() - 1))), 0.04, target_z)
		_tween.tween_method(_fly.bind(pog, pog.transform, Transform3D(pog.basis, dest), 0.22), 0.0, 1.0, COLLECT_TIME) \
			.set_delay(POST_LAND_BEAT + COLLECT_STAGGER * idx).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_tween.finished.connect(func() -> void:
		for won: Node3D in won_nodes:
			_pogs_root.remove_child(won)
			won.queue_free()
		outcome_finished.emit())


func _assign_landings(stack_before: PackedInt32Array, flipped_ids: PackedInt32Array) -> Array[int]:
	# Match each flipped id once so duplicate design ids in a stack map 1-to-1.
	var remaining_flipped: Array[int] = []
	for id_val: int in flipped_ids:
		remaining_flipped.append(id_val)

	var out: Array[int] = []
	for id_val: int in stack_before:
		var found_idx: int = remaining_flipped.find(id_val)
		if found_idx >= 0:
			remaining_flipped.remove_at(found_idx)
			var roll: float = rng.randf()
			if roll < 0.70:
				out.append(Landing.FLIPPED)
			elif roll < 0.80:
				out.append(Landing.EDGE)
			else:
				out.append(Landing.KNOCKED_AWAY)
		else:
			out.append(Landing.STAYED)
	return out


func _plan_landings(landings: Array[int]) -> Array[Transform3D]:
	var ends: Array[Transform3D] = []
	var survivors: int = landings.count(Landing.STAYED)
	var scattered: int = maxi(1, landings.size() - survivors)
	var angle: float = rng.randf() * TAU
	var side: float = PI * float(rng.randi_range(0, 1))

	for i: int in range(landings.size()):
		var from: Transform3D = (_pogs_root.get_child(i) as Node3D).transform
		var ground: float = POG_HEIGHT * 0.5 + float(i) * 0.001
		# flipped pogs finish turned over, plain back up
		var turned: Basis = Basis(Vector3.UP, rng.randf_range(-0.3, 0.3)) * Basis(Vector3.RIGHT, PI)
		match landings[i]:
			Landing.STAYED:
				survivors -= 1
				ends.append(Transform3D(from.basis, Vector3(0.0, _level_height(survivors), 0.0)))
			Landing.FLIPPED:
				angle += TAU / float(scattered)
				var spot: Vector3 = _spot(angle, NEAR_RING)
				ends.append(Transform3D(turned, spot + Vector3.UP * ground))
			Landing.EDGE:
				angle += TAU / float(scattered)
				var spot: Vector3 = _spot(angle, NEAR_RING)
				var turn: Basis = Basis(Vector3.UP, -EDGE_YAW if spot.x > 0.0 else EDGE_YAW)
				var tilt: Basis = turn * Basis(Vector3.RIGHT, PI + EDGE_TILT)
				var rise: float = POG_RADIUS * sin(EDGE_TILT) + ground * cos(EDGE_TILT)
				ends.append(Transform3D(tilt, spot + Vector3.UP * rise))
			Landing.KNOCKED_AWAY:
				side += PI
				var spot: Vector3 = _spot(side + rng.randf_range(-FAR_SPREAD, FAR_SPREAD), FAR_RING)
				ends.append(Transform3D(turned, spot + Vector3.UP * ground))
	return ends


func _fly(t: float, pog: Node3D, from: Transform3D, to: Transform3D, arc: float) -> void:
	var pose: Transform3D = from.interpolate_with(to, t)
	pose.origin.y += arc * 4.0 * t * (1.0 - t)
	pog.transform = pose


func _on_hit(point: Vector3, strength: float, is_whiff: bool, is_winning_slam: bool = false) -> void:
	var active_tween: Tween = _tween
	if active_tween != null and active_tween.is_valid():
		active_tween.pause()
	if not PanelAnim.reduced_motion():
		_pogs_root.scale.y = SQUASH_SCALE_Y if not is_whiff else 0.93
	_slammer.position.y -= _top_center().y * (1.0 - _pogs_root.scale.y)
	_dust.position = point
	_dust.emitting = true
	if _sparks != null and (not is_whiff or is_winning_slam):
		_sparks.position = point
		_sparks.emitting = true
	if is_winning_slam and not PanelAnim.reduced_motion():
		_trigger_slow_mo()
	var stop_dur: float = (HIT_STOP_TIME * (1.4 if is_winning_slam else 1.0)) / (3.0 if _fast_forward else PLAYBACK_SPEED)
	get_tree().create_timer(stop_dur, true, false, true).timeout.connect(_end_hit_stop.bind(active_tween, strength))


func _trigger_slow_mo() -> void:
	if _slow_tween != null and _slow_tween.is_valid():
		_slow_tween.kill()
	Engine.time_scale = 0.25
	_slow_tween = create_tween().set_ignore_time_scale(true)
	_slow_tween.tween_interval(0.45)
	_slow_tween.tween_property(Engine, "time_scale", 1.0, 0.25).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


func _end_hit_stop(active_tween: Tween, strength: float) -> void:
	if active_tween == null or not active_tween.is_valid() or active_tween != _tween:
		return
	active_tween.play()
	if _fx_tween != null and _fx_tween.is_valid():
		_fx_tween.kill()
	_fx_tween = create_tween().set_parallel(true)
	_fx_tween.set_speed_scale(3.0 if _fast_forward else PLAYBACK_SPEED)
	_fx_tween.tween_property(_pogs_root, ^"scale:y", 1.0, SQUASH_TIME).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	if strength > 0.0:
		_fx_tween.tween_method(_shake_step.bind(strength), 0.0, 1.0, SHAKE_TIME)
	_fx_tween.chain().tween_callback(_reset_feel)


func _shake_step(t: float, strength: float) -> void:
	var push: float = strength * (1.0 - t) * (1.0 - t)
	_camera.position = _camera_home + _camera.basis.x * randf_range(-push, push) + _camera.basis.y * randf_range(-push, push)


func _reset_feel() -> void:
	if _fx_tween != null and _fx_tween.is_valid():
		_fx_tween.kill()
	_camera.position = _camera_home
	_pogs_root.scale = Vector3.ONE


func _kill_tweens() -> void:
	if _tween != null and _tween.is_valid():
		_tween.kill()
	if _fx_tween != null and _fx_tween.is_valid():
		_fx_tween.kill()
	if _slow_tween != null and _slow_tween.is_valid():
		_slow_tween.kill()
	if _fov_tween != null and _fov_tween.is_valid():
		_fov_tween.kill()
	if _settle_tween != null and _settle_tween.is_valid():
		_settle_tween.kill()
	Engine.time_scale = 1.0


func _exit_tree() -> void:
	_kill_tweens()


func _configure_slammer(kind: StringName) -> void:
	var torus: TorusMesh = _slammer.mesh as TorusMesh
	if torus == null:
		return
	var mat: StandardMaterial3D = torus.material as StandardMaterial3D
	if mat == null:
		return
	mat.next_pass = _outline_mat
	match kind:
		&"bigat":
			mat.albedo_color = Color("3a3e48")
			mat.metallic = 0.75
		&"gilid":
			mat.albedo_color = Color("d8dce6")
			mat.metallic = 0.50
		_:
			mat.albedo_color = Color("f6c445")
			mat.metallic = 0.35


func _slam_point(aim_accuracy: float) -> Vector3:
	var dir: Vector3 = Vector3.RIGHT.rotated(Vector3.UP, rng.randf() * TAU)
	var miss: Vector3 = dir * (1.0 - clampf(aim_accuracy, 0.0, 1.0)) * MAX_MISS
	return _top_center() + miss + Vector3.UP * 0.03


static func _shake_strength(power_accuracy: float, flipped: int, is_winning_slam: bool = false) -> float:
	if not UiSettings.screen_shake:
		return 0.0
	if flipped <= 0 and not is_winning_slam:
		return 0.004
	var base: float = SHAKE_BASE + SHAKE_PER_FLIP * float(flipped) + (0.01 if is_winning_slam else 0.0)
	return minf(maxf(0.45, clampf(power_accuracy, 0.0, 1.0)) * base, SHAKE_MAX)


func _spot(angle: float, ring: Vector2) -> Vector3:
	var reach: float = rng.randf_range(ring.x, ring.y)
	return Vector3(cos(angle) * reach, 0.0, sin(angle) * reach * DEPTH_SQUASH)


func _level_height(level: int) -> float:
	return (float(level) + 0.5) * POG_HEIGHT


func _top_center() -> Vector3:
	return Vector3(0.0, float(_pogs_root.get_child_count()) * POG_HEIGHT, 0.0)


func _material_for(design_id: int, band: int, session: Object) -> ShaderMaterial:
	var rarity_idx: int = 0
	if session != null:
		var info: Dictionary = session.call("get_design_info", design_id)
		rarity_idx = clampi(int(info.get("rarity_index", 0)), 0, 3)
	var key: int = (design_id * 10 + rarity_idx) * 10 + band
	if not _mat_cache.has(key):
		var mat: ShaderMaterial = ShaderMaterial.new()
		mat.shader = POG_SHADER
		mat.set_shader_parameter(&"face_texture", PogFaces.texture_for(design_id, rarity_idx, FACE_DETAIL))
		mat.set_shader_parameter(&"back_texture", _pog_back_tex)
		mat.set_shader_parameter(&"band_color", BAND_COLORS[band])
		mat.set_shader_parameter(&"radius", POG_RADIUS)
		mat.set_shader_parameter(&"height", POG_HEIGHT)
		mat.set_shader_parameter(&"foil", 0.0 if rarity_idx < 2 or PanelAnim.reduced_motion() else (0.35 if rarity_idx == 2 else 0.6))
		mat.next_pass = _outline_mat
		_mat_cache[key] = mat
	return _mat_cache[key] as ShaderMaterial


## Darkens the corners of the table so the stack sits in a pool of light.
func _setup_vignette() -> void:
	var fade: Gradient = Gradient.new()
	fade.offsets = PackedFloat32Array([0.45, 1.0])
	fade.colors = PackedColorArray([Color(0.1, 0.05, 0.08, 0.0), Color(0.1, 0.05, 0.08, 0.55)])
	var tex: GradientTexture2D = GradientTexture2D.new()
	tex.gradient = fade
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.45, 0.45)
	tex.fill_to = Vector2(1.05, 0.95)
	tex.width = 66
	tex.height = 28
	var shade: TextureRect = TextureRect.new()
	shade.texture = tex
	shade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	shade.size = Vector2(_viewport.size)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_viewport.add_child(shade)
	_viewport.move_child(shade, 0)


func _setup_table() -> void:
	var table: MeshInstance3D = $SubViewport/Stage3D/Table as MeshInstance3D
	var plane: PlaneMesh = table.mesh as PlaneMesh
	var mat: StandardMaterial3D = plane.material as StandardMaterial3D
	mat.albedo_texture = PixelTextures.wood_planks()
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	mat.uv1_scale = Vector3(8.0, 8.0, 1.0)


func _setup_shared_meshes() -> void:
	_outline_mat = StandardMaterial3D.new()
	_outline_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_outline_mat.cull_mode = BaseMaterial3D.CULL_FRONT
	_outline_mat.albedo_color = Color("2b1d14")
	_outline_mat.grow = true
	_outline_mat.grow_amount = POG_RADIUS * 0.03

	_pog_back_tex = load("res://ui/kanto_ui_1080p/pogs_vs_buboy/3d/pog_back.png") as Texture2D

	_pog_mesh = CylinderMesh.new()
	_pog_mesh.top_radius = POG_RADIUS
	_pog_mesh.bottom_radius = POG_RADIUS
	_pog_mesh.height = POG_HEIGHT
	_pog_mesh.radial_segments = 48
	_pog_mesh.rings = 0

	_shadow_mesh = QuadMesh.new()
	_shadow_mesh.size = Vector2(POG_RADIUS * 2.7, POG_RADIUS * 2.7)
	_shadow_mesh.orientation = PlaneMesh.FACE_Y
	var blob: Gradient = Gradient.new()
	blob.offsets = PackedFloat32Array([0.55, 1.0])
	blob.colors = PackedColorArray([Color.WHITE, Color(1.0, 1.0, 1.0, 0.0)])
	var blob_tex: GradientTexture2D = GradientTexture2D.new()
	blob_tex.gradient = blob
	blob_tex.fill = GradientTexture2D.FILL_RADIAL
	blob_tex.fill_from = Vector2(0.5, 0.5)
	blob_tex.fill_to = Vector2(1.0, 0.5)

	_shadow_mat = StandardMaterial3D.new()
	_shadow_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_shadow_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_shadow_mat.albedo_color = Color(0.08, 0.05, 0.12, 0.5)
	_shadow_mat.albedo_texture = blob_tex


func _setup_chalk_and_slammer() -> void:
	_chalk_decal = Decal.new()
	_chalk_decal.texture_albedo = load("res://ui/kanto_ui_1080p/pogs_vs_buboy/3d/chalk_ring.png") as Texture2D
	var d_size: float = POG_RADIUS * 2.0 * 2.8
	_chalk_decal.size = Vector3(d_size, 0.25, d_size)
	_chalk_decal.position = Vector3(0.0, 0.0, 0.0)
	_stage.add_child(_chalk_decal)


func _make_dust() -> CPUParticles3D:
	var dust: CPUParticles3D = CPUParticles3D.new()
	var quad: QuadMesh = QuadMesh.new()
	quad.size = Vector2.ONE * 0.035
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	mat.vertex_color_use_as_albedo = true
	quad.material = mat
	dust.mesh = quad
	dust.emitting = false
	dust.one_shot = true
	dust.explosiveness = 1.0
	dust.amount = 14
	dust.lifetime = 0.42
	dust.direction = Vector3.UP
	dust.spread = 80.0
	dust.initial_velocity_min = 0.4
	dust.initial_velocity_max = 0.9
	dust.gravity = Vector3.DOWN * 1.6
	dust.color = Color(0.92, 0.85, 0.74, 0.9)
	return dust


func _make_sparks() -> CPUParticles3D:
	var sparks: CPUParticles3D = CPUParticles3D.new()
	var quad: QuadMesh = QuadMesh.new()
	quad.size = Vector2.ONE * 0.032
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	mat.vertex_color_use_as_albedo = true
	quad.material = mat
	sparks.mesh = quad
	sparks.emitting = false
	sparks.one_shot = true
	sparks.explosiveness = 1.0
	sparks.amount = 18
	sparks.lifetime = 0.36
	sparks.direction = Vector3.UP
	sparks.spread = 95.0
	sparks.initial_velocity_min = 0.9
	sparks.initial_velocity_max = 2.0
	sparks.gravity = Vector3.DOWN * 3.2
	sparks.color = Color(1.0, 0.82, 0.32, 1.0)
	return sparks


func _play_slam_impact(heavy: bool) -> void:
	_play_sfx(&"slam")
	if not heavy:
		return
	var thump: AudioStreamPlayer = AudioStreamPlayer.new()
	thump.bus = AudioBuses.SFX
	var rate: int = 22050
	var count: int = int(rate * 0.24)
	var bytes: PackedByteArray = PackedByteArray()
	bytes.resize(count * 2)
	for i: int in range(count):
		var t: float = float(i) / float(rate)
		var freq: float = lerpf(110.0, 42.0, minf(t / 0.18, 1.0))
		var env: float = pow(1.0 - float(i) / float(count), 1.8)
		var v: float = sin(t * TAU * freq) * env * 0.7
		bytes.encode_s16(i * 2, clampi(int(v * 32767.0), -32767, 32767))
	var wav: AudioStreamWAV = AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = rate
	wav.data = bytes
	thump.stream = wav
	thump.volume_db = -4.0
	thump.finished.connect(thump.queue_free)
	add_child(thump)
	thump.play()


func _play_sfx(id: StringName) -> void:
	SoundBank.play_sfx(id, self)
