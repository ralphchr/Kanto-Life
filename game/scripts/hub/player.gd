class_name HubPlayer
extends CharacterBody3D
## Walks the kanto street on the XZ plane with animated PixelSprites billboard.

@export var speed: float = 5.0
## Walkable area: position = (min x, min z), size = (width, depth), in world units.
@export var bounds: Rect2 = Rect2(-17.0, -2.4, 36.0, 5.8)

var _anim_sprite: AnimatedSprite3D = null
var _facing: String = "down"


func _ready() -> void:
	if not is_in_group(&"player"):
		add_to_group(&"player")
	var placeholder: Node3D = get_node_or_null("Sprite") as Node3D
	if placeholder != null:
		placeholder.visible = false
	_anim_sprite = AnimatedSprite3D.new()
	_anim_sprite.sprite_frames = PixelSprites.character_frames(PixelSprites.preset_look(&"player"))
	BlockKit.stand_up(_anim_sprite, PixelSprites.KID_HEIGHT, PixelSprites.PIXEL_SIZE)
	BlockKit.add_shadow(self, PixelSprites.KID_HEIGHT, PixelSprites.PIXEL_SIZE)
	_anim_sprite.add_to_group(&"char_sprites")
	add_child(_anim_sprite)
	_anim_sprite.play(&"idle_down")


func _physics_process(_delta: float) -> void:
	var dir: Vector2 = Input.get_vector("move_left", "move_right", "move_up", "move_down")
	velocity = Vector3(dir.x, 0.0, dir.y) * speed
	move_and_slide()
	position.x = clampf(position.x, bounds.position.x, bounds.end.x)
	position.z = clampf(position.z, bounds.position.y, bounds.end.y)
	_update_anim(dir)


func _update_anim(dir: Vector2) -> void:
	if _anim_sprite == null:
		return
	var moving: bool = dir.length_squared() > 0.01
	if moving:
		if absf(dir.x) >= absf(dir.y):
			_facing = "right" if dir.x > 0.0 else "left"
		else:
			_facing = "down" if dir.y > 0.0 else "up"
	var anim_name: StringName = StringName(("walk_" if moving else "idle_") + _facing)
	if _anim_sprite.animation != anim_name:
		_anim_sprite.play(anim_name)
