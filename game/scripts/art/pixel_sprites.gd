class_name PixelSprites
extends RefCounted
## Until Then-inspired slender pixel-art characters using PixelShade color ramps,
## colored sel-out outlines, 15 hair styles, varied builds, outfits, and accessories.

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
const WALK_FPS: float = 6.0

const HEAD_TOP: int = 4
const HEAD_H: int = 11
const NECK_H: int = 2


static func frame_height(look: CharacterLook) -> int:
	if look != null and not look.sheet_path.is_empty():
		return CastSheets.FH
	return ADULT_HEIGHT if (look != null and look.is_adult) else KID_HEIGHT


static func preset_look(id: StringName) -> CharacterLook:
	match id:
		&"cg":
			var cg: CharacterLook = CharacterLook.make(Color("d89a6a"), Color("2c1c14"), Color("d62839"), Color("2f4a7a"), 0, false)
			cg.sheet_path = CastSheets.CG_SHEET
			return cg
		&"buboy":
			var b: CharacterLook = CharacterLook.make(Color("d89a6a"), Color("2c1c14"), Color("f0b838"), Color("2f5a9a"), 2, false)
			b.build = 0; b.height_offset = -3; b.face_style = 2; b.outfit_style = 1
			b.shoe_style = 2; b.idle_quirk = 1; b.sheet_path = CastSheets.path_for_id(&"buboy")
			return b
		&"tisoy":
			var t: CharacterLook = CharacterLook.make(Color("f2c6a0"), Color("6e482e"), Color("d62839"), Color("4a4450"), 6, false)
			t.build = 2; t.height_offset = 0; t.face_style = 4; t.outfit_style = 2
			t.bottom_style = 1; t.shoe_style = 1; t.accessory = &"slammer_necklace"; t.festive = &"tinsel"
			t.sheet_path = CastSheets.path_for_id(&"tisoy")
			return t
		&"ineng":
			var i: CharacterLook = CharacterLook.make(Color("c68658"), Color("1c1624"), Color("1f8a52"), Color("343848"), 7, false)
			i.build = 1; i.height_offset = 2; i.face_style = 7; i.outfit_style = 3
			i.accessory = &"hair_tie"; i.festive = &"reindeer"; i.idle_quirk = 2
			i.sheet_path = CastSheets.path_for_id(&"ineng")
			return i
		&"tambay":
			var tb: CharacterLook = CharacterLook.make(Color("c68a60"), Color("2a2326"), Color("f3ede2"), Color("3a684a"), 3, true)
			tb.build = 2; tb.posture = 1; tb.face_style = 5; tb.outfit_style = 4
			tb.shoe_style = 1; tb.accessory = &"towel"; tb.festive = &"tinsel"; tb.idle_quirk = 3
			tb.sheet_path = CastSheets.path_for_id(&"tambay")
			return tb
		&"lola":
			var l: CharacterLook = CharacterLook.make(Color("c68a60"), Color("c8c4bc"), Color("8a5aa8"), Color("5a4468"), 12, true)
			l.height_offset = -3; l.posture = 2; l.face_style = 4; l.outfit_style = 5
			l.bottom_style = 2; l.shoe_style = 1; l.accessory = &"fan"; l.festive = &"scarf"
			l.sheet_path = CastSheets.path_for_id(&"lola")
			return l
		&"tito":
			var tt: CharacterLook = CharacterLook.make(Color("8f5a3a"), Color("2a2326"), Color("efe6d4"), Color("4a4a58"), 14, true)
			tt.build = 3; tt.face_style = 6; tt.outfit_style = 6
			tt.bottom_style = 1; tt.accessory = &"mug"; tt.festive = &"reindeer"
			tt.sheet_path = CastSheets.path_for_id(&"tito")
			return tt
		&"vendor":
			var v: CharacterLook = CharacterLook.make(Color("c68a60"), Color("3f2a22"), Color("5aa0c8"), Color("3f4d75"), 13, true)
			v.outfit_style = 9; v.bottom_style = 1; v.shoe_style = 1; v.accessory = &"ice_candy"; v.festive = &"scarf"
			v.sheet_path = CastSheets.path_for_id(&"vendor")
			return v
		&"customer_0":
			var c0: CharacterLook = CharacterLook.make(Color("d69868"), Color("1e1612"), Color("f4ecd8"), Color("2f5a9a"), 4, false)
			c0.height_offset = -1; c0.outfit_style = 8; c0.bottom_style = 2; c0.accessory = &"backpack"; c0.festive = &"reindeer"
			c0.sheet_path = CastSheets.path_for_id(&"customer_0")
			return c0
		&"customer_1":
			var c1: CharacterLook = CharacterLook.make(Color("e2b086"), Color("3a2418"), Color("d86888"), Color("6a4a58"), 9, true)
			c1.outfit_style = 5; c1.bottom_style = 2; c1.shoe_style = 1; c1.accessory = &"market_bag"; c1.festive = &"sampaguita"
			c1.sheet_path = CastSheets.path_for_id(&"customer_1")
			return c1
		&"customer_2":
			var c2: CharacterLook = CharacterLook.make(Color("a8683e"), Color("1a1622"), Color("4a689a"), Color("2a2e3a"), 11, false)
			c2.height_offset = 1; c2.outfit_style = 7; c2.bottom_style = 1; c2.accessory = &"headphones"; c2.festive = &"tinsel"
			c2.sheet_path = CastSheets.path_for_id(&"customer_2")
			return c2
		&"customer_3":
			var c3: CharacterLook = CharacterLook.make(Color("c6885a"), Color("b8b4aa"), Color("e0d4b8"), Color("5a4a38"), 10, true)
			c3.height_offset = -2; c3.posture = 2; c3.face_style = 6; c3.outfit_style = 6
			c3.bottom_style = 1; c3.shoe_style = 1; c3.accessory = &"salakot"; c3.festive = &"sampaguita"
			c3.sheet_path = CastSheets.path_for_id(&"customer_3")
			return c3
		&"jogger":
			var j: CharacterLook = CharacterLook.make(Color("d89c6e"), Color("1e1824"), Color("3fa0c8"), Color("242834"), 5, true)
			j.build = 1; j.outfit_style = 3; j.accessory = &"headphones"; j.festive = &"tinsel"; j.idle_quirk = 1
			j.sheet_path = CastSheets.path_for_id(&"jogger")
			return j
		&"kite_kid":
			var kk: CharacterLook = CharacterLook.make(Color("e6b288"), Color("4a2e1e"), Color("e86858"), Color("4a6852"), 8, false)
			kk.height_offset = -2; kk.outfit_style = 0; kk.accessory = &"kite"
			kk.sheet_path = CastSheets.path_for_id(&"kite_kid")
			return kk
		&"aling_nena":
			var an: CharacterLook = CharacterLook.make(Color("e2a982"), Color("3f2a22"), Color("3aa6a0"), Color("5a4438"), 9, true)
			an.outfit_style = 5; an.bottom_style = 2; an.shoe_style = 1; an.accessory = &"market_bag"; an.festive = &"sampaguita"; an.idle_quirk = 2
			an.sheet_path = CastSheets.path_for_id(&"aling_nena")
			return an
		&"mang_tonyo":
			var mt: CharacterLook = CharacterLook.make(Color("c68a60"), Color("2a2326"), Color("3f6fc0"), Color("3a3e4c"), 14, true)
			mt.build = 2; mt.face_style = 6; mt.outfit_style = 2; mt.bottom_style = 1; mt.shoe_style = 1; mt.accessory = &"towel"; mt.festive = &"scarf"
			mt.sheet_path = CastSheets.path_for_id(&"mang_tonyo")
			return mt
		&"mom":
			var mom: CharacterLook = CharacterLook.make(Color("e2a982"), Color("2a2326"), Color("2f8a5f"), Color("3a4660"), 11, true)
			mom.build = 1; mom.face_style = 2; mom.outfit_style = 5; mom.bottom_style = 2; mom.shoe_style = 1; mom.festive = &"apron"
			mom.sheet_path = CastSheets.path_for_id(&"mom")
			return mom
		&"crowd_0":
			var cr0: CharacterLook = CharacterLook.make(Color("c68a60"), Color("c8c4bc"), Color("7a5296"), Color("4a3858"), 1, true)
			cr0.sheet_path = CastSheets.path_for_id(&"crowd_0")
			return cr0
		&"crowd_1":
			var cr1: CharacterLook = CharacterLook.make(Color("8f5a3a"), Color("2a2326"), Color("efe6d4"), Color("5a5a68"), 0, true)
			cr1.sheet_path = CastSheets.path_for_id(&"crowd_1")
			return cr1
		&"crowd_2":
			var cr2: CharacterLook = CharacterLook.make(Color("e2a982"), Color("3f2a22"), Color("e0a92e"), Color("7a2f3c"), 1, true)
			cr2.sheet_path = CastSheets.path_for_id(&"crowd_2")
			return cr2
		&"crowd_3":
			var cr3: CharacterLook = CharacterLook.make(Color("c68a60"), Color("2a2326"), Color("3f6fc0"), Color("2a3552"), 2, true)
			cr3.sheet_path = CastSheets.path_for_id(&"crowd_3")
			return cr3
		_:
			var p: CharacterLook = CharacterLook.make(Color("e8ae80"), Color("4e2e1a"), Color("d62839"), Color("466052"), 0, false)
			p.outfit_style = 0; p.bottom_style = 3; p.accessory = &"backpack"
			p.sheet_path = CastSheets.path_for_id(&"player")
			return p


