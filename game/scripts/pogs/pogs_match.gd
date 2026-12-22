extends Control
## 2D Pogs match screen. UI, input, and animation only; all rules/state live in C++ PogsSession.
## The widgets are built in code (see _build_ui) so the layout reads top to bottom in one place.

signal match_finished(summary: Dictionary)

enum Phase { RIVAL_SELECT, STAKE, CHALLENGE_BANNER, BATO_BATO_PIK, REVEAL, PLAYER_AIM, PLAYER_POWER, FLIP_ANIM, OPPONENT_TURN, RESULT }

const RIVAL_PRESETS: Array[StringName] = [&"buboy", &"tisoy", &"ineng"]
const HAND_NAMES: Array[String] = ["Rock", "Scissors", "Paper"]
const AIM_ZONE: float = 0.11  # width of the green good zone (fraction of the bar)
const AIM_SPEED: float = 3.8
## The bet screen ignores Enter this long, so a double tap on Play Again does not also place the bet.
const STAKE_CONFIRM_DELAY_MS: int = 300
const POWER_SPEED: float = 5.0
const METER_RIVAL_SPEED_MULT: Array[float] = [1.0, 1.15, 1.30]
const RPS_RESULT_TIME: float = 3.20
const RPS_RESULT_MIN_HOLD: float = 0.55
const RPS_RESULT_OPEN_TIME: float = 0.22
const RPS_RESULT_CLOSE_TIME: float = 0.30
const OPPONENT_AIM_DELAY: float = 1.45  # was 1.1
const POST_SLAM_BEAT: float = 1.45  # was 1.0
const REVEAL_START_DELAY: float = 0.85  # was 0.65
const POG_STAGE_SCENE: PackedScene = preload("res://scenes/pogs/pog_stage.tscn")
const POG_REVEAL_SCENE: PackedScene = preload("res://scenes/pogs/pog_reveal.tscn")

# C++ opponent strings from src/rules/pogs_opponents.h mapped to English for display.
const CPP_TEXT_MAP: Dictionary = {
	"Kulang 'yan! Dagdagan mo pa.": "Too low! Add a few more pogs.",
	"Grabe, ang dami! Baka maubos ako.": "Whoa, that's a lot! I might lose everything.",
	"Wala na akong pogs!": "I'm out of pogs!",
	"Hinamon ka ni Buboy!": "Buboy challenges you!",
	"Dagdagan mo pa, talo-talo tayo!": "Add a bit more, let's make it a real match!",
	"Sobrang laki niyan, pass muna.": "That's way too high, I'll pass.",
	"Hinamon ka ni Tisoy!": "Tisoy challenges you!",
	"Maliit masyado! Taasan mo.": "Too small! Raise your bet.",
	"Sobra na 'yan, hanggang lima lang.": "That's too much, five is my limit.",
	"Hinamon ka ni Ineng!": "Ineng challenges you!",
}

var _session: Object = null
var _game_state: Object = null
var _phase: Phase = Phase.RIVAL_SELECT
var _phase_enter_frame: int = -1
var _stake_enter_ms: int = -STAKE_CONFIRM_DELAY_MS
var _opponent_index: int = 0
var _rival_names: Array[String] = []
var _stake_n: int = 1

var _aim_t: float = 0.0
var _power_t: float = 0.0
var _locked_aim: float = 0.0
var _locked_aim_offset: Vector2 = Vector2.ZERO
var _sweet_spot_center: float = 0.5
var _sweet_spot_width: float = 0.12
var _sfx_player: AudioStreamPlayer = null

var _title_label: Label
var _hint_label: Label
var _hint_sub_label: Label
var _stack_label: Label
var _stack_head: Control
var _stage_frame: Control
var _viewport_frame: TextureRect
var _stage: PogStage
var _tray_you_frame: Control
var _tray_opp_frame: Control
var _tray_you_label: Label
var _tray_you: GridContainer
var _tray_opp_label: Label
var _tray_opp_name_label: Label
var _tray_opp_tip_label: Label
var _tray_opp: GridContainer
var _step_bet: TextureRect
var _step_rps: TextureRect
var _step_slam: TextureRect
var _buboy_chip: Control
var _buboy_status_label: Label
var _buboy_dot_timer: float = 0.0
var _buboy_dots: int = 3

var _stake_panel: VBoxContainer
var _opp_option: OptionButton
var _opp_pills: Array[Button] = []
var _you_bag_lbl: Label
var _opp_portrait: TextureRect
var _opp_bag_lbl: Label
var _vs_accept_lbl: Label
var _card_label: Label
var _bag_label: Label
var _stake_spin: SpinBox
var _stake_chips: Array[Button] = []
var _pot_label: Label
var _pot_icons: HBoxContainer
var _stake_error: Label
var _confirm_btn: Button

var _rps_panel: Control
var _round_plate: NinePatchRect
var _rr_you_icon: TextureRect
var _rr_you_hand: Label
var _rr_opp_hand: Label
var _rr_opp_icon: TextureRect
var _rr_opp_name: Label
var _rr_outcome_lbl: Label
var _rr_chosen_idx: int = -1
var _round_plate_tween: Tween = null
var _rps_reveal_elapsed: float = 0.0
var _rps_reveal_outcome: int = 0
var _rps_reveal_closing: bool = false
var _hand_buttons: Array[Button] = []
var _hand_name_labels: Array[Label] = []
var _hand_hint_labels: Array[Label] = []

var _slam_panel: Control
var _aim_row: Control
var _power_row: Control
var _aim_track: Panel
var _aim_zone: NinePatchRect
var _aim_cursor: TextureRect
var _aim_value: Label
var _power_track: Panel
var _sweet_spot_rect: NinePatchRect
var _power_needle: TextureRect
var _slam_button: TextureButton

var _result_panel: VBoxContainer
var _banner: PanelContainer
var _banner_label: Label
var _net_label: Label
var _result_row: HFlowContainer

var _flip_counter_panel: PanelContainer
var _flip_counter_label: Label
var _flip_tick_stream: AudioStreamWAV = null
var _flip_counter_tween: Tween = null
var _confetti: _ConfettiLayer = null
var _rival_select: PogsRivalSelect = null
var _challenge_ui: PogsChallengeUi = null
var _challenge_banner: PogsChallengeBanner = null
var _leave_match_btn: Button = null
var _album_before: Dictionary = {}
var _newest_unlocked_id: int = 0
var _result_buttons: Array[Button] = []


class _ConfettiLayer extends Control:
	const COLORS: Array[Color] = [
		Color("f2c14e"), Color("d9453a"), Color("3aa6a0"), Color("f08a4b"), Color("f6e7c8"), Color("4caf6a"),
	]
	var _pieces: Array[Dictionary] = []
	var _active: bool = false
	var _timer: float = 0.0

	func _init() -> void:
		set_anchors_preset(Control.PRESET_FULL_RECT)
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		visible = false

	func burst(count: int = 64) -> void:
		if PanelAnim.reduced_motion():  # the banner word and colour already say who won
			return
		_pieces.clear()
		var w: float = size.x if size.x > 0.0 else 1280.0
		var rng: RandomNumberGenerator = RandomNumberGenerator.new()
		rng.seed = Time.get_ticks_usec()
		for i: int in range(count):
			_pieces.append({
				"x": rng.randf_range(0.0, w),
				"y": rng.randf_range(-140.0, -10.0),
				"vx": rng.randf_range(-55.0, 55.0),
				"vy": rng.randf_range(130.0, 290.0),
				"sz": rng.randf_range(6.0, 12.0),
				"phase": rng.randf_range(0.0, TAU),
				"col": COLORS[i % COLORS.size()],
			})
		_timer = 3.4
		_active = true
		visible = true
		queue_redraw()

	func _process(delta: float) -> void:
		if not _active:
			return
		_timer -= delta
		if _timer <= 0.0:
			_active = false
			visible = false
			return
		for p: Dictionary in _pieces:
			p["x"] = float(p["x"]) + float(p["vx"]) * delta + sin(_timer * 6.0 + float(p["phase"])) * 24.0 * delta
			p["y"] = float(p["y"]) + float(p["vy"]) * delta
		queue_redraw()

	func _draw() -> void:
		if not _active:
			return
		var alpha: float = clampf(_timer / 0.8, 0.0, 1.0)
		for p: Dictionary in _pieces:
			var sz: float = float(p["sz"])
			var wob: float = absf(cos(_timer * 8.0 + float(p["phase"])))
			var col: Color = p["col"]
			col.a = alpha
			draw_rect(Rect2(float(p["x"]), float(p["y"]), maxf(2.0, sz * wob), sz), col)


func _ready() -> void:
	KantoTheme.apply(self)
	_rival_names = NamePool.reroll_rivals()
	_sfx_player = AudioStreamPlayer.new()
	add_child(_sfx_player)
	SoundBank.crossfade_music(&"pogs", self)
	_build_ui()
	if not ClassDB.class_exists(&"PogsSession"):
		_hint_label.text = "PogsSession C++ class not registered. Build GDExtension first."
		return
	_session = ClassDB.instantiate(&"PogsSession")
	if _game_state != null:
		_session.call("setup_from_game_state", _game_state, randi(), _opponent_index)
	else:
		_session.call("setup_fake_session", 2026, _opponent_index, false, false, false)
	_opp_option.select(_opponent_index)
	_enter_rival_select_phase()
	if TutorialTexts.has_game(&"pogs") and not UiSettings.tutorial_seen(&"pogs"):
		TutorialOverlay.open_for.call_deferred(self, &"pogs")


func set_game_state(gs: Object, opp_idx: int = 0) -> void:
	_game_state = gs
	_opponent_index = opp_idx
	if _session != null:
		_opp_option.select(opp_idx)
		_session.call("setup_from_game_state", _game_state, randi(), _opponent_index)
		_enter_rival_select_phase()


func _setup_standalone(opp_idx: int) -> void:
	_opponent_index = opp_idx
	if _game_state != null:
		_session.call("setup_from_game_state", _game_state, randi(), _opponent_index)
	else:
		_session.call("setup_fake_session", 2026, _opponent_index, false, false, false)
	_enter_stake_phase()


# ---------------------------------------------------------------- UI building

func _label(text: String, size: int = 30) -> Label:
	var l := Label.new()
	l.text = text
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", size)
	if size >= 24:
		l.add_theme_font_override("font", KantoTheme.font_bold())
	return l


func _vbox(sep: int = 6) -> VBoxContainer:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", sep)
	return v


func _button(text: String, handler: Callable, min_size: Vector2 = Vector2(0, 48)) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = min_size
	b.pressed.connect(func() -> void:
		_pop(b)
		handler.call())
	return b


const UI_PVB := "res://ui/kanto_ui_1080p/pogs_vs_buboy/"
const PVB_INK := Color("#2b1d14")
const PVB_BLUE_SUB := Color("#3a476e")
const PVB_BROWN_SUB := Color("#7a5634")


func _tex(file: String) -> Texture2D:
	return load(UI_PVB + file) as Texture2D


func _img(file: String, pos: Vector2) -> TextureRect:
	var t := TextureRect.new()
	t.texture = _tex(file)
	t.stretch_mode = TextureRect.STRETCH_KEEP
	t.position = pos
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return t


func _pvb_style(file: String, bottom: int = 18) -> StyleBoxTexture:
	var sb := StyleBoxTexture.new()
	sb.texture = _tex(file)
	sb.texture_margin_left = 12.0
	sb.texture_margin_top = 12.0
	sb.texture_margin_right = 12.0
	sb.texture_margin_bottom = float(bottom)
	return sb


