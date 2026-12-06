extends Control
## 2D Pogs match screen. UI, input, and animation only; all rules/state live in C++ PogsSession.
## The widgets are built in code (see _build_ui) so the layout reads top to bottom in one place.

signal match_finished(summary: Dictionary)

enum Phase { STAKE, BATO_BATO_PIK, REVEAL, PLAYER_AIM, PLAYER_POWER, FLIP_ANIM, OPPONENT_TURN, RESULT }

const OPPONENT_NAMES: Array[String] = ["Buboy", "Tisoy", "Ineng"]
const HAND_NAMES: Array[String] = ["Rock", "Scissors", "Paper"]
const AIM_ZONE: float = 0.2  # width of the green good zone (fraction of the bar)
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
var _phase: Phase = Phase.STAKE
var _opponent_index: int = 0
var _stake_n: int = 1

var _aim_t: float = 0.0
var _power_t: float = 0.0
var _locked_aim: float = 0.0
var _locked_aim_offset: Vector2 = Vector2.ZERO
var _sweet_spot_center: float = 0.5
var _sweet_spot_width: float = 0.2
var _sfx_player: AudioStreamPlayer = null

var _title_label: Label
var _hint_label: Label
var _stack_label: Label
var _stack_head: HBoxContainer
var _stage_frame: PanelContainer
var _stage: PogStage
var _tray_you_label: Label
var _tray_you: HFlowContainer
var _tray_opp_label: Label
var _tray_opp: HFlowContainer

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

var _rps_panel: VBoxContainer
var _reveal_label: Label
var _hand_buttons: Array[Button] = []

var _slam_panel: VBoxContainer
var _aim_track: Panel
var _aim_zone: ColorRect
var _aim_cursor: ColorRect
var _aim_value: Label
var _power_track: Panel
var _sweet_spot_rect: ColorRect
var _power_needle: ColorRect
var _slam_button: Button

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
var _challenge_ui: PogsChallengeUi = null
var _album_before: Dictionary = {}
var _newest_unlocked_id: int = 0
var _revealing: bool = false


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
	_sfx_player = AudioStreamPlayer.new()
	add_child(_sfx_player)
	SoundBank.play_music(&"bgm_pogs", self)
	_build_ui()
	if not ClassDB.class_exists(&"PogsSession"):
		_hint_label.text = "PogsSession C++ class not registered. Build GDExtension first."
		return
	_session = ClassDB.instantiate(&"PogsSession")
	if _game_state != null:
		_session.call("setup_from_game_state", _game_state, 2026, _opponent_index)
		_opp_option.select(_opponent_index)
		_enter_stake_phase()
	else:
		_setup_standalone(0)


func set_game_state(gs: Object, opp_idx: int = 0) -> void:
	_game_state = gs
	_opponent_index = opp_idx
	if _session != null:
		_opp_option.select(opp_idx)
		_session.call("setup_from_game_state", _game_state, 2026, _opponent_index)
		_enter_stake_phase()


func _setup_standalone(opp_idx: int) -> void:
	_opponent_index = opp_idx
	if _game_state != null:
		_session.call("setup_from_game_state", _game_state, 2026, _opponent_index)
	else:
		_session.call("setup_fake_session", 2026, _opponent_index, false, false, false)
	_enter_stake_phase()


# ---------------------------------------------------------------- UI building

func _label(text: String, size: int = 24) -> Label:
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