## Street walkers: the kids and CG have animation sheets, everyone else keeps character_frames.
static func street_frames(look: CharacterLook) -> SpriteFrames:
	var sheet: String = "" if look == null else CastSheets.anim_path(look.sheet_path)
	if sheet.is_empty():
		return character_frames(look)
	return CastFrames.build(load(sheet) as Texture2D, CastSheets.walk_style(look.sheet_path), PIXEL_SIZE)


## Frame height that goes with street_frames. Shadows keep frame_height.
static func street_height(look: CharacterLook) -> int:
	if look != null and not CastSheets.anim_path(look.sheet_path).is_empty():
		return CastFrames.FH
	return frame_height(look)


static func character_frames(look: CharacterLook) -> SpriteFrames:
	if look != null and not look.sheet_path.is_empty():
		return CastSheets.frames_for_path(look.sheet_path)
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
	if look != null and not look.sheet_path.is_empty():
		return CastSheets.frame_image(look.sheet_path, direction, walking, step)
	var height: int = ADULT_HEIGHT if look.is_adult else KID_HEIGHT
	var image: Image = Image.create(WIDTH, height, false, Image.FORMAT_RGBA8)
	var side: bool = direction == "left" or direction == "right"

	var bob: int = 0
	if walking and step % 2 == 1:
		bob = -1
	elif not walking and step == 1:
		bob = 1 if look.idle_quirk != 1 else -1

	var h_off: int = clampi(-look.height_offset, -3, 3)
	var head_y: int = clampi(HEAD_TOP + bob + h_off + (1 if look.posture == 2 else 0), 2, 9)
	var neck_top: int = head_y + HEAD_H
	var torso_top: int = neck_top + NECK_H
	var torso_h: int = (14 if look.is_adult else 12) - (1 if look.height_offset < 0 else 0)
	var hip: int = torso_top + torso_h

	var skin_r: Array[Color] = PixelShade.skin_ramp(look.skin)
	var shirt_r: Array[Color] = PixelShade.cloth_ramp(look.shirt)
	var shorts_r: Array[Color] = PixelShade.denim_ramp(look.shorts)
	var hair_r: Array[Color] = PixelShade.hair_ramp(look.hair)

	# Backpack behind body on down/side views
	if look.accessory == &"backpack" and direction != "up":
		_draw_backpack(image, direction, torso_top, torso_h)

	if side:
		_side_legs(image, look, hip, walking, step, skin_r, shorts_r)
		_side_torso(image, look, torso_top, torso_h, walking, step, skin_r, shirt_r)
	else:
		_front_legs(image, look, hip, walking, step, skin_r, shorts_r)
		_front_torso(image, look, torso_top, torso_h, walking, step, skin_r, shirt_r, direction == "up")

	if look.accessory == &"backpack" and direction == "up":
		_draw_backpack(image, direction, torso_top, torso_h)

	# Shaded neck + chin ambient occlusion
	_fill(image, Rect2i(10, neck_top, 4, NECK_H + 1), skin_r[1])
	_fill(image, Rect2i(10, neck_top, 4, 1), skin_r[0])

	_head(image, look, direction, head_y, skin_r, hair_r)
	_draw_accessories(image, look, direction, head_y, torso_top, torso_h)

	PixelShade.sel_out(image)
	PixelShade.cleanup(image)
	if direction == "right":
		image.flip_x()
	return image