func _build_ui() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var dim := ColorRect.new()
	dim.color = Color(0.08, 0.06, 0.05, 0.58)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(dim)

	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)

	root.add_child(_img("pvb_page.png", Vector2(0, 33)))

	# Dynamic title ribbon ("Pogs vs <name>") matching the orange pixel sticker look
	var title_center := CenterContainer.new()
	title_center.position = Vector2(0, 14)
	title_center.size = Vector2(1920, 124)
	title_center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(title_center)
	var title_panel := PanelContainer.new()
	title_panel.custom_minimum_size = Vector2(640, 108)
	title_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	title_panel.add_theme_stylebox_override("panel", KantoTheme.sticker_box(KantoTheme.ORANGE, 0))
	title_center.add_child(title_panel)
	var title_pad := MarginContainer.new()
	title_pad.add_theme_constant_override("margin_left", 24)
	title_pad.add_theme_constant_override("margin_right", 24)
	title_pad.add_theme_constant_override("margin_top", 4)
	title_pad.add_theme_constant_override("margin_bottom", 4)
	title_pad.mouse_filter = Control.MOUSE_FILTER_IGNORE
	title_panel.add_child(title_pad)
	var title_row := HBoxContainer.new()
	title_row.alignment = BoxContainer.ALIGNMENT_CENTER
	title_row.add_theme_constant_override("separation", 20)
	title_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	title_pad.add_child(title_row)
	var left_pog := TextureRect.new()
	left_pog.texture = _tex("icon_stack_pog.png")
	left_pog.custom_minimum_size = Vector2(52, 52)
	left_pog.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	left_pog.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	left_pog.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	left_pog.mouse_filter = Control.MOUSE_FILTER_IGNORE
	title_row.add_child(left_pog)
	_title_label = Label.new()
	_title_label.text = "Pogs vs %s" % _opp_name()
	_title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	var title_ls := LabelSettings.new()
	title_ls.font = KantoTheme.font_ui()
	title_ls.font_size = 52
	title_ls.font_color = Color("fff6e0")
	title_ls.outline_size = 8
	title_ls.outline_color = PVB_INK
	title_ls.shadow_color = PVB_INK
	title_ls.shadow_offset = Vector2(0, 5)
	title_ls.shadow_size = 0
	_title_label.label_settings = title_ls
	title_row.add_child(_title_label)
	var right_pog := TextureRect.new()
	right_pog.texture = _tex("icon_stack_pog.png")
	right_pog.custom_minimum_size = Vector2(52, 52)
	right_pog.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	right_pog.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	right_pog.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	right_pog.mouse_filter = Control.MOUSE_FILTER_IGNORE
	title_row.add_child(right_pog)

	# Step tracker
	_step_bet = _img("step_bet_done.png", Vector2(580, 149))
	root.add_child(_step_bet)
	var dash1 := Label.new()
	dash1.text = "---"
	dash1.position = Vector2(721, 170)
	dash1.size = Vector2(52, 32)
	dash1.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	dash1.add_theme_font_override("font", KantoTheme.font_ui())
	dash1.add_theme_font_size_override("font_size", 30)
	dash1.add_theme_color_override("font_color", PVB_BROWN_SUB)
	root.add_child(dash1)

	_step_rps = _img("step_rps_now.png", Vector2(773, 149))
	root.add_child(_step_rps)
	var dash2 := Label.new()
	dash2.text = "---"
	dash2.position = Vector2(1136, 170)
	dash2.size = Vector2(53, 32)
	dash2.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	dash2.add_theme_font_override("font", KantoTheme.font_ui())
	dash2.add_theme_font_size_override("font_size", 30)
	dash2.add_theme_color_override("font_color", PVB_BROWN_SUB)
	root.add_child(dash2)

	_step_slam = _img("step_slam_todo.png", Vector2(1189, 149))
	root.add_child(_step_slam)

	# Left & Right Score Cards
	var you_box: Array = _tray("You", KantoTheme.TEAL, 177, "label_you.png", "Win a round to start your stack")
	_tray_you_frame = you_box[0]
	_tray_you_label = you_box[1]
	_tray_you = you_box[2]
	root.add_child(_tray_you_frame)

	var opp_box: Array = _tray(_opp_name(), KantoTheme.ORANGE, 1551, "", "Don't let %s fill this up" % _opp_name())
	_tray_opp_frame = opp_box[0]
	_tray_opp_label = opp_box[1]
	_tray_opp = opp_box[2]
	_tray_opp_name_label = opp_box[3]
	_tray_opp_tip_label = opp_box[4]
	root.add_child(_tray_opp_frame)

	# 3D Table SubViewportContainer at (501, 252, 990, 420)
	_stage_frame = Control.new()
	_stage_frame.position = Vector2(501, 252)
	_stage_frame.size = Vector2(990, 420)
	_stage_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_stage = POG_STAGE_SCENE.instantiate() as PogStage
	_stage.set_anchors_preset(Control.PRESET_FULL_RECT)
	_stage.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_stage.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_stage_frame.add_child(_stage)
	_build_flip_counter(_stage_frame)
	root.add_child(_stage_frame)

	# Photo frame ABOVE the SubViewportContainer
	_viewport_frame = _img("viewport_frame.png", Vector2(484, 235))
	root.add_child(_viewport_frame)

	# Stack chip (top-left inside 3D table)
	var stack_chip := NinePatchRect.new()
	stack_chip.texture = _tex("part_chip_gold.png")
	stack_chip.patch_margin_left = 9
	stack_chip.patch_margin_top = 9
	stack_chip.patch_margin_right = 9
	stack_chip.patch_margin_bottom = 12
	stack_chip.position = Vector2(519, 270)
	stack_chip.size = Vector2(268, 56)
	stack_chip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_stack_head = stack_chip
	root.add_child(stack_chip)
	stack_chip.add_child(_img("icon_stack_pog.png", Vector2(17, 5)))
	_stack_label = Label.new()
	_stack_label.text = "6 in stack"
	_stack_label.position = Vector2(67, 11)
	_stack_label.size = Vector2(190, 34)
	_stack_label.add_theme_font_override("font", KantoTheme.font_ui())
	_stack_label.add_theme_font_size_override("font_size", 30)
	_stack_label.add_theme_color_override("font_color", PVB_INK)
	stack_chip.add_child(_stack_label)

	# Buboy status chip (top-right inside 3D table)
	var buboy_chip := NinePatchRect.new()
	buboy_chip.texture = _tex("part_chip_white.png")
	buboy_chip.patch_margin_left = 9
	buboy_chip.patch_margin_top = 9
	buboy_chip.patch_margin_right = 9
	buboy_chip.patch_margin_bottom = 12
	buboy_chip.position = Vector2(1156, 270)
	buboy_chip.size = Vector2(316, 56)
	buboy_chip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_buboy_chip = buboy_chip
	root.add_child(buboy_chip)
	_buboy_status_label = Label.new()
	_buboy_status_label.text = "%s is picking..." % _opp_name()
	_buboy_status_label.position = Vector2(20, 10)
	_buboy_status_label.size = Vector2(276, 36)
	_buboy_status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_buboy_status_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_buboy_status_label.add_theme_font_override("font", KantoTheme.font_ui())
	_buboy_status_label.add_theme_font_size_override("font_size", 30)
	_buboy_status_label.add_theme_color_override("font_color", PVB_INK)
	buboy_chip.add_child(_buboy_status_label)
	_set_opp_status("%s is picking..." % _opp_name())

	# Instruction row (centered HBox so _hint_label and _hint_sub_label never overlap)
	var hint_row := HBoxContainer.new()
	hint_row.position = Vector2(501, 701)
	hint_row.size = Vector2(990, 42)
	hint_row.alignment = BoxContainer.ALIGNMENT_CENTER
	hint_row.add_theme_constant_override("separation", 18)
	hint_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(hint_row)

	_hint_label = Label.new()
	_hint_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hint_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_hint_label.add_theme_font_override("font", KantoTheme.font_ui())
	_hint_label.add_theme_font_size_override("font_size", 36)
	_hint_label.add_theme_color_override("font_color", PVB_INK)
	hint_row.add_child(_hint_label)

	_hint_sub_label = Label.new()
	_hint_sub_label.text = "press 1, 2 or 3"
	_hint_sub_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_hint_sub_label.add_theme_font_override("font", KantoTheme.font_ui_semibold())
	_hint_sub_label.add_theme_font_size_override("font_size", 30)
	_hint_sub_label.add_theme_color_override("font_color", PVB_BLUE_SUB)
	hint_row.add_child(_hint_sub_label)

	var stake_wrap := Control.new()
	stake_wrap.position = Vector2(650, 240)
	stake_wrap.size = Vector2(620, 560)
	stake_wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(stake_wrap)
	_build_stake(stake_wrap)
	_build_rps(root)
	_build_slam(root)

	var result_wrap := Control.new()
	result_wrap.position = Vector2(546, 340)
	result_wrap.size = Vector2(900, 500)
	result_wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(result_wrap)
	_build_result(result_wrap)

	_confetti = _ConfettiLayer.new()
	add_child(_confetti)

	_rival_select = PogsRivalSelect.new()
	_rival_select.rival_chosen.connect(_on_rival_chosen)
	_rival_select.back_pressed.connect(func() -> void:
		_sound(&"ui_close")
		leave_immediately())
	add_child(_rival_select)

	_challenge_ui = PogsChallengeUi.new()
	_challenge_ui.opponent_selected.connect(func(idx: int) -> void:
		_sound(&"ui_click")
		_setup_standalone(idx))
	_challenge_ui.stake_selected.connect(func(n: int) -> void:
		_sound(&"ui_click")
		_stake_n = n
		_stake_spin.value = n
		_refresh_stake_chips()
		_sync_challenge_ui())
	_challenge_ui.challenge_pressed.connect(_on_confirm_stake_pressed)
	_challenge_ui.change_rival_pressed.connect(func() -> void:
		_sound(&"ui_click")
		_enter_rival_select_phase())
	_challenge_ui.how_to_play_pressed.connect(func() -> void:
		_sound(&"ui_click")
		TutorialOverlay.open_for(self, &"pogs"))
	_challenge_ui.leave_pressed.connect(leave_immediately)
	add_child(_challenge_ui)

	_challenge_banner = PogsChallengeBanner.new()
	_challenge_banner.visible = false
	_challenge_banner.banner_finished.connect(_on_challenge_banner_finished)
	add_child(_challenge_banner)

	_leave_match_btn = _button("Leave", request_leave, Vector2(220, 56))
	_leave_match_btn.theme_type_variation = &"TealButton"
	_leave_match_btn.position = Vector2(48, 36)
	_leave_match_btn.focus_mode = Control.FOCUS_ALL
	_leave_match_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	root.add_child(_leave_match_btn)


## Returns [card_root, score_label, grid_container, name_label, tip_label] for a 1080p score card.
func _tray(title_text: String, accent: Color, card_x: int, label_file: String, tip_text: String) -> Array:
	var card := Control.new()
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(_img("score_card_frame.png", Vector2(card_x, 252)))
	var name_lbl: Label = null
	if not label_file.is_empty():
		card.add_child(_img(label_file, Vector2(card_x + 16, 271)))
	else:
		var badge := PanelContainer.new()
		badge.position = Vector2(card_x + 12, 267)
		badge.size = Vector2(168, 82)
		badge.custom_minimum_size = Vector2(168, 82)
		badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
		badge.add_theme_stylebox_override("panel", KantoTheme.sticker_box(accent, 0))
		name_lbl = Label.new()
		name_lbl.text = title_text
		name_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		name_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		name_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		name_lbl.size_flags_vertical = Control.SIZE_EXPAND_FILL
		var nls := LabelSettings.new()
		nls.font = KantoTheme.font_ui()
		nls.font_size = 34
		nls.font_color = Color.WHITE
		nls.outline_size = 6
		nls.outline_color = PVB_INK
		nls.shadow_color = PVB_INK
		nls.shadow_offset = Vector2(0, 3)
		nls.shadow_size = 0
		name_lbl.label_settings = nls
		badge.add_child(name_lbl)
		card.add_child(badge)

	var score := Label.new()
	score.text = "0"
	score.position = Vector2(card_x + 188, 278)
	score.size = Vector2(66, 57)
	score.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	score.add_theme_font_override("font", KantoTheme.font_ui())
	score.add_theme_font_size_override("font_size", 72)
	score.add_theme_color_override("font_color", PVB_INK)
	card.add_child(score)

	var sub := Label.new()
	sub.text = "pogs won"
	sub.position = Vector2(card_x, 369)
	sub.size = Vector2(270, 28)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.add_theme_font_override("font", KantoTheme.font_ui_semibold())
	sub.add_theme_font_size_override("font_size", 30)
	sub.add_theme_color_override("font_color", PVB_BLUE_SUB)
	card.add_child(sub)

	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 15)
	grid.add_theme_constant_override("v_separation", 15)
	grid.position = Vector2(card_x + 21, 414)
	grid.size = Vector2(228, 390)
	for _i: int in range(15):
		var slot := TextureRect.new()
		slot.texture = _tex("pog_slot_won.png")
		slot.stretch_mode = TextureRect.STRETCH_KEEP
		slot.custom_minimum_size = Vector2(66, 66)
		var art := TextureRect.new()
		art.name = "Art"
		art.position = Vector2(1, 1)
		art.size = Vector2(64, 64)
		art.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		art.visible = false
		slot.add_child(art)
		grid.add_child(slot)
	card.add_child(grid)

	var tip := Label.new()
	tip.text = tip_text
	tip.position = Vector2(card_x + 12, 874)
	tip.size = Vector2(246, 82)
	tip.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tip.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	tip.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	tip.add_theme_font_override("font", KantoTheme.font_ui_semibold())
	tip.add_theme_font_size_override("font_size", 26)
	tip.add_theme_color_override("font_color", PVB_BLUE_SUB)
	card.add_child(tip)
	return [card, score, grid, name_lbl, tip]


