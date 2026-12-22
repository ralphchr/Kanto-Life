class_name PogsChallengeUi
extends Control
## Match Setup screen for Pogs vs Rival flow (1920x1080, Pasko palette).
## Visual and input layer only; all state and rules stay in C++ PogsSession via pogs_match.gd.

signal opponent_selected(idx: int)
signal stake_selected(n: int)
signal challenge_pressed
signal leave_pressed
signal change_rival_pressed
signal how_to_play_pressed

const FLOW_ROOT := "res://ui/kanto_pvb_flow/"
const SHARED := FLOW_ROOT + "shared/"
const SETUP_DIR := FLOW_ROOT + "match_setup/"
const RIVAL_DIR := FLOW_ROOT + "rival_select/"

const INK := Color("2b1d14")
const CREAM_TEXT := Color("fff6e6")
const NIGHT_TEXT := Color("fbefd5")
const YOU_NAME_COL := Color("1d5e3f")
const RIVAL_NAME_COL := Color("9e2c24")
const ERR_COL := Color("ffb4a8")

const RIVAL_PRESETS: Array[StringName] = [&"buboy", &"tisoy", &"ineng"]
const RANK_FILES: Array[String] = [
	"rank_newbie.png",
	"rank_steady.png",
	"rank_sharp.png",
]
const CHIP_XS: Array[int] = [725, 821, 917, 1013, 1109]  # one per stake, 1 to the biggest any rival takes
const CHIP_Y: int = 527
const SPRITE_SCALE: int = 11

var _opp_idx: int = 0
var _stake_n: int = 1
var _min_stake: int = 1
var _max_stake: int = 3
var _p_bag: int = 10
var _o_bag: int = 6
var _rival_names: Array[String] = ["Buboy", "Tisoy", "Ineng"]
var _opp_name_str: String = "Buboy"
var _error_text: String = ""

var _title_patch: NinePatchRect
var _title_label: Label

var _change_btn: Button
var _help_btn: Button
var _challenge_btn: Button

var _you_sprite: TextureRect
var _you_pogs_icon: TextureRect
var _you_pogs_label: Label

var _rival_sprite: TextureRect
var _rival_name_label: Label
var _rival_rank_img: TextureRect
var _rival_pogs_icon: TextureRect
var _rival_pogs_label: Label

var _chip_btns: Array[Button] = []
var _chip_imgs: Array[TextureRect] = []
var _pot_icon: TextureRect
var _pot_label: Label
var _error_label: Label

var _tex_cache: Dictionary = {}
var _body_cache: Dictionary = {}


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	mouse_filter = Control.MOUSE_FILTER_STOP
	_build_ui()
	_refresh_view()


func set_rival_names(names: Array[String]) -> void:
	if names.size() == 3:
		_rival_names = names.duplicate()
		_opp_name_str = _rival_names[clampi(_opp_idx, 0, 2)]
		if is_node_ready():
			_refresh_view()


func update_state(opp_idx: int, stake_n: int, min_s: int, max_s: int,
		p_bag: int, o_bag: int, opp_name: String, _opp_rank: String,
		_splash: String, _p_won: PackedInt32Array, _o_won: PackedInt32Array, err_msg: String = "") -> void:
	_opp_idx = clampi(opp_idx, 0, 2)
	_stake_n = clampi(stake_n, 1, CHIP_XS.size())
	_min_stake = min_s
	_max_stake = max_s
	_p_bag = p_bag
	_o_bag = o_bag
	if not opp_name.is_empty():
		_opp_name_str = opp_name
		if _rival_names.size() == 3:
			_rival_names[_opp_idx] = opp_name
	_error_text = err_msg
	if is_node_ready():
		_refresh_view()


