class_name PixelSprites
extends RefCounted
## Until Then-inspired slender pixel-art characters (non-chibi proportions: ~1:4 head-to-body,
## neck, sloping shoulders, long legs, asymmetric spiky hair, and colored sel-out outlines).

const ANIMATIONS: Array[StringName] = [
	&"idle_down", &"idle_up", &"idle_left", &"idle_right",
	&"walk_down", &"walk_up", &"walk_left", &"walk_right",
]

const WIDTH: int = 24
const KID_HEIGHT: int = 44
const ADULT_HEIGHT: int = 48
const PIXEL_SIZE: float = 1.0 / 28.0
const IDLE_FRAMES: int = 2
const WALK_FRAMES: int = 4
const IDLE_FPS: float = 2.0
const WALK_FPS: float = 8.0

const HEAD_TOP: int = 4
const HEAD_H: int = 11
const NECK_H: int = 2
const SHOES: Color = Color("3c2c28")


static func preset_look(id: StringName) -> CharacterLook:
	match id:
		&"buboy":
			return CharacterLook.make(Color("e6ac7e"), Color("4a2e1e"), Color("f0b838"), Color("2f5a9a"), 2, false)
		&"tisoy":
			return CharacterLook.make(Color("f0c29c"), Color("6e482e"), Color("3f8a62"), Color("4a4450"), 0, false)
		&"ineng":
			return CharacterLook.make(Color("dea072"), Color("5a3a24"), Color("e85a5a"), Color("4a6858"), 1, false)
		&"tambay":
			return CharacterLook.make(Color("cf8e5c"), Color("2a1a14"), Color("f4ecd8"), Color("3f8a62"), 3, true)
		_:
			return CharacterLook.make(Color("e8ae80"), Color("5c3822"), Color("e89838"), Color("526a5a"), 0, false)


static func character_frames(look: CharacterLook) -> SpriteFrames:
	var frames: SpriteFrames = SpriteFrames.new()
	if frames.has_animation(&"default"):
		frames.remove_animation(&"default")
	for animation: StringName in ANIMATIONS:
		var parts: PackedStringArray = String(animation).split("_")
		var walking: bool = parts[0] == "walk"
		frames.add_animation(animation)
		frames.set_animation_speed(animation, WALK_FPS if walking else IDLE_FPS)
		var count: int = WALK_FRAMES if walking else IDLE_FRAMES
		for step: int in range(count):
			var image: Image = _frame(look, parts[1], walking, step)
			frames.add_frame(animation, ImageTexture.create_from_image(image))
	return frames


static func _frame(look: CharacterLook, direction: String, walking: bool, step: int) -> Image:
	var height: int = ADULT_HEIGHT if look.is_adult else KID_HEIGHT
	var image: Image = Image.create(WIDTH, height, false, Image.FORMAT_RGBA8)
	var side: bool = direction == "left" or direction == "right"
	var bob: int = 0
	if walking and step % 2 == 1:
		bob = -1
	elif not walking and step == 1:
		bob = 1

	var neck_top: int = HEAD_TOP + HEAD_H + bob
	var torso_top: int = neck_top + NECK_H
	var torso_h: int = 14 if look.is_adult else 12
	var hip: int = HEAD_TOP + HEAD_H + NECK_H + torso_h

	if side:
		_side_legs(image, look, hip, walking, step)
		_side_torso(image, look, torso_top, torso_h, walking, step)
	else:
		_front_legs(image, look, hip, walking, step)
		_front_torso(image, look, torso_top, torso_h, walking, step)

	# Slender shaded neck
	_fill(image, Rect2i(10, neck_top, 4, NECK_H + 1), look.skin.darkened(0.18))
	_head(image, look, direction, HEAD_TOP + bob)
	_sel_out_outline(image)
	if direction == "right":
		image.flip_x()
	return image


static func _front_legs(image: Image, look: CharacterLook, hip: int, walking: bool, step: int) -> void:
	var foot_y: int = image.get_height() - 3
	_fill(image, Rect2i(8, hip - 1, 8, 2), look.shorts)
	for leg: int in range(2):
		var lifted: int = 2 if walking and step == leg * 2 else 0
		var lx: int = 8 + leg * 5
		var fy: int = foot_y - lifted
		var leg_len: int = fy - hip
		# Long slender legs: pants/shorts + calf + socks + shoes
		var cloth_h: int = leg_len - 1 if look.is_adult else maxi(5, leg_len / 2)
		_fill(image, Rect2i(lx, hip, 3, leg_len), look.skin)
		_fill(image, Rect2i(lx, hip, 3, cloth_h), look.shorts)
		_fill(image, Rect2i(lx + 2, hip, 1, cloth_h), look.shorts.darkened(0.18))
		_fill(image, Rect2i(lx, fy - 1, 3, 1), Color("ece4d2"))
		_fill(image, Rect2i(lx, fy, 3, 2), SHOES)