func _build_stake(parent: Control) -> void:
	_stake_panel = _vbox(10)
	_stake_panel.custom_minimum_size = Vector2(620, 0)
	parent.add_child(_stake_panel)

	# Hidden OptionButton kept in sync for compatibility
	_opp_option = OptionButton.new()
	_opp_option.visible = false
	for opp_name: String in _rival_names:
		_opp_option.add_item(opp_name)
	_opp_option.item_selected.connect(_setup_standalone)
	_stake_panel.add_child(_opp_option)

	# Opponent selector pills
	var opp_row: HBoxContainer = HBoxContainer.new()
	opp_row.alignment = BoxContainer.ALIGNMENT_CENTER
	opp_row.add_theme_constant_override("separation", 10)
	_stake_panel.add_child(opp_row)
	_opp_pills.clear()
	for i: int in range(_rival_names.size()):
		var b: Button = _button(_rival_names[i], _setup_standalone.bind(i), Vector2(140, 42))
		opp_row.add_child(b)
		_opp_pills.append(b)

	# Versus Matchup Card: YOU vs OPPONENT
	var vs_row: HBoxContainer = HBoxContainer.new()
	vs_row.alignment = BoxContainer.ALIGNMENT_CENTER
	vs_row.add_theme_constant_override("separation", 14)
	_stake_panel.add_child(vs_row)

	var you_card: PanelContainer = PanelContainer.new()
	you_card.custom_minimum_size = Vector2(210, 0)
	you_card.add_theme_stylebox_override("panel", KantoTheme.flat(Color("e8f5f3"), KantoTheme.TEAL, 3, 10))
	vs_row.add_child(you_card)
	var yv: VBoxContainer = _vbox(2)
	you_card.add_child(yv)
	var you_pic: TextureRect = TextureRect.new()
	you_pic.texture = PixelSprites.character_frames(PixelSprites.preset_look(&"player")).get_frame_texture(&"idle_down", 0)
	you_pic.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	you_pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	you_pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	you_pic.custom_minimum_size = Vector2(72, 72)
	you_pic.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	yv.add_child(you_pic)
	var you_name: Label = _label("YOU", 28)
	you_name.add_theme_color_override("font_color", KantoTheme.TEAL.darkened(0.3))
	yv.add_child(you_name)
	_you_bag_lbl = _label("Bag: 10 pogs", 28)
	_you_bag_lbl.add_theme_font_override("font", KantoTheme.font_ui_semibold())
	yv.add_child(_you_bag_lbl)

	var vs_col: VBoxContainer = _vbox(6)
	vs_col.alignment = BoxContainer.ALIGNMENT_CENTER
	vs_row.add_child(vs_col)
	var vs_badge: PanelContainer = PanelContainer.new()
	vs_badge.add_theme_stylebox_override("panel", KantoTheme.box(KantoTheme.GOLD, 3, 10))
	var vs_lbl: Label = _label("VS", 28)
	vs_lbl.add_theme_color_override("font_color", KantoTheme.INK)
	vs_badge.add_child(vs_lbl)
	vs_col.add_child(vs_badge)
	_vs_accept_lbl = _label("Bet: 1-3", 28)
	_vs_accept_lbl.add_theme_font_override("font", KantoTheme.font_ui_semibold())
	vs_col.add_child(_vs_accept_lbl)

	var opp_card: PanelContainer = PanelContainer.new()
	opp_card.custom_minimum_size = Vector2(210, 0)
	opp_card.add_theme_stylebox_override("panel", KantoTheme.flat(Color("fdf1e8"), KantoTheme.ORANGE, 3, 10))
	vs_row.add_child(opp_card)
	var ov: VBoxContainer = _vbox(2)
	opp_card.add_child(ov)
	_opp_portrait = TextureRect.new()
	_opp_portrait.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_opp_portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_opp_portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_opp_portrait.custom_minimum_size = Vector2(72, 72)
	_opp_portrait.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	ov.add_child(_opp_portrait)
	_card_label = _label("%s (newbie)" % _opp_name(), 28)
	_card_label.add_theme_color_override("font_color", KantoTheme.ORANGE.darkened(0.3))
	ov.add_child(_card_label)
	_opp_bag_lbl = _label("Bag: 6 pogs", 28)
	_opp_bag_lbl.add_theme_font_override("font", KantoTheme.font_ui_semibold())
	ov.add_child(_opp_bag_lbl)

	# Hidden bag label kept for compatibility
	_bag_label = _label("", 28)
	_bag_label.visible = false
	_stake_panel.add_child(_bag_label)

	# Stake chips 1..5 + hidden SpinBox
	var stake_box: PanelContainer = PanelContainer.new()
	stake_box.theme_type_variation = &"Inset"
	_stake_panel.add_child(stake_box)
	var sv: VBoxContainer = _vbox(6)
	stake_box.add_child(sv)

	var chip_row: HBoxContainer = HBoxContainer.new()
	chip_row.alignment = BoxContainer.ALIGNMENT_CENTER
	chip_row.add_theme_constant_override("separation", 8)
	sv.add_child(chip_row)
	chip_row.add_child(PixelIcons.rect("pog", 2))
	var stake_lbl: Label = _label("Stake per side:", 28)
	stake_lbl.add_theme_font_override("font", KantoTheme.font_ui_semibold())
	chip_row.add_child(stake_lbl)

	_stake_chips.clear()
	for n: int in range(1, 6):
		var cb: Button = _button(str(n), _on_stake_chip_pressed.bind(n), Vector2(46, 42))
		chip_row.add_child(cb)
		_stake_chips.append(cb)

	_stake_spin = SpinBox.new()
	_stake_spin.visible = false
	_stake_spin.min_value = 1
	_stake_spin.max_value = 5
	_stake_spin.get_line_edit().text_submitted.connect(func(_t: String) -> void: _on_confirm_stake_pressed())
	_stake_panel.add_child(_stake_spin)

	var pot_row: HBoxContainer = HBoxContainer.new()
	pot_row.alignment = BoxContainer.ALIGNMENT_CENTER
	pot_row.add_theme_constant_override("separation", 8)
	sv.add_child(pot_row)
	_pot_label = _label("Total Pot: 2 pogs", 28)
	_pot_label.add_theme_font_override("font", KantoTheme.font_ui_semibold())
	pot_row.add_child(_pot_label)
	_pot_icons = HBoxContainer.new()
	_pot_icons.add_theme_constant_override("separation", 2)
	pot_row.add_child(_pot_icons)

	_confirm_btn = _button("CHALLENGE! [Enter]", _on_confirm_stake_pressed, Vector2(0, 52))
	_confirm_btn.theme_type_variation = &"OrangeButton"
	_confirm_btn.icon = PixelIcons.icon("pog", 1)
	_stake_panel.add_child(_confirm_btn)
	_stake_error = _label("", 28)
	_stake_error.add_theme_font_override("font", KantoTheme.font_ui_semibold())
	_stake_error.add_theme_color_override("font_color", KantoTheme.BAD)
	_stake_panel.add_child(_stake_error)


func _on_stake_chip_pressed(n: int) -> void:
	_stake_spin.value = n
	_refresh_stake_chips()