static func _torso_half_w(build: int) -> int:
	match build:
		1: return 4   # lean
		2: return 5   # stocky
		3: return 6   # heavy-set
		_: return 5


static func _front_legs(image: Image, look: CharacterLook, hip: int, walking: bool, step: int, skin_r: Array[Color], shorts_r: Array[Color]) -> void:
	var foot_y: int = image.get_height() - 3
	var hw: int = _torso_half_w(look.build)
	_fill(image, Rect2i(12 - hw + 1, hip - 1, hw * 2 - 2, 2), shorts_r[1])

	if look.bottom_style == 2:
		# Skirt / daster hem
		_fill(image, Rect2i(12 - hw, hip, hw * 2, 5), shorts_r[2])
		_fill(image, Rect2i(12 + hw - 2, hip, 2, 5), shorts_r[1])

	for leg: int in range(2):
		var lifted: int = 2 if walking and step == leg * 2 else 0
		var lx: int = 8 + leg * 5
		var fy: int = foot_y - lifted
		var leg_len: int = maxi(4, fy - hip)
		@warning_ignore("integer_division")
		var cloth_h: int = leg_len - 1 if look.bottom_style == 1 else maxi(4, leg_len / 2)
		_fill(image, Rect2i(lx, hip, 3, leg_len), skin_r[2])
		_fill(image, Rect2i(lx + 2, hip, 1, leg_len), skin_r[1])
		if look.bottom_style != 2:
			_fill(image, Rect2i(lx, hip, 3, cloth_h), shorts_r[2])
			_fill(image, Rect2i(lx + 2, hip, 1, cloth_h), shorts_r[1])
			if look.bottom_style == 3:
				_fill(image, Rect2i(lx, hip + cloth_h - 1, 3, 1), shorts_r[3])
		_draw_shoe(image, lx, fy, look.shoe_style, leg == 1)


