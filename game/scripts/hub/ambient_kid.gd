class_name AmbientKid
extends Node3D
## A background kid at a street game that is never playable: piko (hopping along the chalk grid)
## and teks (crouching to flick a card). Decoration only: no collision, nothing to interact with.
## Every frame only moves existing nodes.

## PIKO: a PikoPlayer child moves and animates the kid.
enum Act { HOP, CROUCH, WAIT, PIKO }

const WALK_SPEED: float = 0.9
const HOP_PERIOD: float = 0.55
const HOP_HEIGHT: float = 0.2
const FLICK_CYCLE: float = 2.4
## The part of a flick cycle the card is in the air or sliding.
const FLICK_SHARE: float = 0.25
const CROUCH_SCALE: float = 0.7
const PROP_PIXEL_SIZE: float = 1.0 / 16.0

var look: CharacterLook
var act: Act = Act.WAIT
## HOP: the points walked in order, then back. Other acts stay at path[0].
var path: PackedVector3Array = PackedVector3Array([Vector3.ZERO])
## Seconds this kid starts ahead, so a group does not move in step.
var head_start: float = 0.0
## CROUCH: the card, where it starts and where it ends, relative to the kid.
var prop_texture: Texture2D
var flick_from: Vector3 = Vector3(0.3, 0.1, 0.1)
var flick_to: Vector3 = Vector3(0.8, 0.1, 0.05)
## WAIT: the pose held, for a kid who faces something.
var rest_anim: StringName = &"idle_down"
var sprite: AnimatedSprite3D:
	get:
		return _sprite

var _time: float = 0.0
var _sprite: AnimatedSprite3D = AnimatedSprite3D.new()
var _prop: Sprite3D = null


## Length of the walk along the points, one way.
static func path_length(points: PackedVector3Array) -> float:
	var total: float = 0.0
	for index: int in range(1, points.size()):
		total += points[index - 1].distance_to(points[index])
	return total


## Where a walker is after going this far, up the points and back.
static func patrol_position(points: PackedVector3Array, distance: float) -> Vector3:
	var length: float = path_length(points)
	if length <= 0.0:
		return points[0]
	var left: float = pingpong(distance, length)
	for index: int in range(1, points.size()):
		var leg: float = points[index - 1].distance_to(points[index])
		if left <= leg and leg > 0.0:
			return points[index - 1].lerp(points[index], left / leg)
		left -= leg
	return points[points.size() - 1]


func _ready() -> void:
	var height_px: int = PixelSprites.frame_height(look)
	BlockKit.stand_up(_sprite, PixelSprites.street_height(look), PixelSprites.PIXEL_SIZE)
	BlockKit.add_shadow(self, height_px, PixelSprites.PIXEL_SIZE)
	_sprite.sprite_frames = PixelSprites.street_frames(look)
	_sprite.animation = rest_anim
	_sprite.speed_scale = HubPlayer.walk_scale(WALK_SPEED) if act == Act.HOP else 1.0
	add_child(_sprite)
	_sprite.add_to_group(&"char_sprites")
	if prop_texture != null:
		_prop = Sprite3D.new()
		_prop.texture = prop_texture
		_prop.pixel_size = PROP_PIXEL_SIZE
		_prop.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		_prop.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
		_prop.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
		_prop.shaded = false
		add_child(_prop)
		_prop.visible = act == Act.CROUCH
	_time = head_start
	position = path[0]
	_process(0.0)


func _process(delta: float) -> void:
	delta *= HubTime.speed
	_time += delta
	if act == Act.HOP:
		_sprite.speed_scale = HubPlayer.walk_scale(WALK_SPEED) * HubTime.speed
	match act:
		Act.HOP:
			var before: Vector3 = position
			var ground: Vector3 = patrol_position(path, _time * WALK_SPEED)
			var rise: float = 0.0 if PanelAnim.reduced_motion() else absf(sin(_time * PI / HOP_PERIOD)) * HOP_HEIGHT
			position = ground + Vector3(0.0, rise, 0.0)
			var step: Vector3 = position - before
			if absf(step.x) > 0.0001:
				var heading: StringName = &"walk_right" if step.x > 0.0 else &"walk_left"
				if _sprite.animation != heading or not _sprite.is_playing():
					_sprite.play(heading)
		Act.CROUCH:
			_sprite.scale.y = CROUCH_SCALE
			if _prop != null:
				var share: float = fposmod(_time, FLICK_CYCLE) / FLICK_CYCLE / FLICK_SHARE
				if share < 1.0:
					_prop.position = flick_from.lerp(flick_to, share) + Vector3(0.0, 0.0 if PanelAnim.reduced_motion() else sin(share * PI) * 0.12, 0.0)
				else:
					_prop.position = flick_to
		Act.WAIT:
			if not _sprite.is_playing():
				_sprite.play(rest_anim)
