class_name PogsChallengeBanner
extends Control
## "<Rival> challenges you!" transition overlay shown over Match Setup before RPS phase (1920x1080).

signal banner_finished

const FLOW_ROOT := "res://ui/kanto_pvb_flow/"
const SHARED := FLOW_ROOT + "shared/"
const BANNER_DIR := FLOW_ROOT + "challenge_banner/"

const INK := Color("2b1d14")
const CREAM_TEXT := Color("fff6e6")
const DIM_COLOR := Color(0.0509804, 0.0823529, 0.141176, 0.55)  # #0d1524 at 55% alpha

const RIVAL_PRESETS: Array[StringName] = [&"buboy", &"tisoy", &"ineng"]
const PORTRAIT_BG_COLORS: Array[Color] = [
	Color("ffdcbf"),
	Color("c4e4f4"),
	Color("e3cdf0"),
]

const SLIDE_TIME: float = 0.25
const POP_TIME: float = 0.12
const HOLD_TIME: float = 1.20
const FADE_TIME: float = 0.18

var _dim: ColorRect
var _band_holder: Control
var _content_holder: Control
var _portrait_bg: ColorRect
var _portrait_face: TextureRect
var _banner_label: Label
var _chips_holder: Control
var _chip_left_bg: NinePatchRect
var _chip_left_lbl: Label
var _chip_right_bg: NinePatchRect
var _chip_right_lbl: Label

var _playing: bool = false
var _holding: bool = false
var _finishing: bool = false
var _tween: Tween = null
var _hold_timer: SceneTreeTimer = null

var _tex_cache: Dictionary = {}
var _face_cache: Dictionary = {}


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	mouse_filter = Control.MOUSE_FILTER_STOP
	_build_ui()


func play(opp_idx: int, opp_name: String, stake_n: int) -> void:
	_cancel_anim()
	_apply_content(opp_idx, opp_name, stake_n)
	visible = true
	modulate.a = 1.0
	_set_blocking(true)
	_playing = true
	_holding = false
	_finishing = false

	var reduced: bool = PanelAnim.reduced_motion()
	if reduced:
		_dim.modulate.a = 1.0
		_band_holder.position.x = 0.0
		_content_holder.modulate.a = 1.0
		_content_holder.position.y = 0.0
		_chips_holder.modulate.a = 1.0
		_chips_holder.position.y = 0.0
		_begin_hold()
		return

	_dim.modulate.a = 0.0
	_band_holder.position.x = -1920.0
	_content_holder.modulate.a = 0.0
	_content_holder.position.y = 12.0
	_chips_holder.modulate.a = 0.0
	_chips_holder.position.y = 12.0

	_tween = create_tween()
	_tween.tween_property(_dim, "modulate:a", 1.0, SLIDE_TIME)
	_tween.parallel().tween_method(func(v: float) -> void:
		if is_instance_valid(_band_holder):
			_band_holder.position.x = float(roundi(v)),
		-1920.0, 0.0, SLIDE_TIME).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_tween.tween_property(_content_holder, "modulate:a", 1.0, POP_TIME)
	_tween.parallel().tween_method(func(v: float) -> void:
		if is_instance_valid(_content_holder):
			_content_holder.position.y = float(roundi(v)),
		12.0, 0.0, POP_TIME).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_tween.parallel().tween_property(_chips_holder, "modulate:a", 1.0, POP_TIME)
	_tween.parallel().tween_method(func(v: float) -> void:
		if is_instance_valid(_chips_holder):
			_chips_holder.position.y = float(roundi(v)),
		12.0, 0.0, POP_TIME).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_tween.tween_callback(_begin_hold)


func show_static(opp_idx: int, opp_name: String, stake_n: int) -> void:
	_cancel_anim()
	_apply_content(opp_idx, opp_name, stake_n)
	visible = true
	modulate.a = 1.0
	_dim.modulate.a = 1.0
	_band_holder.position = Vector2.ZERO
	_content_holder.position = Vector2.ZERO
	_content_holder.modulate.a = 1.0
	_chips_holder.position = Vector2.ZERO
	_chips_holder.modulate.a = 1.0
	_playing = false
	_holding = false
	_finishing = false


func stop() -> void:
	_cancel_anim()
	_playing = false
	_holding = false
	_finishing = false
	visible = false


func _begin_hold() -> void:
	if not _playing or _finishing or not is_inside_tree():
		return
	_holding = true
	_hold_timer = get_tree().create_timer(HOLD_TIME, false)
	_hold_timer.timeout.connect(_on_hold_timeout)


func _on_hold_timeout() -> void:
	if not _playing or _finishing:
		return
	_finish_banner()


func _skip_hold() -> void:
	if not _playing or _finishing:
		return
	_finish_banner()