func _is_chip_enabled(n: int) -> bool:
	return n >= _min_stake and n <= _max_stake and n <= _p_bag and n <= _o_bag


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
			KEY_QUESTION, KEY_SLASH, KEY_H:  # the button shows a "?" keycap
				how_to_play_pressed.emit()
				get_viewport().set_input_as_handled()
			KEY_1, KEY_2, KEY_3, KEY_4, KEY_5:
				var n: int = kev.keycode - KEY_1 + 1
				if _is_chip_enabled(n) and n != _stake_n:
					stake_selected.emit(n)
				get_viewport().set_input_as_handled()
			KEY_LEFT, KEY_A:
				_step_stake(-1)
				get_viewport().set_input_as_handled()
			KEY_RIGHT, KEY_D:
				_step_stake(1)
				get_viewport().set_input_as_handled()
			KEY_UP:  # Up focuses the button, arrows move, Enter or A presses it
				_help_btn.grab_focus()
				get_viewport().set_input_as_handled()
			KEY_DOWN:
				var focused: Control = get_viewport().gui_get_focus_owner()
				if focused != null:
					focused.release_focus()
				get_viewport().set_input_as_handled()


func _step_stake(dir: int) -> void:
	var candidate: int = _stake_n + dir
	while candidate >= 1 and candidate <= CHIP_XS.size():
		if _is_chip_enabled(candidate):
			stake_selected.emit(candidate)
			return
		candidate += dir


func _tutorial_open() -> bool:
	for n: Node in get_tree().get_nodes_in_group(&"tutorial_overlay"):
		if n is CanvasItem and (n as CanvasItem).is_visible_in_tree():
			return true
	return false


# ---------------------------------------------------------------- UI construction

