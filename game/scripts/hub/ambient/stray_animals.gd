class_name StrayAnimals
extends Node3D
## One dog and two stray cats that wander, sit, groom, and scurry away if the player rushes at them.

const BOUNDS: Rect2 = Rect2(-16.0, -2.1, 32.0, 5.2)
const FLEE_RADIUS: float = 2.2
const RUSH_SPEED: float = 1.6

class Animal:
	var root: Node3D
	var head: Node3D
	var tail: Node3D
	var legs: Array[MeshInstance3D] = []
	var stride: float = 0.0
	var is_dog: bool
	var state: int = 0  # 0=wander, 1=sit, 2=groom, 3=flee
	var timer: float = 2.0
	var target: Vector3 = Vector3.ZERO
	var speed: float = 0.85

var _animals: Array[Animal] = []
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()
var _player: Node3D = null
var _time: float = 0.0


func _ready() -> void:
	_rng.seed = 404
	_spawn_animal(true, Color("b87838"), Vector3(-9.5, 0.0, 2.3))
	_spawn_animal(false, Color("f0e8dc"), Vector3(-1.5, 0.0, -1.7))
	_spawn_animal(false, Color("5a5258"), Vector3(11.5, 0.0, 2.4))


func _spawn_animal(is_dog: bool, coat: Color, start: Vector3) -> void:
	var a: Animal = Animal.new()
	a.is_dog = is_dog
	a.root = Node3D.new()
	a.root.position = _clamp_pos(start)
	add_child(a.root)

	var mat: StandardMaterial3D = BlockKit.flat(coat)
	var ear_mat: StandardMaterial3D = BlockKit.flat(coat.darkened(0.25))
	var bw: float = 0.36 if is_dog else 0.26
	var bh: float = 0.22 if is_dog else 0.16
	var bd: float = 0.18 if is_dog else 0.14
	var light_mat: StandardMaterial3D = BlockKit.flat(coat.lightened(0.22))
	BlockKit.box(a.root, Vector3(bw, bh, bd), Vector3(0.0, bh * 0.5 + 0.06, 0.0), mat)
	_detail(a.root, Vector3(bw * 0.8, 0.03, bd * 0.7), Vector3(-bw * 0.06, bh + 0.065, 0.0), light_mat)  # light on the back
	for leg_x: float in [bw * 0.34, -bw * 0.34]:
		for leg_z: float in [bd * 0.3, -bd * 0.3]:
			a.legs.append(_detail(a.root, Vector3(0.05, 0.08, 0.05), Vector3(leg_x, 0.04, leg_z), ear_mat))
	var shadow: MeshInstance3D = BlockKit.quad(a.root, Vector2(bw * 1.5, bd * 2.0), Vector3(0.0, 0.015, 0.0), BlockKit.blob_material(), Vector3(-90.0, 0.0, 0.0))
	shadow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	a.head = Node3D.new()
	a.head.position = Vector3(bw * 0.48, bh + 0.06, 0.0)
	a.root.add_child(a.head)
	BlockKit.box(a.head, Vector3(0.16, 0.16, 0.15), Vector3.ZERO, mat)
	_detail(a.head, Vector3(0.06, 0.06, 0.09), Vector3(0.09, -0.03, 0.0), light_mat)  # muzzle
	BlockKit.box(a.head, Vector3(0.05, 0.06, 0.05), Vector3(-0.02, 0.09, 0.05), ear_mat)
	BlockKit.box(a.head, Vector3(0.05, 0.06, 0.05), Vector3(-0.02, 0.09, -0.05), ear_mat)

	a.tail = Node3D.new()
	a.tail.position = Vector3(-bw * 0.5, bh + 0.04, 0.0)
	a.root.add_child(a.tail)
	BlockKit.box(a.tail, Vector3(0.14, 0.05, 0.05), Vector3(-0.06, 0.02, 0.0), ear_mat)

	a.target = a.root.position
	a.timer = _rng.randf_range(1.5, 4.0)
	_animals.append(a)


