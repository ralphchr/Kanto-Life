extends Node3D
## Fixed back-and-forth NPC route with animated PixelSprites billboard (BRIEF §3).

@export var npc_id: StringName = &"buboy"
@export var point_a: Vector3 = Vector3(-6.0, 0.0, 0.0)
@export var point_b: Vector3 = Vector3(6.0, 0.0, 0.0)
@export var speed: float = 1.3
@export var pause_seconds: float = 0.8

var _target: Vector3 = Vector3.ZERO
var _wait_timer: float = 0.0
## Ease in after a pause and ease out into the end point, units/s per second.
const ACCEL: float = 6.0

var _sprite: AnimatedSprite3D = null
var _current: float = 0.0


func _ready() -> void:
	position = point_a
	_target = point_b
	var look: CharacterLook = PixelSprites.preset_look(npc_id)
	var height_px: int = PixelSprites.ADULT_HEIGHT if look.is_adult else PixelSprites.KID_HEIGHT
	_sprite = AnimatedSprite3D.new()
	_sprite.sprite_frames = PixelSprites.character_frames(look)
	BlockKit.stand_up(_sprite, height_px, PixelSprites.PIXEL_SIZE)
	BlockKit.add_shadow(self, height_px, PixelSprites.PIXEL_SIZE)
	_sprite.add_to_group(&"char_sprites")
	add_child(_sprite)
	_sprite.play(&"idle_down")

	var bubble: SpeechBubble = SpeechBubble.new()
	bubble.npc_id = npc_id
	add_child(bubble)


func _process(delta: float) -> void:
	if speed <= 0.0 or point_a.is_equal_approx(point_b):
		if _sprite != null and _sprite.animation != &"idle_down":
			_sprite.play(&"idle_down")
		return
	if _wait_timer > 0.0:
		_wait_timer -= delta
		if _sprite != null and _sprite.animation != &"idle_down":
			_sprite.play(&"idle_down")
		return

	var to_target: Vector3 = _target - position
	var dist: float = to_target.length()
	_current = move_toward(_current, minf(speed, sqrt(2.0 * ACCEL * dist)), ACCEL * delta)
	if dist <= maxf(_current * delta, 0.02):
		position = _target
		_target = point_a if _target.is_equal_approx(point_b) else point_b
		_wait_timer = pause_seconds
		_current = 0.0
		return

	position += to_target.normalized() * _current * delta
	if _sprite != null:
		var anim: StringName = &"walk_right" if to_target.x >= 0.0 else &"walk_left"
		if _sprite.animation != anim:
			_sprite.play(anim)
		_sprite.speed_scale = HubPlayer.walk_scale(_current)
