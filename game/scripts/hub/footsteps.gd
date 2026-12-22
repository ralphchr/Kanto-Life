class_name Footsteps
extends Node
## A step sound on each footfall frame of a walk cycle, chosen by the ground under the walker.
## Ids come from the sound bank; an id that does not exist yet is skipped.

const BASE_DB: float = -6.0
const STEP_PATHS: Array[String] = [
	"res://assets/audio/sfx/steps/step_walk_1.wav",
	"res://assets/audio/sfx/steps/step_walk_2.wav",
	"res://assets/audio/sfx/steps/step_walk_3.wav",
	"res://assets/audio/sfx/steps/step_walk_4.wav",
	"res://assets/audio/sfx/steps/step_walk_5.wav",
	"res://assets/audio/sfx/steps/step_walk_6.wav",
]

var _sprite: AnimatedSprite3D = null
var _body: Node3D = null
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()
var _known: Dictionary = {}
var _left_foot: bool = true
var _samples: Array[AudioStream] = []
var _last_idx: int = -1


func setup(sprite: AnimatedSprite3D, body: Node3D) -> void:
	_sprite = sprite
	_body = body
	_rng.seed = 41
	_samples.clear()
	for p: String in STEP_PATHS:
		if ResourceLoader.exists(p):
			var st: AudioStream = load(p) as AudioStream
			if st != null:
				_samples.append(st)
	sprite.frame_changed.connect(_on_frame_changed)


## The sound id for a ground z: road, sidewalk (north of the curb) or grass past either kerb.
static func surface_id(z: float) -> StringName:
	if z < StreetKit.FACADE_Z or z > 4.9:
		return &"step_grass"
	return &"step_sidewalk" if z < -1.45 else &"step_road"


func stop_all() -> void:
	for c: Node in get_children():
		var p: AudioStreamPlayer = c as AudioStreamPlayer
		if p != null:
			p.stop()
			p.queue_free()


## A foot lands twice a walk cycle: frames 0 and 2 of the 4-frame walks, 0 and 4 of the 8-frame ones.
static func is_footfall(sprite: AnimatedSprite3D) -> bool:
	return sprite.frame % (sprite.sprite_frames.get_frame_count(sprite.animation) / 2) == 0


func _on_frame_changed() -> void:
	var walking: bool = String(_sprite.animation).begins_with("walk_")
	var blob: Node3D = _body.get_node_or_null("ShadowBlob") as Node3D
	if blob != null:
		# feet planted (and standing): the shadow is wide and flat; passing frames: a little narrower
		blob.scale = Vector3(0.85, 0.9, 1.0) if walking and not is_footfall(_sprite) else Vector3.ONE
	if not walking:
		return
	if not is_footfall(_sprite):
		return
	var foot_bias: float = 1.03 if _left_foot else 0.97
	_left_foot = not _left_foot
	var pitch: float = foot_bias * _rng.randf_range(0.95, 1.05)
	var vol_db: float = BASE_DB + _rng.randf_range(-1.5, 1.5)
	if not _samples.is_empty():
		var idx: int = _rng.randi() % _samples.size()
		if _samples.size() > 1 and idx == _last_idx:
			idx = (idx + 1 + _rng.randi() % (_samples.size() - 1)) % _samples.size()
		_last_idx = idx
		var player: AudioStreamPlayer = AudioStreamPlayer.new()
		player.stream = _samples[idx]
		player.bus = &"SFX"
		player.pitch_scale = pitch
		player.volume_db = vol_db
		player.finished.connect(player.queue_free)
		add_child(player)
		player.play()
		return
	var id: StringName = surface_id(_body.position.z)
	if not _known.has(id):
		_known[id] = SfxSynth.ids().has(id)
	if not bool(_known[id]):
		return
	var fallback: AudioStreamPlayer = SoundBank.play_sfx(id, self)
	if fallback != null:
		fallback.pitch_scale = pitch
		fallback.volume_db = vol_db