func _build_rps(parent: Control) -> void:
	_rps_panel = Control.new()
	_rps_panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	_rps_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(_rps_panel)

	var plate_anchor := VBoxContainer.new()
	plate_anchor.position = Vector2(501, 448)
	plate_anchor.size = Vector2(990, 200)
	plate_anchor.alignment = BoxContainer.ALIGNMENT_END
	plate_anchor.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rps_panel.add_child(plate_anchor)

	_round_plate = NinePatchRect.new()
	_round_plate.texture = _tex("result_plate_9slice.png")
	_round_plate.patch_margin_left = 18
	_round_plate.patch_margin_top = 22
	_round_plate.patch_margin_right = 18
	_round_plate.patch_margin_bottom = 32
	_round_plate.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_round_plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_round_plate.visible = false
	plate_anchor.add_child(_round_plate)

	var plate_pad := MarginContainer.new()
	plate_pad.add_theme_constant_override("margin_left", 36)
	plate_pad.add_theme_constant_override("margin_top", 26)
	plate_pad.add_theme_constant_override("margin_right", 36)
	plate_pad.add_theme_constant_override("margin_bottom", 36)
	plate_pad.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_round_plate.add_child(plate_pad)

	var plate_vb := VBoxContainer.new()
	plate_vb.alignment = BoxContainer.ALIGNMENT_CENTER
	plate_vb.add_theme_constant_override("separation", 6)
	plate_vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	plate_pad.add_child(plate_vb)

	var row_hb := HBoxContainer.new()
	row_hb.alignment = BoxContainer.ALIGNMENT_CENTER
	row_hb.add_theme_constant_override("separation", 12)
	row_hb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	plate_vb.add_child(row_hb)

	var you_lbl := Label.new()
	you_lbl.text = "You"
	you_lbl.add_theme_font_override("font", KantoTheme.font_ui_semibold())
	you_lbl.add_theme_font_size_override("font_size", 30)
	you_lbl.add_theme_color_override("font_color", PVB_BLUE_SUB)
	row_hb.add_child(you_lbl)

	_rr_you_icon = TextureRect.new()
	_rr_you_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_rr_you_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_rr_you_icon.custom_minimum_size = Vector2(44, 38)
	row_hb.add_child(_rr_you_icon)

	_rr_you_hand = Label.new()
	_rr_you_hand.add_theme_font_override("font", KantoTheme.font_ui())
	_rr_you_hand.add_theme_font_size_override("font_size", 30)
	_rr_you_hand.add_theme_color_override("font_color", PVB_INK)
	row_hb.add_child(_rr_you_hand)

	var vs_chip := PanelContainer.new()
	var vs_sb := StyleBoxFlat.new()
	vs_sb.bg_color = PVB_INK
	vs_sb.content_margin_left = 10.0
	vs_sb.content_margin_right = 10.0
	vs_sb.content_margin_top = 4.0
	vs_sb.content_margin_bottom = 4.0
	vs_chip.add_theme_stylebox_override("panel", vs_sb)
	var vs_lbl := Label.new()
	vs_lbl.text = "vs"
	vs_lbl.add_theme_font_override("font", KantoTheme.font_ui())
	vs_lbl.add_theme_font_size_override("font_size", 30)
	vs_lbl.add_theme_color_override("font_color", Color.WHITE)
	vs_chip.add_child(vs_lbl)
	row_hb.add_child(vs_chip)

	_rr_opp_hand = Label.new()
	_rr_opp_hand.add_theme_font_override("font", KantoTheme.font_ui())
	_rr_opp_hand.add_theme_font_size_override("font_size", 30)
	_rr_opp_hand.add_theme_color_override("font_color", PVB_INK)
	row_hb.add_child(_rr_opp_hand)

	_rr_opp_icon = TextureRect.new()
	_rr_opp_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_rr_opp_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_rr_opp_icon.custom_minimum_size = Vector2(44, 38)
	row_hb.add_child(_rr_opp_icon)

	_rr_opp_name = Label.new()
	_rr_opp_name.add_theme_font_override("font", KantoTheme.font_ui_semibold())
	_rr_opp_name.add_theme_font_size_override("font_size", 30)
	_rr_opp_name.add_theme_color_override("font_color", PVB_BLUE_SUB)
	row_hb.add_child(_rr_opp_name)

	var out_chip := NinePatchRect.new()
	out_chip.texture = _tex("result_outcome_chip_9slice.png")
	out_chip.patch_margin_left = 6
	out_chip.patch_margin_top = 10
	out_chip.patch_margin_right = 6
	out_chip.patch_margin_bottom = 12
	out_chip.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	plate_vb.add_child(out_chip)

	var out_pad := MarginContainer.new()
	out_pad.add_theme_constant_override("margin_left", 24)
	out_pad.add_theme_constant_override("margin_top", 10)
	out_pad.add_theme_constant_override("margin_right", 24)
	out_pad.add_theme_constant_override("margin_bottom", 12)
	out_chip.add_child(out_pad)

	_rr_outcome_lbl = Label.new()
	_rr_outcome_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_rr_outcome_lbl.add_theme_font_override("font", KantoTheme.font_ui())
	_rr_outcome_lbl.add_theme_font_size_override("font_size", 33)
	_rr_outcome_lbl.add_theme_color_override("font_color", PVB_INK)
	out_pad.add_child(_rr_outcome_lbl)

	# Keep NinePatchRect minimum size synced with MarginContainer content.
	plate_pad.resized.connect(func() -> void:
		_round_plate.custom_minimum_size = plate_pad.size)
	out_pad.resized.connect(func() -> void:
		out_chip.custom_minimum_size = out_pad.size)

	var card_xs: Array[int] = [570, 863, 1156]
	var icons: Array[String] = ["icon_rock.png", "icon_scissors.png", "icon_paper.png"]
	var keys: Array[String] = ["key_1.png", "key_2.png", "key_3.png"]
	var key_xs: Array[int] = [215, 219, 223]
	var hints: Array[String] = ["beats scissors", "beats paper", "beats rock"]
	var sb_normal: StyleBoxTexture = _pvb_style("hand_card_normal.png", 18)
	var sb_hover: StyleBoxTexture = _pvb_style("hand_card_hover.png", 18)
	var sb_pressed: StyleBoxTexture = _pvb_style("hand_card_pressed.png", 18)
	var sb_empty := StyleBoxEmpty.new()

	_hand_buttons.clear()
	_hand_name_labels.clear()
	_hand_hint_labels.clear()
	for i: int in range(3):
		var b := Button.new()
		b.position = Vector2(card_xs[i], 755)
		b.size = Vector2(265, 193)
		b.custom_minimum_size = Vector2(265, 193)
		b.focus_mode = Control.FOCUS_ALL
		b.add_theme_stylebox_override("normal", sb_normal)
		b.add_theme_stylebox_override("disabled", sb_normal)
		b.add_theme_stylebox_override("hover", sb_hover)
		b.add_theme_stylebox_override("focus", sb_empty)
		b.add_theme_stylebox_override("pressed", sb_pressed)
		b.pressed.connect(func() -> void:
			_on_rps_hand_pressed(i))

		var icon := TextureRect.new()
		var tex: Texture2D = _tex(icons[i])
		icon.texture = tex
		icon.stretch_mode = TextureRect.STRETCH_KEEP
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var iw: float = float(tex.get_width()) if tex != null else 76.0
		icon.position = Vector2((265.0 - iw) * 0.5, 14.0)
		b.add_child(icon)

		var keycap := _img(keys[i], Vector2(key_xs[i], -13))
		b.add_child(keycap)

		var name_lbl := Label.new()
		name_lbl.text = HAND_NAMES[i]
		name_lbl.position = Vector2(0, 90)
		name_lbl.size = Vector2(265, 36)
		name_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		name_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		name_lbl.add_theme_font_override("font", KantoTheme.font_ui())
		name_lbl.add_theme_font_size_override("font_size", 32)
		name_lbl.add_theme_color_override("font_color", PVB_INK)
		b.add_child(name_lbl)

		var hint_lbl := Label.new()
		hint_lbl.text = hints[i]
		hint_lbl.position = Vector2(0, 126)
		hint_lbl.size = Vector2(265, 40)
		hint_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		hint_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		hint_lbl.add_theme_font_override("font", KantoTheme.font_ui_semibold())
		hint_lbl.add_theme_font_size_override("font_size", 30)
		hint_lbl.add_theme_color_override("font_color", PVB_BROWN_SUB)
		b.add_child(hint_lbl)

		b.focus_entered.connect(_update_hand_card_visual.bind(i))
		b.focus_exited.connect(_update_hand_card_visual.bind(i))
		b.mouse_entered.connect(_update_hand_card_visual.bind(i))
		b.mouse_exited.connect(_update_hand_card_visual.bind(i))

		_rps_panel.add_child(b)
		_hand_buttons.append(b)
		_hand_name_labels.append(name_lbl)
		_hand_hint_labels.append(hint_lbl)
		_update_hand_card_visual(i)


func _update_hand_card_visual(idx: int) -> void:
	if idx < 0 or idx >= _hand_buttons.size():
		return
	var b: Button = _hand_buttons[idx]
	var is_chosen: bool = (_rr_chosen_idx == idx)
	var active: bool = is_chosen or ((b.has_focus() or b.is_hovered()) and not b.disabled)
	b.modulate.a = 0.45 if (_rr_chosen_idx >= 0 and not is_chosen) else 1.0
	b.position.y = 746.0 if active else 755.0
	var box_style: StyleBoxTexture = _pvb_style("hand_card_hover.png" if active else "hand_card_normal.png", 18)
	b.add_theme_stylebox_override("normal", box_style)
	b.add_theme_stylebox_override("disabled", box_style)
	var name_lbl: Label = _hand_name_labels[idx]
	var hint_lbl: Label = _hand_hint_labels[idx]
	if active:
		name_lbl.add_theme_color_override("font_color", Color.WHITE)
		name_lbl.add_theme_color_override("font_outline_color", PVB_INK)
		name_lbl.add_theme_constant_override("outline_size", 4)
		name_lbl.add_theme_color_override("font_shadow_color", PVB_INK)
		name_lbl.add_theme_constant_override("shadow_offset_x", 0)
		name_lbl.add_theme_constant_override("shadow_offset_y", 3)
		name_lbl.add_theme_constant_override("shadow_outline_size", 4)
		hint_lbl.add_theme_color_override("font_color", Color("#e2fffb"))
	else:
		name_lbl.add_theme_color_override("font_color", PVB_INK)
		name_lbl.remove_theme_color_override("font_outline_color")
		name_lbl.add_theme_constant_override("outline_size", 0)
		name_lbl.remove_theme_color_override("font_shadow_color")
		name_lbl.add_theme_constant_override("shadow_outline_size", 0)
		hint_lbl.add_theme_color_override("font_color", PVB_BROWN_SUB)


func _make_track(pos: Vector2) -> Panel:
	var t := Panel.new()
	t.position = pos
	t.size = Vector2(705, 39)
	t.custom_minimum_size = Vector2(705, 39)
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sb := StyleBoxTexture.new()
	sb.texture = _tex("meter_track.png")
	sb.texture_margin_left = 6.0
	sb.texture_margin_top = 6.0
	sb.texture_margin_right = 6.0
	sb.texture_margin_bottom = 6.0
	t.add_theme_stylebox_override("panel", sb)
	t.resized.connect(_layout_bars)
	return t


func _make_zone(file: String) -> NinePatchRect:
	var z := NinePatchRect.new()
	z.texture = _tex(file)
	z.patch_margin_left = 6
	z.patch_margin_top = 6
	z.patch_margin_right = 6
	z.patch_margin_bottom = 6
	z.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return z


func _set_slam_btn_textures(prefix: String) -> void:
	if _slam_button == null:
		return
	_slam_button.texture_normal = _tex(prefix + "_normal.png")
	_slam_button.texture_hover = _tex(prefix + "_hover.png")
	_slam_button.texture_focused = _tex(prefix + "_hover.png")
	_slam_button.texture_pressed = _tex(prefix + "_pressed.png")
	_slam_button.texture_disabled = _tex(prefix + "_normal.png")


func _build_slam(parent: Control) -> void:
	_slam_panel = Control.new()
	_slam_panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	_slam_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(_slam_panel)

	_aim_row = Control.new()
	_aim_row.set_anchors_preset(Control.PRESET_FULL_RECT)
	_aim_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_slam_panel.add_child(_aim_row)
	_aim_row.add_child(_img("label_aim.png", Vector2(614, 748)))
	_aim_track = _make_track(Vector2(744, 762))
	_aim_row.add_child(_aim_track)
	_aim_zone = _make_zone("zone_aim.png")
	_aim_track.add_child(_aim_zone)
	_aim_cursor = _img("needle.png", Vector2(0, -21))
	_aim_cursor.size = Vector2(30, 69)
	_aim_track.add_child(_aim_cursor)
	_aim_value = Label.new()
	_aim_value.text = "lock the cursor in the green zone"
	_aim_value.position = Vector2(744, 810)
	_aim_value.size = Vector2(705, 27)
	_aim_value.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_aim_value.add_theme_font_override("font", KantoTheme.font_ui_semibold())
	_aim_value.add_theme_font_size_override("font_size", 30)
	_aim_value.add_theme_color_override("font_color", PVB_BLUE_SUB)
	_aim_row.add_child(_aim_value)

	_power_row = Control.new()
	_power_row.set_anchors_preset(Control.PRESET_FULL_RECT)
	_power_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_slam_panel.add_child(_power_row)
	_power_row.add_child(_img("label_power.png", Vector2(564, 838)))
	_power_track = _make_track(Vector2(744, 852))
	_power_row.add_child(_power_track)
	_sweet_spot_rect = _make_zone("zone_power.png")
	_power_track.add_child(_sweet_spot_rect)
	_power_needle = _img("needle.png", Vector2(0, -21))
	_power_needle.size = Vector2(30, 69)
	_power_track.add_child(_power_needle)
	var power_hint := Label.new()
	power_hint.text = "stop the needle inside the gold sweet spot"
	power_hint.position = Vector2(744, 894)
	power_hint.size = Vector2(705, 27)
	power_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	power_hint.add_theme_font_override("font", KantoTheme.font_ui_semibold())
	power_hint.add_theme_font_size_override("font_size", 30)
	power_hint.add_theme_color_override("font_color", PVB_BLUE_SUB)
	_power_row.add_child(power_hint)

	_slam_button = TextureButton.new()
	_slam_button.position = Vector2(835, 937)
	_slam_button.size = Vector2(412, 111)
	_slam_button.stretch_mode = TextureButton.STRETCH_KEEP
	_slam_button.focus_mode = Control.FOCUS_ALL
	_slam_button.action_mode = BaseButton.ACTION_MODE_BUTTON_PRESS
	_set_slam_btn_textures("btn_lock_aim")
	_slam_button.pressed.connect(func() -> void:
		_pop(_slam_button)
		_on_slam_button_pressed()
		get_viewport().set_input_as_handled())  # or the same Space or Enter also fast-forwards the slam
	_slam_panel.add_child(_slam_button)


func _build_result(parent: Control) -> void:
	_result_panel = _vbox(18)
	_result_panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	_result_panel.alignment = BoxContainer.ALIGNMENT_CENTER
	parent.add_child(_result_panel)
	_banner = PanelContainer.new()
	_banner_label = _label("", 56)
	_banner_label.add_theme_font_override("font", KantoTheme.font_ui())
	_banner_label.add_theme_color_override("font_color", PVB_INK)
	_banner.add_child(_banner_label)
	_result_panel.add_child(_banner)
	_net_label = _label("", 28)
	_net_label.add_theme_font_override("font", KantoTheme.font_ui_semibold())
	_net_label.add_theme_color_override("font_color", PVB_INK)
	_result_panel.add_child(_net_label)
	_result_row = HFlowContainer.new()
	_result_row.alignment = FlowContainer.ALIGNMENT_CENTER
	_result_row.add_theme_constant_override("h_separation", 10)
	_result_row.add_theme_constant_override("v_separation", 10)
	_result_panel.add_child(_result_row)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 18)
	_result_panel.add_child(row)
	var again_btn: Button = _button("Play Again", _on_play_again_pressed, Vector2(240, 58))
	again_btn.add_theme_font_override("font", KantoTheme.font_ui())
	again_btn.add_theme_font_size_override("font_size", 30)
	var exit_btn: Button = _button("Back to the Street", _on_exit_pressed, Vector2(280, 58))
	exit_btn.add_theme_font_override("font", KantoTheme.font_ui())
	exit_btn.add_theme_font_size_override("font_size", 30)
	row.add_child(again_btn)
	row.add_child(exit_btn)
	_result_buttons = [again_btn, exit_btn]


