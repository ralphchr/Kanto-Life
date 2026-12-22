class_name Hangout
extends Node3D
## The player's hangout on the bench: walks over, sits down and plays a loop of small pixel
## activities (eating, napping, laughing, looking around, waving). The hub owns the clock and the
## speed-up; this node only draws. It runs on real time, so it is never sped up itself.

signal seated

const SIT_DROP: int = 3  # rows the upper body sinks when sitting
const LEG_ROWS_CUT: int = 3  # leg rows squashed away (knees pulled up)
const SEAT_LIFT: float = 0.05
const WALK_SPEED: float = 2.4
const ACTIVITY_SECONDS: Vector2 = Vector2(3.0, 5.0)
const WAVE_RANGE: float = 4.5
const DARK: Color = Color("2e1c16")
const BREAD: Color = Color("d9a35a")
const BREAD_EDGE: Color = Color("a8742f")
const BUBBLE_ON: Color = Color("fffaf0")

var _player: HubPlayer = null
var _npcs: Node = null
var _sprite: AnimatedSprite3D = null
var _tween: Tween = null
var _state: StringName = &""
var _timer: float = 0.0
var _fx_timer: float = 0.0
var _is_seated: bool = false
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()
var _head_y: int = 4


func is_seated() -> bool:
	return _is_seated


## Walks the player to the seat, then swaps them for the sitting sprite.
func begin(player: HubPlayer, npcs: Node) -> void:
	_player = player
	_npcs = npcs
	_rng.randomize()
	_build_sprite()
	var seat: Vector3 = global_position
	var start: Vector3 = player.global_position
	var duration: float = maxf(0.25, Vector2(seat.x - start.x, seat.z - start.z).length() / WALK_SPEED)
	var dir: Vector2 = Vector2(seat.x - start.x, seat.z - start.z).normalized()
	_tween = create_tween()
	_tween.tween_method(func(t: float) -> void:
		player.global_position = start.lerp(seat, t)
		player.call("_update_anim", dir * WALK_SPEED), 0.0, 1.0, duration)
	_tween.tween_callback(_sit)


## Stands the player back up in front of the bench and frees this node.
func end() -> void:
	if _tween != null:
		_tween.kill()
	_lookout(false)
	if _player != null and is_instance_valid(_player):
		if _is_seated:  # still walking over: they stop where they are
			_player.global_position = Vector3(global_position.x, 0.0, minf(global_position.z + 0.8, 0.0))
		_player.visible = true
		_player.call("stop_walking")
	queue_free()


func _sit() -> void:
	_player.call("stop_walking")
	_player.visible = false
	_sprite.visible = true
	_is_seated = true
	SoundBank.play_sfx(&"cloth_rustle", self)
	_set_state(&"look")
	_lookout(true)
	seated.emit()


## While sitting, the street camera looks out over the roofs.
func _lookout(on: bool) -> void:
	var camera: StreetCamera = get_viewport().get_camera_3d() as StreetCamera
	if camera != null:
		camera.set_lookout(on)


func _process(delta: float) -> void:
	if not _is_seated:
		return
	_timer -= delta
	if _timer <= 0.0:
		_pick_activity()
	_fx_timer -= delta
	if _fx_timer <= 0.0:
		_emit_effect()


func _pick_activity() -> void:
	var pool: Array[StringName] = [&"eat", &"nap", &"laugh", &"look"]
	if _npc_nearby():
		pool.append(&"wave")
		pool.append(&"wave")
	pool.erase(_state)
	_set_state(pool[_rng.randi() % pool.size()])


func _npc_nearby() -> bool:
	if _npcs == null:
		return false
	for npc: Node in _npcs.get_children():
		var n3: Node3D = npc as Node3D
		if n3 != null and n3.visible and Vector2(n3.global_position.x - global_position.x, n3.global_position.z - global_position.z).length() < WAVE_RANGE:
			return true
	return false