func _build_ui() -> void:
	var bg := Panel.new()
	bg.add_theme_stylebox_override("panel", KantoTheme.checker_bg())
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	for side: String in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 16)
	add_child(margin)
	var main := PanelContainer.new()
	margin.add_child(main)
	var root := _vbox(8)
	main.add_child(root)

	var bar := PanelContainer.new()
	bar.theme_type_variation = &"Banner"
	var bar_row := HBoxContainer.new()
	bar_row.alignment = BoxContainer.ALIGNMENT_CENTER
	bar_row.add_theme_constant_override("separation", 12)
	bar.add_child(bar_row)
	bar_row.add_child(PixelIcons.rect("pog", 4))
	_title_label = _label("Pogs", 40)
	_title_label.theme_type_variation = &"OnBar"
	bar_row.add_child(_title_label)
	bar_row.add_child(PixelIcons.rect("pog", 4))
	root.add_child(bar)
	var hint_box := PanelContainer.new()
	hint_box.theme_type_variation = &"Inset"
	_hint_label = _label("", 24)
	hint_box.add_child(_hint_label)
	root.add_child(hint_box)

	var body := HBoxContainer.new()
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 10)
	root.add_child(body)

	var you_box: Array = _tray("You", KantoTheme.TEAL)
	body.add_child(you_box[0])
	_tray_you_label = you_box[1]
	_tray_you = you_box[2]

	var center := _vbox(6)
	center.size_flags_horizontal = Control.SIZE_EXPAND | Control.SIZE_SHRINK_CENTER
	center.custom_minimum_size = Vector2(640, 0)
	center.alignment = BoxContainer.ALIGNMENT_CENTER
	body.add_child(center)
	var stack_head := HBoxContainer.new()
	_stack_head = stack_head
	stack_head.alignment = BoxContainer.ALIGNMENT_CENTER
	stack_head.add_theme_constant_override("separation", 8)
	stack_head.add_child(PixelIcons.rect("bag", 1))
	_stack_label = _label("Stack", 24)
	stack_head.add_child(_stack_label)
	center.add_child(stack_head)
	_stage_frame = PanelContainer.new()
	_stage_frame.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_stage_frame.add_theme_stylebox_override("panel", KantoTheme.flat(KantoTheme.INK, KantoTheme.INK, 2, 2))
	_stage = POG_STAGE_SCENE.instantiate() as PogStage
	_stage_frame.add_child(_stage)
	_build_flip_counter(_stage_frame)
	center.add_child(_stage_frame)
	_build_stake(center)
	_build_rps(center)
	_build_slam(center)
	_build_result(center)

	var opp_box: Array = _tray("Opponent", KantoTheme.ORANGE)
	body.add_child(opp_box[0])
	_tray_opp_label = opp_box[1]
	_tray_opp = opp_box[2]
	_confetti = _ConfettiLayer.new()
	add_child(_confetti)
	_challenge_ui = PogsChallengeUi.new()
	_challenge_ui.opponent_selected.connect(func(idx: int) -> void:
		_sound(&"ui_click")
		_setup_standalone(idx))
	_challenge_ui.stake_selected.connect(func(n: int) -> void:
		_sound(&"ui_click")
		_stake_spin.value = n
		_refresh_stake_chips()
		_sync_challenge_ui())
	_challenge_ui.challenge_pressed.connect(_on_confirm_stake_pressed)
	add_child(_challenge_ui)


## Returns [panel, header label, flow container] for a "won pogs" tray.
func _tray(title: String, accent: Color) -> Array:
	var p := PanelContainer.new()
	p.custom_minimum_size = Vector2(196, 0)
	p.theme_type_variation = &"Inset"
	var v := _vbox(8)
	p.add_child(v)
	var head := PanelContainer.new()
	head.add_theme_stylebox_override("panel", KantoTheme.box(accent, 3, 4))
	var head_row := HBoxContainer.new()
	head_row.alignment = BoxContainer.ALIGNMENT_CENTER
	head_row.add_theme_constant_override("separation", 6)
	head_row.add_child(PixelIcons.rect("pog", 1))
	var l := _label(title, 24)
	l.theme_type_variation = &"OnBar"
	l.add_theme_font_size_override("font_size", 24)
	head_row.add_child(l)
	head.add_child(head_row)
	v.add_child(head)
	var f := HFlowContainer.new()
	f.add_theme_constant_override("h_separation", 4)
	f.add_theme_constant_override("v_separation", 4)
	v.add_child(f)
	return [p, l, f]