static func _side_legs(image: Image, look: CharacterLook, hip: int, walking: bool, step: int, skin_r: Array[Color], shorts_r: Array[Color]) -> void:
	var foot_y: int = image.get_height() - 3
	var leg_len: int = maxi(4, foot_y - hip)
	var near_x: int = 10
	var far_x: int = 10
	if walking and step % 2 == 0:
		near_x = 8 if step == 0 else 12
		far_x = 20 - near_x
	@warning_ignore("integer_division")
	var cloth_h: int = leg_len - 1 if look.bottom_style == 1 else maxi(4, leg_len / 2)
	for pair: Array in [[far_x, true], [near_x, false]]:
		var lx: int = int(pair[0])
		var is_far: bool = bool(pair[1])
		var sk: Color = skin_r[1] if is_far else skin_r[2]
		var sh: Color = shorts_r[1] if is_far else shorts_r[2]
		_fill(image, Rect2i(lx, hip, 3, leg_len), sk)
		_fill(image, Rect2i(lx, hip, 3, cloth_h), sh)
		_draw_shoe(image, lx, foot_y, look.shoe_style, false)
	_fill(image, Rect2i(9, hip - 1, 6, 2), shorts_r[1])


static func _draw_shoe(image: Image, lx: int, fy: int, shoe_style: int, untied: bool) -> void:
	if shoe_style == 3:  # bare feet
		return
	if shoe_style == 1:  # tsinelas
		_fill(image, Rect2i(lx, fy + 1, 3, 1), Color("3c689a"))
		image.set_pixel(lx + 1, fy, Color("f0e6d2"))
		return
	_fill(image, Rect2i(lx, fy - 1, 3, 1), Color("ece4d2"))
	_fill(image, Rect2i(lx, fy, 3, 2), Color("3c2c28"))
	if shoe_style == 2 and untied:
		image.set_pixel(lx + 2, fy + 1, Color("f4ecd8"))  # untied lace