func _set_state(state: StringName) -> void:
	_state = state
	_timer = _rng.randf_range(ACTIVITY_SECONDS.x, ACTIVITY_SECONDS.y)
	_fx_timer = 0.0
	_sprite.play(state)
	if state == &"laugh":
		SoundBank.play_sfx(&"bottlecap_pop", self).volume_db = -16.0


## One floating bubble or particle for the current activity, then waits for the next one.
func _emit_effect() -> void:
	match _state:
		&"nap":
			_float_up(_text_texture("ZZ", Color("5a78c8")), Vector3(0.3, 1.2, 0.0), 1.6)
			_fx_timer = 1.1
		&"laugh":
			_float_up(_text_texture("HA HA", Color("d8542a")), Vector3(0.45, 1.25, 0.0), 1.2)
			for i: int in range(4):
				var spark: Vector3 = Vector3(_rng.randf_range(-0.55, 0.55), _rng.randf_range(0.9, 1.5), 0.0)
				_float_up(_sparkle_texture(), spark, 0.7)
			_fx_timer = 1.3
		&"eat":
			SoundBank.play_sfx(&"pickup", self).volume_db = -14.0
			for i: int in range(3):
				_fall(_crumb_texture(), Vector3(_rng.randf_range(-0.12, 0.12), 0.85, 0.02))
			_fx_timer = 1.0
		&"wave":
			_float_up(_text_texture("HI!", Color("2f8f4a")), Vector3(0.45, 1.25, 0.0), 1.2)
			_fx_timer = 99.0
		_:
			_fx_timer = 99.0


func _float_up(tex: Texture2D, from: Vector3, rise: float) -> void:
	var s: Sprite3D = _overlay(tex, from)
	var tw: Tween = s.create_tween().set_parallel(true)
	tw.tween_property(s, "position:y", from.y if PanelAnim.reduced_motion() else from.y + 0.5 * rise, 1.4)
	tw.tween_property(s, "modulate:a", 0.0, 1.4).set_delay(0.6)
	tw.chain().tween_callback(s.queue_free)


func _fall(tex: Texture2D, from: Vector3) -> void:
	var s: Sprite3D = _overlay(tex, from)
	var tw: Tween = s.create_tween().set_parallel(true)
	tw.tween_property(s, "position:y", from.y if PanelAnim.reduced_motion() else 0.3, 0.9)
	tw.tween_property(s, "modulate:a", 0.0, 0.9).set_delay(0.5)
	tw.chain().tween_callback(s.queue_free)


func _overlay(tex: Texture2D, pos: Vector3) -> Sprite3D:
	var s: Sprite3D = Sprite3D.new()
	s.texture = tex
	s.pixel_size = PixelSprites.PIXEL_SIZE * 1.5
	s.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	s.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	s.shaded = false
	s.no_depth_test = true
	s.render_priority = 10
	s.position = pos
	add_child(s)
	return s


# ---- pixel art -------------------------------------------------------------------------------

func _build_sprite() -> void:
	var look: CharacterLook = PixelSprites.preset_look(&"player")
	var height_px: int = PixelSprites.frame_height(look)
	_head_y = clampi(PixelSprites.HEAD_TOP + clampi(-look.height_offset, -3, 3) + (1 if look.posture == 2 else 0), 2, 9)
	var base: Image = _sit_base(look)
	var skin: Color = PixelShade.skin_ramp(look.skin)[1]
	var frames: SpriteFrames = SpriteFrames.new()
	if frames.has_animation(&"default"):
		frames.remove_animation(&"default")
	_add_anim(frames, &"look", [_head_shift(base, 0, 0), _head_shift(base, -1, 0), _head_shift(base, -1, 0),
		_head_shift(base, 0, 0), _head_shift(base, 1, 0), _head_shift(base, 1, 0)], 2.0)
	_add_anim(frames, &"nap", [_nap(base, 1, 1, skin), _nap(base, 1, 2, skin)], 1.0)
	_add_anim(frames, &"laugh", [_laugh(base, 0, skin), _laugh(base, -1, skin)], 6.0)
	_add_anim(frames, &"eat", [_eat(base, false, skin), _eat(base, true, skin), _eat(base, true, skin), _eat(base, false, skin)], 2.5)
	_add_anim(frames, &"wave", [_wave(base, 0, skin), _wave(base, 1, skin)], 4.0)
	_sprite = AnimatedSprite3D.new()
	_sprite.sprite_frames = frames
	BlockKit.stand_up(_sprite, height_px, PixelSprites.PIXEL_SIZE)
	_sprite.position.y += SEAT_LIFT
	_sprite.add_to_group(&"char_sprites")
	_sprite.visible = false
	add_child(_sprite)
	BlockKit.add_shadow(self, height_px, PixelSprites.PIXEL_SIZE)