func _build_ui() -> void:
	# Night sky background
	var bg := TextureRect.new()
	bg.texture = _tex(SHARED + "bg_night.png")
	bg.position = Vector2(0, 0)
	bg.size = Vector2(1920, 1080)
	bg.stretch_mode = TextureRect.STRETCH_KEEP
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)

	# Top-left "Change rival": btn_cream_9slice, box (60, 66, 387, 75), key_esc at (105, 84)
	var change_parts: Array = _make_9slice_button(
		Rect2i(60, 66, 387, 75),
		SHARED + "btn_cream_9slice",
		func() -> void: change_rival_pressed.emit()
	)
	_change_btn = change_parts[0] as Button
	var change_content: Control = change_parts[2] as Control
	add_child(_change_btn)

	var esc_img := TextureRect.new()
	esc_img.texture = _tex(SHARED + "key_esc.png")
	esc_img.position = Vector2(45, 18)  # screen (105, 84)
	esc_img.size = Vector2(59, 42)
	esc_img.stretch_mode = TextureRect.STRETCH_KEEP
	esc_img.mouse_filter = Control.MOUSE_FILTER_IGNORE
	change_content.add_child(esc_img)

	var change_lbl := Label.new()
	change_lbl.text = "Change rival"
	change_lbl.position = Vector2(122, 0)  # 45 + 59 + 18 = 122 -> screen x=182
	change_lbl.size = Vector2(387 - 122 - 20, 75)
	change_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	change_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	change_lbl.add_theme_font_override("font", KantoTheme.font_ui())
	change_lbl.add_theme_font_size_override("font_size", 36)
	change_lbl.add_theme_color_override("font_color", INK)
	change_content.add_child(change_lbl)

	# Top-right "How to play": btn_cream_9slice, box (1508, 66, 352, 75), key_help at (1553, 84)
	var help_parts: Array = _make_9slice_button(
		Rect2i(1508, 66, 352, 75),
		SHARED + "btn_cream_9slice",
		func() -> void:
			_help_btn.release_focus()  # Enter means Challenge again once the card is closed
			how_to_play_pressed.emit()
	)
	_help_btn = help_parts[0] as Button
	var help_content: Control = help_parts[2] as Control
	add_child(_help_btn)

	var help_img := TextureRect.new()
	help_img.texture = _tex(SHARED + "key_help.png")
	help_img.position = Vector2(45, 18)  # screen (1553, 84)
	help_img.size = Vector2(39, 42)
	help_img.stretch_mode = TextureRect.STRETCH_KEEP
	help_img.mouse_filter = Control.MOUSE_FILTER_IGNORE
	help_content.add_child(help_img)

	var help_lbl := Label.new()
	help_lbl.text = "How to play"
	help_lbl.position = Vector2(102, 0)  # 45 + 39 + 18 = 102 -> screen x=1610
	help_lbl.size = Vector2(352 - 102 - 20, 75)
	help_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	help_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	help_lbl.add_theme_font_override("font", KantoTheme.font_ui())
	help_lbl.add_theme_font_size_override("font_size", 36)
	help_lbl.add_theme_color_override("font_color", INK)
	help_content.add_child(help_lbl)

	# Title: title_red_9slice centered at x=960, box top y=60, height 90
	_title_patch = _make_9patch(
		SHARED + "title_red_9slice.png",
		Rect2i(660, 49, 600, 120),
		18, 24, 18, 36
	)
	add_child(_title_patch)

	_title_label = Label.new()
	_title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_title_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_title_label.label_settings = _title_label_settings(60)
	add_child(_title_label)

	# Fighter card: YOU at (135, 207), native 495x762
	var you_card := TextureRect.new()
	you_card.texture = _tex(SETUP_DIR + "fighter_card_you.png")
	you_card.position = Vector2(135, 207)
	you_card.size = Vector2(495, 762)
	you_card.stretch_mode = TextureRect.STRETCH_KEEP
	you_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(you_card)

	var p_tex: Texture2D = _char_body_tex(&"player")
	var pw: int = p_tex.get_width() * SPRITE_SCALE
	var ph: int = p_tex.get_height() * SPRITE_SCALE
	_you_sprite = TextureRect.new()
	_you_sprite.texture = p_tex
	_you_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_you_sprite.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_you_sprite.stretch_mode = TextureRect.STRETCH_SCALE
	_you_sprite.position = Vector2(383 - floori(float(pw) * 0.5), 729 - ph)
	_you_sprite.size = Vector2(pw, ph)
	_you_sprite.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_you_sprite)

	var you_name := Label.new()
	you_name.text = "You"
	you_name.position = Vector2(135, 806)
	you_name.size = Vector2(495, 54)
	you_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	you_name.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	you_name.mouse_filter = Control.MOUSE_FILTER_IGNORE
	you_name.add_theme_font_override("font", KantoTheme.font_ui())
	you_name.add_theme_font_size_override("font_size", 48)
	you_name.add_theme_color_override("font_color", YOU_NAME_COL)
	add_child(you_name)

	_you_pogs_icon = _make_pog_icon(2)
	add_child(_you_pogs_icon)
	_you_pogs_label = _make_body_label()
	add_child(_you_pogs_label)

	# Fighter card: RIVAL at (1290, 207), native 495x762
	var rival_card := TextureRect.new()
	rival_card.texture = _tex(SETUP_DIR + "fighter_card_rival.png")
	rival_card.position = Vector2(1290, 207)
	rival_card.size = Vector2(495, 762)
	rival_card.stretch_mode = TextureRect.STRETCH_KEEP
	rival_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(rival_card)

	_rival_sprite = TextureRect.new()
	_rival_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_rival_sprite.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_rival_sprite.stretch_mode = TextureRect.STRETCH_SCALE
	_rival_sprite.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_rival_sprite)

	_rival_name_label = Label.new()
	_rival_name_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_rival_name_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rival_name_label.add_theme_font_override("font", KantoTheme.font_ui())
	_rival_name_label.add_theme_font_size_override("font_size", 48)
	_rival_name_label.add_theme_color_override("font_color", RIVAL_NAME_COL)
	add_child(_rival_name_label)

	_rival_rank_img = TextureRect.new()
	_rival_rank_img.stretch_mode = TextureRect.STRETCH_KEEP
	_rival_rank_img.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_rival_rank_img)

	_rival_pogs_icon = _make_pog_icon(1)
	add_child(_rival_pogs_icon)
	_rival_pogs_label = _make_body_label()
	add_child(_rival_pogs_label)

	# VS badge at (878, 225)
	var vs_badge := TextureRect.new()
	vs_badge.texture = _tex(SETUP_DIR + "vs_badge.png")
	vs_badge.position = Vector2(878, 225)
	vs_badge.size = Vector2(165, 165)
	vs_badge.stretch_mode = TextureRect.STRETCH_KEEP
	vs_badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(vs_badge)

	# Bet panel at (705, 429), native 510x324
	var bet_panel := TextureRect.new()
	bet_panel.texture = _tex(SETUP_DIR + "bet_panel.png")
	bet_panel.position = Vector2(705, 429)
	bet_panel.size = Vector2(510, 324)
	bet_panel.stretch_mode = TextureRect.STRETCH_KEEP
	bet_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bet_panel)

	var bet_heading := Label.new()
	bet_heading.text = "Bet per side"
	bet_heading.position = Vector2(705, 462)
	bet_heading.size = Vector2(510, 46)
	bet_heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	bet_heading.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	bet_heading.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bet_heading.add_theme_font_override("font", KantoTheme.font_ui())
	bet_heading.add_theme_font_size_override("font_size", 36)
	bet_heading.add_theme_color_override("font_color", INK)
	add_child(bet_heading)

	# Bet chips, centred in a row at CHIP_Y
	_chip_btns.clear()
	_chip_imgs.clear()
	var empty := StyleBoxEmpty.new()
	for i: int in range(CHIP_XS.size()):
		var n: int = i + 1
		var cbtn := Button.new()
		cbtn.position = Vector2(CHIP_XS[i], CHIP_Y)
		cbtn.size = Vector2(87, 87)
		cbtn.focus_mode = Control.FOCUS_NONE
		cbtn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		for s: String in ["normal", "hover", "pressed", "focus", "disabled"]:
			cbtn.add_theme_stylebox_override(s, empty)
		cbtn.pressed.connect(func() -> void:
			if _is_chip_enabled(n):
				stake_selected.emit(n))
		add_child(cbtn)
		_chip_btns.append(cbtn)

		var cimg := TextureRect.new()
		cimg.stretch_mode = TextureRect.STRETCH_KEEP
		cimg.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		cimg.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cbtn.add_child(cimg)
		_chip_imgs.append(cimg)

	# Dashed divider at (741, 635)
	var divider := TextureRect.new()
	divider.texture = _tex(SETUP_DIR + "divider_dashed_tan.png")
	divider.position = Vector2(741, 635)
	divider.size = Vector2(438, 5)
	divider.stretch_mode = TextureRect.STRETCH_KEEP
	divider.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(divider)

	# Pot row centered on x=960, top y=657
	_pot_icon = _make_pog_icon(3)
	add_child(_pot_icon)
	_pot_label = _make_body_label()
	add_child(_pot_label)

	# "Challenge!" button: btn_red_9slice, box (747, 786, 425, 96), Bold 45 white button style, key_enter at (1038, 815)
	var chal_parts: Array = _make_9slice_button(
		Rect2i(747, 786, 425, 96),
		SHARED + "btn_red_9slice",
		func() -> void: challenge_pressed.emit()
	)
	_challenge_btn = chal_parts[0] as Button
	_challenge_btn.focus_mode = Control.FOCUS_NONE  # Enter is Challenge without focus, so Down leaves the top buttons
	var chal_content: Control = chal_parts[2] as Control
	add_child(_challenge_btn)

	var chal_lbl := Label.new()
	chal_lbl.text = "Challenge!"
	chal_lbl.position = Vector2(0, 0)
	chal_lbl.size = Vector2(273, 96)  # right edge at 747 + 273 = 1020 (18px before key_enter at 1038)
	chal_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	chal_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	chal_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	chal_lbl.label_settings = _colored_btn_label_settings(45)
	chal_content.add_child(chal_lbl)

	var enter_img := TextureRect.new()
	enter_img.texture = _tex(SHARED + "key_enter.png")
	enter_img.position = Vector2(291, 29)  # screen (1038, 815)
	enter_img.size = Vector2(83, 42)
	enter_img.stretch_mode = TextureRect.STRETCH_KEEP
	enter_img.mouse_filter = Control.MOUSE_FILTER_IGNORE
	chal_content.add_child(enter_img)

	# Helper caption: "Winner takes the pot.", centered, top y=906, Medium 30, #fbefd5
	var helper := Label.new()
	helper.text = "Winner takes the pot."
	helper.position = Vector2(660, 906)
	helper.size = Vector2(600, 42)
	helper.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	helper.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	helper.mouse_filter = Control.MOUSE_FILTER_IGNORE
	helper.add_theme_font_override("font", KantoTheme.font_ui_medium())
	helper.add_theme_font_size_override("font_size", 30)
	helper.add_theme_color_override("font_color", NIGHT_TEXT)
	add_child(helper)

	# Error feedback (only visible if stake check fails)
	_error_label = Label.new()
	_error_label.position = Vector2(640, 954)
	_error_label.size = Vector2(640, 38)
	_error_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_error_label.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	_error_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_error_label.add_theme_font_override("font", KantoTheme.font_ui())
	_error_label.add_theme_font_size_override("font_size", 28)
	_error_label.add_theme_color_override("font_color", ERR_COL)
	add_child(_error_label)