static func _front_torso(image: Image, look: CharacterLook, top: int, length: int, walking: bool, step: int, skin_r: Array[Color], shirt_r: Array[Color], is_back: bool) -> void:
	var hw: int = _torso_half_w(look.build)
	var x0: int = 12 - hw
	var w: int = hw * 2
	var slump: int = 1 if look.posture >= 1 else 0

	# Base torso cel-shaded
	PixelShade.shade_box(image, Rect2i(x0, top + slump, w, length), shirt_r)
	# Hem ambient occlusion
	_fill(image, Rect2i(x0, top + slump + length - 1, w, 1), shirt_r[0])

	# Outfit-specific details
	match look.outfit_style:
		0:  # Open polo/overshirt + inner tee + small pog print
			if not is_back:
				_fill(image, Rect2i(10, top + slump, 4, length - 1), shirt_r[4])
				_fill(image, Rect2i(11, top + slump, 2, 2), skin_r[2])
				image.set_pixel(9, top + slump + 4, Color("f0b838"))
		1:  # Oversized basketball jersey (Buboy)
			_fill(image, Rect2i(x0 - 1, top + slump, w + 2, length + 1), shirt_r[2])
			_fill(image, Rect2i(x0 - 1, top + slump, w + 2, 1), shirt_r[3])
			if not is_back:
				_fill(image, Rect2i(11, top + slump + 3, 2, 4), Color("2f5a9a"))  # jersey number stripe
		2:  # Tucked-in polo with collar
			if not is_back:
				_fill(image, Rect2i(10, top + slump, 4, 2), shirt_r[4])
				_fill(image, Rect2i(11, top + slump + 2, 2, 2), shirt_r[1])
		4:  # Sando (tank top) - exposed shoulders
			_fill(image, Rect2i(x0, top + slump, 2, 3), skin_r[2])
			_fill(image, Rect2i(x0 + w - 2, top + slump, 2, 3), skin_r[1])
		5:  # Floral daster
			_fill(image, Rect2i(x0, top + slump + 3, w, length - 3), shirt_r[2])
			image.set_pixel(x0 + 2, top + slump + 5, Color("f0e088"))
			image.set_pixel(x0 + w - 3, top + slump + 7, Color("f0e088"))
		6:  # Unbuttoned barong over sando
			if not is_back:
				_fill(image, Rect2i(10, top + slump, 4, length), Color("f4ecd8"))
				_fill(image, Rect2i(10, top + slump + 2, 1, length - 3), shirt_r[1])
				_fill(image, Rect2i(13, top + slump + 2, 1, length - 3), shirt_r[1])
		7:  # Hoodie with pocket
			_fill(image, Rect2i(x0 + 1, top + slump, w - 2, 2), shirt_r[1])
			if not is_back:
				_fill(image, Rect2i(x0 + 2, top + slump + length - 4, w - 4, 3), shirt_r[1])
		9:  # Apron over shirt
			if not is_back:
				_fill(image, Rect2i(x0 + 2, top + slump + 2, w - 4, length - 1), Color("f4ecd8"))

	# Arms (respecting idle_quirk == 2 arms crossed & sleeveless/sando)
	var sleeveless: bool = look.outfit_style in [1, 3, 4]
	if not is_back and look.idle_quirk == 2 and not walking:
		_fill(image, Rect2i(x0 + 1, top + 4, w - 2, 2), skin_r[2])
		_fill(image, Rect2i(x0 + 1, top + 5, w - 2, 1), skin_r[1])
		return

	for arm: int in range(2):
		var swing: int = -1 if walking and step == (1 - arm) * 2 else 0
		var ax: int = x0 - 2 + arm * (w + 2)
		var arm_col: Color = skin_r[2] if arm == 0 else skin_r[1]
		if not sleeveless:
			_fill(image, Rect2i(ax, top + slump + 1 + swing, 2, 5), shirt_r[2] if arm == 0 else shirt_r[1])
			_fill(image, Rect2i(ax, top + slump + 6 + swing, 2, length - 5), arm_col)
		else:
			_fill(image, Rect2i(ax, top + slump + 1 + swing, 2, length - 1), arm_col)


static func _side_torso(image: Image, look: CharacterLook, top: int, length: int, walking: bool, step: int, skin_r: Array[Color], shirt_r: Array[Color]) -> void:
	var slump: int = 1 if look.posture >= 1 else 0
	PixelShade.shade_cylinder(image, Rect2i(9, top + slump, 6, length), shirt_r)
	var swing: int = 0
	if walking and step % 2 == 0:
		swing = 2 if step == 0 else -2
	var sleeveless: bool = look.outfit_style in [1, 3, 4]
	if not sleeveless:
		@warning_ignore("integer_division")
		_fill(image, Rect2i(10 + swing / 2, top + slump + 1, 3, 5), shirt_r[1])
		_fill(image, Rect2i(10 + swing, top + slump + 6, 2, length - 5), skin_r[2])
	else:
		_fill(image, Rect2i(10 + swing, top + slump + 1, 2, length - 1), skin_r[2])