func _finish_banner() -> void:
	if _finishing:
		return
	_finishing = true
	_holding = false
	_cancel_anim()
	if not is_inside_tree():
		_playing = false
		visible = false
		banner_finished.emit()
		return
	var dur: float = 0.08 if PanelAnim.reduced_motion() else FADE_TIME
	_set_blocking(false)  # clicks already belong to the next screen while this fades
	banner_finished.emit()  # the next screen is built first, so the banner fades out over it
	_tween = create_tween()
	_tween.tween_property(self, "modulate:a", 0.0, dur)
	_tween.tween_callback(func() -> void:
		_playing = false
		_finishing = false
		visible = false
		modulate.a = 1.0)


func _set_blocking(on: bool) -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP if on else Control.MOUSE_FILTER_IGNORE
	_dim.mouse_filter = mouse_filter


func _cancel_anim() -> void:
	if _tween != null and _tween.is_valid():
		_tween.kill()
	_tween = null
	if _hold_timer != null:
		if _hold_timer.timeout.is_connected(_on_hold_timeout):
			_hold_timer.timeout.disconnect(_on_hold_timeout)
		_hold_timer = null


func _input(event: InputEvent) -> void:
	if not visible or not _playing:
		return
	if event is InputEventKey:
		var kev: InputEventKey = event as InputEventKey
		if kev.pressed and not kev.echo:
			get_viewport().set_input_as_handled()
			if _holding:
				_skip_hold()
			else:
				# Finish intro immediately and start hold or skip straight to fade
				_skip_hold()
	elif event is InputEventMouseButton and not _finishing:
		var mb: InputEventMouseButton = event as InputEventMouseButton
		if mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
			get_viewport().set_input_as_handled()
			_skip_hold()


# ---------------------------------------------------------------- UI construction

func _build_ui() -> void:
	_dim = ColorRect.new()
	_dim.color = DIM_COLOR
	_dim.position = Vector2(0, 0)
	_dim.size = Vector2(1920, 1080)
	_dim.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_dim)

	_band_holder = Control.new()
	_band_holder.position = Vector2(0, 0)
	_band_holder.size = Vector2(1920, 1080)
	_band_holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_band_holder)

	var band := TextureRect.new()
	band.texture = _tex(BANNER_DIR + "banner_band.png")
	band.position = Vector2(0, 393)
	band.size = Vector2(1920, 285)
	band.stretch_mode = TextureRect.STRETCH_KEEP
	band.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_band_holder.add_child(band)

	_content_holder = Control.new()
	_content_holder.position = Vector2(0, 0)
	_content_holder.size = Vector2(1920, 1080)
	_content_holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_content_holder)

	# Rival portrait: clipped inside (501, 414, 164, 170), portrait_frame_9slice at (484, 397, 198, 210)
	var clip := Control.new()
	clip.position = Vector2(501, 414)
	clip.size = Vector2(164, 170)
	clip.clip_contents = true
	clip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_content_holder.add_child(clip)

	_portrait_bg = ColorRect.new()
	_portrait_bg.color = PORTRAIT_BG_COLORS[0]
	_portrait_bg.position = Vector2(0, 0)
	_portrait_bg.size = Vector2(164, 170)
	_portrait_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip.add_child(_portrait_bg)

	_portrait_face = TextureRect.new()
	_portrait_face.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_portrait_face.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_portrait_face.stretch_mode = TextureRect.STRETCH_SCALE
	_portrait_face.mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip.add_child(_portrait_face)

	var frame := NinePatchRect.new()
	frame.texture = _tex(SHARED + "portrait_frame_9slice.png")
	frame.position = Vector2(484, 397)
	frame.size = Vector2(198, 210)
	frame.patch_margin_left = 18
	frame.patch_margin_top = 18
	frame.patch_margin_right = 18
	frame.patch_margin_bottom = 36
	frame.draw_center = false
	frame.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_content_holder.add_child(frame)

	# Banner text "<Rival> challenges you!" at left x=735, top y=477
	_banner_label = Label.new()
	_banner_label.position = Vector2(735, 477)
	_banner_label.size = Vector2(1140, 110)
	_banner_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_banner_label.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	_banner_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_banner_label.label_settings = _banner_label_settings(78)
	_content_holder.add_child(_banner_label)

	# Chips under the band at y=705, height=63, 21px gap
	_chips_holder = Control.new()
	_chips_holder.position = Vector2(0, 0)
	_chips_holder.size = Vector2(1920, 1080)
	_chips_holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_chips_holder)

	_chip_left_bg = _make_chip_patch(SHARED + "chip_cream_9slice.png")
	_chips_holder.add_child(_chip_left_bg)
	_chip_left_lbl = _make_chip_label()
	_chips_holder.add_child(_chip_left_lbl)

	_chip_right_bg = _make_chip_patch(SHARED + "chip_gold_9slice.png")
	_chips_holder.add_child(_chip_right_bg)
	_chip_right_lbl = _make_chip_label()
	_chips_holder.add_child(_chip_right_lbl)


