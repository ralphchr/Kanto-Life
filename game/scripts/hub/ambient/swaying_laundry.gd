class_name SwayingLaundry
extends Node3D
## Hanging laundry clotheslines near houses that sway gently in the breeze, stronger during rain.

const LINES: Array[Dictionary] = [
	{"x": -16.8, "y": 2.35, "z": -3.1, "colors": [Color("e86858"), Color("f6e7c8"), Color("5b8cc4")]},
	{"x": 13.8, "y": 2.35, "z": -3.1, "colors": [Color("f2c14e"), Color("4caf6a"), Color("d9534f")]},
]

var _pivots: Array[Node3D] = []
var _phases: Array[float] = []
var _raining: bool = false
var _phase: float = 0.0
var _freq: float = 1.8
var _amp: float = 0.08


func _ready() -> void:
	var cord_mat: StandardMaterial3D = BlockKit.flat(Color("3a2c24"))
	var idx: int = 0
	for line: Dictionary in LINES:
		var bx: float = float(line["x"])
		var by: float = float(line["y"])
		var bz: float = float(line["z"])
		var cols: Array = line["colors"]
		var cord: MeshInstance3D = BlockKit.box(self, Vector3(2.2, 0.025, 0.025), Vector3(bx + 1.1, by, bz), cord_mat)
		cord.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		for i: int in range(cols.size()):
			var pivot: Node3D = Node3D.new()
			pivot.position = Vector3(bx + 0.4 + float(i) * 0.65, by, bz)
			add_child(pivot)
			var cloth: MeshInstance3D = BlockKit.box(pivot, Vector3(0.36, 0.44, 0.03), Vector3(0.0, -0.23, 0.0), BlockKit.flat(cols[i]))
			cloth.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			_pivots.append(pivot)
			_phases.append(float(idx) * 0.85)
			idx += 1


func set_raining(on: bool) -> void:
	_raining = on


func _process(delta: float) -> void:
	delta *= HubTime.speed
	# The wind picks up and dies down over a moment; the swing's phase never jumps.
	_freq = move_toward(_freq, 4.2 if _raining else 1.8, delta * 2.0)
	_amp = move_toward(_amp, 0.24 if _raining else 0.08, delta * 0.15)
	_phase += delta * _freq
	var amp: float = 0.0 if PanelAnim.reduced_motion() else _amp
	for i: int in range(_pivots.size()):
		_pivots[i].rotation.x = sin(_phase + _phases[i]) * amp
		_pivots[i].rotation.z = cos(_phase * 0.7 + _phases[i]) * (amp * 0.35)