static func _side_legs(image: Image, look: CharacterLook, hip: int, walking: bool, step: int) -> void:
	var foot_y: int = image.get_height() - 3
	var leg_len: int = foot_y - hip
	var near_x: int = 10
	var far_x: int = 10
	if walking and step % 2 == 0:
		near_x = 8 if step == 0 else 12
		far_x = 20 - near_x
	var cloth_h: int = leg_len - 1 if look.is_adult else maxi(5, leg_len / 2)
	for pair: Array in [[far_x, true], [near_x, false]]:
		var lx: int = int(pair[0])
		var is_far: bool = bool(pair[1])
		var sk: Color = look.skin.darkened(0.22) if is_far else look.skin
		var sh: Color = look.shorts.darkened(0.22) if is_far else look.shorts
		_fill(image, Rect2i(lx, hip, 3, leg_len), sk)
		_fill(image, Rect2i(lx, hip, 3, cloth_h), sh)
		_fill(image, Rect2i(lx, foot_y - 1, 3, 1), Color("ece4d2"))
		_fill(image, Rect2i(lx, foot_y, 3, 2), SHOES)
	_fill(image, Rect2i(9, hip - 1, 6, 2), look.shorts)


static func _front_torso(image: Image, look: CharacterLook, top: int, length: int, walking: bool, step: int) -> void:
	# Sloping shoulders + open overshirt / collared polo look
	_fill(image, Rect2i(8, top, 8, 2), look.shirt)
	_fill(image, Rect2i(7, top + 1, 10, length - 1), look.shirt)
	# Inner tee & collar V
	_fill(image, Rect2i(10, top, 4, length - 2), look.shirt.lightened(0.28))
	_fill(image, Rect2i(11, top, 2, 2), look.skin)
	# Subtle hem shadow
	_fill(image, Rect2i(7, top + length - 2, 10, 2), look.shirt.darkened(0.18))
	# Slender arms with rolled sleeves
	for arm: int in range(2):
		var swing: int = -1 if walking and step == (1 - arm) * 2 else 0
		var ax: int = 5 + arm * 12
		_fill(image, Rect2i(ax, top + 1 + swing, 2, 5), look.shirt.darkened(0.10))
		_fill(image, Rect2i(ax, top + 6 + swing, 2, length - 5), look.skin)


static func _side_torso(image: Image, look: CharacterLook, top: int, length: int, walking: bool, step: int) -> void:
	_fill(image, Rect2i(9, top, 6, length), look.shirt)
	_fill(image, Rect2i(13, top + 1, 2, length - 2), look.shirt.darkened(0.18))
	var swing: int = 0
	if walking and step % 2 == 0:
		swing = 2 if step == 0 else -2
	_fill(image, Rect2i(10 + swing / 2, top + 1, 3, 5), look.shirt.darkened(0.14))
	_fill(image, Rect2i(10 + swing, top + 6, 2, length - 5), look.skin)


static func _head(image: Image, look: CharacterLook, direction: String, top: int) -> void:
	# Compact, tapered jaw head (non-chibi)
	_fill(image, Rect2i(7, top + 1, 10, HEAD_H - 3), look.skin)
	_fill(image, Rect2i(8, top + HEAD_H - 2, 8, 2), look.skin)
	_fill(image, Rect2i(9, top + HEAD_H - 1, 6, 1), look.skin.darkened(0.16))
	# Right-side face shadow (Until Then shading)
	_fill(image, Rect2i(15, top + 3, 2, HEAD_H - 5), look.skin.darkened(0.14))

	var eye_y: int = top + 6
	var eye_col: Color = Color("342018")
	var brow_col: Color = look.hair.darkened(0.25)
	var mouth_col: Color = look.skin.darkened(0.35)

	if direction == "down":
		# Sleek horizontal Until Then eyes + brows + subtle nose & relaxed mouth
		for ex: int in [8, 13]:
			_fill(image, Rect2i(ex, eye_y - 1, 3, 1), brow_col)
			_fill(image, Rect2i(ex, eye_y, 3, 2), eye_col)
			image.set_pixel(ex, eye_y, Color("f6eee2"))
		image.set_pixel(11, eye_y + 2, look.skin.darkened(0.20))
		_fill(image, Rect2i(11, eye_y + 3, 2, 1), mouth_col)
	elif direction != "up":
		_fill(image, Rect2i(8, eye_y - 1, 3, 1), brow_col)
		_fill(image, Rect2i(8, eye_y, 3, 2), eye_col)
		image.set_pixel(8, eye_y, Color("f6eee2"))
		image.set_pixel(6, eye_y + 2, look.skin)  # nose
		_fill(image, Rect2i(8, eye_y + 3, 2, 1), mouth_col)

	_hair(image, look, direction, top)