func _build_stake(parent: Control) -> void:
	_stake_panel = _vbox(10)
	_stake_panel.custom_minimum_size = Vector2(620, 0)
	parent.add_child(_stake_panel)

	# Hidden OptionButton kept in sync for compatibility
	_opp_option = OptionButton.new()
	_opp_option.visible = false
	for opp_name: String in OPPONENT_NAMES:
		_opp_option.add_item(opp_name)
	_opp_option.item_selected.connect(_setup_standalone)
	_stake_panel.add_child(_opp_option)

	# Opponent selector pills
	var opp_row: HBoxContainer = HBoxContainer.new()
	opp_row.alignment = BoxContainer.ALIGNMENT_CENTER
	opp_row.add_theme_constant_override("separation", 10)
	_stake_panel.add_child(opp_row)
	_opp_pills.clear()
	for i: int in range(OPPONENT_NAMES.size()):
		var b: Button = _button(OPPONENT_NAMES[i], _setup_standalone.bind(i), Vector2(140, 42))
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
	var you_name: Label = _label("YOU", 22)
	you_name.add_theme_color_override("font_color", KantoTheme.TEAL.darkened(0.3))
	yv.add_child(you_name)
	_you_bag_lbl = _label("Bag: 10 pogs", 18)
	_you_bag_lbl.add_theme_font_override("font", KantoTheme.font_read())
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
	_vs_accept_lbl = _label("Bet: 1-3", 16)
	_vs_accept_lbl.add_theme_font_override("font", KantoTheme.font_read())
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
	_card_label = _label("Buboy (newbie)", 20)
	_card_label.add_theme_color_override("font_color", KantoTheme.ORANGE.darkened(0.3))
	ov.add_child(_card_label)
	_opp_bag_lbl = _label("Bag: 6 pogs", 18)
	_opp_bag_lbl.add_theme_font_override("font", KantoTheme.font_read())
	ov.add_child(_opp_bag_lbl)

	# Hidden bag label kept for compatibility
	_bag_label = _label("", 16)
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
	var stake_lbl: Label = _label("Stake per side:", 20)
	stake_lbl.add_theme_font_override("font", KantoTheme.font_read())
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
	_pot_label = _label("Total Pot: 2 pogs", 18)
	_pot_label.add_theme_font_override("font", KantoTheme.font_read())
	pot_row.add_child(_pot_label)
	_pot_icons = HBoxContainer.new()
	_pot_icons.add_theme_constant_override("separation", 2)
	pot_row.add_child(_pot_icons)

	_confirm_btn = _button("CHALLENGE! [Enter]", _on_confirm_stake_pressed, Vector2(0, 52))
	_confirm_btn.theme_type_variation = &"OrangeButton"
	_confirm_btn.icon = PixelIcons.icon("pog", 1)
	_stake_panel.add_child(_confirm_btn)
	_stake_error = _label("", 20)
	_stake_error.add_theme_font_override("font", KantoTheme.font_read())
	_stake_error.add_theme_color_override("font_color", KantoTheme.BAD)
	_stake_panel.add_child(_stake_error)


func _on_stake_chip_pressed(n: int) -> void:
	_stake_spin.value = n
	_refresh_stake_chips()


func _build_rps(parent: Control) -> void:
	_rps_panel = _vbox(10)
	parent.add_child(_rps_panel)
	_reveal_label = _label("", 24)
	_reveal_label.custom_minimum_size = Vector2(620, 68)
	_reveal_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_reveal_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_rps_panel.add_child(_reveal_label)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 14)
	_rps_panel.add_child(row)
	for i: int in range(3):
		var b := _button("%s\n[%d]" % [HAND_NAMES[i], i + 1], _on_rps_hand_pressed.bind(i), Vector2(170, 110))
		b.theme_type_variation = &"TealButton"
		b.add_theme_font_size_override("font_size", 32)
		b.add_theme_font_override("font", KantoTheme.font_bold())
		row.add_child(b)
		_hand_buttons.append(b)


func _make_track() -> Panel:
	var t := Panel.new()
	t.custom_minimum_size = Vector2(0, 30)
	t.add_theme_stylebox_override("panel", KantoTheme.box(KantoTheme.PAPER_DARK, 0, 0, true))
	t.resized.connect(_layout_bars)
	return t


func _build_slam(parent: Control) -> void:
	_slam_panel = _vbox(6)
	parent.add_child(_slam_panel)
	_aim_value = _label("AIM: lock the cursor in the green zone", 24)
	_slam_panel.add_child(_aim_value)
	_aim_track = _make_track()
	_slam_panel.add_child(_aim_track)
	_aim_zone = ColorRect.new()
	_aim_zone.color = KantoTheme.GOOD
	_aim_track.add_child(_aim_zone)
	_aim_cursor = ColorRect.new()
	_aim_cursor.color = KantoTheme.INK
	_aim_cursor.size = Vector2(8, 30)
	_aim_track.add_child(_aim_cursor)
	_slam_panel.add_child(_label("POWER: stop the needle inside the gold sweet spot", 24))
	_power_track = _make_track()
	_slam_panel.add_child(_power_track)
	_sweet_spot_rect = ColorRect.new()
	_sweet_spot_rect.color = KantoTheme.GOLD
	_power_track.add_child(_sweet_spot_rect)
	_power_needle = ColorRect.new()
	_power_needle.color = KantoTheme.BAD
	_power_needle.size = Vector2(8, 30)
	_power_track.add_child(_power_needle)
	_slam_button = _button("LOCK AIM [Space]", _on_slam_button_pressed)
	_slam_panel.add_child(_slam_button)