# ---------------------------------------------------------------- helpers

func _sound(id: StringName) -> void:
	SoundBank.play_sfx(id, self)


func _opp_name() -> String:
	if _rival_names.size() != 3:
		_rival_names = NamePool.rival_names()
	return _rival_names[clampi(_opponent_index, 0, _rival_names.size() - 1)]


func _refresh_opp_labels() -> void:
	var rname: String = _opp_name()
	if _title_label != null:
		_title_label.text = "Pogs vs %s" % rname
	if _tray_opp_name_label != null:
		_tray_opp_name_label.text = rname
		if _tray_opp_name_label.label_settings != null:
			var f: Font = KantoTheme.font_ui()
			var sz: int = 34
			while f.get_string_size(rname, HORIZONTAL_ALIGNMENT_LEFT, -1, sz).x > 134.0 and sz > 20:
				sz -= 2
			_tray_opp_name_label.label_settings.font_size = sz
	if _tray_opp_tip_label != null:
		_tray_opp_tip_label.text = "Don't let %s fill this up" % rname


func _set_opp_status(txt: String) -> void:
	if _buboy_status_label == null or _buboy_chip == null:
		return
	var f: Font = KantoTheme.font_ui()
	var sz: int = 30
	var tw: float = f.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, sz).x
	if tw > 420.0:
		sz = 26
		tw = f.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, sz).x
	_buboy_status_label.add_theme_font_size_override("font_size", sz)
	_buboy_status_label.text = txt
	var chip_w: float = maxf(316.0, tw + 48.0)
	_buboy_chip.size.x = chip_w
	_buboy_chip.position.x = 1472.0 - chip_w
	_buboy_status_label.position.x = 20.0
	_buboy_status_label.size.x = chip_w - 40.0


func _clear(node: Node) -> void:
	for child: Node in node.get_children():
		node.remove_child(child)
		child.queue_free()


## A pause that stops with the screen: a tween bound to this node, unlike a SceneTreeTimer.
func _wait(seconds: float) -> void:
	var pause: Tween = create_tween()
	pause.tween_interval(seconds)
	await pause.finished


## Fades a screen in when it first appears, so phases never hard cut.
func _set_shown(c: CanvasItem, on: bool) -> void:
	if on and not c.visible:
		c.modulate.a = 0.0
		create_tween().tween_property(c, "modulate:a", 1.0, 0.18).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	c.visible = on


static func _pogs_word(count: int) -> String:
	return "pog" if absi(count) == 1 else "pogs"


## Quick scale-in so presses and new panels feel responsive. Never blocks input.
func _pop(c: Control) -> void:
	if not is_inside_tree() or PanelAnim.reduced_motion():
		return
	if c.has_meta(&"pop") and (c.get_meta(&"pop") as Tween).is_valid():
		(c.get_meta(&"pop") as Tween).kill()
	# shrink before the first frame is drawn, so it never shows full size and then jumps small
	c.pivot_offset = c.size * 0.5
	c.scale = Vector2(0.95, 0.95)
	var tw: Tween = create_tween()
	c.set_meta(&"pop", tw)
	tw.tween_property(c, "scale", Vector2.ONE, 0.14).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## A face-up pog with a rarity-colored border and a name tooltip.
func _chip(id: int, px: int) -> PanelContainer:
	var info: Dictionary = _session.call("get_design_info", id)
	var r: int = clampi(int(info.get("rarity_index", 0)), 0, 3)
	var pc := PanelContainer.new()
	pc.mouse_filter = Control.MOUSE_FILTER_STOP
	pc.add_theme_stylebox_override("panel", KantoTheme.flat(KantoTheme.PAPER, KantoTheme.RARITY_COLORS[r], 3, 2))
	pc.tooltip_text = "#%d %s (%s)" % [id, String(info.get("name", "")), String(info.get("rarity", ""))]
	var t := TextureRect.new()
	t.custom_minimum_size = Vector2(px, px)
	t.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	t.texture = PogFaces.texture_for(id, r)
	pc.add_child(t)
	pc.pivot_offset = Vector2(px + 10, px + 10) * 0.5
	return pc


func _fill_chips(box: Control, ids: PackedInt32Array, px: int) -> void:
	if box is GridContainer:
		var slots: Array[Node] = box.get_children()
		for i: int in range(slots.size()):
			var slot: Node = slots[i]
			var art: TextureRect = slot.get_node_or_null("Art") as TextureRect
			if art == null:
				continue
			if i < ids.size():
				var id: int = ids[i]
				var info: Dictionary = _session.call("get_design_info", id)
				var r: int = clampi(int(info.get("rarity_index", 0)), 0, 3)
				art.texture = PogFaces.texture_for(id, r)
				art.tooltip_text = "#%d %s (%s)" % [id, String(info.get("name", "")), String(info.get("rarity", ""))]
				if not art.visible:
					art.visible = true
					art.pivot_offset = art.size * 0.5
					_pop(art)
			else:
				art.texture = null
				art.visible = false
		return
	_clear(box)
	for id: int in ids:
		box.add_child(_chip(id, px))


func _update_step_tracker() -> void:
	if _step_bet == null:
		return
	match _phase:
		Phase.RIVAL_SELECT, Phase.STAKE, Phase.CHALLENGE_BANNER:
			_step_bet.texture = _tex("step_bet_now.png")
			_step_rps.texture = _tex("step_rps_todo.png")
			_step_slam.texture = _tex("step_slam_todo.png")
		Phase.BATO_BATO_PIK, Phase.REVEAL:
			_step_bet.texture = _tex("step_bet_done.png")
			_step_rps.texture = _tex("step_rps_now.png")
			_step_slam.texture = _tex("step_slam_todo.png")
		_:
			_step_bet.texture = _tex("step_bet_done.png")
			_step_rps.texture = _tex("step_rps_done.png")
			_step_slam.texture = _tex("step_slam_now.png")


func _show_only_panel(active: Control) -> void:
	var in_pre_match: bool = (_phase == Phase.RIVAL_SELECT or _phase == Phase.STAKE or _phase == Phase.CHALLENGE_BANNER)
	for p: Control in [_stake_panel, _rps_panel, _slam_panel, _result_panel]:
		p.visible = (p == active and not in_pre_match)
	var show_stage: bool = (not in_pre_match and active != _result_panel)
	_set_shown(_stack_head, show_stage)
	_set_shown(_stage_frame, show_stage)
	if _viewport_frame != null:
		_set_shown(_viewport_frame, show_stage)
	if _tray_you_frame != null:
		_set_shown(_tray_you_frame, not in_pre_match)
	if _tray_opp_frame != null:
		_set_shown(_tray_opp_frame, not in_pre_match)
	if _buboy_chip != null:
		_buboy_chip.visible = (_phase == Phase.BATO_BATO_PIK or _phase == Phase.REVEAL or _phase == Phase.OPPONENT_TURN)
	_hint_label.visible = (not in_pre_match and active != _result_panel)
	if _hint_sub_label != null:
		_hint_sub_label.visible = (_phase == Phase.BATO_BATO_PIK or _phase == Phase.REVEAL)
	_update_step_tracker()
	if not show_stage and _flip_counter_panel != null:
		_flip_counter_panel.visible = false
	if _rival_select != null:
		_set_shown(_rival_select, _phase == Phase.RIVAL_SELECT)
	if _challenge_ui != null:
		_set_shown(_challenge_ui, _phase == Phase.STAKE or _phase == Phase.CHALLENGE_BANNER)
	if _challenge_banner != null and _phase == Phase.CHALLENGE_BANNER:
		_challenge_banner.visible = true  # it hides itself once it has faded out
	if _leave_match_btn != null:
		_leave_match_btn.visible = (not in_pre_match and active != _result_panel)
	if not in_pre_match and active != null:
		_pop(active)


func _build_flip_counter(parent: Control) -> void:
	var overlay: Control = Control.new()
	overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(overlay)

	_flip_counter_panel = PanelContainer.new()
	_flip_counter_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_flip_counter_panel.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_flip_counter_panel.offset_left = -168.0
	_flip_counter_panel.offset_top = 12.0
	_flip_counter_panel.offset_right = -12.0
	_flip_counter_panel.offset_bottom = 60.0
	_flip_counter_panel.add_theme_stylebox_override("panel", KantoTheme.box(Color(0.14, 0.09, 0.07, 0.90), 3, 10))
	_flip_counter_panel.visible = false
	overlay.add_child(_flip_counter_panel)

	_flip_counter_label = Label.new()
	_flip_counter_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_flip_counter_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_flip_counter_label.add_theme_font_override("font", KantoTheme.font_ui_semibold())
	_flip_counter_label.add_theme_font_size_override("font_size", 30)
	_flip_counter_label.add_theme_color_override("font_color", KantoTheme.CREAM)
	_flip_counter_label.add_theme_color_override("font_outline_color", KantoTheme.INK)
	_flip_counter_label.add_theme_constant_override("outline_size", 4)
	_flip_counter_panel.add_child(_flip_counter_label)
	_flip_tick_stream = _make_flip_tick_sfx()


func _make_flip_tick_sfx() -> AudioStreamWAV:
	var rate: int = 22050
	var count: int = int(rate * 0.075)
	var bytes: PackedByteArray = PackedByteArray()
	bytes.resize(count * 2)
	for i: int in range(count):
		var t: float = float(i) / float(rate)
		var env: float = pow(1.0 - float(i) / float(count), 2.0)
		var v: float = sin(t * TAU * 660.0) * env * 0.55
		bytes.encode_s16(i * 2, clampi(int(v * 32767.0), -32767, 32767))
	var wav: AudioStreamWAV = AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = rate
	wav.data = bytes
	return wav


func _play_flip_tick(step: int) -> void:
	if _flip_tick_stream == null or not is_inside_tree():
		return
	var p: AudioStreamPlayer = AudioStreamPlayer.new()
	p.bus = AudioBuses.SFX
	p.stream = _flip_tick_stream
	p.pitch_scale = 1.0 + float(step) * 0.12
	p.volume_db = -8.0
	p.finished.connect(p.queue_free)
	add_child(p)
	p.play()


func _animate_flip_counter(total_flips: int) -> void:
	if _flip_counter_panel == null:
		return
	if _flip_counter_tween != null and _flip_counter_tween.is_valid():
		_flip_counter_tween.kill()
	if total_flips <= 0:
		_flip_counter_panel.visible = false
		return
	_flip_counter_panel.visible = false  # appears with its first count
	_flip_counter_tween = create_tween()
	_flip_counter_tween.set_speed_scale(PogStage.PLAYBACK_SPEED)  # stays in step with the pogs
	_flip_counter_tween.tween_interval(PogStage.DROP_TIME + 0.06)
	for i: int in range(1, total_flips + 1):
		_flip_counter_tween.tween_callback(_set_flip_counter_step.bind(i))
		if i < total_flips:
			_flip_counter_tween.tween_interval(0.11)