static func _head(image: Image, look: CharacterLook, direction: String, top: int, skin_r: Array[Color], hair_r: Array[Color]) -> void:
	_fill(image, Rect2i(7, top + 1, 10, HEAD_H - 3), skin_r[2])
	_fill(image, Rect2i(8, top + HEAD_H - 2, 8, 2), skin_r[2])
	_fill(image, Rect2i(9, top + HEAD_H - 1, 6, 1), skin_r[1])
	_fill(image, Rect2i(15, top + 3, 2, HEAD_H - 5), skin_r[1])  # right-side shade

	var eye_y: int = top + 6
	var eye_col: Color = Color("2e1c16")
	var brow_col: Color = hair_r[0]
	var mouth_col: Color = skin_r[0]

	if direction == "down":
		for ex: int in [8, 13]:
			_fill(image, Rect2i(ex, eye_y - 1, 3, 1), brow_col)
			_fill(image, Rect2i(ex, eye_y, 3, 2), eye_col)
			image.set_pixel(ex, eye_y, Color("f6eee2"))
		# Glasses
		if look.face_style == 4:
			_fill(image, Rect2i(7, eye_y, 1, 2), Color("3a4458"))
			_fill(image, Rect2i(11, eye_y, 2, 1), Color("3a4458"))
			_fill(image, Rect2i(16, eye_y, 1, 2), Color("3a4458"))
		image.set_pixel(11, eye_y + 2, skin_r[1])
		# Mouth variations
		if look.face_style == 2:  # missing front tooth grin
			_fill(image, Rect2i(10, eye_y + 3, 4, 2), Color("f4ecd8"))
			image.set_pixel(12, eye_y + 3, Color("8a3832"))
		elif look.face_style in [1, 7]:  # confident smirk
			_fill(image, Rect2i(11, eye_y + 3, 3, 1), mouth_col)
			image.set_pixel(13, eye_y + 2, mouth_col)
		else:
			_fill(image, Rect2i(11, eye_y + 3, 2, 1), mouth_col)
		if look.face_style == 5:  # stubble
			_fill(image, Rect2i(9, eye_y + 4, 6, 1), skin_r[0])
		elif look.face_style == 6:  # mustache
			_fill(image, Rect2i(10, eye_y + 2, 4, 1), hair_r[1])
		elif look.face_style == 7:  # chin scar
			image.set_pixel(13, eye_y + 4, Color("e8a89a"))
	elif direction != "up":
		_fill(image, Rect2i(8, eye_y - 1, 3, 1), brow_col)
		_fill(image, Rect2i(8, eye_y, 3, 2), eye_col)
		image.set_pixel(8, eye_y, Color("f6eee2"))
		image.set_pixel(6, eye_y + 2, skin_r[2])
		_fill(image, Rect2i(8, eye_y + 3, 2, 1), mouth_col)

	_hair(image, look, direction, top, hair_r)


