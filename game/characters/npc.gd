class_name CastNpc
extends CharacterBody2D
## Reusable 2D animated NPC driven by a 72x164 cast sprite sheet (18x41 per frame).
## Origin sits between the feet (offset (-9, -41) at 5x scale) so parent y-sorting works by feet.

@export var sheet: Texture2D
@export var character_name: String = ""
@export var base_walk_speed: float = 160.0

const FW: int = 18
const FH: int = 41
const DIRS: Array[String] = ["down", "left", "right", "up"]  # row order in the sheet
const STOP_EPS: float = 0.5

@onready var _sprite: AnimatedSprite2D = $AnimatedSprite2D

var _facing: String = "down"


func _ready() -> void:
	position = position.round()
	if sheet == null:
		sheet = CastSheets.sheet_for_name(character_name if not character_name.is_empty() else "Ralph")
	_apply_sheet(sheet)


func set_character(name_or_path: String) -> void:
	if name_or_path.begins_with("res://"):
		sheet = CastSheets.sheet_for_path(name_or_path)
	else:
		character_name = name_or_path
		sheet = CastSheets.sheet_for_name(name_or_path)
	if is_node_ready():
		_apply_sheet(sheet)


func _apply_sheet(tex: Texture2D) -> void:
	if _sprite == null or tex == null:
		return
	_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_sprite.centered = false
	_sprite.offset = Vector2(-9, -41)
	_sprite.scale = Vector2(5, 5)
	_sprite.sprite_frames = CastSheets.frames_for_sheet(tex)
	_sprite.play(StringName("idle_" + _facing))


func set_facing(dir: String) -> void:
	if DIRS.has(dir):
		_facing = dir
		if _sprite != null and velocity.length() <= STOP_EPS:
			_sprite.play(StringName("idle_" + _facing))


func _physics_process(_delta: float) -> void:
	var spd: float = velocity.length()
	if spd > STOP_EPS:
		move_and_slide()
		position = position.round()
		if absf(velocity.x) >= absf(velocity.y):
			_facing = "right" if velocity.x > 0.0 else "left"
		else:
			_facing = "down" if velocity.y > 0.0 else "up"
		var anim := StringName("walk_" + _facing)
		if _sprite.animation != anim or not _sprite.is_playing():
			_sprite.play(anim)
		_sprite.speed_scale = maxf(1.0, spd / maxf(1.0, base_walk_speed))
	else:
		var idle_anim := StringName("idle_" + _facing)
		if _sprite.animation != idle_anim:
			_sprite.play(idle_anim)
		_sprite.speed_scale = 1.0