func _set_flip_counter_step(n: int) -> void:
	if _flip_counter_panel == null or not is_instance_valid(_flip_counter_panel):
		return
	_flip_counter_panel.visible = true
	_buboy_chip.visible = false  # the rival's status chip sits on the same corner
	var is_combo: bool = n >= 3
	_flip_counter_label.text = ("x%d FLIPS!" % n) if is_combo else ("x%d" % n)
	_flip_counter_label.add_theme_color_override("font_color", KantoTheme.GOLD if is_combo else KantoTheme.CREAM)
	_flip_counter_panel.pivot_offset = _flip_counter_panel.size * 0.5
	_play_flip_tick(n - 1)
	if PanelAnim.reduced_motion():
		_flip_counter_panel.scale = Vector2.ONE
		return
	_flip_counter_panel.scale = Vector2(1.28, 0.78)
	create_tween().tween_property(_flip_counter_panel, "scale", Vector2.ONE, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func demo_flip_counter(count: int = 3) -> void:
	_enter_player_aim()
	_set_flip_counter_step(count)
	_flip_counter_panel.visible = true
	_flip_counter_panel.scale = Vector2.ONE


func _layout_bars() -> void:
	if _power_needle == null:  # resized fires while the slam panel is still being built
		return
	# Cursor/needle centres travel over (width - item width); zones use the same span.
	var bars: Array = [
		[_aim_track, _aim_zone, _aim_cursor, 0.5, AIM_ZONE],
		[_power_track, _sweet_spot_rect, _power_needle, _sweet_spot_center, _sweet_spot_width],
	]
	for t: Array in bars:
		var track: Panel = t[0]
		var zone: NinePatchRect = t[1]
		var item: TextureRect = t[2]
		var span: float = maxf(1.0, track.size.x - item.size.x)
		zone.position = Vector2(item.size.x * 0.5 + (float(t[3]) - float(t[4]) * 0.5) * span, 4)
		zone.size = Vector2(maxf(24.0, float(t[4]) * span), 30)


# ---------------------------------------------------------------- phases

func _get_all_rival_bag_counts() -> Array[int]:
	var counts: Array[int] = [6, 7, 7]
	if _session == null:
		return counts
	if _game_state != null:
		for i: int in range(3):
			var info: Dictionary = _session.call("get_opponent_info", i)
			counts[i] = int(info.get("opponent_bag_count", counts[i]))
	else:
		var info: Dictionary = _session.call("get_opponent_info", _opponent_index)
		counts[clampi(_opponent_index, 0, 2)] = int(info.get("opponent_bag_count", counts[clampi(_opponent_index, 0, 2)]))
	return counts


func _release_stale_focus() -> void:
	if not is_inside_tree():
		return
	var owner: Control = get_viewport().gui_get_focus_owner()
	if owner != null:
		owner.release_focus()


func _enter_rival_select_phase() -> void:
	_phase = Phase.RIVAL_SELECT
	if _challenge_banner != null:
		_challenge_banner.stop()
	_stage.hide_aim_guide()
	_release_stale_focus()
	if _rival_select != null:
		_rival_select.setup(_rival_names, _get_all_rival_bag_counts(), _opponent_index)
	_show_only_panel(_stake_panel)


func _on_rival_chosen(idx: int) -> void:
	if _phase != Phase.RIVAL_SELECT:
		return
	_sound(&"ui_confirm")
	_setup_standalone(clampi(idx, 0, 2))


func _enter_stake_phase() -> void:
	_phase = Phase.STAKE
	_stake_enter_ms = Time.get_ticks_msec()
	if _challenge_banner != null:
		_challenge_banner.stop()
	var info: Dictionary = _session.call("get_opponent_info", _opponent_index)
	var lo: int = int(info.get("min_stake", 1))
	var hi: int = mini(3, int(info.get("max_stake", 3)))
	_opp_option.select(_opponent_index)
	_refresh_opp_labels()
	_hint_label.text = _tr_cpp(String(info.get("challenge_splash", "Pick your bet, then press Enter.")))
	var opp_key: StringName = RIVAL_PRESETS[clampi(_opponent_index, 0, RIVAL_PRESETS.size() - 1)]
	if _opp_portrait != null:
		var rname: String = _opp_name()
		var opp_frames: SpriteFrames = CastSheets.frames_for_name(rname) if not rname.is_empty() else PixelSprites.character_frames(PixelSprites.preset_look(opp_key))
		_opp_portrait.texture = opp_frames.get_frame_texture(&"idle_down", 0)
	_card_label.text = "%s (%s)" % [_opp_name(), String(info.get("template", ""))]
	var p_bag: int = int(info.get("player_bag_count", 0))
	var o_bag: int = int(info.get("opponent_bag_count", 0))
	if _you_bag_lbl != null:
		_you_bag_lbl.text = "Bag: %d %s" % [p_bag, _pogs_word(p_bag)]
	if _opp_bag_lbl != null:
		_opp_bag_lbl.text = "Bag: %d %s" % [o_bag, _pogs_word(o_bag)]
	if _vs_accept_lbl != null:
		_vs_accept_lbl.text = "Bets: %d - %d" % [lo, hi]
	_bag_label.text = "Your bag: %d %s   |   %s's bag: %d" % [p_bag, _pogs_word(p_bag), _opp_name(), o_bag]
	for i: int in range(_opp_pills.size()):
		var active: bool = i == _opponent_index
		_opp_pills[i].add_theme_stylebox_override("normal", KantoTheme.box(KantoTheme.ORANGE if active else KantoTheme.PAPER, 3, 6))
		_opp_pills[i].add_theme_color_override("font_color", KantoTheme.CREAM if active else KantoTheme.INK)
	var max_affordable: int = mini(hi, mini(p_bag, o_bag))
	var default_stake: int = clampi(lo, lo, maxi(lo, max_affordable))
	_stake_n = default_stake
	_stake_spin.min_value = lo
	_stake_spin.max_value = maxi(lo, hi)
	_stake_spin.value = default_stake
	_refresh_stake_chips()
	_stake_error.text = ""
	_stage.hide_aim_guide()
	_release_stale_focus()
	_show_only_panel(_stake_panel)
	_refresh_stack_display()
	_sync_challenge_ui()


func _enter_challenge_banner_phase() -> void:
	_phase = Phase.CHALLENGE_BANNER
	_release_stale_focus()
	_show_only_panel(_stake_panel)
	if _challenge_banner != null:
		_challenge_banner.play(_opponent_index, _opp_name(), _stake_n)
	else:
		_enter_rps_phase()


func _on_challenge_banner_finished() -> void:
	if _phase != Phase.CHALLENGE_BANNER:
		return
	_enter_rps_phase()


func _sync_challenge_ui(err_msg: String = "") -> void:
	if _challenge_ui == null or _session == null:
		return
	var info: Dictionary = _session.call("get_opponent_info", _opponent_index)
	var summary: Dictionary = _session.call("get_match_summary")
	var p_won: PackedInt32Array = summary.get("player_won", PackedInt32Array())
	var o_won: PackedInt32Array = summary.get("opponent_won", PackedInt32Array())
	_challenge_ui.set_rival_names(_rival_names)
	_challenge_ui.update_state(
		_opponent_index,
		int(_stake_spin.value),
		int(info.get("min_stake", 1)),
		int(info.get("max_stake", 3)),
		int(info.get("player_bag_count", 0)),
		int(info.get("opponent_bag_count", 0)),
		_opp_name(),
		String(info.get("template", "newbie")),
		_tr_cpp(String(info.get("challenge_splash", "Challenges you!"))),
		p_won,
		o_won,
		err_msg
	)


func _refresh_stake_chips() -> void:
	var lo: int = int(_stake_spin.min_value)
	var hi: int = int(_stake_spin.max_value)
	var cur: int = int(_stake_spin.value)
	for i: int in range(_stake_chips.size()):
		var n: int = i + 1
		var b: Button = _stake_chips[i]
		var allowed: bool = n >= lo and n <= hi
		b.disabled = not allowed
		var sel: bool = n == cur
		b.add_theme_stylebox_override("normal", KantoTheme.box(KantoTheme.GOLD if sel else (KantoTheme.PAPER if allowed else KantoTheme.PAPER_DARK), 3, 6))
		b.add_theme_color_override("font_color", KantoTheme.INK)
	if _pot_label != null:
		_pot_label.text = "Total Pot: %d pogs (%d each)" % [cur * 2, cur]
	if _pot_icons != null:
		_clear(_pot_icons)
		for _i: int in range(mini(cur * 2, 10)):
			_pot_icons.add_child(PixelIcons.rect("pog", 1))


func _tr_cpp(s: String) -> String:
	var mapped: String = String(CPP_TEXT_MAP.get(s, s))
	var rname: String = _opp_name()
	for legacy: String in ["Buboy", "Tisoy", "Ineng"]:
		if mapped.contains(legacy):
			mapped = mapped.replace(legacy, rname)
	return mapped


func _on_confirm_stake_pressed() -> void:
	if _phase != Phase.STAKE:
		return
	_stake_n = int(_stake_spin.value)
	var check: Dictionary = _session.call("check_stake", _stake_n)
	if not bool(check.get("ok", false)):
		_sound(&"ui_confirm")
		var err_s: String = _tr_cpp(String(check.get("reason", "Invalid stake")))
		_stake_error.text = err_s
		_sync_challenge_ui(err_s)
		_pop(_stake_error)
		return
	if not bool(_session.call("start_match", _stake_n)):
		_sound(&"ui_confirm")
		_stake_error.text = "Could not start match."
		_sync_challenge_ui("Could not start match.")
		return
	_snapshot_album_before()
	_sound(&"pogs_shuffle")
	_enter_challenge_banner_phase()


func _snapshot_album_before() -> void:
	_album_before.clear()
	if _game_state == null or not ClassDB.class_exists(&"PogsAlbumView"):
		return
	var av: Object = ClassDB.instantiate(&"PogsAlbumView")
	av.call("bind_game_state", _game_state)
	for id_val: int in range(1, 31):
		_album_before[id_val] = bool(av.call("has_design", id_val))


func _enter_rps_phase() -> void:
	_phase = Phase.BATO_BATO_PIK
	_rr_chosen_idx = -1
	_rps_reveal_elapsed = 0.0
	_rps_reveal_closing = false
	_kill_round_plate_tween()
	_hint_label.text = "Pick your hand!"
	if _hint_sub_label != null:
		_hint_sub_label.text = "press 1, 2 or 3"
		_hint_sub_label.visible = true
	if _round_plate != null:
		_round_plate.visible = false
		_round_plate.modulate.a = 1.0
		_round_plate.scale = Vector2.ONE
	_buboy_dots = 3
	_buboy_dot_timer = 0.0
	_set_opp_status("%s is picking..." % _opp_name())
	_set_hands_enabled(true)
	_show_only_panel(_rps_panel)
	_refresh_stack_display()
	# A focused card looks the same as a hovered one, so none is focused until the player steers.
	get_viewport().gui_release_focus()


func _set_hands_enabled(on: bool) -> void:
	for i: int in range(_hand_buttons.size()):
		_hand_buttons[i].disabled = not on
		_update_hand_card_visual(i)


func _kill_round_plate_tween() -> void:
	if _round_plate_tween != null and _round_plate_tween.is_valid():
		_round_plate_tween.kill()
	_round_plate_tween = null


func _show_round_result_plate(p_idx: int, o_idx: int, outcome: int) -> void:
	var icons: Array[String] = ["icon_rock.png", "icon_scissors.png", "icon_paper.png"]
	var p_tex: Texture2D = _tex(icons[p_idx])
	var o_tex: Texture2D = _tex(icons[o_idx])
	_rr_you_icon.texture = p_tex
	if p_tex != null:
		_rr_you_icon.custom_minimum_size = p_tex.get_size() * 0.5
	_rr_you_hand.text = HAND_NAMES[p_idx]
	_rr_opp_hand.text = HAND_NAMES[o_idx]
	_rr_opp_icon.texture = o_tex
	if o_tex != null:
		_rr_opp_icon.custom_minimum_size = o_tex.get_size() * 0.5
	_rr_opp_name.text = _opp_name()
	if outcome == 1:
		_rr_outcome_lbl.text = "You go first!"
		_hint_label.text = "%s beats %s!" % [HAND_NAMES[p_idx], HAND_NAMES[o_idx].to_lower()]
	elif outcome == -1:
		_rr_outcome_lbl.text = "%s goes first!" % _opp_name()
		_hint_label.text = "%s beats %s!" % [HAND_NAMES[o_idx], HAND_NAMES[p_idx].to_lower()]
	else:
		_rr_outcome_lbl.text = "Tie! Pick again"
		_hint_label.text = "Tie! Same hand!"
	if _hint_sub_label != null:
		_hint_sub_label.text = "Space / click to continue"
		_hint_sub_label.visible = true
	_set_opp_status("%s picked %s" % [_opp_name(), HAND_NAMES[o_idx]])
	_kill_round_plate_tween()
	var reduced: bool = PanelAnim.reduced_motion()
	_round_plate.modulate.a = 0.0
	_round_plate.scale = Vector2.ONE if reduced else Vector2(0.88, 0.88)
	_round_plate.visible = true
	await get_tree().process_frame
	if not is_inside_tree() or not is_instance_valid(_round_plate) or _phase != Phase.REVEAL or _rps_reveal_closing:
		return
	_round_plate.pivot_offset = _round_plate.size * 0.5
	var open_dur: float = PanelAnim.REDUCED_TIME if reduced else RPS_RESULT_OPEN_TIME
	_round_plate_tween = create_tween().set_parallel(true)
	_round_plate_tween.tween_property(_round_plate, "modulate:a", 1.0, open_dur).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	if not reduced:
		_round_plate_tween.tween_property(_round_plate, "scale", Vector2.ONE, open_dur).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _hide_round_result_plate() -> void:
	if _round_plate == null or not is_instance_valid(_round_plate) or not _round_plate.visible:
		return
	_kill_round_plate_tween()
	var reduced: bool = PanelAnim.reduced_motion()
	_round_plate.pivot_offset = _round_plate.size * 0.5
	var close_dur: float = PanelAnim.REDUCED_TIME if reduced else RPS_RESULT_CLOSE_TIME
	_round_plate_tween = create_tween().set_parallel(true)
	_round_plate_tween.tween_property(_round_plate, "modulate:a", 0.0, close_dur).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	if not reduced:
		_round_plate_tween.tween_property(_round_plate, "scale", Vector2(0.90, 0.90), close_dur).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	await _round_plate_tween.finished
	_round_plate_tween = null
	if is_instance_valid(_round_plate):
		_round_plate.visible = false
		_round_plate.modulate.a = 1.0
		_round_plate.scale = Vector2.ONE


func _dismiss_round_result_plate() -> void:
	if _phase != Phase.REVEAL or _rps_reveal_closing:
		return
	_rps_reveal_closing = true
	var outcome: int = _rps_reveal_outcome
	await _hide_round_result_plate()
	if not is_inside_tree() or _phase != Phase.REVEAL:
		_rps_reveal_closing = false
		return
	_rps_reveal_closing = false
	_rr_chosen_idx = -1
	if outcome == 0:
		_phase = Phase.BATO_BATO_PIK
		_hint_label.text = "Pick your hand!"
		if _hint_sub_label != null:
			_hint_sub_label.text = "press 1, 2 or 3"
			_hint_sub_label.visible = true
		_set_opp_status("%s is picking..." % _opp_name())
		_set_hands_enabled(true)
		get_viewport().gui_release_focus()  # the card just clicked still holds focus
		return
	if outcome == 1:
		_enter_player_aim()
	else:
		_enter_opponent_turn()


func _on_rps_hand_pressed(hand_index: int) -> void:
	if _phase != Phase.BATO_BATO_PIK:
		return
	var res: Dictionary = _session.call("play_bato_bato_pik", hand_index)
	_sound(&"pogs_rps_pick")
	get_tree().create_timer(0.15).timeout.connect(_sound.bind(&"pogs_rps_reveal"))  # after the pick, not on top
	var outcome: int = int(res.get("result", 0))
	var p_idx: int = int(res.get("player_hand", hand_index))
	var o_idx: int = int(res.get("opponent_hand", 0))

	_phase = Phase.REVEAL
	_phase_enter_frame = Engine.get_process_frames()
	_rr_chosen_idx = p_idx
	_rps_reveal_elapsed = 0.0
	_rps_reveal_outcome = outcome
	_rps_reveal_closing = false
	_release_stale_focus()
	_set_hands_enabled(false)
	_show_round_result_plate(p_idx, o_idx, outcome)


func _meter_speed_mult() -> float:
	return METER_RIVAL_SPEED_MULT[clampi(_opponent_index, 0, METER_RIVAL_SPEED_MULT.size() - 1)]


func _random_edge_phase() -> float:
	return (-PI * 0.5) if (randi() % 2 == 0) else (PI * 0.5)


func _calc_aim_accuracy(n: float) -> float:
	var dist: float = absf(n - 0.5)
	var half_z: float = AIM_ZONE * 0.5
	if dist <= half_z:
		return lerpf(1.0, 0.88, dist / maxf(0.0001, half_z))
	return clampf(pow(maxf(0.0, 1.0 - dist * 2.0), 1.85), 0.0, 0.85)


func _calc_power_accuracy(n: float) -> float:
	var dist: float = absf(n - _sweet_spot_center)
	var half_w: float = _sweet_spot_width * 0.5
	if dist <= half_w:
		return 1.0
	return clampf(pow(maxf(0.0, 1.0 - (dist - half_w) * 2.6), 1.6), 0.0, 1.0)


func _set_slam_enabled(on: bool) -> void:
	_slam_button.disabled = not on
	_slam_button.modulate.a = 1.0 if on else 0.45
	if not on:
		_slam_button.release_focus()


func _enter_player_aim() -> void:
	_phase = Phase.PLAYER_AIM
	_phase_enter_frame = Engine.get_process_frames()
	_aim_t = _random_edge_phase()
	_power_t = _random_edge_phase()
	_sweet_spot_width = float(_session.call("get_sweet_spot_width"))
	_sweet_spot_center = 0.5
	_hint_label.text = "Press Space, E, or click to lock AIM!"
	_aim_value.text = "lock the cursor in the green zone"
	_aim_row.modulate.a = 1.0
	_power_row.modulate.a = 0.45
	_power_needle.visible = false
	_set_slam_enabled(true)
	_flip_counter_panel.visible = false
	_set_slam_btn_textures("btn_lock_aim")
	_show_only_panel(_slam_panel)
	_layout_bars()
	var n: float = _norm(_aim_t)
	_aim_cursor.position.x = n * maxf(1.0, _aim_track.size.x - _aim_cursor.size.x)
	_stage.start_aim_guide()
	_stage.update_aim_guide(n, 0.5, absf(n - 0.5) <= AIM_ZONE * 0.5)
	_slam_button.grab_focus()


func _enter_player_power() -> void:
	_phase = Phase.PLAYER_POWER
	_phase_enter_frame = Engine.get_process_frames()
	_power_t = _random_edge_phase()
	_aim_row.modulate.a = 0.45
	_power_row.modulate.a = 1.0
	_power_needle.visible = true
	_power_needle.position.x = _norm(_power_t) * maxf(1.0, _power_track.size.x - _power_needle.size.x)
	_aim_value.text = "AIM locked: %d%%" % roundi(_locked_aim * 100.0)
	_set_slam_btn_textures("btn_slam")
	_hint_label.text = "Hit the gold sweet spot for POWER!"
	_stage.lock_aim_guide()
	_slam_button.grab_focus()


func _norm(t: float) -> float:
	return 0.5 + 0.5 * sin(t)


func _process(delta: float) -> void:
	if _phase == Phase.REVEAL and not _rps_reveal_closing:
		_rps_reveal_elapsed += delta
		if _rps_reveal_elapsed >= RPS_RESULT_TIME:
			_dismiss_round_result_plate()
	if (_phase == Phase.BATO_BATO_PIK or _phase == Phase.OPPONENT_TURN) and _buboy_status_label != null \
			and not PanelAnim.reduced_motion():
		_buboy_dot_timer += delta
		if _buboy_dot_timer >= 0.38:
			_buboy_dot_timer = 0.0
			_buboy_dots = (_buboy_dots % 3) + 1
			var dots: String = ".".repeat(_buboy_dots)
			_set_opp_status(("%s is picking%s" if _phase == Phase.BATO_BATO_PIK else "%s is aiming%s") % [_opp_name(), dots])
	if _phase == Phase.PLAYER_AIM:
		_aim_t += delta * AIM_SPEED * _meter_speed_mult()
		var n: float = _norm(_aim_t)
		_aim_cursor.position.x = n * maxf(1.0, _aim_track.size.x - _aim_cursor.size.x)
		_stage.update_aim_guide(n, 0.5, absf(n - 0.5) <= AIM_ZONE * 0.5)
	elif _phase == Phase.PLAYER_POWER:
		_power_t += delta * POWER_SPEED * _meter_speed_mult()
		_power_needle.position.x = _norm(_power_t) * maxf(1.0, _power_track.size.x - _power_needle.size.x)


func _unhandled_input(event: InputEvent) -> void:
	for t: Node in get_tree().get_nodes_in_group(&"tutorial_overlay"):
		if t is CanvasItem and (t as CanvasItem).is_visible_in_tree():
			return
	if _phase == Phase.RIVAL_SELECT:
		if event.is_action_pressed("ui_cancel"):
			_sound(&"ui_close")
			leave_immediately()
			get_viewport().set_input_as_handled()
		return
	if _phase == Phase.CHALLENGE_BANNER:
		return
	if _phase == Phase.STAKE:
		if event.is_action_pressed("ui_cancel"):
			_sound(&"ui_click")
			_enter_rival_select_phase()
			get_viewport().set_input_as_handled()
			return
		# a focused button (How to play, Change rival) takes Enter itself; it does not mark it handled
		if event.is_action_pressed("ui_accept") and get_viewport().gui_get_focus_owner() == null:
			if Time.get_ticks_msec() - _stake_enter_ms >= STAKE_CONFIRM_DELAY_MS:
				_on_confirm_stake_pressed()
			get_viewport().set_input_as_handled()
			return
		return
	if _phase == Phase.REVEAL:
		if not _rps_reveal_closing and _rps_reveal_elapsed >= RPS_RESULT_MIN_HOLD \
				and Engine.get_process_frames() != _phase_enter_frame \
				and (event.is_action_pressed("ui_accept") or event.is_action_pressed("interact") \
				or (event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT)):
			_sound(&"ui_click")
			_dismiss_round_result_plate()
			get_viewport().set_input_as_handled()
		return
	if (_phase == Phase.FLIP_ANIM or _phase == Phase.OPPONENT_TURN) \
			and (event.is_action_pressed("ui_accept") or event.is_action_pressed("interact")):
		_stage.set_fast_forward(true)
		get_viewport().set_input_as_handled()
		return
	if (_phase == Phase.PLAYER_AIM or _phase == Phase.PLAYER_POWER) \
			and (event.is_action_pressed("ui_accept") or event.is_action_pressed("interact") \
			or (event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT)):
		_on_slam_button_pressed()
		get_viewport().set_input_as_handled()
	elif _phase == Phase.BATO_BATO_PIK and get_viewport().gui_get_focus_owner() == null \
			and (event.is_action_pressed("ui_left") or event.is_action_pressed("ui_right") \
			or event.is_action_pressed("ui_focus_next")):
		_hand_buttons[0].grab_focus()  # keyboard and gamepad start on Rock
		get_viewport().set_input_as_handled()
	elif _phase == Phase.BATO_BATO_PIK and event is InputEventKey:
		var k: InputEventKey = event
		if k.pressed and not k.echo and k.keycode >= KEY_1 and k.keycode <= KEY_3:
			_on_rps_hand_pressed(k.keycode - KEY_1)
			get_viewport().set_input_as_handled()


func _on_slam_button_pressed() -> void:
	if Engine.get_process_frames() == _phase_enter_frame:
		return
	if _phase == Phase.PLAYER_AIM:
		_sound(&"pogs_aim_lock")
		var n: float = _norm(_aim_t)
		_locked_aim = _calc_aim_accuracy(n)
		_locked_aim_offset = Vector2((n - 0.5) * 2.0, sin(_aim_t * 0.7) * 0.45)
		_enter_player_power()
	elif _phase == Phase.PLAYER_POWER:
		_sound(&"pogs_power_lock")
		_stage.hide_aim_guide()
		_set_slam_enabled(false)  # also drops focus, so Space reaches the fast-forward
		var power_acc: float = _calc_power_accuracy(_norm(_power_t))
		_phase = Phase.FLIP_ANIM
		var stack_before: PackedInt32Array = _session.call("get_stack_ids")
		var out: Dictionary = _session.call("player_slam", _locked_aim, power_acc)
		_play_flip_animation(stack_before, out, _locked_aim, power_acc, StringName(String(_session.call("get_player_slammer_kind"))), true)


func _enter_opponent_turn() -> void:
	_phase = Phase.OPPONENT_TURN
	_stage.hide_aim_guide()
	_hint_label.text = "%s is about to slam..." % _opp_name()
	_aim_value.text = "wait for %s..." % _opp_name()
	_aim_row.modulate.a = 0.45
	_power_row.modulate.a = 0.45
	_power_needle.visible = false
	_set_slam_enabled(false)
	_flip_counter_panel.visible = false
	_buboy_dots = 3
	_buboy_dot_timer = 0.0
	_set_opp_status("%s is aiming..." % _opp_name())
	_show_only_panel(_slam_panel)
	_layout_bars()
	await _wait(OPPONENT_AIM_DELAY)
	var stack_before: PackedInt32Array = _session.call("get_stack_ids")
	var out: Dictionary = _session.call("opponent_slam")
	var opp_aim: float = float(out.get("aim", 0.5))
	var opp_power: float = float(out.get("power", 0.5))
	_aim_value.text = "%s: aim %d%%, power %d%%" % [
		_opp_name(), roundi(opp_aim * 100.0), roundi(opp_power * 100.0)]
	var opp_slammer: StringName = &"gilid" if _opponent_index == 2 else &"default"
	_play_flip_animation(stack_before, out, opp_aim, opp_power, opp_slammer, false)


func _play_flip_animation(stack_before: PackedInt32Array, outcome: Dictionary,
		aim_acc: float, power_acc: float, slammer_kind: StringName, was_player: bool) -> void:
	_phase = Phase.FLIP_ANIM
	var flipped: PackedInt32Array = outcome.get("flipped_ids", PackedInt32Array())
	var actor: String = "You" if was_player else _opp_name()
	var is_over: bool = bool(outcome.get("is_over", false))
	var is_winning_slam: bool = is_over and int(outcome.get("player_won_count", 0)) > int(outcome.get("opponent_won_count", 0))
	_hint_label.text = "%s slammed!" % actor  # the count is only told once the pogs have landed
	_animate_flip_counter(flipped.size())
	_stage.play_slam(stack_before, flipped, aim_acc, power_acc, slammer_kind, was_player, _session, is_winning_slam)
	await _stage.outcome_finished
	if not is_inside_tree():
		return
	Engine.time_scale = 1.0
	_refresh_stack_display()
	var next_is_player: bool = int(outcome.get("next_turn", 0)) == 0
	if not is_over:
		var next_turn_text: String = "Your turn!" if next_is_player else ("%s's turn!" % _opp_name())
		if flipped.size() > 0:
			_hint_label.text = "%s flipped %d %s! %s" % [actor, flipped.size(), _pogs_word(flipped.size()), next_turn_text]
		else:
			_hint_label.text = "No flips! %s" % next_turn_text
	await _wait(POST_SLAM_BEAT)
	if is_over:
		_enter_result_phase()
	elif next_is_player:
		_enter_player_aim()
	else:
		_enter_opponent_turn()


func _enter_result_phase() -> void:
	_phase = Phase.RESULT
	var summary: Dictionary = _session.call("get_match_summary")
	var p_won: PackedInt32Array = summary.get("player_won", PackedInt32Array())
	var o_won: PackedInt32Array = summary.get("opponent_won", PackedInt32Array())
	var net: int = p_won.size() - _stake_n  # each side put in _stake_n pogs
	_show_result_view(p_won, o_won, net)
	_finish_result(p_won)


## The result buttons stay off until the reveals are over, then take focus for keyboard players.
func _finish_result(p_won: PackedInt32Array) -> void:
	for b: Button in _result_buttons:
		b.disabled = true
	if p_won.is_empty():
		await _wait(0.4)  # so a held-over fast-forward press does not restart the match
	else:
		var row: Control = _result_buttons[0].get_parent() as Control
		row.modulate.a = 0.0  # they would sit right behind the reveal caption
		await _play_won_reveals(p_won)
		row.modulate.a = 1.0
	for b: Button in _result_buttons:
		b.disabled = false
	_result_buttons[0].grab_focus()


func _play_won_reveals(p_won: PackedInt32Array) -> void:
	await _wait(REVEAL_START_DELAY)

	var any_new: bool = false
	for id_val: int in p_won:
		if not bool(_album_before.get(id_val, true)):
			_album_before[id_val] = true
			_newest_unlocked_id = id_val
			any_new = true
			await _run_one_reveal(id_val, true, 1)
	if not any_new:
		await _run_one_reveal(p_won[0], false, p_won.count(p_won[0]))


func _run_one_reveal(pog_id: int, is_new: bool, dup_count: int) -> void:
	var info: Dictionary = _session.call("get_design_info", pog_id)
	var rev: PogReveal = POG_REVEAL_SCENE.instantiate() as PogReveal
	rev.z_index = 100  # above the "How to play" button (z 50)
	add_child(rev)
	rev.show_card(
		pog_id,
		String(info.get("name", "Pog #%d" % pog_id)),
		String(info.get("rarity", "Common")),
		int(info.get("rarity_index", 0)),
		is_new,
		dup_count
	)
	await rev.finished
	if is_instance_valid(rev):
		rev.queue_free()


func _show_result_view(p_won: PackedInt32Array, o_won: PackedInt32Array, net: int) -> void:
	var is_win: bool = p_won.size() > o_won.size()
	var is_sweep: bool = is_win and o_won.is_empty()
	var fill: Color = KantoTheme.GOLD
	var word: String = "Draw!"
	var jingle: StringName = &"pogs_match_tie"
	if is_sweep:
		fill = KantoTheme.GOLD
		word = "KANTO CHAMPION!"
		jingle = &"pogs_match_win"
	elif is_win:
		fill = KantoTheme.GOOD
		word = "WINNER!"
		jingle = &"pogs_match_win"
	elif p_won.size() < o_won.size():
		fill = KantoTheme.BAD
		word = "Good game, try again!"
		jingle = &"pogs_match_lose"
	if is_win:
		SoundBank.duck_music(-7.0, 2.2)
		_play_champion_fanfare(is_sweep)
		if _confetti != null:
			_confetti.burst(72 if is_sweep else 48)
	else:
		_sound(jingle)
	_banner.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_banner.add_theme_stylebox_override("panel", KantoTheme.box(fill, 3, 8))
	_banner_label.text = word
	_net_label.text = "Net: %s%d %s   (you won %d, %s won %d)" % [
		"+" if net > 0 else "", net, _pogs_word(net), p_won.size(), _opp_name(), o_won.size()]
	_fill_chips(_result_row, p_won, 64)
	_hint_label.text = "Match complete."
	_show_only_panel(_result_panel)
	_banner.modulate.a = 0.0
	create_tween().tween_property(_banner, "modulate:a", 1.0, 0.18)
	_pop(_banner)


func _play_champion_fanfare(is_sweep: bool) -> void:
	if not is_inside_tree():
		return
	var rate: int = 22050
	var notes: Array = [
		[0.00, 0.13, 523.25], [0.14, 0.27, 659.25], [0.28, 0.41, 783.99],
		[0.42, 0.62, 1046.50], [0.66, 0.80, 783.99], [0.82, 1.35, 1046.50],
	]
	var total_sec: float = 1.45
	var count: int = int(rate * total_sec)
	var bytes: PackedByteArray = PackedByteArray()
	bytes.resize(count * 2)
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 303
	var cheer_lp: float = 0.0
	for i: int in range(count):
		var t: float = float(i) / float(rate)
		var v: float = 0.0
		for n: Array in notes:
			var t0: float = float(n[0])
			var t1: float = float(n[1])
			if t >= t0 and t <= t1:
				var k: float = (t - t0) / (t1 - t0)
				var f: float = float(n[2])
				var env: float = sin(minf(k * 5.0, 1.0) * PI * 0.5) * (1.0 - k * 0.4)
				v += (sin(t * TAU * f) * 0.55 + (0.25 if sin(t * TAU * f * 0.5) >= 0.0 else -0.25)) * env * 0.42
		if is_sweep and t > 0.35:
			var c_env: float = sin(clampf((t - 0.35) / 1.05, 0.0, 1.0) * PI)
			cheer_lp = cheer_lp * 0.88 + rng.randf_range(-1.0, 1.0) * 0.12
			v += cheer_lp * c_env * 0.45
		bytes.encode_s16(i * 2, clampi(int(v * 32767.0), -32767, 32767))
	var wav: AudioStreamWAV = AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = rate
	wav.data = bytes
	var p: AudioStreamPlayer = AudioStreamPlayer.new()
	p.bus = AudioBuses.SFX
	p.stream = wav
	p.volume_db = -5.0
	p.finished.connect(p.queue_free)
	add_child(p)
	p.play()


func demo_champion(clean_sweep: bool = true) -> void:
	_phase = Phase.RESULT
	var p_won: PackedInt32Array = PackedInt32Array([1, 5, 16, 24, 29, 30])
	var o_won: PackedInt32Array = PackedInt32Array([] if clean_sweep else [2, 3])
	_show_result_view(p_won, o_won, p_won.size() - 3)


func _on_play_again_pressed() -> void:
	if _phase == Phase.RESULT:
		_enter_stake_phase()


func _exit_tree() -> void:
	Engine.time_scale = 1.0
	_kill_round_plate_tween()


# Only Exit closes the screen: the hub frees this overlay on match_finished.
func get_slam_count() -> int:
	if _session == null:
		return 0
	var summary: Dictionary = _session.call("get_match_summary")
	return int(summary.get("slam_count", 0))


func is_round_in_progress() -> bool:
	return _phase != Phase.RIVAL_SELECT and _phase != Phase.STAKE and _phase != Phase.CHALLENGE_BANNER and _phase != Phase.RESULT


func request_leave() -> void:
	if is_round_in_progress():
		process_mode = Node.PROCESS_MODE_DISABLED  # the match waits while the question is up
		LeaveConfirm.ask(self, leave_immediately, func() -> void: process_mode = Node.PROCESS_MODE_INHERIT)
	else:
		leave_immediately()


func leave_immediately() -> void:
	Engine.time_scale = 1.0
	if _challenge_banner != null:
		_challenge_banner.stop()
	_kill_round_plate_tween()
	_rps_reveal_closing = false
	if _round_plate != null and is_instance_valid(_round_plate):
		_round_plate.visible = false
		_round_plate.modulate.a = 1.0
		_round_plate.scale = Vector2.ONE
	if _flip_counter_tween != null:
		_flip_counter_tween.kill()
		_flip_counter_tween = null
	if _sfx_player != null:
		_sfx_player.stop()
	if _session != null and _session.has_method("abandon_match"):
		_session.call("abandon_match")
	process_mode = Node.PROCESS_MODE_INHERIT
	match_finished.emit({"slam_count": 0, "abandoned": true, "newest_id": _newest_unlocked_id})


func _on_exit_pressed() -> void:
	Engine.time_scale = 1.0
	var summary: Dictionary = _session.call("get_match_summary")
	summary["newest_id"] = _newest_unlocked_id
	match_finished.emit(summary)


func _refresh_stack_display() -> void:
	var stack_ids: PackedInt32Array = _session.call("get_stack_ids")
	var summary: Dictionary = _session.call("get_match_summary")
	var p_won: PackedInt32Array = summary.get("player_won", PackedInt32Array())
	var o_won: PackedInt32Array = summary.get("opponent_won", PackedInt32Array())
	_stack_label.text = "%d in stack" % stack_ids.size()
	if _phase != Phase.FLIP_ANIM:
		_stage.show_stack(stack_ids, _session)
	_tray_you_label.text = str(p_won.size())
	_tray_opp_label.text = str(o_won.size())
	_fill_chips(_tray_you, p_won, 64)
	_fill_chips(_tray_opp, o_won, 64)
