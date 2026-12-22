class_name PatinteroAnimator
extends Node
## Picks and plays the Patintero animation for one court player. It only draws: it never moves the
## player and never decides who is tagged. Vectors are in sprite pixels as seen on screen, y down.
## Under reduced motion only the steps the player has to read (sprint, shuffle) keep moving.

## Speed the sprint was drawn for, in sprite pixels per second. The legs stay within 0.7x to 1.4x.
const SPRINT_SPEED: float = 120.0
const SKID_COOLDOWN: float = 1.0  # a zig-zagging runner skids at most once a second
const MOVING_SPEED: float = 4.0

var sprite: AnimatedSprite2D
var role: String = "runner"  # or "guard"
var sheet: Texture2D
var dust_sheet: Texture2D  # null for no dust
## How far below the sprite node the feet are, in sprite pixels.
var feet_y: float = 0.0

var _dir: String = "right"
var _busy: bool = false  # a skid or lunge is finishing
var _cooldown: float = 0.0
var _dust_frames: SpriteFrames


func _ready() -> void:
	sprite.sprite_frames = PatinteroFrames.build(sheet, role)
	if dust_sheet != null:
		_dust_frames = PatinteroFrames.dust(dust_sheet)
	sprite.animation_finished.connect(func() -> void: _busy = false)
	sprite.frame_changed.connect(_on_frame_changed)
	_dir = "right" if role == "runner" else "left"  # runners start on the left of this court
	_play("ready" if role == "runner" else "guard")


func _process(delta: float) -> void:
	_cooldown = maxf(0.0, _cooldown - delta)


## A guard's direction is where they look (toward), not where they move.
func move(velocity: Vector2, toward: Vector2 = Vector2.ZERO) -> void:
	var moving: bool = velocity.length() > MOVING_SPEED
	if role == "guard":
		_dir = _direction(toward, _dir)
		if not _busy:
			_play("shuffle" if moving else "guard")
		return
	if not moving:
		_busy = false
		_play("ready")
		return
	var was_sprinting: bool = String(sprite.animation).begins_with("sprint")
	var new_dir: String = _direction(velocity, _dir)
	if new_dir != _dir and was_sprinting and _cooldown <= 0.0 and not PanelAnim.reduced_motion():
		_play("skid")  # still faces the old way while the player already moves the new way
		_puff()
		_busy = true
		_cooldown = SKID_COOLDOWN
	_dir = new_dir
	if not _busy:
		_play("sprint", clampf(velocity.length() / SPRINT_SPEED, 0.7, 1.4))


func tag(toward: Vector2) -> void:
	if role != "guard" or PanelAnim.reduced_motion() or (_busy and String(sprite.animation).begins_with("tag")):
		return
	_dir = _direction(toward, _dir)
	_play("tag")
	_busy = true


func stand() -> void:
	_busy = false
	_play("idle")


## Larger axis wins. On a near tie (diagonal keys) the current direction stays, so it does not flicker.
func _direction(v: Vector2, current: String) -> String:
	if v.length() < 0.001:
		return current
	var horizontal: bool = absf(v.x) > absf(v.y)
	if maxf(absf(v.x), absf(v.y)) < 1.2 * minf(absf(v.x), absf(v.y)):
		horizontal = current == "left" or current == "right"
	if horizontal:
		return "right" if v.x > 0.0 else "left"
	return "down" if v.y > 0.0 else "up"


func _play(move_name: String, speed: float = 1.0) -> void:
	var anim: StringName = StringName(move_name + "_" + _dir)
	sprite.speed_scale = speed
	if PanelAnim.reduced_motion() and move_name != "sprint" and move_name != "shuffle":
		sprite.animation = anim
		sprite.stop()
		return
	if sprite.animation == anim and sprite.is_playing():
		return
	var old: String = String(sprite.animation)
	var frame: int = sprite.frame
	var progress: float = sprite.frame_progress
	sprite.play(anim)
	if old != anim and old.get_slice("_", 0) == move_name and move_name != "tag":
		sprite.set_frame_and_progress(frame, progress)  # same move, new direction: keep the rhythm


func _on_frame_changed() -> void:
	if String(sprite.animation).begins_with("sprint") and (sprite.frame == 2 or sprite.frame == 6):
		_puff()


## Dust on the floor just behind the feet, drawn behind the runner.
func _puff() -> void:
	if _dust_frames == null or PanelAnim.reduced_motion() or not sprite.is_inside_tree():
		return
	var puff: AnimatedSprite2D = AnimatedSprite2D.new()
	puff.sprite_frames = _dust_frames
	puff.centered = false
	var x: int = {"right": -20, "left": 4}.get(_dir, -8)
	var y: int = {"up": 4, "down": -3}.get(_dir, 0)
	puff.offset = Vector2(x, y - 7)
	puff.position = sprite.position + Vector2(0.0, feet_y)
	puff.z_index = sprite.z_index
	puff.animation_finished.connect(puff.queue_free)
	var court: Node = sprite.get_parent()
	court.add_child(puff)
	court.move_child(puff, sprite.get_index())
	puff.play(&"default")
