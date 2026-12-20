class_name PogsRivalSelect
extends Control
## Rival Select screen for Pogs vs Rival flow (1920x1080, Pasko palette).
## Visual and input layer only; rival stats and bag counts come from PogsSession via pogs_match.gd.

signal rival_chosen(idx: int)
signal back_pressed

const FLOW_ROOT := "res://ui/kanto_pvb_flow/"
const SHARED := FLOW_ROOT + "shared/"
const RIVAL_DIR := FLOW_ROOT + "rival_select/"

const INK := Color("2b1d14")
const CREAM_TEXT := Color("fff6e6")
const NIGHT_TEXT := Color("fbefd5")
const QUOTE_TEXT := Color("5a3d22")

const RIVAL_PRESETS: Array[StringName] = [&"buboy", &"tisoy", &"ineng"]
const CARD_BG_FILES: Array[String] = [
	"rival_card_buboy.png",
	"rival_card_tisoy.png",
	"rival_card_ineng.png",
]
const RANK_FILES: Array[String] = [
	"rank_newbie.png",
	"rank_steady.png",
	"rank_sharp.png",
]
const PORTRAIT_BG_COLORS: Array[Color] = [
	Color("ffdcbf"),
	Color("c4e4f4"),
	Color("e3cdf0"),
]
const RIVAL_QUOTES: Array[String] = [
	"\"Easy win, rookie!\"",
	"\"I never miss the center.\"",
	"\"You already lost before we start.\"",
]
const CARD_XS: Array[int] = [228, 738, 1248]
const CARD_BASE_Y: int = 276
const CARD_LIFT_PX: int = 18
const CARD_W: int = 444
const CARD_H: int = 582

var _selected: int = 0
var _rival_names: Array[String] = ["Buboy", "Tisoy", "Ineng"]
var _bag_counts: Array[int] = [6, 7, 7]

var _cards: Array[Control] = []
var _selected_frames: Array[TextureRect] = []
var _card_tweens: Array[Tween] = [null, null, null]
var _count_chips: Array[NinePatchRect] = []
var _count_labels: Array[Label] = []
var _name_labels: Array[Label] = []
var _face_rects: Array[TextureRect] = []

var _back_btn: Button
var _back_bg: NinePatchRect
var _back_content: Control

var _choose_btn: Button
var _choose_bg: NinePatchRect
var _choose_content: Control
var _choose_label: Label
var _choose_key: TextureRect

var _tex_cache: Dictionary = {}
var _face_cache: Dictionary = {}


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	mouse_filter = Control.MOUSE_FILTER_STOP
	_build_ui()
	_refresh_cards()
	set_selected(_selected, false)


func setup(names: Array[String], bag_counts: Array[int], selected_idx: int = 0) -> void:
	if names.size() == 3:
		_rival_names = names.duplicate()
	if bag_counts.size() == 3:
		_bag_counts = bag_counts.duplicate()
	_selected = clampi(selected_idx, 0, 2)
	if is_node_ready():
		_refresh_cards()
		set_selected(_selected, false)


func get_selected() -> int:
	return _selected


func set_selected(idx: int, animate: bool = true) -> void:
	var clamped: int = clampi(idx, 0, 2)
	_selected = clamped
	if not is_node_ready():
		return
	var do_anim: bool = animate and not PanelAnim.reduced_motion() and is_inside_tree()
	for i: int in range(3):
		var is_sel: bool = (i == _selected)
		_selected_frames[i].visible = is_sel
		var target_y: int = CARD_BASE_Y - (CARD_LIFT_PX if is_sel else 0)
		var card: Control = _cards[i]
		if _card_tweens[i] != null and _card_tweens[i].is_valid():
			_card_tweens[i].kill()
			_card_tweens[i] = null
		if do_anim and roundi(card.position.y) != target_y:
			var start_y: float = card.position.y
			var tw: Tween = create_tween()
			_card_tweens[i] = tw
			tw.tween_method(func(v: float) -> void:
				if is_instance_valid(card):
					card.position.y = float(roundi(v)),
				start_y, float(target_y), 0.08).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		else:
			card.position.y = float(target_y)
	_layout_choose_button()