func _build_result(parent: Control) -> void:
	_result_panel = _vbox(8)
	parent.add_child(_result_panel)
	_banner = PanelContainer.new()
	_banner_label = _label("", 56)
	_banner_label.add_theme_color_override("font_color", KantoTheme.INK)
	_banner.add_child(_banner_label)
	_result_panel.add_child(_banner)
	_net_label = _label("", 24)
	_result_panel.add_child(_net_label)
	_result_row = HFlowContainer.new()
	_result_row.alignment = FlowContainer.ALIGNMENT_CENTER
	_result_panel.add_child(_result_row)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 12)
	_result_panel.add_child(row)
	row.add_child(_button("Play Again", _on_play_again_pressed, Vector2(200, 48)))
	row.add_child(_button("Back to the Street", _on_exit_pressed, Vector2(200, 48)))


# ---------------------------------------------------------------- helpers

func _sound(id: StringName) -> void:
	SoundBank.play_sfx(id, self)


func _opp_name() -> String:
	return OPPONENT_NAMES[clampi(_opponent_index, 0, OPPONENT_NAMES.size() - 1)]


func _clear(node: Node) -> void:
	for child: Node in node.get_children():
		node.remove_child(child)
		child.queue_free()


## Quick scale-in so presses and new panels feel responsive. Never blocks input.
func _pop(c: Control) -> void:
	if not is_inside_tree():
		return
	await get_tree().process_frame
	if not is_instance_valid(c):
		return
	c.pivot_offset = c.size * 0.5
	c.scale = Vector2(0.92, 0.92)
	create_tween().tween_property(c, "scale", Vector2.ONE, 0.14).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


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
	_clear(box)
	for id: int in ids:
		box.add_child(_chip(id, px))


func _show_only_panel(active: Control) -> void:
	for p: Control in [_stake_panel, _rps_panel, _slam_panel, _result_panel]:
		p.visible = (p == active)
	var show_stage: bool = (active != _stake_panel and active != _result_panel)
	_stack_head.visible = show_stage
	_stage_frame.visible = show_stage
	if not show_stage and _flip_counter_panel != null:
		_flip_counter_panel.visible = false
	if _challenge_ui != null:
		_challenge_ui.visible = (active == _stake_panel)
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
	_flip_counter_label.add_theme_font_override("font", KantoTheme.font_read())
	_flip_counter_label.add_theme_font_size_override("font_size", 28)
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
	_flip_counter_panel.visible = true
	_flip_counter_tween = create_tween()
	_flip_counter_tween.tween_interval(PogStage.DROP_TIME + 0.06)
	for i: int in range(1, total_flips + 1):
		_flip_counter_tween.tween_callback(_set_flip_counter_step.bind(i))
		if i < total_flips:
			_flip_counter_tween.tween_interval(0.11)


