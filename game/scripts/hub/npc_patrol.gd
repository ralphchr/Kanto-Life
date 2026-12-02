extends Node3D
## Fixed back-and-forth NPC route on the kanto street (no pathfinding, BRIEF §3).

@export var point_a: Vector3 = Vector3(-6.0, 0.0, 0.0)
@export var point_b: Vector3 = Vector3(6.0, 0.0, 0.0)
@export var speed: float = 1.6
@export var pause_seconds: float = 0.8

var _target: Vector3 = Vector3.ZERO
var _wait_timer: float = 0.0


func _ready() -> void:
	position = point_a
	_target = point_b


func _process(delta: float) -> void:
	if _wait_timer > 0.0:
		_wait_timer -= delta
		return

	var to_target: Vector3 = _target - position
	var dist: float = to_target.length()
	if dist <= speed * delta:
		position = _target
		_target = point_a if _target.is_equal_approx(point_b) else point_b
		_wait_timer = pause_seconds
		return

	position += to_target.normalized() * speed * delta