func _apply_content(opp_idx: int, opp_name: String, stake_n: int) -> void:
	var idx: int = clampi(opp_idx, 0, 2)
	_portrait_bg.color = PORTRAIT_BG_COLORS[idx]
	var face_tex: Texture2D = _char_face_tex(opp_name, RIVAL_PRESETS[idx])
	var fw: int = face_tex.get_width() * 9
	var fh: int = face_tex.get_height() * 9
	_portrait_face.texture = face_tex
	_portrait_face.position = Vector2(floori((164.0 - float(fw)) * 0.5), floori((170.0 - float(fh)) * 0.5))
	_portrait_face.size = Vector2(fw, fh)

	var text: String = "%s challenges you!" % opp_name
	var bold_font: Font = KantoTheme.font_ui()
	var sz: int = 78
	var max_w: float = 1135.0  # 1920 - 735 - 50 margin
	while bold_font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, sz).x > max_w and sz > 54:
		sz -= 2
	_banner_label.label_settings = _banner_label_settings(sz)
	_banner_label.text = text
	var y_adjust: int = roundi(float(78 - sz) * 0.5)
	_banner_label.position = Vector2(735, 477 + y_adjust)

	var left_txt: String = "%d pogs in the stack" % (stake_n * 2)
	var right_txt: String = "Bet: 1 pog each" if stake_n == 1 else ("Bet: %d pogs each" % stake_n)
	var lw: int = roundi(bold_font.get_string_size(left_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 33).x) + 51
	var rw: int = roundi(bold_font.get_string_size(right_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 33).x) + 51
	var gap: int = 21
	var total_w: int = lw + gap + rw
	var x0: int = floori((1920.0 - float(total_w)) * 0.5)
	var cy: int = 705
	var ch: int = 63

	_place_chip(_chip_left_bg, _chip_left_lbl, Rect2i(x0, cy, lw, ch), left_txt)
	_place_chip(_chip_right_bg, _chip_right_lbl, Rect2i(x0 + lw + gap, cy, rw, ch), right_txt)


func _place_chip(bg: NinePatchRect, lbl: Label, box: Rect2i, txt: String) -> void:
	# chip_*_9slice grows box by (5, 5, 5, 11)
	bg.position = Vector2(box.position.x - 5, box.position.y - 5)
	bg.size = Vector2(box.size.x + 10, box.size.y + 16)
	lbl.text = txt
	lbl.position = Vector2(box.position.x, box.position.y)
	lbl.size = Vector2(box.size.x, box.size.y)


func _make_chip_patch(tex_path: String) -> NinePatchRect:
	var n := NinePatchRect.new()
	n.texture = _tex(tex_path)
	n.patch_margin_left = 12
	n.patch_margin_top = 12
	n.patch_margin_right = 12
	n.patch_margin_bottom = 20
	n.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	n.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return n


func _make_chip_label() -> Label:
	var l := Label.new()
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.add_theme_font_override("font", KantoTheme.font_ui())
	l.add_theme_font_size_override("font_size", 33)
	l.add_theme_color_override("font_color", INK)
	return l


func _banner_label_settings(font_size: int) -> LabelSettings:
	var ls := LabelSettings.new()
	ls.font = KantoTheme.font_ui()
	ls.font_size = font_size
	ls.font_color = CREAM_TEXT
	ls.outline_size = 9
	ls.outline_color = INK
	ls.shadow_color = INK
	ls.shadow_offset = Vector2(0, 9)
	ls.shadow_size = 9
	return ls


func _tex(path: String) -> Texture2D:
	if not _tex_cache.has(path):
		_tex_cache[path] = load(path) as Texture2D
	return _tex_cache[path] as Texture2D


func _char_face_tex(char_name: String, preset: StringName) -> ImageTexture:
	var cache_key: String = char_name if not char_name.is_empty() else String(preset)
	if not _face_cache.has(cache_key):
		var frames: SpriteFrames = CastSheets.frames_for_name(char_name) if not char_name.is_empty() else PixelSprites.character_frames(PixelSprites.preset_look(preset))
		var full: Texture2D = frames.get_frame_texture(&"idle_down", 0)
		var img: Image = full.get_image()
		var top_y: int = 0
		var found: bool = false
		for y: int in range(mini(22, img.get_height())):
			for x: int in range(img.get_width()):
				if img.get_pixel(x, y).a > 0.1:
					top_y = y
					found = true
					break
			if found:
				break
		var crop_w: int = mini(16, img.get_width())
		var crop_h: int = mini(17, img.get_height())
		@warning_ignore("integer_division")
		var crop_x: int = maxi(0, (img.get_width() - crop_w) / 2)
		var crop_y: int = clampi(top_y, 0, img.get_height() - crop_h)
		var sub: Image = img.get_region(Rect2i(crop_x, crop_y, crop_w, crop_h))
		_face_cache[cache_key] = ImageTexture.create_from_image(sub)
	return _face_cache[cache_key] as ImageTexture