func _refresh_view() -> void:
	var bold_font: Font = KantoTheme.font_ui()
	var semi_font: Font = KantoTheme.font_ui_semibold()

	# Title: "Pogs vs <rival>" centered at x=960, box top y=60, height 90
	var title_txt: String = "Pogs vs %s" % _opp_name_str
	var title_sz: int = 60
	var tw: int = roundi(bold_font.get_string_size(title_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, title_sz).x)
	while (tw + 102) > 960 and title_sz > 42:
		title_sz -= 2
		tw = roundi(bold_font.get_string_size(title_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, title_sz).x)
	var box_w: int = tw + 102
	var box_x: int = roundi((1920.0 - float(box_w)) * 0.5)
	_title_patch.position = Vector2(box_x - 11, 60 - 11)
	_title_patch.size = Vector2(box_w + 22, 90 + 30)
	_title_label.label_settings = _title_label_settings(title_sz)
	_title_label.text = title_txt
	_title_label.position = Vector2(box_x, 60)
	_title_label.size = Vector2(box_w, 90)

	# You pogs row centered on card x=383, top y=866
	var you_pogs_txt: String = "1 pog" if _p_bag == 1 else ("%d pogs" % _p_bag)
	_layout_icon_text_row(_you_pogs_icon, _you_pogs_label, 383, 866, you_pogs_txt, semi_font)

	# Rival sprite bottom-centered on x=1538, feet at y=729
	var r_tex: Texture2D = _char_body_tex_for_name(_opp_name_str, RIVAL_PRESETS[_opp_idx])
	var rw: int = r_tex.get_width() * SPRITE_SCALE
	var rh: int = r_tex.get_height() * SPRITE_SCALE
	_rival_sprite.texture = r_tex
	_rival_sprite.position = Vector2(1538 - floori(float(rw) * 0.5), 729 - rh)
	_rival_sprite.size = Vector2(rw, rh)

	# Rival name + rank chip centered together as one row on card (x=1290..1785, center 1538), top y=806
	var rank_tex: Texture2D = _tex(RIVAL_DIR + RANK_FILES[_opp_idx])
	var rank_w: int = rank_tex.get_width() if rank_tex != null else 131
	var name_sz: int = 48
	var name_w: int = roundi(bold_font.get_string_size(_opp_name_str, HORIZONTAL_ALIGNMENT_LEFT, -1, name_sz).x)
	while (name_w + 15 + rank_w) > 456 and name_sz > 32:
		name_sz -= 2
		name_w = roundi(bold_font.get_string_size(_opp_name_str, HORIZONTAL_ALIGNMENT_LEFT, -1, name_sz).x)
	var row_w: int = name_w + 15 + rank_w
	var row_x: int = 1538 - floori(float(row_w) * 0.5)
	_rival_name_label.add_theme_font_size_override("font_size", name_sz)
	_rival_name_label.text = _opp_name_str
	_rival_name_label.position = Vector2(row_x, 806)
	_rival_name_label.size = Vector2(name_w + 4, 54)
	_rival_rank_img.texture = rank_tex
	_rival_rank_img.position = Vector2(row_x + name_w + 15, 807)
	_rival_rank_img.size = Vector2(rank_w, 51)

	# Rival pogs row centered on card x=1538, top y=866
	var opp_pogs_txt: String = "1 pog" if _o_bag == 1 else ("%d pogs" % _o_bag)
	_layout_icon_text_row(_rival_pogs_icon, _rival_pogs_label, 1538, 866, opp_pogs_txt, semi_font)

	# Bet chips
	for i: int in range(CHIP_XS.size()):
		var n: int = i + 1
		var enabled: bool = _is_chip_enabled(n)
		var selected: bool = enabled and (n == _stake_n)
		var btn: Button = _chip_btns[i]
		var img: TextureRect = _chip_imgs[i]
		btn.disabled = not enabled
		btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if enabled else Control.CURSOR_ARROW
		if selected:
			img.texture = _tex(SETUP_DIR + "bet_chip_%d_selected.png" % n)
			img.position = Vector2(-12, -12)
			img.size = Vector2(111, 111)
		elif enabled:
			img.texture = _tex(SETUP_DIR + "bet_chip_%d_normal.png" % n)
			img.position = Vector2(0, 0)
			img.size = Vector2(87, 87)
		else:
			img.texture = _tex(SETUP_DIR + "bet_chip_%d_disabled.png" % n)
			img.position = Vector2(0, 0)
			img.size = Vector2(87, 87)

	# Pot row centered on x=960, top y=657
	var pot_txt: String = "Pot: %d pogs" % (_stake_n * 2)
	_layout_icon_text_row(_pot_icon, _pot_label, 960, 657, pot_txt, semi_font)

	_error_label.text = _error_text
	_error_label.visible = not _error_text.is_empty()