func _unhandled_input(event: InputEvent) -> void:
	if not is_visible_in_tree():
		return
	if _tutorial_open():
		return
	if event is InputEventKey:
		var kev: InputEventKey = event as InputEventKey
		if not kev.pressed or kev.echo:
			return
		match kev.keycode:
			KEY_LEFT, KEY_A:
				var next_l: int = clampi(_selected - 1, 0, 2)
				if next_l != _selected:
					SoundBank.play_sfx(&"ui_click", self)
					set_selected(next_l, true)
				get_viewport().set_input_as_handled()
			KEY_RIGHT, KEY_D:
				var next_r: int = clampi(_selected + 1, 0, 2)
				if next_r != _selected:
					SoundBank.play_sfx(&"ui_click", self)
					set_selected(next_r, true)
				get_viewport().set_input_as_handled()
			KEY_1, KEY_2, KEY_3:
				var idx: int = kev.keycode - KEY_1
				set_selected(idx, false)
				get_viewport().set_input_as_handled()
				rival_chosen.emit(idx)
			KEY_ENTER, KEY_KP_ENTER, KEY_SPACE:
				get_viewport().set_input_as_handled()
				rival_chosen.emit(_selected)
			KEY_ESCAPE:
				get_viewport().set_input_as_handled()
				back_pressed.emit()


func _tutorial_open() -> bool:
	for n: Node in get_tree().get_nodes_in_group(&"tutorial_overlay"):
		if n is CanvasItem and (n as CanvasItem).is_visible_in_tree():
			return true
	return false


# ---------------------------------------------------------------- UI construction

func _build_ui() -> void:
	# Background
	var bg := TextureRect.new()
	bg.texture = _tex(SHARED + "bg_night.png")
	bg.position = Vector2(0, 0)
	bg.size = Vector2(1920, 1080)
	bg.stretch_mode = TextureRect.STRETCH_KEEP
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)

	# Title: title_red_9slice centered at x = 960, box top y = 66, height 90, width = text_w + 102
	var title_text: String = "Pick your rival"
	var title_font: Font = KantoTheme.font_ui()
	var title_w: int = roundi(title_font.get_string_size(title_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 60).x)
	var title_box_w: int = title_w + 102
	var title_box_x: int = roundi((1920.0 - float(title_box_w)) * 0.5)
	var title_box_y: int = 66
	var title_box_h: int = 90

	var title_patch := _make_9patch(
		SHARED + "title_red_9slice.png",
		Rect2i(title_box_x - 11, title_box_y - 11, title_box_w + 22, title_box_h + 30),
		18, 24, 18, 36
	)
	add_child(title_patch)

	var title_lbl := Label.new()
	title_lbl.text = title_text
	title_lbl.position = Vector2(title_box_x, title_box_y)
	title_lbl.size = Vector2(title_box_w, title_box_h)
	title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	title_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	title_lbl.label_settings = _title_label_settings(60)
	add_child(title_lbl)

	# Subtitle: centered, y 183, Pixelify Medium 33, #fbefd5
	var sub := Label.new()
	sub.text = "Beat them to win their pogs."
	sub.position = Vector2(0, 183)
	sub.size = Vector2(1920, 44)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	sub.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sub.add_theme_font_override("font", KantoTheme.font_ui_medium())
	sub.add_theme_font_size_override("font_size", 33)
	sub.add_theme_color_override("font_color", NIGHT_TEXT)
	add_child(sub)

	# Three rival cards
	_cards.clear()
	_selected_frames.clear()
	_count_chips.clear()
	_count_labels.clear()
	_name_labels.clear()
	_face_rects.clear()
	for i: int in range(3):
		_build_card(i)

	# Footer
	_build_footer()


