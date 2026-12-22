class_name StreetCamera
extends Camera3D
## A fixed-pitch perspective camera that slides along the street after the player, low enough
## (28 degrees from horizontal) to show house fronts. It also stands the pixel characters up
## for this pitch and gives them their sun shadows. While the player sits on the bench it eases
## up and back to look out over the roofs to the hills and the sky.

const PITCH_DEGREES: float = 28.0
## The point on the street the camera looks at; x follows the player.
const FOCUS: Vector3 = Vector3(0.0, 1.3, 0.2)
const DISTANCE: float = 14.025
const FOLLOW_RATE: float = 14.0
## The view never slides past the closed ends of the street.
const LIMIT_X: float = 12.5
## Seconds of walking ahead the camera looks; 0 avoids horizontal surge/trail blur.
const LEAD_TIME: float = 0.0
## Art pixel in world units; the camera rests on this grid so the pixels do not shimmer.
const PIXEL_GRID: float = PixelSprites.PIXEL_SIZE
const CHARACTER_HEIGHT_PX: int = PixelSprites.KID_HEIGHT
## The lookout from the bench.
const VIEW_PITCH_DEGREES: float = 9.0
const VIEW_POSITION: Vector3 = Vector3(0.0, 8.6, 17.5)
## Stiffness of the critically damped spring between the two views; higher is quicker.
const VIEW_RATE: float = 2.8

@export var target: Node3D

var _focus_x: float = 0.0
var _view: float = 0.0  ## 0 on the street, 1 at the lookout
var _view_speed: float = 0.0
var _view_goal: float = 0.0


func _ready() -> void:
	fov = 38.0
	near = 0.5
	far = 150.0
	process_priority = 1  # after the player
	snap()


## Runs per drawn frame, after the player has moved, so the view stays smooth on any monitor.
func _process(delta: float) -> void:
	_follow(delta)
	_change_view(delta)
	_apply()


func _follow(delta: float) -> void:
	if target != null:
		var lead: float = 0.0
		var walking: bool = false
		var vel: Variant = target.get("velocity")
		if vel is Vector3:
			lead = (vel as Vector3).x * LEAD_TIME
			walking = (vel as Vector3).length() > 0.01
		var goal: float = clampf(target.position.x + lead, -LIMIT_X, LIMIT_X)
		# At rest the goal itself sits on the pixel grid, so the camera glides onto it without a jump.
		if not walking:
			goal = snappedf(goal, PIXEL_GRID)
		_focus_x = lerpf(_focus_x, goal, 1.0 - exp(-FOLLOW_RATE * delta))
		if not walking and absf(_focus_x - goal) < 0.001:
			_focus_x = goal


func _change_view(delta: float) -> void:
	if is_equal_approx(_view, _view_goal) and is_zero_approx(_view_speed):
		return
	if PanelAnim.reduced_motion():
		_view = _view_goal
		_view_speed = 0.0
	else:
		# Exact step of a critically damped spring: turning round midway keeps the motion continuous.
		var offset: float = _view - _view_goal
		var push: float = (_view_speed + VIEW_RATE * offset) * delta
		var decay: float = exp(-VIEW_RATE * delta)
		_view = _view_goal + (offset + push) * decay
		_view_speed = (_view_speed - VIEW_RATE * push) * decay
		if absf(_view - _view_goal) < 0.001 and absf(_view_speed) < 0.005:
			_view = _view_goal
			_view_speed = 0.0
	_stand_characters(lerpf(PITCH_DEGREES, VIEW_PITCH_DEGREES, _view))


## Eases up to the lookout over the neighbourhood, or back down to the street.
func set_lookout(on: bool) -> void:
	_view_goal = 1.0 if on else 0.0


## 0 on the street, 1 fully at the lookout.
func lookout_amount() -> float:
	return _view


## Jumps straight to the player (used when a scene wants a still frame).
func snap() -> void:
	if target != null:
		_focus_x = snappedf(clampf(target.position.x, -LIMIT_X, LIMIT_X), PIXEL_GRID)
	_apply()


func _apply() -> void:
	var pitch: float = deg_to_rad(PITCH_DEGREES)
	var street: Vector3 = Vector3(0.0, FOCUS.y + sin(pitch) * DISTANCE, FOCUS.z + cos(pitch) * DISTANCE)
	rotation = Vector3(-deg_to_rad(lerpf(PITCH_DEGREES, VIEW_PITCH_DEGREES, _view)), 0.0, 0.0)
	position = street.lerp(VIEW_POSITION, _view) + Vector3(_focus_x, 0.0, 0.0)


## Characters are stood up for the street pitch; as the view levels out, shift them in their own
## picture plane so their feet stay on the ground.
func _stand_characters(pitch_degrees: float) -> void:
	var lean: float = cos(deg_to_rad(pitch_degrees)) / cos(deg_to_rad(PITCH_DEGREES))
	var drop: float = CHARACTER_HEIGHT_PX / 2.0 * (1.0 - lean)
	for sprite: Node in get_tree().get_nodes_in_group(&"char_sprites"):
		(sprite as SpriteBase3D).offset.y = drop
