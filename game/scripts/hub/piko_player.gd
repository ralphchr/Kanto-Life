class_name PikoPlayer
extends Node
## Makes one kid play hopscotch (piko): out along the grid, a rest, back, a rest. Loops.
## The jump height is already drawn in the sprite, so this only carries the kid from square to
## square along the ground while they are in the air. Under reduced motion the kid stands still.

const LIFT_OFF: int = 1  # frames 1 to 3 are in the air
const LAND: int = 4
const REST_TIME: float = 1.5

## The kid. Its origin is at the feet.
var body: Node3D
var sprite: AnimatedSprite3D
## Where the kid stands, in order: start spot, each square (or pair of squares), end spot.
var stops: PackedVector3Array
## How the kid lands on each stop: "hop" for one square, "jump" for a pair and for both ends.
var landings: PackedStringArray

var _at: int = 0  # the stop stood on, or being left
var _step: int = 1  # 1 going out, -1 coming back
var _rest_left: float = 0.0
var _anim: StringName = &""  # the jump under way, empty while standing


func _ready() -> void:
	if body == null or sprite == null or stops.size() < 2 or stops.size() != landings.size():
		push_error("PikoPlayer: set body, sprite, and the same number of stops and landings (2 or more)")
		set_process(false)
		return
	body.position = stops[0]


func _process(delta: float) -> void:
	sprite.speed_scale = HubTime.speed
	if not _anim.is_empty():
		_carry()
	elif _rest_left > 0.0:
		_rest_left -= delta * HubTime.speed
	elif not PanelAnim.reduced_motion():
		_anim = StringName(landings[_at + _step] + "_" + _facing())
		sprite.play(_anim)


func _facing() -> String:
	return "right" if _step > 0 else "left"


## Moves the kid along with the airborne frames, and stands them up once the jump is over.
func _carry() -> void:
	var next: int = _at + _step
	if sprite.animation == _anim and sprite.is_playing():
		var air: float = 0.0
		var done: float = 0.0
		for f: int in range(LIFT_OFF, LAND):
			air += CastFrames.JUMP_TICKS[f]
			if sprite.frame > f:
				done += CastFrames.JUMP_TICKS[f]
			elif sprite.frame == f:
				done += sprite.frame_progress * CastFrames.JUMP_TICKS[f]
		body.position = stops[_at].lerp(stops[next], done / air)
		return
	body.position = stops[next]
	_at = next
	_anim = &""
	if _at == 0 or _at == stops.size() - 1:
		_step = -_step
		_rest_left = REST_TIME
	sprite.play(StringName("idle_" + _facing()))