func _build_card(idx: int) -> void:
	var card := Control.new()
	card.position = Vector2(CARD_XS[idx], CARD_BASE_Y)
	card.size = Vector2(CARD_W, CARD_H)
	card.mouse_filter = Control.MOUSE_FILTER_STOP
	card.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	card.mouse_entered.connect(func() -> void:
		if _selected != idx:
			SoundBank.play_sfx(&"ui_click", self)
			set_selected(idx, true))
	card.gui_input.connect(func(ev: InputEvent) -> void:
		if ev is InputEventMouseButton:
			var mb: InputEventMouseButton = ev as InputEventMouseButton
			if mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
				set_selected(idx, false)
				accept_event()
				rival_chosen.emit(idx))
	add_child(card)
	_cards.append(card)

	# Selected gold frame (at -17, -17, includes gold arrow under card)
	var sel_frame := TextureRect.new()
	sel_frame.texture = _tex(RIVAL_DIR + "rival_card_selected_frame.png")
	sel_frame.position = Vector2(-17, -17)
	sel_frame.size = Vector2(478, 647)
	sel_frame.stretch_mode = TextureRect.STRETCH_KEEP
	sel_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sel_frame.visible = (idx == _selected)
	card.add_child(sel_frame)
	_selected_frames.append(sel_frame)

	# Card background art (native 444x582)
	var card_bg := TextureRect.new()
	card_bg.texture = _tex(RIVAL_DIR + CARD_BG_FILES[idx])
	card_bg.position = Vector2(0, 0)
	card_bg.size = Vector2(CARD_W, CARD_H)
	card_bg.stretch_mode = TextureRect.STRETCH_KEEP
	card_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(card_bg)

	# Portrait inner clip area (132, 36, 180, 186)
	var clip := Control.new()
	clip.position = Vector2(132, 36)
	clip.size = Vector2(180, 186)
	clip.clip_contents = true
	clip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(clip)

	var pbg := ColorRect.new()
	pbg.color = PORTRAIT_BG_COLORS[idx]
	pbg.position = Vector2(0, 0)
	pbg.size = Vector2(180, 186)
	pbg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip.add_child(pbg)

	var rname: String = _rival_names[idx] if idx < _rival_names.size() else ""
	var face_tex: Texture2D = _char_face_tex(rname, RIVAL_PRESETS[idx])
	var face_w: int = face_tex.get_width() * 10
	var face_h: int = face_tex.get_height() * 10
	var face := TextureRect.new()
	face.texture = face_tex
	face.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	face.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	face.stretch_mode = TextureRect.STRETCH_SCALE
	face.position = Vector2(floori((180.0 - float(face_w)) * 0.5), floori((186.0 - float(face_h)) * 0.5))
	face.size = Vector2(face_w, face_h)
	face.mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip.add_child(face)
	_face_rects.append(face)

	# Portrait frame ON TOP of clipped portrait (115, 19, 214, 237), draw_center = false
	var pframe := _make_9patch(
		SHARED + "portrait_frame_9slice.png",
		Rect2i(115, 19, 214, 237),
		18, 18, 18, 36,
		false
	)
	card.add_child(pframe)

	# Pog count chip at (24, 24), height 50, width = text_w + 74
	var chip := _make_9patch(
		RIVAL_DIR + "count_chip_9slice.png",
		Rect2i(24, 24, 180, 50),
		8, 8, 8, 8
	)
	card.add_child(chip)
	_count_chips.append(chip)

	var pog_icon := TextureRect.new()
	pog_icon.texture = PogFaces.texture_for(1, 0)
	pog_icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	pog_icon.position = Vector2(9, 9)
	pog_icon.size = Vector2(32, 32)
	pog_icon.stretch_mode = TextureRect.STRETCH_KEEP
	pog_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	chip.add_child(pog_icon)

	var cnt_lbl := Label.new()
	cnt_lbl.position = Vector2(56, 0)
	cnt_lbl.size = Vector2(115, 50)
	cnt_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	cnt_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cnt_lbl.add_theme_font_override("font", KantoTheme.font_ui())
	cnt_lbl.add_theme_font_size_override("font_size", 27)
	cnt_lbl.add_theme_color_override("font_color", INK)
	chip.add_child(cnt_lbl)
	_count_labels.append(cnt_lbl)

	# Name label: centered, top y +279, Bold 48, #2b1d14
	var name_lbl := Label.new()
	name_lbl.position = Vector2(12, 279)
	name_lbl.size = Vector2(CARD_W - 24, 58)
	name_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name_lbl.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	name_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	name_lbl.add_theme_font_override("font", KantoTheme.font_ui())
	name_lbl.add_theme_font_size_override("font_size", 48)
	name_lbl.add_theme_color_override("font_color", INK)
	card.add_child(name_lbl)
	_name_labels.append(name_lbl)

	# Rank row: centered, top y +345; badge (51 tall) + 15px gap + 3 pips (27x27, 6px apart) at y +357
	var rank_tex: Texture2D = _tex(RIVAL_DIR + RANK_FILES[idx])
	var badge_w: int = rank_tex.get_width() if rank_tex != null else 131
	var row_w: int = badge_w + 15 + 27 * 3 + 6 * 2
	var row_x: int = floori((float(CARD_W) - float(row_w)) * 0.5)

	var rank_img := TextureRect.new()
	rank_img.texture = rank_tex
	rank_img.position = Vector2(row_x, 345)
	rank_img.size = Vector2(badge_w, 51)
	rank_img.stretch_mode = TextureRect.STRETCH_KEEP
	rank_img.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(rank_img)

	var pip_on: Texture2D = _tex(RIVAL_DIR + "pip_on.png")
	var pip_off: Texture2D = _tex(RIVAL_DIR + "pip_off.png")
	var filled_pips: int = idx + 1
	for p: int in range(3):
		var pip := TextureRect.new()
		pip.texture = pip_on if p < filled_pips else pip_off
		pip.position = Vector2(row_x + badge_w + 15 + p * 33, 357)
		pip.size = Vector2(27, 27)
		pip.stretch_mode = TextureRect.STRETCH_KEEP
		pip.mouse_filter = Control.MOUSE_FILTER_IGNORE
		card.add_child(pip)

	# Quote: Label (6, 417, 432, 78), centered, autowrap, max 2 lines, Medium 30, #5a3d22
	var quote := Label.new()
	quote.text = RIVAL_QUOTES[idx]
	quote.position = Vector2(6, 417)
	quote.size = Vector2(432, 78)
	quote.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	quote.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	quote.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	quote.max_lines_visible = 2
	quote.mouse_filter = Control.MOUSE_FILTER_IGNORE
	quote.add_theme_font_override("font", KantoTheme.font_ui_medium())
	quote.add_theme_font_size_override("font_size", 30)
	quote.add_theme_color_override("font_color", QUOTE_TEXT)
	card.add_child(quote)


