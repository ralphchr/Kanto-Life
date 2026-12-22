class_name HubPlayer
extends CharacterBody3D
## Walks the kanto street on the XZ plane with animated PixelSprites billboard.

## Top walking speed, units/s: about 1.7 body heights per second for the 1.57 unit kid (a brisk walk).
@export var speed: float = 2.625
## Walkable area: position = (min x, min z), size = (width, depth), in world units.
@export var bounds: Rect2 = Rect2(-17.0, -2.4, 36.0, 5.8)

## Ground covered by one 4-frame walk cycle (two steps), units. The animation speed follows
## ground speed through it, so the feet never skate.
const STRIDE: float = 1.35
const RAMP_UP: float = 0.1
const RAMP_DOWN: float = 0.08
## Below this ground speed the idle pose shows.
const STOP_SPEED: float = 0.12
## shortcut: the player covers more ground than the new strides do, so the feet slide a little at
## this cap; slowing speed to about 1.6 would plant them.
const MAX_WALK_SCALE: float = 1.4

var _anim_sprite: AnimatedSprite3D = null
var _steps: Footsteps = null
var _facing: String = "down"
var _sprite_base_y: float = 0.0


## AnimatedSprite3D speed_scale that matches a walk cycle to a ground speed. Animation sheets carry
## the speed their feet match (meta walk_speed) and stop at MAX_WALK_SCALE, past which the stride
## looks frantic.
static func walk_scale(ground_speed: float, frames: SpriteFrames = null) -> float:
	if frames != null and frames.has_meta(&"walk_speed"):
		return minf(ground_speed / float(frames.get_meta(&"walk_speed")), MAX_WALK_SCALE)
	return ground_speed / STRIDE * float(CastSheets.WALK_FRAMES) / CastSheets.WALK_FPS


## Turns a walker without restarting its stride (and without a second footfall).
static func play_keeping_stride(sprite: AnimatedSprite3D, anim: StringName) -> void:
	if sprite.animation == anim and sprite.is_playing():
		return
	var turning: bool = String(sprite.animation).begins_with("walk_") and String(anim).begins_with("walk_")
	var frame: int = sprite.frame
	var progress: float = sprite.frame_progress
	sprite.set_block_signals(turning)
	sprite.play(anim)
	if turning:
		sprite.set_frame_and_progress(frame, progress)
	sprite.set_block_signals(false)


func _ready() -> void:
	if not is_in_group(&"player"):
		add_to_group(&"player")
	var placeholder: Node3D = get_node_or_null("Sprite") as Node3D
	if placeholder != null:
		placeholder.visible = false
	var look: CharacterLook = PixelSprites.preset_look(&"player")
	var height_px: int = PixelSprites.frame_height(look)
	_anim_sprite = AnimatedSprite3D.new()
	_anim_sprite.name = "AnimatedSprite3D"  # MomScene finds it by this name
	_anim_sprite.sprite_frames = PixelSprites.street_frames(look)
	BlockKit.stand_up(_anim_sprite, PixelSprites.street_height(look), PixelSprites.PIXEL_SIZE)
	BlockKit.add_shadow(self, height_px, PixelSprites.PIXEL_SIZE)
	_sprite_base_y = _anim_sprite.position.y
	_anim_sprite.add_to_group(&"char_sprites")
	add_child(_anim_sprite)
	_steps = Footsteps.new()
	_steps.setup(_anim_sprite, self)
	add_child(_steps)
	_anim_sprite.play(&"idle_down")


func stop_walking() -> void:
	velocity = Vector3.ZERO
	if _anim_sprite != null:
		_anim_sprite.play(StringName("idle_" + _facing))
		_anim_sprite.speed_scale = 1.0
	if _steps != null:
		_steps.stop_all()


## Moves once per drawn frame, so walking stays smooth on monitors faster than the 60 Hz physics tick.
func _process(delta: float) -> void:
	var dir: Vector2 = Input.get_vector("move_left", "move_right", "move_up", "move_down")
	var planar: Vector2 = Vector2(velocity.x, velocity.z)
	var rate: float = speed / (RAMP_UP if dir != Vector2.ZERO else RAMP_DOWN)
	planar = planar.move_toward(dir * speed, rate * delta)
	velocity = Vector3(planar.x, 0.0, planar.y)
	move_and_slide()
	# Stop at the edge of the street, so the feet do not keep walking against it.
	var inside_x: float = clampf(position.x, bounds.position.x, bounds.end.x)
	var inside_z: float = clampf(position.z, bounds.position.y, bounds.end.y)
	if inside_x != position.x:
		velocity.x = 0.0
		position.x = inside_x
	if inside_z != position.z:
		velocity.z = 0.0
		position.z = inside_z
	planar = Vector2(velocity.x, velocity.z)
	if dir != Vector2.ZERO and planar.length() <= STOP_SPEED:
		_pick_facing(dir)
	_update_anim(planar)


## Keeps the current facing while it still matches a pressed direction, so a diagonal does not flip it.
func _pick_facing(move: Vector2) -> void:
	var side: String = "right" if move.x > 0.0 else "left"
	var vert: String = "down" if move.y > 0.0 else "up"
	var has_x: bool = absf(move.x) > 0.05
	var has_y: bool = absf(move.y) > 0.05
	if has_x and has_y:
		if _facing != side and _facing != vert:
			_facing = side if absf(move.x) >= absf(move.y) else vert
	elif has_x:
		_facing = side
	elif has_y:
		_facing = vert


func _update_anim(move: Vector2) -> void:
	if _anim_sprite == null:
		return
	var ground_speed: float = move.length()
	var moving: bool = ground_speed > STOP_SPEED
	if moving:
		_pick_facing(move)
	var anim_name: StringName = StringName(("walk_" if moving else "idle_") + _facing)
	play_keeping_stride(_anim_sprite, anim_name)
	_anim_sprite.speed_scale = walk_scale(ground_speed, _anim_sprite.sprite_frames) if moving else 1.0
	_breathe(moving)


## Standing still, the kid breathes: a tiny stretch about the feet. Walking resets it.
func _breathe(moving: bool) -> void:
	var stretch: float = 1.0 if moving or PanelAnim.reduced_motion() else 1.0 + 0.016 * sin(Time.get_ticks_msec() * 0.0026)
	_anim_sprite.scale.y = stretch
	_anim_sprite.position.y = _sprite_base_y * stretch