func _process(delta: float) -> void:
	delta *= HubTime.speed
	_time += delta
	var p: Node3D = _get_player()
	var p_speed: float = 0.0
	if p != null and p.get("velocity") is Vector3:
		p_speed = (p.get("velocity") as Vector3).length()

	for a: Animal in _animals:
		if p != null and p_speed >= RUSH_SPEED:
			var diff: Vector3 = a.root.position - p.position
			if diff.length() < FLEE_RADIUS:
				a.state = 3
				a.timer = 1.6
				var away: Vector3 = diff.normalized() if diff.length() > 0.05 else Vector3.RIGHT
				a.target = _clamp_pos(a.root.position + away * 4.5)

		match a.state:
			0, 3:
				var spd: float = 2.8 if a.state == 3 else a.speed
				var to_t: Vector3 = a.target - a.root.position
				if to_t.length() <= maxf(spd * delta, 0.05):
					a.root.position = _clamp_pos(a.target)
					a.state = 1 if _rng.randf() < 0.5 else 2
					a.timer = _rng.randf_range(2.5, 5.0)
				else:
					a.root.position = _clamp_pos(a.root.position + to_t.normalized() * spd * delta)
					a.root.scale.x = 1.0 if to_t.x >= 0.0 else -1.0
					a.root.position.y += 0.0 if PanelAnim.reduced_motion() else absf(sin(_time * (14.0 if a.state == 3 else 8.0))) * 0.03
					a.stride += spd * delta
			1:  # sit
				a.timer -= delta
				if a.timer <= 0.0:
					_pick_wander(a)
			2:  # groom
				a.timer -= delta
				if a.timer <= 0.0:
					_pick_wander(a)
		_pose(a, delta)


## Head, tail and legs ease into each pose; the legs step with the ground covered.
func _pose(a: Animal, delta: float) -> void:
	var head: float = 0.0
	var tail: float = 0.0
	if a.state == 1:
		head = sin(_time * 1.5) * 0.08
		tail = sin(_time * 4.0) * 0.25
	elif a.state == 2:
		head = -0.35 + sin(_time * 6.0) * 0.18
		tail = sin(_time * 2.5) * 0.15
	if PanelAnim.reduced_motion():
		head = -0.35 if a.state == 2 else 0.0
		tail = 0.0
	a.head.rotation.z = move_toward(a.head.rotation.z, head, delta * 2.5)
	a.tail.rotation.z = move_toward(a.tail.rotation.z, tail, delta * 2.5)
	var walking: bool = a.state == 0 or a.state == 3
	for i: int in range(a.legs.size()):
		var diagonal: float = PI if i == 1 or i == 2 else 0.0
		a.legs[i].position.y = 0.04 + (maxf(0.0, sin(a.stride * 22.0 + diagonal)) * 0.035 if walking else 0.0)


static func _detail(parent: Node3D, size: Vector3, at: Vector3, material: Material) -> MeshInstance3D:
	var box: MeshInstance3D = BlockKit.box(parent, size, at, material)
	box.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return box


func _pick_wander(a: Animal) -> void:
	a.state = 0
	a.target = _clamp_pos(a.root.position + Vector3(_rng.randf_range(-4.0, 4.0), 0.0, _rng.randf_range(-1.5, 1.5)))


func _get_player() -> Node3D:
	if _player != null and is_instance_valid(_player):
		return _player
	_player = get_tree().get_first_node_in_group(&"player") as Node3D
	return _player


static func _clamp_pos(p: Vector3) -> Vector3:
	var cz: float = clampf(p.z, BOUNDS.position.y, BOUNDS.end.y)
	var gy: float = StreetKit.SIDEWALK_TOP if cz < -1.45 else 0.0
	return Vector3(clampf(p.x, BOUNDS.position.x, BOUNDS.end.x), gy, cz)
