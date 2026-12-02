extends Control
## 2D Pogs match screen. UI, input, and animation only; all rules/state live in C++ PogsSession.

signal match_finished(summary: Dictionary)

enum Phase {
	STAKE,
	BATO_BATO_PIK,
	PLAYER_AIM,
	PLAYER_POWER,
	FLIP_ANIM,
	OPPONENT_TURN,
	RESULT,
}

const OPPONENT_NAMES: Array[String] = ["Buboy", "Tisoy", "Ineng"]
const HAND_NAMES: Array[String] = ["Bato", "Gunting", "Papel"]

var _session: Object = null
var _game_state: Object = null
var _phase: Phase = Phase.STAKE
var _opponent_index: int = 0
var _stake_n: int = 1

var _aim_t: float = 0.0
var _power_t: float = 0.0
var _locked_aim: float = 0.0
var _sweet_spot_center: float = 0.5
var _sweet_spot_width: float = 0.2
var _sfx_player: AudioStreamPlayer = null

@onready var _header_label: Label = %HeaderLabel
@onready var _status_label: Label = %StatusLabel
@onready var _stack_label: Label = %StackLabel
@onready var _stack_visual: HBoxContainer = %StackVisual
@onready var _score_label: Label = %ScoreLabel

@onready var _stake_panel: VBoxContainer = %StakePanel
@onready var _opp_option: OptionButton = %OpponentOption
@onready var _stake_spin: SpinBox = %StakeSpin
@onready var _stake_error: Label = %StakeErrorLabel

@onready var _rps_panel: HBoxContainer = %RpsPanel
@onready var _slam_panel: VBoxContainer = %SlamPanel
@onready var _aim_track: ColorRect = %AimTrack
@onready var _aim_cursor: ColorRect = %AimCursor
@onready var _power_track: ColorRect = %PowerTrack
@onready var _sweet_spot_rect: ColorRect = %SweetSpotRect
@onready var _power_needle: ColorRect = %PowerNeedle
@onready var _slam_button: Button = %SlamButton

@onready var _flip_row: HBoxContainer = %FlipRow
@onready var _result_panel: VBoxContainer = %ResultPanel
@onready var _result_label: Label = %ResultLabel


func _ready() -> void:
	_sfx_player = AudioStreamPlayer.new()
	add_child(_sfx_player)
	if not ClassDB.class_exists(&"PogsSession"):
		_status_label.text = "PogsSession C++ class not registered. Build GDExtension first."
		_stake_panel.visible = false
		return

	_session = ClassDB.instantiate(&"PogsSession")
	for opp_name: String in OPPONENT_NAMES:
		_opp_option.add_item(opp_name)
	_opp_option.item_selected.connect(_on_opponent_selected)
	if _game_state != null:
		_session.call("setup_from_game_state", _game_state, 2026, _opponent_index)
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


func _enter_stake_phase() -> void:
	_phase = Phase.STAKE
	var info: Dictionary = _session.call("get_opponent_info", _opponent_index)
	_header_label.text = String(info.get("challenge_splash", "Pogs"))
	_status_label.text = "%s (%s) | Stake: %d-%d | Bag: %d" % [
		String(info.get("display_name", "Kalaban")),
		String(info.get("template", "")),
		int(info.get("min_stake", 1)),
		int(info.get("max_stake", 3)),
		int(info.get("player_bag_count", 0)),
	]
	_stake_spin.value = int(info.get("min_stake", 1))
	_stake_error.text = ""
	for child: Node in _flip_row.get_children():
		child.queue_free()
	_show_only_panel(_stake_panel)
	_refresh_stack_display()


func _on_opponent_selected(index: int) -> void:
	_setup_standalone(index)


func _on_confirm_stake_pressed() -> void:
	SfxSynth.play(_sfx_player, &"ui_confirm")
	_stake_n = int(_stake_spin.value)
	var check: Dictionary = _session.call("check_stake", _stake_n)
	if not bool(check.get("ok", false)):
		_stake_error.text = String(check.get("reason", "Invalid stake"))
		return
	if not bool(_session.call("start_match", _stake_n)):
		_stake_error.text = "Could not start match."
		return
	_enter_rps_phase()