static func _hair(image: Image, look: CharacterLook, direction: String, top: int) -> void:
	var front: bool = direction == "down"
	var back: bool = direction == "up"
	var hair: Color = look.hair
	var shine: Color = hair.lightened(0.22)
	var shade: Color = hair.darkened(0.22)

	match look.hair_style:
		0:
			# Asymmetric spiky Until Then hair (like Mark in Image #4)
			_fill(image, Rect2i(7, top, 10, 9 if back else 4), hair)
			_fill(image, Rect2i(9, top - 2, 5, 2), hair)
			_fill(image, Rect2i(12, top - 3, 2, 2), hair)
			# Side spikes
			_fill(image, Rect2i(5, top + 2, 2, 3), hair)
			_fill(image, Rect2i(17, top + 2, 2, 3), shade)
			_fill(image, Rect2i(4, top + 3, 1, 2), hair)
			_fill(image, Rect2i(19, top + 4, 1, 2), shade)
			if front:
				_fill(image, Rect2i(7, top + 4, 2, 2), hair)
				_fill(image, Rect2i(11, top + 3, 2, 3), shade)
				_fill(image, Rect2i(15, top + 4, 2, 2), shade)
			elif not back:
				_fill(image, Rect2i(12, top + 4, 6, 5), hair)
			_fill(image, Rect2i(9, top, 4, 1), shine)
		1:
			# Layered shoulder-length hair (like Nicole in Image #1/#3)
			_fill(image, Rect2i(6, top, 12, 5), hair)
			_fill(image, Rect2i(8, top - 1, 8, 2), hair)
			if back:
				_fill(image, Rect2i(5, top + 2, 14, 12), hair)
			elif front:
				_fill(image, Rect2i(5, top + 3, 2, 11), hair)
				_fill(image, Rect2i(17, top + 3, 2, 11), shade)
				_fill(image, Rect2i(7, top + 4, 3, 2), hair)
				_fill(image, Rect2i(14, top + 4, 3, 2), shade)
			else:
				_fill(image, Rect2i(12, top + 3, 6, 11), hair)
			_fill(image, Rect2i(9, top, 4, 1), shine)
		2:
			# Cap + messy back/side hair
			var cap: Color = look.shorts.lightened(0.22)
			if back:
				_fill(image, Rect2i(7, top + 3, 10, 6), hair)
			elif front:
				_fill(image, Rect2i(6, top + 4, 2, 3), hair)
				_fill(image, Rect2i(16, top + 4, 2, 3), shade)
			else:
				_fill(image, Rect2i(12, top + 4, 5, 5), hair)
			_fill(image, Rect2i(7, top - 1, 10, 4), cap)
			if front:
				_fill(image, Rect2i(6, top + 3, 12, 1), cap.darkened(0.32))
			elif not back:
				_fill(image, Rect2i(4, top + 3, 9, 1), cap.darkened(0.32))
			_fill(image, Rect2i(9, top, 4, 1), cap.lightened(0.28))
		_:
			var fringe: Color = hair.lerp(look.skin, 0.4)
			if back:
				_fill(image, Rect2i(7, top + 7, 10, 3), fringe)
			elif front:
				_fill(image, Rect2i(6, top + 4, 2, 3), fringe)
				_fill(image, Rect2i(16, top + 4, 2, 3), fringe)
			else:
				_fill(image, Rect2i(13, top + 6, 4, 3), fringe)
			_fill(image, Rect2i(9, top + 2, 3, 1), look.skin.lightened(0.25))


static func _sel_out_outline(image: Image) -> void:
	var source: Image = image.duplicate() as Image
	var bounds: Rect2i = Rect2i(Vector2i.ZERO, source.get_size())
	for y: int in range(bounds.size.y):
		for x: int in range(bounds.size.x):
			if source.get_pixel(x, y).a > 0.0:
				continue
			for step: Vector2i in [Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP]:
				var next: Vector2i = Vector2i(x, y) + step
				if bounds.has_point(next):
					var neighbor: Color = source.get_pixelv(next)
					if neighbor.a > 0.0:
						image.set_pixel(x, y, neighbor.darkened(0.45))
						break


static func _fill(image: Image, rect: Rect2i, color: Color) -> void:
	image.fill_rect(rect, color)
