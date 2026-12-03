class_name AmbientAudio
extends Node
## Manages looping day/night ambient soundscapes and positional videoke at night.

var _day_player: AudioStreamPlayer = null
var _night_player: AudioStreamPlayer = null
var _videoke_player: AudioStreamPlayer3D = null
var _is_night: bool = false
var _initialized: bool = false


func _ready() -> void:
	_setup_videoke()
	set_night(false)


func set_night(night_on: bool) -> void:
	if _initialized and night_on == _is_night:
		return
	_initialized = true
	_is_night = night_on

	if night_on:
		if is_instance_valid(_day_player):
			_day_player.queue_free()
			_day_player = null
		if not is_instance_valid(_night_player):
			_night_player = SoundBank.play_sfx(&"amb_night", self)
			if _night_player != null:
				_night_player.volume_db = -8.0
		if _videoke_player != null and _videoke_player.stream != null and not _videoke_player.playing:
			_videoke_player.play()
	else:
		if is_instance_valid(_night_player):
			_night_player.queue_free()
			_night_player = null
		if _videoke_player != null and _videoke_player.playing:
			_videoke_player.stop()
		if not is_instance_valid(_day_player):
			_day_player = SoundBank.play_sfx(&"amb_day", self)
			if _day_player != null:
				_day_player.volume_db = -10.0


func _setup_videoke() -> void:
	var stream: AudioStreamWAV = SfxSynth.make(&"amb_videoke")
	if stream == null:
		return
	_videoke_player = AudioStreamPlayer3D.new()
	_videoke_player.stream = stream
	_videoke_player.position = Vector3(16.0, 1.5, -3.2)
	_videoke_player.volume_db = -10.0
	_videoke_player.max_distance = 18.0
	_videoke_player.unit_size = 4.0
	add_child(_videoke_player)