static func _hair(image: Image, look: CharacterLook, direction: String, top: int, hair_r: Array[Color]) -> void:
	var front: bool = direction == "down"
	var back: bool = direction == "up"
	var side: bool = not front and not back
	var h: Color = hair_r[2]
	var sh: Color = hair_r[1]
	var hi: Color = hair_r[3]

	match look.hair_style:
		0:  # Tousled spiky Until Then hair
			_fill(image, Rect2i(7, top, 10, 9 if back else 4), h)
			_fill(image, Rect2i(9, top - 2, 5, 2), h)
			_fill(image, Rect2i(12, top - 3, 2, 2), h)
			_fill(image, Rect2i(5, top + 2, 2, 3), h)
			_fill(image, Rect2i(17, top + 2, 2, 3), sh)
			if front:
				_fill(image, Rect2i(7, top + 4, 2, 2), h)
				_fill(image, Rect2i(11, top + 3, 2, 3), sh)
				_fill(image, Rect2i(15, top + 4, 2, 2), sh)
			elif not back:
				_fill(image, Rect2i(12, top + 4, 6, 5), h)
			_fill(image, Rect2i(9, top, 4, 1), hi)
		1, 9:  # Long / braid
			_fill(image, Rect2i(6, top, 12, 5), h)
			if back:
				_fill(image, Rect2i(5, top + 2, 14, 12), h)
			elif front:
				_fill(image, Rect2i(5, top + 3, 2, 11), h)
				_fill(image, Rect2i(17, top + 3, 2, 11), sh)
			else:
				_fill(image, Rect2i(12, top + 3, 6, 11), h)
			_fill(image, Rect2i(9, top, 4, 1), hi)
		2:  # Cap (forward or backward)
			var cap_r: Array[Color] = PixelShade.cloth_ramp(look.shorts.lightened(0.18))
			_fill(image, Rect2i(7, top - 1, 10, 4), cap_r[2])
			if look.accessory == &"backward_cap":
				_fill(image, Rect2i(15, top + 2, 4, 2), cap_r[1])
				if front:
					_fill(image, Rect2i(7, top + 3, 10, 2), h)
			elif front:
				_fill(image, Rect2i(6, top + 3, 12, 1), cap_r[1])
			elif not back:
				_fill(image, Rect2i(4, top + 3, 9, 1), cap_r[1])
			_fill(image, Rect2i(9, top, 4, 1), cap_r[3])
		3, 10:  # Bald / buzzed
			if back:
				_fill(image, Rect2i(7, top + 7, 10, 3), sh)
			_fill(image, Rect2i(9, top + 2, 3, 1), PixelShade.skin_ramp(look.skin)[3])
		4:  # Bowl cut
			_fill(image, Rect2i(6, top, 12, 5), h)
			_fill(image, Rect2i(6, top + 4, 12, 1), sh)
			_fill(image, Rect2i(9, top + 1, 4, 1), hi)
		5:  # Spiky crew
			_fill(image, Rect2i(7, top, 10, 4), h)
			for sx: int in [8, 11, 14]:
				_fill(image, Rect2i(sx, top - 2, 2, 2), h)
			_fill(image, Rect2i(9, top, 4, 1), hi)
		6:  # Neat side part (Tisoy)
			_fill(image, Rect2i(7, top, 10, 4), h)
			if front:
				_fill(image, Rect2i(7, top + 3, 6, 2), h)
				_fill(image, Rect2i(14, top + 2, 3, 2), sh)
			_fill(image, Rect2i(8, top + 1, 4, 1), hi)
		7:  # High ponytail with red tie (Ineng)
			_fill(image, Rect2i(6, top, 12, 5), h)
			_fill(image, Rect2i(10, top - 3, 4, 3), h)
			_fill(image, Rect2i(11, top - 1, 2, 1), Color("e04040"))
			if back or side:
				_fill(image, Rect2i(13 if side else 10, top - 2, 4, 9), sh)
			_fill(image, Rect2i(9, top, 4, 1), hi)
		8:  # Twin buns / pigtails
			_fill(image, Rect2i(7, top, 10, 4), h)
			_fill(image, Rect2i(4, top + 1, 3, 4), h)
			_fill(image, Rect2i(17, top + 1, 3, 4), sh)
			_fill(image, Rect2i(9, top, 4, 1), hi)
		11:  # Undercut
			_fill(image, Rect2i(7, top - 1, 10, 5), h)
			_fill(image, Rect2i(6, top + 3, 1, 3), sh)
			_fill(image, Rect2i(17, top + 3, 1, 3), sh)
			_fill(image, Rect2i(9, top, 4, 1), hi)
		12:  # Lola gray bun
			_fill(image, Rect2i(7, top, 10, 4), h)
			_fill(image, Rect2i(10, top - 3, 4, 3), sh)
			_fill(image, Rect2i(9, top + 1, 4, 1), hi)
		13:  # Headscarf / bandana
			_fill(image, Rect2i(6, top, 12, 5), Color("d85a48"))
			_fill(image, Rect2i(8, top + 1, 4, 1), Color("f28a72"))
		_:  # 14: Slicked-back Tito
			_fill(image, Rect2i(7, top, 10, 4), h)
			_fill(image, Rect2i(8, top - 1, 8, 2), hi)


static func _draw_backpack(image: Image, direction: String, torso_top: int, torso_h: int) -> void:
	var pack_r: Array[Color] = PixelShade.cloth_ramp(Color("3f6a8a"))
	if direction == "up":
		PixelShade.shade_box(image, Rect2i(8, torso_top + 1, 8, torso_h - 2), pack_r)
	elif direction == "left" or direction == "right":
		PixelShade.shade_box(image, Rect2i(14, torso_top + 1, 4, torso_h - 2), pack_r)
	else:
		_fill(image, Rect2i(6, torso_top + 1, 1, 4), pack_r[1])
		_fill(image, Rect2i(17, torso_top + 1, 1, 4), pack_r[1])