func _build_footer() -> void:
	# "Back to street": btn_cream_9slice, box (90, 939, 449, 81), key_esc at (135, 960)
	var back_parts: Array = _make_9slice_button(
		Rect2i(90, 939, 449, 81),
		SHARED + "btn_cream_9slice",
		func() -> void: back_pressed.emit()
	)
	_back_btn = back_parts[0] as Button
	_back_bg = back_parts[1] as NinePatchRect
	_back_content = back_parts[2] as Control
	add_child(_back_btn)

	var esc_icon := TextureRect.new()
	esc_icon.texture = _tex(SHARED + "key_esc.png")
	esc_icon.position = Vector2(45, 21)  # screen (135, 960)
	esc_icon.size = Vector2(59, 42)
	esc_icon.stretch_mode = TextureRect.STRETCH_KEEP
	esc_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_back_content.add_child(esc_icon)

	var back_lbl := Label.new()
	back_lbl.text = "Back to street"
	back_lbl.position = Vector2(122, 0)  # 45 + 59 + 18 = 122
	back_lbl.size = Vector2(449 - 122 - 39, 81)
	back_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	back_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	back_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	back_lbl.add_theme_font_override("font", KantoTheme.font_ui())
	back_lbl.add_theme_font_size_override("font_size", 36)
	back_lbl.add_theme_color_override("font_color", INK)
	_back_content.add_child(back_lbl)

	# Center hint: key_left (832, 960), key_right (891, 960), "to browse" (950, 960)
	var kl := TextureRect.new()
	kl.texture = _tex(SHARED + "key_left.png")
	kl.position = Vector2(832, 960)
	kl.size = Vector2(44, 42)
	kl.stretch_mode = TextureRect.STRETCH_KEEP
	kl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(kl)

	var kr := TextureRect.new()
	kr.texture = _tex(SHARED + "key_right.png")
	kr.position = Vector2(891, 960)
	kr.size = Vector2(44, 42)
	kr.stretch_mode = TextureRect.STRETCH_KEEP
	kr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(kr)

	var browse_lbl := Label.new()
	browse_lbl.text = "to browse"
	browse_lbl.position = Vector2(950, 960)
	browse_lbl.size = Vector2(220, 42)
	browse_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	browse_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	browse_lbl.add_theme_font_override("font", KantoTheme.font_ui_medium())
	browse_lbl.add_theme_font_size_override("font_size", 30)
	browse_lbl.add_theme_color_override("font_color", NIGHT_TEXT)
	add_child(browse_lbl)

	# "Choose <name>": btn_pine_9slice, right edge x=1830, y=939, height=81
	var choose_parts: Array = _make_9slice_button(
		Rect2i(1414, 939, 416, 81),
		SHARED + "btn_pine_9slice",
		func() -> void: rival_chosen.emit(_selected)
	)
	_choose_btn = choose_parts[0] as Button
	_choose_bg = choose_parts[1] as NinePatchRect
	_choose_bg.region_rect = Rect2(94, 0, 322, 111)
	_choose_content = choose_parts[2] as Control
	add_child(_choose_btn)

	_choose_label = Label.new()
	_choose_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_choose_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_choose_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_choose_label.label_settings = _colored_btn_label_settings(36)
	_choose_content.add_child(_choose_label)

	_choose_key = TextureRect.new()
	_choose_key.texture = _tex(SHARED + "key_enter.png")
	_choose_key.size = Vector2(83, 42)
	_choose_key.stretch_mode = TextureRect.STRETCH_KEEP
	_choose_key.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_choose_content.add_child(_choose_key)

	_layout_choose_button()


