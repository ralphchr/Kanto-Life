class_name StreetCamera
extends Camera3D
## A fixed-pitch perspective camera that slides along the street after the player, low enough
## (30 degrees from horizontal) to show house fronts. It also stands the pixel characters up
## for this pitch and gives them their sun shadows.

const PITCH_DEGREES: float = 30.0
## The point on the street the camera looks at; x follows the player.
const FOCUS: Vector3 = Vector3(0.0, 1.3, 0.2)
const DISTANCE: float = 14.025
const FOLLOW_RATE: float = 14.0
## The view never slides past the closed ends of the street.
const LIMIT_X: float = 12.5
## Seconds of walking ahead the camera looks; 0 keeps left/right motion crisp without surge blur.
const LEAD_TIME: float = 0.0
## Art pixel in world units; the camera rests on this grid so the pixels do not shimmer.
const PIXEL_GRID: float = PixelSprites.PIXEL_SIZE
const CHARACTER_HEIGHT_PX: int = PixelSprites.KID_HEIGHT

@export var target: Node3D

var _focus_x: float = 0.0
var _walking: bool = false


func _ready() -> void:
	fov = 38.0
	near = 0.5
	far = 150.0
	if target != null:
		_focus_x = clampf(target.position.x, -LIMIT_X, LIMIT_X)
	_apply()


func _process(delta: float) -> void:
	if target != null:
		var lead: float = 0.0
		var vel: Variant = target.get("velocity")
		if vel is Vector3:
			lead = (vel as Vector3).x * LEAD_TIME
			_walking = (vel as Vector3).length() > 0.01
		var target_x: float = target.get_global_transform_interpolated().origin.x if target.is_inside_tree() else target.position.x
		var goal: float = clampf(target_x + lead, -LIMIT_X, LIMIT_X)
		_focus_x = lerpf(_focus_x, goal, 1.0 - exp(-FOLLOW_RATE * delta))
	_apply()


## Jumps straight to the player (used when a scene wants a still frame).
func snap() -> void:
	if target != null:
		_focus_x = clampf(target.position.x, -LIMIT_X, LIMIT_X)
	_apply()


func _apply() -> void:
	var x: float = _focus_x if _walking else snappedf(_focus_x, PIXEL_GRID)
	var pitch: float = deg_to_rad(PITCH_DEGREES)
	rotation = Vector3(-pitch, 0.0, 0.0)
	position = Vector3(x, FOCUS.y + sin(pitch) * DISTANCE, FOCUS.z + cos(pitch) * DISTANCE)