func _set_flip_counter_step(n: int) -> void:
	if _flip_counter_panel == null or not is_instance_valid(_flip_counter_panel):
		return
	var is_combo: bool = n >= 3
	_flip_counter_label.text = ("x%d FLIPS!" % n) if is_combo else ("x%d" % n)
	_flip_counter_label.add_theme_color_override("font_color", KantoTheme.GOLD if is_combo else KantoTheme.CREAM)
	_flip_counter_panel.pivot_offset = _flip_counter_panel.size * 0.5
	_flip_counter_panel.scale = Vector2(1.28, 0.78)
	create_tween().tween_property(_flip_counter_panel, "scale", Vector2.ONE, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_play_flip_tick(n - 1)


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
		var zone: ColorRect = t[1]
		var item: ColorRect = t[2]
		var span: float = maxf(1.0, track.size.x - item.size.x)
		zone.position = Vector2(item.size.x * 0.5 + (float(t[3]) - float(t[4]) * 0.5) * span, 3)
		zone.size = Vector2(maxf(6.0, float(t[4]) * span), track.size.y - 6)


# ---------------------------------------------------------------- phases

func _enter_stake_phase() -> void:
	_phase = Phase.STAKE
	var info: Dictionary = _session.call("get_opponent_info", _opponent_index)
	var lo: int = int(info.get("min_stake", 1))
	var hi: int = int(info.get("max_stake", 3))
	_opp_option.select(_opponent_index)
	_title_label.text = "Pogs vs %s" % _opp_name()
	_hint_label.text = _tr_cpp(String(info.get("challenge_splash", "Pick your bet, then press Enter.")))
	var opp_key: StringName = StringName(_opp_name().to_lower())
	if _opp_portrait != null:
		_opp_portrait.texture = PixelSprites.character_frames(PixelSprites.preset_look(opp_key)).get_frame_texture(&"idle_down", 0)
	_card_label.text = "%s (%s)" % [String(info.get("display_name", "Opponent")), String(info.get("template", ""))]
	var p_bag: int = int(info.get("player_bag_count", 0))
	var o_bag: int = int(info.get("opponent_bag_count", 0))
	if _you_bag_lbl != null:
		_you_bag_lbl.text = "Bag: %d pog(s)" % p_bag
	if _opp_bag_lbl != null:
		_opp_bag_lbl.text = "Bag: %d pog(s)" % o_bag
	if _vs_accept_lbl != null:
		_vs_accept_lbl.text = "Bets: %d - %d" % [lo, hi]
	_bag_label.text = "Your bag: %d pog(s)   |   %s's bag: %d" % [p_bag, _opp_name(), o_bag]
	for i: int in range(_opp_pills.size()):
		var active: bool = i == _opponent_index
		_opp_pills[i].add_theme_stylebox_override("normal", KantoTheme.box(KantoTheme.ORANGE if active else KantoTheme.PAPER, 3, 6))
		_opp_pills[i].add_theme_color_override("font_color", KantoTheme.CREAM if active else KantoTheme.INK)
	_stake_spin.min_value = lo
	_stake_spin.max_value = hi
	_stake_spin.value = lo
	_refresh_stake_chips()
	_stake_error.text = ""
	_stage.set_aim_preview(Vector2.ZERO, false)
	_show_only_panel(_stake_panel)
	_refresh_stack_display()
	_sync_challenge_ui()


func _sync_challenge_ui(err_msg: String = "") -> void:
	if _challenge_ui == null or _session == null:
		return
	var info: Dictionary = _session.call("get_opponent_info", _opponent_index)
	var summary: Dictionary = _session.call("get_match_summary")
	var p_won: PackedInt32Array = summary.get("player_won", PackedInt32Array())
	var o_won: PackedInt32Array = summary.get("opponent_won", PackedInt32Array())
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
	return String(CPP_TEXT_MAP.get(s, s))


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
	_enter_rps_phase()


func _snapshot_album_before() -> void:
	_album_before.clear()
	_newest_unlocked_id = 0
	if _game_state == null or not ClassDB.class_exists(&"PogsAlbumView"):
		return
	var av: Object = ClassDB.instantiate(&"PogsAlbumView")
	av.call("bind_game_state", _game_state)
	for id_val: int in range(1, 31):
		_album_before[id_val] = bool(av.call("has_design", id_val))


func _enter_rps_phase() -> void:
	_phase = Phase.BATO_BATO_PIK
	_hint_label.text = "Rock-Paper-Scissors! Pick a hand (1 / 2 / 3)."
	_reveal_label.text = ""
	_set_hands_enabled(true)
	_show_only_panel(_rps_panel)
	_refresh_stack_display()


func _set_hands_enabled(on: bool) -> void:
	for b: Button in _hand_buttons:
		b.disabled = not on


func _on_rps_hand_pressed(hand_index: int) -> void:
	if _phase != Phase.BATO_BATO_PIK:
		return
	var res: Dictionary = _session.call("play_bato_bato_pik", hand_index)
	_sound(&"pogs_rps_pick")
	get_tree().create_timer(0.15).timeout.connect(_sound.bind(&"pogs_rps_reveal"))  # after the pick, not on top
	var outcome: int = int(res.get("result", 0))
	var line: String = "You: %s   vs   %s: %s" % [
		HAND_NAMES[int(res.get("player_hand", 0))], _opp_name(), HAND_NAMES[int(res.get("opponent_hand", 0))]]
	if outcome == 0:
		_reveal_label.text = line + "  -  Draw! Again!"
		_pop(_reveal_label)
		return
	_phase = Phase.REVEAL
	_set_hands_enabled(false)
	var first: bool = outcome == 1
	_reveal_label.add_theme_color_override("font_color", KantoTheme.GOOD.darkened(0.3) if first else KantoTheme.BAD.darkened(0.25))
	_reveal_label.text = line + ("  -  You go first!" if first else "  -  Opponent goes first!")
	_pop(_reveal_label)
	await get_tree().create_timer(2.0).timeout
	if not is_inside_tree():
		return
	_reveal_label.remove_theme_color_override("font_color")
	if first:
		_enter_player_aim()
	else:
		_enter_opponent_turn()


func _enter_player_aim() -> void:
	_phase = Phase.PLAYER_AIM
	_aim_t = 0.0
	_power_t = 0.0
	_sweet_spot_width = float(_session.call("get_sweet_spot_width"))
	_sweet_spot_center = 0.5
	_aim_value.text = "AIM: lock the cursor in the green zone"
	_power_needle.visible = false
	_slam_button.disabled = false
	_slam_button.text = "LOCK AIM [Space]"
	_hint_label.text = "Space / E / click para i-lock ang AIM!"
	_show_only_panel(_slam_panel)
	_layout_bars()


func _enter_player_power() -> void:
	_phase = Phase.PLAYER_POWER
	_power_t = 0.0
	_power_needle.visible = true
	_aim_value.text = "AIM locked: %d%%" % roundi(_locked_aim * 100.0)
	_slam_button.text = "SLAM! [Space]"
	_hint_label.text = "Hit the gold sweet spot for POWER!"


func _norm(t: float) -> float:
	return 0.5 + 0.5 * sin(t)


func _process(delta: float) -> void:
	if _phase == Phase.PLAYER_AIM:
		_aim_t += delta * 2.2
		var n: float = _norm(_aim_t)
		_aim_cursor.position.x = n * maxf(1.0, _aim_track.size.x - _aim_cursor.size.x)
		_stage.set_aim_preview(Vector2((n - 0.5) * 2.0, sin(_aim_t * 0.7) * 0.45), true)
	elif _phase == Phase.PLAYER_POWER:
		_power_t += delta * 2.6
		_power_needle.position.x = _norm(_power_t) * maxf(1.0, _power_track.size.x - _power_needle.size.x)
		_stage.set_aim_preview(_locked_aim_offset, true)


func _unhandled_input(event: InputEvent) -> void:
	if (_phase == Phase.FLIP_ANIM or _phase == Phase.OPPONENT_TURN) \
			and (event.is_action_pressed("ui_accept") or event.is_action_pressed("interact")):
		_stage.set_fast_forward(true)
		get_viewport().set_input_as_handled()
		return
	if _phase == Phase.STAKE and event.is_action_pressed("ui_accept"):
		_on_confirm_stake_pressed()
		get_viewport().set_input_as_handled()
	elif (_phase == Phase.PLAYER_AIM or _phase == Phase.PLAYER_POWER) \
			and (event.is_action_pressed("ui_accept") or event.is_action_pressed("interact")):
		_on_slam_button_pressed()
		get_viewport().set_input_as_handled()
	elif _phase == Phase.BATO_BATO_PIK and event is InputEventKey:
		var k: InputEventKey = event
		if k.pressed and not k.echo and k.keycode >= KEY_1 and k.keycode <= KEY_3:
			_on_rps_hand_pressed(k.keycode - KEY_1)
			get_viewport().set_input_as_handled()


func _on_slam_button_pressed() -> void:
	if _phase == Phase.PLAYER_AIM:
		_sound(&"pogs_aim_lock")
		var n: float = _norm(_aim_t)
		_locked_aim = clampf(1.0 - absf(n - 0.5) * 2.0, 0.0, 1.0)
		_locked_aim_offset = Vector2((n - 0.5) * 2.0, sin(_aim_t * 0.7) * 0.45)
		_enter_player_power()
	elif _phase == Phase.PLAYER_POWER:
		_sound(&"pogs_power_lock")
		_stage.set_aim_preview(Vector2.ZERO, false)
		var dist: float = absf(_norm(_power_t) - _sweet_spot_center)
		var half_w: float = _sweet_spot_width * 0.5
		var power_acc: float = 1.0 if dist <= half_w else clampf(1.0 - (dist - half_w) * 2.0, 0.0, 1.0)
		_phase = Phase.FLIP_ANIM
		var stack_before: PackedInt32Array = _session.call("get_stack_ids")
		var out: Dictionary = _session.call("player_slam", _locked_aim, power_acc)
		_play_flip_animation(stack_before, out, _locked_aim, power_acc, &"default", true)


func _enter_opponent_turn() -> void:
	_phase = Phase.OPPONENT_TURN
	_stage.set_aim_preview(Vector2.ZERO, false)
	_hint_label.text = "Si %s ang magpapabagsak..." % _opp_name()
	_aim_value.text = "AIM: -"
	_power_needle.visible = false
	_slam_button.text = "Hinihintay si %s..." % _opp_name()
	_slam_button.disabled = true
	_show_only_panel(_slam_panel)
	_layout_bars()
	await get_tree().create_timer(1.1).timeout
	if not is_inside_tree():
		return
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
	_hint_label.text = "%s flipped %d pog(s)!" % [actor, flipped.size()]
	_animate_flip_counter(flipped.size())
	_stage.play_slam(stack_before, flipped, aim_acc, power_acc, slammer_kind, was_player, _session, is_winning_slam)
	await _stage.outcome_finished
	if not is_inside_tree():
		return
	Engine.time_scale = 1.0
	_refresh_stack_display()
	if not is_over:
		if flipped.size() > 0:
			_hint_label.text = ("%s flipped %d pog(s)! Hit again!" % [actor, flipped.size()]) if was_player \
				else ("%s flipped %d pog(s)! %s hits again!" % [actor, flipped.size(), actor])
		else:
			_hint_label.text = ("No flips! %s's turn." % _opp_name()) if was_player \
				else ("%s missed! Your turn." % actor)
	await get_tree().create_timer(1.0).timeout
	if not is_inside_tree():
		return
	if is_over:
		_enter_result_phase()
	elif int(outcome.get("next_turn", 0)) == 0:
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
	if not p_won.is_empty():
		_play_won_reveals(p_won)


func _play_won_reveals(p_won: PackedInt32Array) -> void:
	if _revealing or not is_inside_tree():
		return
	_revealing = true
	await get_tree().create_timer(0.65).timeout
	if not is_inside_tree():
		_revealing = false
		return

	var seen_new: Dictionary = {}
	var any_new: bool = false
	for id_val: int in p_won:
		var was_had: bool = bool(_album_before.get(id_val, true))
		if not was_had and not seen_new.has(id_val):
			seen_new[id_val] = true
			_album_before[id_val] = true
			_newest_unlocked_id = id_val
			any_new = true
			await _run_one_reveal(id_val, true, 1)
			if not is_inside_tree():
				_revealing = false
				return
	if not any_new and not p_won.is_empty():
		var first_id: int = p_won[0]
		var cnt: int = 0
		for id_val: int in p_won:
			if id_val == first_id:
				cnt += 1
		await _run_one_reveal(first_id, false, maxi(2, cnt + 1))
	_revealing = false


func _run_one_reveal(pog_id: int, is_new: bool, dup_count: int) -> void:
	var info: Dictionary = _session.call("get_design_info", pog_id)
	var rev: PogReveal = POG_REVEAL_SCENE.instantiate() as PogReveal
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
	_net_label.text = "Net: %s%d pog(s)   (you won %d, %s won %d)" % [
		"+" if net > 0 else "", net, p_won.size(), _opp_name(), o_won.size()]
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


# Only Exit closes the screen: the hub frees this overlay on match_finished.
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
	_stack_label.text = "Stack: %d pog(s) face-down" % stack_ids.size()
	if _phase != Phase.FLIP_ANIM:
		_stage.show_stack(stack_ids, _session)
	_tray_you_label.text = "You: %d" % p_won.size()
	_tray_opp_label.text = "%s: %d" % [_opp_name(), o_won.size()]
	_fill_chips(_tray_you, p_won, 32)
	_fill_chips(_tray_opp, o_won, 32)
