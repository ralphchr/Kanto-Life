class_name PassingVehicle
extends Node3D
## A cartoon pixel-art tricycle or jeepney that crosses the road every ~60s with positional engine hum & horn.

const INTERVAL_MIN: float = 45.0
const INTERVAL_MAX: float = 85.0
const ROAD_Z: float = 2.95
const START_X: float = -22.0
const END_X: float = 22.0
const SPEED: float = 6.2

var _rng: RandomNumberGenerator = RandomNumberGenerator.new()
var _timer: float = 12.0
var _active: bool = false
var _dir: float = 1.0
var _is_jeep: bool = false
var _blocked: bool = false
var _time: float = 0.0

var _vehicle: Node3D = null
var _engine_player: AudioStreamPlayer3D = null
var _horn_player: AudioStreamPlayer3D = null
var _horn_done: bool = false


func _ready() -> void:
	_rng.seed = 909
	_timer = _rng.randf_range(20.0, 45.0)
	_vehicle = Node3D.new()
	_vehicle.visible = false
	add_child(_vehicle)

	_engine_player = AudioStreamPlayer3D.new()
	_engine_player.bus = AudioBuses.AMBIENT
	_engine_player.stream = _make_engine_loop()
	_engine_player.volume_db = -14.0
	_engine_player.max_distance = 18.0
	_engine_player.unit_size = 4.0
	_vehicle.add_child(_engine_player)

	_horn_player = AudioStreamPlayer3D.new()
	_horn_player.bus = AudioBuses.SFX
	_horn_player.stream = _make_horn_sfx()
	_horn_player.volume_db = -12.0
	_horn_player.max_distance = 22.0
	_horn_player.unit_size = 5.0
	_vehicle.add_child(_horn_player)


func set_blocked(on: bool) -> void:
	_blocked = on


func demo_spawn(jeep: bool = true) -> void:
	_start_pass(jeep, 1.0, -2.0)


func _process(delta: float) -> void:
	delta *= HubTime.speed
	_time += delta
	if not _active:
		if not _blocked:
			_timer -= delta
			if _timer <= 0.0:
				_start_pass(_rng.randf() < 0.5, 1.0 if _rng.randf() < 0.5 else -1.0)
		return

	_vehicle.position.x += _dir * SPEED * delta
	_vehicle.position.y = absf(sin(_time * 18.0)) * 0.025
	if not _horn_done and absf(_vehicle.position.x) < 6.0:
		_horn_done = true
		_horn_player.play()
	if (_dir > 0.0 and _vehicle.position.x > END_X) or (_dir < 0.0 and _vehicle.position.x < START_X):
		_active = false
		_vehicle.visible = false
		_engine_player.stop()
		_timer = _rng.randf_range(INTERVAL_MIN, INTERVAL_MAX)


func _start_pass(jeep: bool, dir: float, start_x_override: float = NAN) -> void:
	_is_jeep = jeep
	_dir = dir
	_active = true
	_horn_done = false
	_rebuild_mesh(jeep)
	var sx: float = start_x_override if not is_nan(start_x_override) else (START_X if dir > 0.0 else END_X)
	_vehicle.position = Vector3(sx, 0.0, ROAD_Z)
	_vehicle.scale.x = 1.0 if dir > 0.0 else -1.0
	_vehicle.visible = true
	_engine_player.play()


func _rebuild_mesh(jeep: bool) -> void:
	for c: Node in _vehicle.get_children():
		if c != _engine_player and c != _horn_player:
			c.queue_free()
	var dark: StandardMaterial3D = BlockKit.flat(Color("2b1d14"))
	var glass: StandardMaterial3D = BlockKit.flat(Color("a8d8ea"))
	if jeep:
		var body: StandardMaterial3D = BlockKit.flat(Color("d9453a"))
		var roof: StandardMaterial3D = BlockKit.flat(Color("f6e7c8"))
		var gold: StandardMaterial3D = BlockKit.flat(Color("f2c14e"))
		BlockKit.box(_vehicle, Vector3(2.8, 0.72, 1.15), Vector3(0.0, 0.58, 0.0), body)
		BlockKit.box(_vehicle, Vector3(2.4, 0.14, 1.22), Vector3(-0.1, 1.38, 0.0), roof)
		BlockKit.box(_vehicle, Vector3(0.55, 0.36, 0.95), Vector3(1.15, 1.1, 0.0), glass)
		BlockKit.box(_vehicle, Vector3(2.6, 0.12, 1.18), Vector3(0.0, 0.65, 0.0), gold)
		for wx: float in [-0.9, 0.9]:
			BlockKit.box(_vehicle, Vector3(0.42, 0.42, 1.25), Vector3(wx, 0.21, 0.0), dark)
	else:
		var trike: StandardMaterial3D = BlockKit.flat(Color("3aa6a0"))
		var cab: StandardMaterial3D = BlockKit.flat(Color("f2c14e"))
		BlockKit.box(_vehicle, Vector3(1.2, 0.55, 0.65), Vector3(0.1, 0.5, 0.0), trike)
		BlockKit.box(_vehicle, Vector3(1.05, 0.75, 0.75), Vector3(-0.1, 0.75, 0.35), cab)
		BlockKit.box(_vehicle, Vector3(0.4, 0.32, 0.6), Vector3(0.25, 0.95, 0.35), glass)
		for wx: float in [-0.45, 0.5]:
			BlockKit.box(_vehicle, Vector3(0.34, 0.34, 0.95), Vector3(wx, 0.17, 0.15), dark)


func _make_engine_loop() -> AudioStreamWAV:
	var rate: int = 22050
	var count: int = rate
	var bytes: PackedByteArray = PackedByteArray()
	bytes.resize(count * 2)
	for i: int in range(count):
		var t: float = float(i) / float(rate)
		var v: float = sin(t * TAU * 62.0) * 0.35 + sin(t * TAU * 124.0) * 0.2 + _rng.randf_range(-0.1, 0.1)
		bytes.encode_s16(i * 2, clampi(int(v * 0.45 * 32767.0), -32767, 32767))
	var wav: AudioStreamWAV = AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = rate
	wav.data = bytes
	wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
	wav.loop_begin = 0
	wav.loop_end = count
	return wav


func _make_horn_sfx() -> AudioStreamWAV:
	var rate: int = 22050
	var count: int = int(rate * 0.42)
	var bytes: PackedByteArray = PackedByteArray()
	bytes.resize(count * 2)
	for i: int in range(count):
		var t: float = float(i) / float(rate)
		var beep: bool = (t < 0.13) or (t > 0.20 and t < 0.38)
		var v: float = (sin(t * TAU * 440.0) + sin(t * TAU * 554.0)) * 0.35 if beep else 0.0
		bytes.encode_s16(i * 2, clampi(int(v * 32767.0), -32767, 32767))
	var wav: AudioStreamWAV = AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = rate
	wav.data = bytes
	return wav
