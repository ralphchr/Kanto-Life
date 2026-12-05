extends Control
## 2D Patintero controller. Input, 150 ms tick timer, audio, and view glue only.
## All rules, positions, AI, timer, buffs and payouts live in C++ PatinteroSession.

signal match_finished(summary: Dictionary)

const DIR_NONE: int = 0
const DIR_UP: int = 1
const DIR_DOWN: int = 2
const DIR_LEFT: int = 3
const DIR_RIGHT: int = 4

@onready var _view: Control = $PatinteroView
@onready var _tick_timer: Timer = $TickTimer

var _session: Object = null
var _game_state: Object = null
var _buffered_dir: int = DIR_NONE
var _playing: bool = false
var _last_timer_sec: int = -1

var _defender_overlay: Control = null
var _defender_list: VBoxContainer = null
var _first_defender_btn: Button = null
var _error_overlay: Control = null


func _ready() -> void:
	KantoTheme.apply(self)
	SoundBank.play_music(&"bgm_minigame", self)

	_view.connect("role_chosen", _on_role_chosen)
	_view.connect("leave_pressed", _on_leave_pressed)
	_view.connect("again_pressed", _on_again_pressed)
	_tick_timer.timeout.connect(_on_tick_timeout)

	_build_defender_overlay()
	_build_error_overlay()

	if not ClassDB.class_exists(&"PatinteroSession"):
		_error_overlay.visible = true
		return

	_session = ClassDB.instantiate(&"PatinteroSession")
	if _game_state != null:
		_session.call("setup_from_game_state", _game_state)
	else:
		_session.call("setup_fake_session", false, 0)

	_configure_court()
	_populate_defender_choices()
	_refresh_reward_hud()
	_view.call("show_role_select")


## Called by hub.gd before or after adding this scene to bind the shared KantoGameState.
func set_game_state(gs: Object) -> void:
	_game_state = gs
	if _session != null and _game_state != null:
		_session.call("setup_from_game_state", _game_state)
		_refresh_reward_hud()


## Allows hub.gd Esc handling to close this overlay cleanly.
func close() -> void:
	_on_leave_pressed()


func _unhandled_input(event: InputEvent) -> void:
	if not _playing:
		return
	if event.is_action_pressed("move_up", false):
		_buffered_dir = DIR_UP
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("move_down", false):
		_buffered_dir = DIR_DOWN
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("move_left", false):
		_buffered_dir = DIR_LEFT
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("move_right", false):
		_buffered_dir = DIR_RIGHT
		get_viewport().set_input_as_handled()


# ================================================================== session glue

func _configure_court() -> void:
	var cfg: Dictionary = _session.call("get_court_config")
	_view.call(
		"build_court",
		int(cfg.get("cols", 7)),
		int(cfg.get("rows", 13)),
		cfg.get("line_rows", [3, 6, 9]),
		int(cfg.get("center_col", 3)),
	)
	_tick_timer.wait_time = float(cfg.get("tick_ms", 150)) / 1000.0


func _refresh_reward_hud() -> void:
	if _session == null:
		return
	var info: Dictionary = _session.call("get_reward_info")
	_view.call("set_reward", int(info.get("reward_pesos", 20)), int(info.get("wins_left", 3)))


func _on_role_chosen(is_attacker: bool) -> void:
	if _session == null:
		return
	SoundBank.play_sfx(&"ui_confirm", self)
	if is_attacker:
		_start_match(true, 3)
	else:
		_defender_overlay.visible = true
		if _first_defender_btn != null:
			_first_defender_btn.grab_focus()


func _on_defender_picked(defender_index: int) -> void:
	_defender_overlay.visible = false
	SoundBank.play_sfx(&"ui_confirm", self)
	_start_match(false, defender_index)


func _on_defender_back() -> void:
	_defender_overlay.visible = false
	SoundBank.play_sfx(&"ui_cancel", self)
	_view.call("show_role_select")


func _start_match(is_attacker: bool, defender_index: int) -> void:
	_tick_timer.stop()
	_buffered_dir = DIR_NONE
	_last_timer_sec = -1
	_configure_court()

	var snap: Dictionary = _session.call("start_match", is_attacker, defender_index)
	_apply_snapshot(snap, false)
	SoundBank.play_sfx(&"pat_whistle_start", self)

	_playing = true
	_tick_timer.start()


func _on_tick_timeout() -> void:
	if not _playing or _session == null:
		return
	var dir: int = _consume_input_dir()
	var snap: Dictionary = _session.call("step_tick", dir)
	_apply_snapshot(snap, true)


func _consume_input_dir() -> int:
	if _buffered_dir != DIR_NONE:
		var chosen: int = _buffered_dir
		_buffered_dir = DIR_NONE
		return chosen
	if Input.is_action_pressed("move_up"):
		return DIR_UP
	if Input.is_action_pressed("move_down"):
		return DIR_DOWN
	if Input.is_action_pressed("move_left"):
		return DIR_LEFT
	if Input.is_action_pressed("move_right"):
		return DIR_RIGHT
	return DIR_NONE


