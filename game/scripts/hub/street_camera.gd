class_name StreetCamera
extends Camera3D
## A fixed-pitch perspective camera that slides along the street after the player, low enough
## (30 degrees from horizontal) to show house fronts. It also stands the pixel characters up
## for this pitch and gives them their sun shadows.

const PITCH_DEGREES: float = 30.0
## The point on the street the camera looks at; x follows the player.
const FOCUS: Vector3 = Vector3(0.0, 1.3, 0.2)
const DISTANCE: float = 16.5
const FOLLOW_RATE: float = 8.0
## The view never slides past the closed ends of the street.
const LIMIT_X: float = 12.5
const CHARACTER_HEIGHT_PX: int = PixelSprites.KID_HEIGHT

@export var target: Node3D

var _focus_x: float = 0.0


func _ready() -> void:
	fov = 38.0
	near = 0.5
	far = 150.0
	if target != null:
		_focus_x = clampf(target.position.x, -LIMIT_X, LIMIT_X)
	_apply()


func _process(delta: float) -> void:
	if target != null:
		var goal: float = clampf(target.position.x, -LIMIT_X, LIMIT_X)
		_focus_x = lerpf(_focus_x, goal, 1.0 - exp(-FOLLOW_RATE * delta))
	_apply()


## Jumps straight to the player (used when a scene wants a still frame).
func snap() -> void:
	if target != null:
		_focus_x = clampf(target.position.x, -LIMIT_X, LIMIT_X)
	_apply()


func _apply() -> void:
	var pitch: float = deg_to_rad(PITCH_DEGREES)
	rotation = Vector3(-pitch, 0.0, 0.0)
	position = Vector3(_focus_x, FOCUS.y + sin(pitch) * DISTANCE, FOCUS.z + cos(pitch) * DISTANCE)
