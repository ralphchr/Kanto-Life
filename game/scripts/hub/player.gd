class_name HubPlayer
extends CharacterBody3D
## Walks the kanto street on the XZ plane. Grey-box: art comes later.

@export var speed: float = 5.0
## Walkable area: position = (min x, min z), size = (width, depth), in world units.
@export var bounds: Rect2 = Rect2(-17.0, -2.5, 36.0, 8.5)


func _physics_process(_delta: float) -> void:
	var dir: Vector2 = Input.get_vector("move_left", "move_right", "move_up", "move_down")
	velocity = Vector3(dir.x, 0.0, dir.y) * speed
	move_and_slide()
	position.x = clampf(position.x, bounds.position.x, bounds.end.x)
	position.z = clampf(position.z, bounds.position.y, bounds.end.y)