func _layout_icon_text_row(icon: TextureRect, lbl: Label, center_x: int, top_y: int, txt: String, font: Font) -> void:
	var tw: int = roundi(font.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 33).x)
	var total_w: int = 48 + 12 + tw
	var x0: int = center_x - floori(float(total_w) * 0.5)
	icon.position = Vector2(x0, top_y)
	icon.size = Vector2(48, 48)
	lbl.text = txt
	lbl.position = Vector2(x0 + 60, top_y)
	lbl.size = Vector2(tw + 4, 48)


# ---------------------------------------------------------------- helpers

func _make_pog_icon(design_id: int) -> TextureRect:
	var t := TextureRect.new()
	t.texture = PogFaces.texture_for(design_id, 0)
	t.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	t.size = Vector2(48, 48)
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return t


func _make_body_label() -> Label:
	var l := Label.new()
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.add_theme_font_override("font", KantoTheme.font_ui_semibold())
	l.add_theme_font_size_override("font_size", 33)
	l.add_theme_color_override("font_color", INK)
	return l


func _tex(path: String) -> Texture2D:
	if not _tex_cache.has(path):
		_tex_cache[path] = load(path) as Texture2D
	return _tex_cache[path] as Texture2D


func _char_body_tex(preset: StringName) -> Texture2D:
	if not _body_cache.has(preset):
		var frames: SpriteFrames = PixelSprites.character_frames(PixelSprites.preset_look(preset))
		_body_cache[preset] = frames.get_frame_texture(&"idle_down", 0)
	return _body_cache[preset] as Texture2D


func _char_body_tex_for_name(char_name: String, fallback_preset: StringName) -> Texture2D:
	if char_name.is_empty():
		return _char_body_tex(fallback_preset)
	if not _body_cache.has(char_name):
		var frames: SpriteFrames = CastSheets.frames_for_name(char_name)
		_body_cache[char_name] = frames.get_frame_texture(&"idle_down", 0)
	return _body_cache[char_name] as Texture2D


func _make_9patch(tex_path: String, rect: Rect2i, ml: int, mt: int, mr: int, mb: int) -> NinePatchRect:
	var n := NinePatchRect.new()
	n.texture = _tex(tex_path)
	n.position = Vector2(rect.position.x, rect.position.y)
	n.size = Vector2(rect.size.x, rect.size.y)
	n.patch_margin_left = ml
	n.patch_margin_top = mt
	n.patch_margin_right = mr
	n.patch_margin_bottom = mb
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
