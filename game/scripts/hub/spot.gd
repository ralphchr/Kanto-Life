class_name Spot
extends Area3D
## One place on the street. Walk into its trigger and press E to enter. The building, shed,
## bench or chalk court you see here is built by StreetDressing; this node is only the trigger.

signal player_entered(spot: Spot)
signal player_left(spot: Spot)

@export var spot_id: StringName = &""
@export var title: String = ""
@export var trigger_size: Vector3 = Vector3(5.0, 2.0, 3.0)

@onready var _trigger: CollisionShape3D = $Trigger


func _ready() -> void:
	(_trigger.shape as BoxShape3D).size = trigger_size
	_trigger.position.y = trigger_size.y / 2.0
	body_entered.connect(func(body: Node3D) -> void:
		if body is HubPlayer:
			player_entered.emit(self))
	body_exited.connect(func(body: Node3D) -> void:
		if body is HubPlayer:
			player_left.emit(self))