func _enter_rps_phase() -> void:
	_phase = Phase.BATO_BATO_PIK
	_status_label.text = "Bato-Bato-Pik! Pick your hand."
	_show_only_panel(_rps_panel)
	_refresh_stack_display()


func _on_rps_hand_pressed(hand_index: int) -> void:
	if _phase != Phase.BATO_BATO_PIK:
		return
	var res: Dictionary = _session.call("play_bato_bato_pik", hand_index)
	var outcome: int = int(res.get("result", 0))
	var p_name: String = HAND_NAMES[int(res.get("player_hand", 0))]
	var o_name: String = HAND_NAMES[int(res.get("opponent_hand", 0))]
	if outcome == 0:
		_status_label.text = "%s vs %s — Tabla! Ulit!" % [p_name, o_name]
		return
	if outcome == 1:
		_status_label.text = "%s vs %s — Ikaw muna!" % [p_name, o_name]
		_enter_player_aim()
	else:
		_status_label.text = "%s vs %s — Kalaban muna!" % [p_name, o_name]
		_enter_opponent_turn()


func _enter_player_aim() -> void:
	_phase = Phase.PLAYER_AIM
	_aim_t = 0.0
	_power_t = 0.0
	_sweet_spot_width = float(_session.call("get_sweet_spot_width"))
	_sweet_spot_center = 0.5
	_update_sweet_spot_visual()
	_slam_button.text = "LOCK AIM [Space]"
	_status_label.text = "Press Space or click to lock AIM!"
	_show_only_panel(_slam_panel)


func _enter_player_power() -> void:
	_phase = Phase.PLAYER_POWER
	_power_t = 0.0
	_slam_button.text = "SLAM! [Space]"
	_status_label.text = "Hit the sweet spot for POWER!"


func _process(delta: float) -> void:
	if _phase == Phase.PLAYER_AIM:
		_aim_t += delta * 2.2
		var norm: float = 0.5 + 0.5 * sin(_aim_t)
		_aim_cursor.position.x = norm * maxf(1.0, _aim_track.size.x - _aim_cursor.size.x)
	elif _phase == Phase.PLAYER_POWER:
		_power_t += delta * 2.6
		var norm: float = 0.5 + 0.5 * sin(_power_t)
		_power_needle.position.x = norm * maxf(1.0, _power_track.size.x - _power_needle.size.x)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_accept") or event.is_action_pressed("interact"):
		if _phase == Phase.PLAYER_AIM or _phase == Phase.PLAYER_POWER:
			_on_slam_button_pressed()
			get_viewport().set_input_as_handled()


func _on_slam_button_pressed() -> void:
	if _phase == Phase.PLAYER_AIM:
		SfxSynth.play(_sfx_player, &"ui_confirm")
		var norm: float = 0.5 + 0.5 * sin(_aim_t)
		_locked_aim = clampf(1.0 - absf(norm - 0.5) * 2.0, 0.0, 1.0)
		_enter_player_power()
	elif _phase == Phase.PLAYER_POWER:
		SfxSynth.play(_sfx_player, &"slam")
		var norm: float = 0.5 + 0.5 * sin(_power_t)
		var half_w: float = _sweet_spot_width * 0.5
		var dist: float = absf(norm - _sweet_spot_center)
		var power_acc: float = 1.0 if dist <= half_w else clampf(1.0 - (dist - half_w) * 2.0, 0.0, 1.0)
		var out: Dictionary = _session.call("player_slam", _locked_aim, power_acc)
		_play_flip_animation(out, true)


func _enter_opponent_turn() -> void:
	_phase = Phase.OPPONENT_TURN
	_show_only_panel(_slam_panel)
	_slam_button.disabled = true
	await get_tree().create_timer(0.6).timeout
	SfxSynth.play(_sfx_player, &"slam")
	var out: Dictionary = _session.call("opponent_slam")
	_slam_button.disabled = false
	_play_flip_animation(out, false)


