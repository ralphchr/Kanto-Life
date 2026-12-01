class_name Spot
extends Area3D
## One place on the street. Walk into its trigger and press E to enter.

signal player_entered(spot: Spot)
signal player_left(spot: Spot)

@export var spot_id: StringName = &""
@export var title: String = ""
@export var color: Color = Color(0.7, 0.7, 0.7)
## Grey-box building (or flat marking) shown at this spot.
@export var building_size: Vector3 = Vector3(5.0, 3.0, 3.0)
@export var building_offset: Vector3 = Vector3(0.0, 0.0, -3.0)
@export var trigger_size: Vector3 = Vector3(5.0, 2.0, 2.0)

@onready var _trigger: CollisionShape3D = $Trigger
@onready var _building: MeshInstance3D = $Building
@onready var _title: Label3D = $Title


func _ready() -> void:
	(_trigger.shape as BoxShape3D).size = trigger_size
	_trigger.position.y = trigger_size.y / 2.0
	(_building.mesh as BoxMesh).size = building_size
	_building.position = building_offset + Vector3(0.0, building_size.y / 2.0, 0.0)
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	_building.material_override = material
	_title.text = title
	_title.position = building_offset + Vector3(0.0, building_size.y + 0.8, 0.0)
	body_entered.connect(func(body: Node3D) -> void:
		if body is HubPlayer:
			player_entered.emit(self))
	body_exited.connect(func(body: Node3D) -> void:
		if body is HubPlayer:
			player_left.emit(self))