func _refresh_cards() -> void:
	var bold_font: Font = KantoTheme.font_ui()
	for i: int in range(3):
		var bag_n: int = _bag_counts[i] if i < _bag_counts.size() else 6
		var cnt_txt: String = "1 pog" if bag_n == 1 else ("%d pogs" % bag_n)
		var cnt_w: int = roundi(bold_font.get_string_size(cnt_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 27).x)
		var chip_w: int = cnt_w + 74
		_count_chips[i].size = Vector2(chip_w, 50)
		_count_labels[i].text = cnt_txt
		_count_labels[i].size = Vector2(maxi(40, chip_w - 65), 50)

		var rname: String = _rival_names[i] if i < _rival_names.size() else "Rival"
		var name_sz: int = 48
		while bold_font.get_string_size(rname, HORIZONTAL_ALIGNMENT_LEFT, -1, name_sz).x > 416.0 and name_sz > 36:
			name_sz -= 2
		_name_labels[i].add_theme_font_size_override("font_size", name_sz)
		_name_labels[i].text = rname
		if i < _face_rects.size():
			var face_tex: Texture2D = _char_face_tex(rname, RIVAL_PRESETS[i])
			var face_w: int = face_tex.get_width() * 10
			var face_h: int = face_tex.get_height() * 10
			_face_rects[i].texture = face_tex
			_face_rects[i].position = Vector2(floori((180.0 - float(face_w)) * 0.5), floori((186.0 - float(face_h)) * 0.5))
			_face_rects[i].size = Vector2(face_w, face_h)
	_layout_choose_button()


