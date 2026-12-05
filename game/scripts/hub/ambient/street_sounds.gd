class_name StreetSounds
extends Node3D
## Spatial radio music drifting from a house window and periodic vendor "Ice candy!" call near the store.

const RADIO_POS: Vector3 = Vector3(-12.5, 1.6, -3.1)
const VENDOR_POS: Vector3 = Vector3(-5.0, 1.4, -0.5)
const CALL_MIN_SEC: float = 18.0
const CALL_MAX_SEC: float = 34.0

var _rng: RandomNumberGenerator = RandomNumberGenerator.new()
var _radio_player: AudioStreamPlayer3D = null
var _call_player: AudioStreamPlayer3D = null
var _call_timer: float = 12.0
var _is_night: bool = false
var _blocked: bool = false


func _ready() -> void:
	_rng.seed = 777
	_call_timer = _rng.randf_range(8.0, 18.0)

	_radio_player = AudioStreamPlayer3D.new()
	_radio_player.position = RADIO_POS
	_radio_player.bus = AudioBuses.AMBIENT
	_radio_player.stream = _make_radio_loop()
	_radio_player.volume_db = -16.0
	_radio_player.max_distance = 13.0
	_radio_player.unit_size = 2.8
	add_child(_radio_player)
	_radio_player.play()

	_call_player = AudioStreamPlayer3D.new()
	_call_player.position = VENDOR_POS
	_call_player.bus = AudioBuses.SFX
	_call_player.stream = _make_vendor_call()
	_call_player.volume_db = -13.0
	_call_player.max_distance = 16.0
	_call_player.unit_size = 3.5
	add_child(_call_player)


func set_night(night_on: bool) -> void:
	_is_night = night_on
	if _radio_player != null:
		_radio_player.volume_db = -22.0 if night_on else -16.0


func set_blocked(on: bool) -> void:
	_blocked = on


func _process(delta: float) -> void:
	if _blocked or _is_night:
		return
	_call_timer -= delta
	if _call_timer <= 0.0:
		_call_timer = _rng.randf_range(CALL_MIN_SEC, CALL_MAX_SEC)
		if _call_player != null:
			_call_player.pitch_scale = _rng.randf_range(0.95, 1.06)
			_call_player.play()


func _make_radio_loop() -> AudioStreamWAV:
	var rate: int = 22050
	var notes: Array[float] = [392.0, 440.0, 493.88, 587.33, 523.25, 493.88, 440.0, 392.0]
	var note_len: float = 0.35
	var total_sec: float = float(notes.size()) * note_len
	var count: int = int(rate * total_sec)
	var bytes: PackedByteArray = PackedByteArray()
	bytes.resize(count * 2)
	for i: int in range(count):
		var t: float = float(i) / float(rate)
		var ni: int = mini(int(t / note_len), notes.size() - 1)
		var lt: float = fmod(t, note_len) / note_len
		var env: float = sin(minf(lt * 6.0, 1.0) * PI * 0.5) * (1.0 - lt * 0.6)
		var f: float = notes[ni]
		var wave: float = (1.0 if sin(t * TAU * f) >= 0.0 else -1.0) * 0.16 * env
		bytes.encode_s16(i * 2, clampi(int(wave * 32767.0), -32767, 32767))
	var wav: AudioStreamWAV = AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = rate
	wav.data = bytes
	wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
	wav.loop_begin = 0
	wav.loop_end = count
	return wav


func _make_vendor_call() -> AudioStreamWAV:
	# Short 3-syllable musical whistle-call ("Ice can-dy!")
	var rate: int = 22050
	var syllables: Array = [[0.0, 0.14, 523.25, 587.33], [0.18, 0.32, 659.25, 659.25], [0.35, 0.56, 783.99, 659.25]]
	var count: int = int(rate * 0.60)
	var bytes: PackedByteArray = PackedByteArray()
	bytes.resize(count * 2)
	for i: int in range(count):
		var t: float = float(i) / float(rate)
		var v: float = 0.0
		for s: Array in syllables:
			var t0: float = float(s[0])
			var t1: float = float(s[1])
			if t >= t0 and t <= t1:
				var k: float = (t - t0) / (t1 - t0)
				var f: float = lerpf(float(s[2]), float(s[3]), k)
				var env: float = sin(k * PI)
				v = (sin(t * TAU * f) * 0.6 + sin(t * TAU * f * 2.0) * 0.25) * env * 0.35
		bytes.encode_s16(i * 2, clampi(int(v * 32767.0), -32767, 32767))
	var wav: AudioStreamWAV = AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = rate
	wav.data = bytes
	return wav