func _play_flip_animation(outcome: Dictionary, was_player: bool) -> void:
	_phase = Phase.FLIP_ANIM
	for child: Node in _flip_row.get_children():
		child.queue_free()

	var flipped: PackedInt32Array = outcome.get("flipped_ids", PackedInt32Array())
	var who: String = "You" if was_player else OPPONENT_NAMES[_opponent_index]
	_status_label.text = "%s flipped %d pog(s)!" % [who, flipped.size()]

	if flipped.size() > 0:
		SfxSynth.play(_sfx_player, &"win_pog" if was_player else &"flip")
		var tween: Tween = create_tween().set_parallel(true)
		for id_val: int in flipped:
			var info: Dictionary = _session.call("get_design_info", id_val)
			var rarity_idx: int = int(info.get("rarity_index", 0))
			var pog_tex: TextureRect = TextureRect.new()
			pog_tex.custom_minimum_size = Vector2(48, 48)
			pog_tex.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			pog_tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			pog_tex.texture = PogFaces.texture_for(id_val, rarity_idx)
			pog_tex.pivot_offset = Vector2(24, 24)
			pog_tex.tooltip_text = "#%d %s (%s)" % [
				id_val, String(info.get("name", "")), String(info.get("rarity", ""))
			]
			_flip_row.add_child(pog_tex)
			# Squash on the x-axis to represent pog flipping face-up.
			tween.tween_property(pog_tex, "scale:x", 0.05, 0.14)
			tween.chain().tween_property(pog_tex, "scale:x", 1.0, 0.14)
		await tween.finished
	else:
		await get_tree().create_timer(0.4).timeout

	_refresh_stack_display()

	if bool(outcome.get("is_over", false)):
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
	if p_won.size() > o_won.size():
		_result_label.text = "Panalo! You won %d vs %d." % [p_won.size(), o_won.size()]
	elif p_won.size() < o_won.size():
		_result_label.text = "Talo! You won %d vs %d." % [p_won.size(), o_won.size()]
	else:
		_result_label.text = "Tabla! %d - %d." % [p_won.size(), o_won.size()]
	_show_only_panel(_result_panel)
	match_finished.emit(summary)


func _on_play_again_pressed() -> void:
	_enter_stake_phase()


func _on_exit_pressed() -> void:
	var summary: Dictionary = _session.call("get_match_summary")
	match_finished.emit(summary)


func _refresh_stack_display() -> void:
	var stack_ids: PackedInt32Array = _session.call("get_stack_ids")
	var summary: Dictionary = _session.call("get_match_summary")
	var p_count: int = (summary.get("player_won", PackedInt32Array()) as PackedInt32Array).size()
	var o_count: int = (summary.get("opponent_won", PackedInt32Array()) as PackedInt32Array).size()
	_stack_label.text = "Stack remaining: %d pog(s)" % stack_ids.size()
	for child: Node in _stack_visual.get_children():
		child.queue_free()
	var back_tex: Texture2D = PogFaces.back_texture()
	for i: int in range(stack_ids.size()):
		var pog_tex: TextureRect = TextureRect.new()
		pog_tex.custom_minimum_size = Vector2(32, 32)
		pog_tex.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		pog_tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		pog_tex.texture = back_tex
		pog_tex.tooltip_text = "Face-down pog #%d" % (i + 1)
		_stack_visual.add_child(pog_tex)
	_score_label.text = "Won — You: %d | %s: %d" % [
		p_count, OPPONENT_NAMES[_opponent_index], o_count
	]


func _update_sweet_spot_visual() -> void:
	var w: float = _sweet_spot_width * _power_track.size.x
	_sweet_spot_rect.size.x = maxf(6.0, w)
	_sweet_spot_rect.position.x = (_sweet_spot_center - _sweet_spot_width * 0.5) * _power_track.size.x


func _show_only_panel(active: Control) -> void:
	_stake_panel.visible = (active == _stake_panel)
	_rps_panel.visible = (active == _rps_panel)
	_slam_panel.visible = (active == _slam_panel)
	_result_panel.visible = (active == _result_panel)