func _layout_choose_button() -> void:
	if _choose_btn == null:
		return
	var rname: String = _rival_names[clampi(_selected, 0, _rival_names.size() - 1)]
	var txt: String = "Choose %s" % rname
	var bold_font: Font = KantoTheme.font_ui()
	var text_w: int = roundi(bold_font.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 36).x)
	var box_w: int = 39 + text_w + 18 + 83 + 39
	var box_x: int = 1830 - box_w
	var box_y: int = 939
	var box_h: int = 81

	_choose_btn.position = Vector2(box_x, box_y)
	_choose_btn.size = Vector2(box_w, box_h)
	_choose_bg.position = Vector2(-11, -11)
	_choose_bg.size = Vector2(box_w + 22, box_h + 30)
	_choose_content.size = Vector2(box_w, box_h)

	_choose_label.text = txt
	_choose_label.position = Vector2(39, 0)
	_choose_label.size = Vector2(text_w + 4, box_h)

	_choose_key.position = Vector2(39 + text_w + 18, 21)


# ---------------------------------------------------------------- helpers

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


func _make_9patch(tex_path: String, rect: Rect2i, ml: int, mt: int, mr: int, mb: int, draw_center: bool = true) -> NinePatchRect:
	var n := NinePatchRect.new()
	n.texture = _tex(tex_path)
	n.position = Vector2(rect.position.x, rect.position.y)
	n.size = Vector2(rect.size.x, rect.size.y)
	n.patch_margin_left = ml
	n.patch_margin_top = mt
	n.patch_margin_right = mr
	n.patch_margin_bottom = mb
	n.draw_center = draw_center
	n.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	n.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return n


func _make_9slice_button(box: Rect2i, prefix: String, on_pressed: Callable) -> Array:
	var btn := Button.new()
	btn.position = Vector2(box.position.x, box.position.y)
	btn.size = Vector2(box.size.x, box.size.y)
	btn.focus_mode = Control.FOCUS_ALL
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	var empty := StyleBoxEmpty.new()
	for s: String in ["normal", "hover", "pressed", "focus", "disabled"]:
		btn.add_theme_stylebox_override(s, empty)

	var t_normal: Texture2D = _tex(prefix + "_normal.png")
	var t_hover: Texture2D = _tex(prefix + "_hover.png")
	var t_pressed: Texture2D = _tex(prefix + "_pressed.png")

	var bg := NinePatchRect.new()
	bg.texture = t_normal
	bg.position = Vector2(-11, -11)
	bg.size = Vector2(box.size.x + 22, box.size.y + 30)
	bg.patch_margin_left = 18
	bg.patch_margin_top = 24
	bg.patch_margin_right = 18
	bg.patch_margin_bottom = 36
	bg.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	btn.add_child(bg)

	var content := Control.new()
	content.position = Vector2(0, 0)
	content.size = Vector2(box.size.x, box.size.y)
	content.mouse_filter = Control.MOUSE_FILTER_IGNORE
	btn.add_child(content)

	var update_visual := func() -> void:
		if btn.is_pressed():
			bg.texture = t_pressed
			content.position.y = 4.0
		elif btn.is_hovered() or btn.has_focus():
			bg.texture = t_hover
			content.position.y = 0.0
		else:
			bg.texture = t_normal
			content.position.y = 0.0

	btn.mouse_entered.connect(update_visual)
	btn.mouse_exited.connect(update_visual)
	btn.focus_entered.connect(update_visual)
	btn.focus_exited.connect(update_visual)
	btn.button_down.connect(update_visual)
	btn.button_up.connect(update_visual)
	btn.pressed.connect(on_pressed)

	return [btn, bg, content]


func _title_label_settings(font_size: int) -> LabelSettings:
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


func _colored_btn_label_settings(font_size: int) -> LabelSettings:
	var ls := LabelSettings.new()
	ls.font = KantoTheme.font_ui()
	ls.font_size = font_size
	ls.font_color = Color.WHITE
	ls.outline_size = 6
	ls.outline_color = INK
	ls.shadow_color = INK
	ls.shadow_offset = Vector2(0, 6)
	ls.shadow_size = 6
	return ls