func _add_anim(frames: SpriteFrames, anim: StringName, images: Array[Image], fps: float) -> void:
	frames.add_animation(anim)
	frames.set_animation_speed(anim, fps)
	for image: Image in images:
		frames.add_frame(anim, ImageTexture.create_from_image(image))


## The standing front view with the legs squashed and the body lowered: a kid sitting down.
func _sit_base(look: CharacterLook) -> Image:
	var src: Image = PixelSprites._frame(look, "down", false, 0)
	var hip: int = mini(_head_y + 25, src.get_height() - 10)
	var out: Image = Image.create(src.get_width(), src.get_height(), false, Image.FORMAT_RGBA8)
	out.blit_rect(src, Rect2i(0, 0, src.get_width(), hip), Vector2i(0, SIT_DROP))
	var row: int = hip + SIT_DROP
	for r: int in range(src.get_height() - hip):
		if r % 4 == 3 and r < LEG_ROWS_CUT * 4:
			continue
		if row < out.get_height():
			out.blit_rect(src, Rect2i(0, hip + r, src.get_width(), 1), Vector2i(0, row))
		row += 1
	return out


func _eye_y() -> int:
	return _head_y + 6 + SIT_DROP


func _head_rows() -> int:
	return _head_y + PixelSprites.HEAD_H + 2 + SIT_DROP


## Moves everything from the top of the sprite down to the neck by (dx, dy).
func _head_shift(base: Image, dx: int, dy: int) -> Image:
	var out: Image = base.duplicate()
	var rect: Rect2i = Rect2i(0, 0, base.get_width(), mini(_head_rows(), base.get_height()))
	out.fill_rect(rect, Color(0, 0, 0, 0))
	out.blit_rect(base, rect, Vector2i(dx, dy))
	return out


func _shut_eyes(img: Image, skin: Color) -> void:
	var ey: int = _eye_y()
	if img.get_width() <= CastSheets.FW:
		for ex: int in [5, 10]:
			PixelPaint.rect(img, ex, ey, 2, 2, skin)
			PixelPaint.rect(img, ex, ey + 1, 2, 1, DARK)
		return
	for ex: int in [8, 13]:
		PixelPaint.rect(img, ex, ey - 1, 3, 3, skin)
		PixelPaint.rect(img, ex, ey + 1, 3, 1, DARK)


func _nap(base: Image, dx: int, dy: int, skin: Color) -> Image:
	var img: Image = base.duplicate()
	_shut_eyes(img, skin)
	return _head_shift(img, dx, dy)


func _laugh(base: Image, dy: int, skin: Color) -> Image:
	var img: Image = base.duplicate()
	var ey: int = _eye_y()
	_shut_eyes(img, skin)
	var mx: int = 7 if img.get_width() <= CastSheets.FW else 10
	PixelPaint.rect(img, mx, ey + 3, 4, 3, skin)  # clear the small mouth
	PixelPaint.rect(img, mx, ey + 3, 4, 2, Color("6a2420"))
	PixelPaint.rect(img, mx, ey + 3, 4, 1, Color("f4ecd8"))
	var out: Image = img.duplicate()
	var rect: Rect2i = Rect2i(0, 0, img.get_width(), mini(_head_y + 25 + SIT_DROP, img.get_height()))
	out.fill_rect(rect, Color(0, 0, 0, 0))
	out.blit_rect(img, rect, Vector2i(0, dy))
	return out


