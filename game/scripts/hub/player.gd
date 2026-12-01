extends CharacterBody3D
## Player movement on the kanto street (WASD / Arrow keys).

@export var move_speed: float = 5.5

var can_move: bool = true


func _physics_process(_delta: float) -> void:
	if not can_move:
		velocity = Vector3.ZERO
		return

	var input_vec: Vector2 = Input.get_vector("move_left", "move_right", "move_up", "move_down")
	velocity.x = input_vec.x * move_speed
	velocity.z = input_vec.y * move_speed
	velocity.y = 0.0
	move_and_slide()