func _apply_snapshot(snap: Dictionary, play_fx: bool) -> void:
	var actors: Array = snap.get("actors", [])
	for item: Variant in actors:
		var a: Dictionary = item as Dictionary
		_view.call(
			"place_player",
			int(a["id"]),
			a["team"],
			int(a["col"]),
			int(a["row"]),
			a["facing"],
			a["state"],
		)

	_view.call("set_my_player", int(snap.get("my_player_id", 2)))
	_view.call(
		"set_pips",
		int(snap.get("alive", 3)),
		int(snap.get("tagged", 0)),
		int(snap.get("lines_crossed", 0)),
		int(snap.get("lines_total", 3)),
	)
	_view.call(
		"set_reward",
		int(snap.get("reward_pesos", 20)),
		int(snap.get("wins_left", 3)),
	)

	var sec: int = int(snap.get("remaining_seconds", 90))
	if sec != _last_timer_sec:
		_last_timer_sec = sec
		_view.call("set_timer", sec)
		if play_fx and sec <= 10 and sec > 0:
			SoundBank.play_sfx(&"pat_tick", self)

	if play_fx:
		var ev: Dictionary = snap.get("events", {})
		var dusts: Array = ev.get("dusts", [])
		for d_item: Variant in dusts:
			var d: Dictionary = d_item as Dictionary
			_view.call("show_dust", int(d["col"]), int(d["row"]))

		var tags: Array = ev.get("tags", [])
		for t_item: Variant in tags:
			var t: Dictionary = t_item as Dictionary
			_view.call("show_tag_fx", int(t["col"]), int(t["row"]))

		if tags.size() > 0:
			SoundBank.play_sfx(&"pat_tag", self)
		if bool(ev.get("any_reached_top", false)):
			_view.call("show_finish_flash", 0)
			SoundBank.play_sfx(&"pat_cross_line", self)
		elif bool(ev.get("any_crossed_line", false)):
			if bool(snap.get("ice_candy_active", false)):
				SoundBank.play_sfx(&"pat_dash", self)
			else:
				SoundBank.play_sfx(&"pat_cross_line", self)
		elif bool(ev.get("any_moved", false)):
			SoundBank.play_sfx(&"pat_step", self)

	if bool(snap.get("is_over", false)):
		_tick_timer.stop()
		_playing = false
		var won: bool = bool(snap.get("player_won", false))
		SoundBank.play_sfx(&"pat_whistle_end", self)
		SoundBank.play_sfx(&"pat_win" if won else &"pat_lose", self)
		_view.call("show_result", won, String(snap.get("reward_text", "")))


func _on_again_pressed() -> void:
	_tick_timer.stop()
	_playing = false
	_buffered_dir = DIR_NONE
	_defender_overlay.visible = false
	_refresh_reward_hud()
	_view.call("show_role_select")


func _on_leave_pressed() -> void:
	_tick_timer.stop()
	_playing = false
	var summary: Dictionary = _session.call("get_snapshot") if _session != null else {}
	match_finished.emit(summary)


# ================================================================== overlays

func _build_defender_overlay() -> void:
	_defender_overlay = Control.new()
	_defender_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_defender_overlay.visible = false
	_defender_overlay.z_index = 310
	add_child(_defender_overlay)

	var dim: ColorRect = ColorRect.new()
	dim.color = Color(KantoTheme.INK, 0.72)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_defender_overlay.add_child(dim)

	var center: CenterContainer = CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_defender_overlay.add_child(center)

	var panel: PanelContainer = PanelContainer.new()
	panel.custom_minimum_size = Vector2(540, 0)
	center.add_child(panel)

	var col: VBoxContainer = VBoxContainer.new()
	col.add_theme_constant_override("separation", 10)
	panel.add_child(col)

	var title: Label = Label.new()
	title.text = "Pick Your Defender Line!"
	title.theme_type_variation = &"Title"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(title)

	var sub: Label = Label.new()
	sub.text = "Choose which chalk line you want to guard:"
	sub.theme_type_variation = &"Hint"
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(sub)

	_defender_list = VBoxContainer.new()
	_defender_list.add_theme_constant_override("separation", 8)
	col.add_child(_defender_list)

	var back_btn: Button = Button.new()
	back_btn.theme_type_variation = &"TealButton"
	back_btn.text = "Back to Role Select"
	back_btn.pressed.connect(_on_defender_back)
	col.add_child(back_btn)


func _populate_defender_choices() -> void:
	for child: Node in _defender_list.get_children():
		child.queue_free()
	_first_defender_btn = null

	var choices: Array = _session.call("get_defender_choices")
	for item: Variant in choices:
		var c: Dictionary = item as Dictionary
		var row_box: PanelContainer = PanelContainer.new()
		row_box.theme_type_variation = &"Inset"
		_defender_list.add_child(row_box)

		var hbox: HBoxContainer = HBoxContainer.new()
		hbox.add_theme_constant_override("separation", 12)
		row_box.add_child(hbox)

		var text_col: VBoxContainer = VBoxContainer.new()
		text_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		text_col.add_theme_constant_override("separation", 2)
		hbox.add_child(text_col)

		var name_lbl: Label = Label.new()
		name_lbl.text = String(c.get("title", "Defender"))
		name_lbl.theme_type_variation = &"Heading"
		text_col.add_child(name_lbl)

		var desc_lbl: Label = Label.new()
		desc_lbl.text = String(c.get("description", ""))
		desc_lbl.theme_type_variation = &"Hint"
		desc_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		text_col.add_child(desc_lbl)

		var pick_btn: Button = Button.new()
		pick_btn.text = "Pick"
		pick_btn.custom_minimum_size = Vector2(96, 42)
		pick_btn.pressed.connect(_on_defender_picked.bind(int(c.get("index", 3))))
		hbox.add_child(pick_btn)

		if _first_defender_btn == null:
			_first_defender_btn = pick_btn


func _build_error_overlay() -> void:
	_error_overlay = Control.new()
	_error_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_error_overlay.visible = false
	_error_overlay.z_index = 320
	add_child(_error_overlay)

	var center: CenterContainer = CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_error_overlay.add_child(center)

	var panel: PanelContainer = PanelContainer.new()
	center.add_child(panel)

	var lbl: Label = Label.new()
	lbl.text = "PatinteroSession C++ class is not registered.\nAsk Member A to register it and rebuild with scons -j8."
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	panel.add_child(lbl)