func _arm(img: Image, to: Vector2i, skin: Color) -> void:
	var sx: int = 13 if img.get_width() <= CastSheets.FW else 17
	var shoulder: Vector2i = Vector2i(sx, _head_y + 13 + SIT_DROP + 2)
	PixelPaint.line(img, shoulder, to, DARK, 3 if img.get_width() <= CastSheets.FW else 4)
	PixelPaint.line(img, shoulder, to, skin, 2)


func _eat(base: Image, bite: bool, skin: Color) -> Image:
	var img: Image = base.duplicate()
	var narrow: bool = img.get_width() <= CastSheets.FW
	var hx_bite: int = 10 if narrow else 14
	var hx_rest: int = 12 if narrow else 15
	var hand: Vector2i = Vector2i(hx_bite, _eye_y() + 4) if bite else Vector2i(hx_rest, _head_y + 13 + SIT_DROP + 3)
	_arm(img, hand, skin)
	var snack_w: int = 3 if bite else 4
	PixelPaint.rect(img, hand.x - 1, hand.y - 2, snack_w + 2, 5, DARK)
	PixelPaint.rect(img, hand.x, hand.y - 1, snack_w, 3, BREAD)
	PixelPaint.rect(img, hand.x, hand.y - 1, snack_w, 1, Color("f0c47a"))
	PixelPaint.rect(img, hand.x, hand.y + 1, snack_w, 1, BREAD_EDGE)
	if bite:
		PixelPaint.rect(img, 8 if narrow else 11, _eye_y() + 3, 2, 1, DARK)  # chewing
	return img


func _wave(base: Image, wiggle: int, skin: Color) -> Image:
	var img: Image = base.duplicate()
	var narrow: bool = img.get_width() <= CastSheets.FW
	var hand: Vector2i = Vector2i((14 + wiggle) if narrow else (20 + wiggle), _head_y + SIT_DROP + 6)
	_arm(img, hand, skin)
	PixelPaint.rect(img, hand.x - 1, hand.y - 2, 4, 4, DARK)
	PixelPaint.rect(img, hand.x, hand.y - 1, 2, 2, skin)
	return img


func _text_texture(text: String, color: Color) -> Texture2D:
	var w: int = PixelFont.width(text) + 5
	var img: Image = Image.create(w, PixelFont.GLYPH_HEIGHT + 6, false, Image.FORMAT_RGBA8)
	PixelPaint.rect(img, 0, 0, w, PixelFont.GLYPH_HEIGHT + 4, DARK)
	PixelPaint.rect(img, 1, 1, w - 2, PixelFont.GLYPH_HEIGHT + 2, BUBBLE_ON)
	PixelPaint.rect(img, 2, PixelFont.GLYPH_HEIGHT + 4, 2, 2, DARK)  # tail
	PixelFont.draw(img, text, Vector2i(2, 2), color)
	return ImageTexture.create_from_image(img)


func _sparkle_texture() -> Texture2D:
	var img: Image = Image.create(5, 5, false, Image.FORMAT_RGBA8)
	PixelPaint.rect(img, 2, 0, 1, 5, Color("ffd84a"))
	PixelPaint.rect(img, 0, 2, 5, 1, Color("ffd84a"))
	PixelPaint.px(img, 2, 2, Color("fffbe0"))
	return ImageTexture.create_from_image(img)


func _crumb_texture() -> Texture2D:
	var img: Image = Image.create(2, 2, false, Image.FORMAT_RGBA8)
	img.fill(BREAD)
	return ImageTexture.create_from_image(img)