static func _draw_accessories(image: Image, look: CharacterLook, _direction: String, head_y: int, torso_top: int, torso_h: int) -> void:
	match look.accessory:
		&"slammer_necklace":
			_fill(image, Rect2i(11, torso_top + 2, 2, 2), Color("d8dce4"))
		&"towel":
			_fill(image, Rect2i(6, torso_top, 3, 6), Color("f4ecd8"))
			_fill(image, Rect2i(6, torso_top + 4, 3, 2), Color("d8d0bc"))
		&"fan":
			_fill(image, Rect2i(3, torso_top + 5, 3, 4), Color("e8b858"))
		&"mug":
			_fill(image, Rect2i(17, torso_top + 5, 3, 3), Color("f4ecd8"))
		&"salakot":
			_fill(image, Rect2i(4, head_y, 16, 2), Color("c89a58"))
			_fill(image, Rect2i(8, head_y - 2, 8, 2), Color("d8ae68"))
		&"headphones":
			_fill(image, Rect2i(5, head_y + 3, 2, 4), Color("2c303a"))
			_fill(image, Rect2i(17, head_y + 3, 2, 4), Color("2c303a"))
		&"market_bag":
			_fill(image, Rect2i(3, torso_top + torso_h - 2, 4, 5), Color("4ea86a"))
		&"ice_candy":
			_fill(image, Rect2i(4, torso_top + 5, 2, 4), Color("70d8f0"))
		&"kite":
			_fill(image, Rect2i(18, torso_top - 4, 4, 5), Color("e84a40"))
	_draw_festive(image, look.festive, _direction, head_y, torso_top, torso_h)


## Christmas dressing: antlers, scarf, flower garland, tinsel and a festive apron. Drawn last.
## CG's Santa hat lives only in res://characters/sprites/cg_santa.png.
static func _draw_festive(image: Image, festive: StringName, direction: String, head_y: int, torso_top: int, torso_h: int) -> void:
	var red: Color = Color("d62839")
	var dark_red: Color = Color("8e1b2b")
	var green: Color = Color("1f6b45")
	var gold: Color = Color("ffc857")
	var white: Color = Color("fff8ec")
	match festive:
		&"reindeer":
			_fill(image, Rect2i(7, head_y + 1, 10, 1), Color("5b3a28"))
			var antler: Color = Color("e8a850")
			for x: int in [7, 16]:
				_fill(image, Rect2i(x, head_y - 3, 1, 4), antler)
			_dot(image, 6, head_y - 2, antler)
			_dot(image, 17, head_y - 2, antler)
			_dot(image, 8, head_y - 3, antler)
			_dot(image, 15, head_y - 3, antler)
		&"scarf":
			_fill(image, Rect2i(7, torso_top - 1, 10, 2), red)
			for x: int in range(8, 17, 2):
				_dot(image, x, torso_top, green)
			_fill(image, Rect2i(13, torso_top + 1, 2, 5), red)
			_fill(image, Rect2i(13, torso_top + 3, 2, 1), green)
			_fill(image, Rect2i(13, torso_top + 6, 2, 1), gold)
		&"sampaguita":
			var leaf: Color = Color("9fd6a0")
			var row: Array[Vector2i] = [Vector2i(7, 0), Vector2i(8, 1), Vector2i(9, 2), Vector2i(10, 3), Vector2i(11, 3), Vector2i(12, 3), Vector2i(13, 3), Vector2i(14, 2), Vector2i(15, 1), Vector2i(16, 0)]
			for i: int in range(row.size()):
				_dot(image, row[i].x, torso_top + row[i].y, white if i % 2 == 0 else leaf)
		&"tinsel":
			for x: int in range(7, 17):
				_dot(image, x, torso_top - 1, gold if x % 2 == 0 else red)
				_dot(image, x, torso_top, red if x % 2 == 0 else gold)
			_fill(image, Rect2i(7, torso_top + 1, 1, 5), gold)
			_fill(image, Rect2i(16, torso_top + 1, 1, 5), red)
			_dot(image, 7, torso_top + 6, red)
			_dot(image, 16, torso_top + 6, gold)
		&"apron":
			if direction != "up":
				_fill(image, Rect2i(8, torso_top + 3, 8, torso_h - 3), red)
				_fill(image, Rect2i(8, torso_top + torso_h - 1, 8, 1), green)
				_fill(image, Rect2i(8, torso_top + 3, 8, 1), dark_red)
				_dot(image, 10, torso_top + 6, white)
				_dot(image, 13, torso_top + 8, white)
				_dot(image, 11, torso_top + 9, gold)
				_fill(image, Rect2i(12, torso_top + 3, 2, 1), gold)


## One pixel, skipped when it falls outside the picture (a short kid's hat can reach above row 0).
static func _dot(image: Image, x: int, y: int, color: Color) -> void:
	if x >= 0 and y >= 0 and x < image.get_width() and y < image.get_height():
		image.set_pixel(x, y, color)


static func _fill(image: Image, rect: Rect2i, color: Color) -> void:
	image.fill_rect(rect, color)
