extends Node3D
## Grey-box kanto street. Member A's transition will listen to activity_requested.

signal activity_requested(spot_id: StringName)

@onready var _player: HubPlayer = $Player
@onready var _camera: Camera3D = $Camera3D
@onready var _prompt: Label = $UI/Prompt

var _current_spot: Spot = null


func _ready() -> void:
	for node: Node in $Spots.get_children():
		var spot := node as Spot
		spot.player_entered.connect(_on_spot_entered)
		spot.player_left.connect(_on_spot_left)
	_prompt.hide()


func _process(delta: float) -> void:
	# Fixed angle and zoom: the camera only slides along the street.
	_camera.position.x = lerpf(_camera.position.x, _player.position.x, 1.0 - exp(-8.0 * delta))


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("interact") and _current_spot != null:
		print("Enter spot: %s" % _current_spot.spot_id)
		activity_requested.emit(_current_spot.spot_id)


func _on_spot_entered(spot: Spot) -> void:
	_current_spot = spot
	_prompt.text = "[E]  %s" % spot.title
	_prompt.show()


func _on_spot_left(spot: Spot) -> void:
	if _current_spot == spot:
		_current_spot = null
		_prompt.hide()
