extends Control
## 2D Patintero controller. Input, 150 ms tick timer, audio, and view glue only.
## All rules, positions, AI, timer, buffs and payouts live in C++ PatinteroSession.

signal closed

const DIR_NONE: int = 0
# Screen directions mapped 1:1 to C++ kanto::PatinteroDir (court drawn with Start on left, Finish on right).
const DIR_RIGHT: int = 1       # D     -> grid Up        (dr=-1, dc= 0)
const DIR_LEFT: int = 2        # A     -> grid Down      (dr=+1, dc= 0)
const DIR_UP: int = 3          # W     -> grid Left      (dr= 0, dc=-1)
const DIR_DOWN: int = 4        # S     -> grid Right     (dr= 0, dc=+1)
const DIR_UP_RIGHT: int = 5    # W + D -> grid UpLeft    (dr=-1, dc=-1)
const DIR_UP_LEFT: int = 6     # W + A -> grid DownLeft  (dr=+1, dc=-1)
const DIR_DOWN_LEFT: int = 7   # S + A -> grid DownRight (dr=+1, dc=+1)
const DIR_DOWN_RIGHT: int = 8  # S + D -> grid UpRight   (dr=-1, dc=+1)

## Presentation pacing (matches C++ kPatinteroTickMs 1:1 so timer tracks real seconds).
const TICK_PACE_MULTIPLIER: float = 1.0
const START_TELEGRAPH_TIME: float = 0.45  # brief readable beat after whistle before first tick
const TAG_HIT_PAUSE_TIME: float = 0.28    # readable catch freeze when a runner is tagged

const STEP_PATHS: Array[String] = [
	"res://assets/audio/sfx/steps/step_walk_1.wav",
	"res://assets/audio/sfx/steps/step_walk_2.wav",
	"res://assets/audio/sfx/steps/step_walk_3.wav",
	"res://assets/audio/sfx/steps/step_walk_4.wav",
	"res://assets/audio/sfx/steps/step_walk_5.wav",
	"res://assets/audio/sfx/steps/step_walk_6.wav",
]
const STEP_VOLUME_DB: float = -8.0

const UI_DIR := "res://ui/patintero/"
const FONT_DIR := "res://fonts/pixelify_kanto/"

@onready var _view: Control = $PatinteroView
@onready var _tick_timer: Timer = $TickTimer

var _session: Object = null
var _game_state: Object = null
var _tap_dir: int = DIR_NONE
var _my_rest_ticks: int = 0
var _playing: bool = false
var _asking_leave: bool = false
var _last_timer_sec: int = -1
var _step_samples: Array[AudioStream] = []
var _step_rng: RandomNumberGenerator = RandomNumberGenerator.new()
var _last_step_idx: int = -1
var _step_left_foot: bool = true
var _last_my_id: int = -1
var _last_my_tile: Vector2i = Vector2i(-1, -1)

var _defender_overlay: Control = null
var _defender_list: HBoxContainer = null
var _first_defender_btn: Button = null
var _error_overlay: Control = null


func _ready() -> void:
	KantoTheme.apply(self)
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	SoundBank.crossfade_music(&"patintero", self)
	_load_step_samples()

	_view.connect("role_chosen", _on_role_chosen)
	_view.connect("leave_pressed", _on_leave_pressed)
	_view.connect("again_pressed", _on_again_pressed)
	_view.connect("how_to_play_pressed", _on_how_to_play_pressed)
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
	_view.call("show_intro", 3, 4)


## Called by hub.gd before or after adding this scene to bind the shared KantoGameState.
func set_game_state(gs: Object) -> void:
	_game_state = gs
	if _session != null and _game_state != null:
		_session.call("setup_from_game_state", _game_state)
		_refresh_reward_hud()


func close() -> void:
	_on_leave_pressed()


func _notification(what: int) -> void:
	if what == NOTIFICATION_UNPAUSED and is_inside_tree():
		_restore_active_overlay_focus.call_deferred()


func _restore_active_overlay_focus() -> void:
	if not is_inside_tree() or get_tree().paused:
		return
	if _defender_overlay != null and _defender_overlay.visible and _first_defender_btn != null:
		_first_defender_btn.grab_focus()
	elif _view != null and _view.has_method("restore_overlay_focus"):
		_view.call("restore_overlay_focus")


func _unhandled_input(event: InputEvent) -> void:
	if _defender_overlay.visible:
		_handle_defender_keys(event)
		return
	if _view.call("is_result_visible") and event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_on_leave_pressed()
		return
	if not _playing:
		return
	var k: InputEventKey = event as InputEventKey
	if k != null and k.pressed and not k.echo and k.keycode in [KEY_QUESTION, KEY_SLASH, KEY_H]:
		get_viewport().set_input_as_handled()
		if not _asking_leave:
			_on_how_to_play_pressed()
		return
	var pressed_up: bool = event.is_action_pressed("move_up", false)
	var pressed_down: bool = event.is_action_pressed("move_down", false)
	var pressed_left: bool = event.is_action_pressed("move_left", false)
	var pressed_right: bool = event.is_action_pressed("move_right", false)
	if pressed_up or pressed_down or pressed_left or pressed_right:
		var combined: int = _held_input_dir()
		if combined != DIR_NONE:
			_tap_dir = combined
		elif pressed_up:
			_tap_dir = DIR_UP
		elif pressed_down:
			_tap_dir = DIR_DOWN
		elif pressed_left:
			_tap_dir = DIR_LEFT
		elif pressed_right:
			_tap_dir = DIR_RIGHT
		get_viewport().set_input_as_handled()


## Esc goes back; A / D move along the lines like the arrow keys already do.
func _handle_defender_keys(event: InputEvent) -> void:
	var step: int = 0
	if event.is_action_pressed("ui_cancel"):
		_on_defender_back()
	elif event.is_action_pressed("move_left"):
		step = -1
	elif event.is_action_pressed("move_right"):
		step = 1
	else:
		return
	var focused: Control = get_viewport().gui_get_focus_owner()
	if step != 0 and focused != null and focused.get_parent() == _defender_list:
		var at: int = posmod(focused.get_index() + step, _defender_list.get_child_count())
		(_defender_list.get_child(at) as Button).grab_focus()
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
		int(cfg["center_min_row"]),
		int(cfg["center_max_row"]),
	)
	_tick_timer.wait_time = (float(cfg.get("tick_ms", 150)) / 1000.0) * TICK_PACE_MULTIPLIER


func _refresh_reward_hud() -> void:
	if _session == null:
		return
	var info: Dictionary = _session.call("get_reward_info")
	_view.call("set_reward", int(info.get("reward_pesos", 20)), int(info.get("wins_left", 3)))


func _on_how_to_play_pressed() -> void:
	SoundBank.play_sfx(&"ui_click", self)
	TutorialOverlay.open_for(self, &"patintero")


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


func _on_defender_picked(defender_index: int, title: String) -> void:
	_defender_overlay.visible = false
	SoundBank.play_sfx(&"ui_confirm", self)
	_start_match(false, defender_index)
	_view.call("show_defender_name", title)


func _on_defender_back() -> void:
	_defender_overlay.visible = false
	SoundBank.play_sfx(&"ui_cancel", self)
	_view.call("show_role_select")


func _start_match(is_attacker: bool, defender_index: int) -> void:
	_tick_timer.stop()
	_tap_dir = DIR_NONE
	_my_rest_ticks = 0
	_last_timer_sec = -1
	_last_my_id = -1
	_last_my_tile = Vector2i(-1, -1)
	_configure_court()
	_view.call("show_gameplay_hud")

	var snap: Dictionary = _session.call("start_match", is_attacker, defender_index)
	_apply_snapshot(snap, false)
	SoundBank.play_sfx(&"pat_whistle_start", self)

	_playing = true
	await get_tree().create_timer(START_TELEGRAPH_TIME, false).timeout
	if is_inside_tree() and _playing and is_instance_valid(_tick_timer):
		_tick_timer.start()


func _on_tick_timeout() -> void:
	if not _playing or _session == null:
		return
	var dir: int = _consume_input_dir()
	var snap: Dictionary = _session.call("step_tick", dir)
	_apply_snapshot(snap, true)


static func screen_vec_to_dir(sx: int, sy: int) -> int:
	if sx > 0 and sy < 0:
		return DIR_UP_RIGHT
	if sx < 0 and sy < 0:
		return DIR_UP_LEFT
	if sx < 0 and sy > 0:
		return DIR_DOWN_LEFT
	if sx > 0 and sy > 0:
		return DIR_DOWN_RIGHT
	if sx > 0:
		return DIR_RIGHT
	if sx < 0:
		return DIR_LEFT
	if sy < 0:
		return DIR_UP
	if sy > 0:
		return DIR_DOWN
	return DIR_NONE


func _held_input_dir() -> int:
	var sx: int = (1 if Input.is_action_pressed("move_right") else 0) - (1 if Input.is_action_pressed("move_left") else 0)
	var sy: int = (1 if Input.is_action_pressed("move_down") else 0) - (1 if Input.is_action_pressed("move_up") else 0)
	return screen_vec_to_dir(sx, sy)


func _consume_input_dir() -> int:
	# During rest cooldown ticks, keep any quick tap in _tap_dir without locking a held key into C++.
	if _my_rest_ticks > 0:
		return DIR_NONE
	var held: int = _held_input_dir()
	if held != DIR_NONE:
		_tap_dir = DIR_NONE
		return held
	if _tap_dir != DIR_NONE:
		var tapped: int = _tap_dir
		_tap_dir = DIR_NONE
		return tapped
	return DIR_NONE


func _apply_snapshot(snap: Dictionary, play_fx: bool) -> void:
	var my_id: int = int(snap.get("my_player_id", 2))
	if _last_my_id != -1 and my_id != _last_my_id:
		_tap_dir = DIR_NONE
	_my_rest_ticks = int(snap.get("my_rest_ticks", 0))
	var cur_my_tile: Vector2i = Vector2i(-1, -1)
	var actors: Array = snap.get("actors", [])
	for item: Variant in actors:
		var a: Dictionary = item as Dictionary
		var actor_id: int = int(a["id"])
		var actor_col: int = int(a["col"])
		var actor_row: int = int(a["row"])
		if actor_id == my_id:
			cur_my_tile = Vector2i(actor_col, actor_row)
		_view.call(
			"place_player",
			actor_id,
			a["team"],
			actor_col,
			actor_row,
			a["facing"],
			a["state"],
		)

	var player_moved: bool = (
		play_fx
		and my_id == _last_my_id
		and _last_my_tile.x >= 0
		and cur_my_tile.x >= 0
		and cur_my_tile != _last_my_tile
	)
	_last_my_id = my_id
	_last_my_tile = cur_my_tile

	_view.call("set_my_player", my_id)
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
			if not bool(snap.get("is_over", false)):
				_pause_for_tag()
		if bool(ev.get("any_reached_top", false)):
			_view.call("show_finish_flash", 0)
			SoundBank.play_sfx(&"pat_cross_line", self)
		elif bool(ev.get("any_crossed_line", false)):
			if bool(snap.get("ice_candy_active", false)):
				SoundBank.play_sfx(&"pat_dash", self)
			else:
				SoundBank.play_sfx(&"pat_cross_line", self)
		elif player_moved:
			_play_player_step()

	if bool(snap.get("is_over", false)):
		_tick_timer.stop()
		_playing = false
		var won: bool = bool(snap.get("player_won", false))
		SoundBank.play_sfx(&"pat_whistle_end", self)
		SoundBank.play_sfx(&"pat_win" if won else &"pat_lose", self)
		_view.call("show_result", won, String(snap.get("reward_text", "")))


func _load_step_samples() -> void:
	_step_rng.seed = 73
	_step_samples.clear()
	for p: String in STEP_PATHS:
		if ResourceLoader.exists(p):
			var st: AudioStream = load(p) as AudioStream
			if st != null:
				_step_samples.append(st)


func _play_player_step() -> void:
	var foot_bias: float = 1.03 if _step_left_foot else 0.97
	_step_left_foot = not _step_left_foot
	var pitch: float = foot_bias * _step_rng.randf_range(0.95, 1.05)
	if not _step_samples.is_empty():
		var idx: int = _step_rng.randi() % _step_samples.size()
		if _step_samples.size() > 1 and idx == _last_step_idx:
			idx = (idx + 1 + _step_rng.randi() % (_step_samples.size() - 1)) % _step_samples.size()
		_last_step_idx = idx
		var player: AudioStreamPlayer = AudioStreamPlayer.new()
		player.stream = _step_samples[idx]
		player.bus = &"SFX"
		player.pitch_scale = pitch
		player.volume_db = STEP_VOLUME_DB + _step_rng.randf_range(-1.5, 1.5)
		player.finished.connect(player.queue_free)
		add_child(player)
		player.play()
		return
	var fallback: AudioStreamPlayer = SoundBank.play_sfx(&"pat_step", self)
	if fallback != null:
		fallback.pitch_scale = pitch
		fallback.volume_db = STEP_VOLUME_DB


func _pause_for_tag() -> void:
	if not is_instance_valid(_tick_timer) or _tick_timer.is_stopped():
		return
	_tick_timer.paused = true
	await get_tree().create_timer(TAG_HIT_PAUSE_TIME, false).timeout
	if is_inside_tree() and is_instance_valid(_tick_timer) and _playing and not _asking_leave:
		_tick_timer.paused = false


func _on_again_pressed() -> void:
	_tick_timer.stop()
	_playing = false
	_tap_dir = DIR_NONE
	_my_rest_ticks = 0
	_defender_overlay.visible = false
	_refresh_reward_hud()
	_view.call("show_role_select")


func is_round_in_progress() -> bool:
	return _playing


func leave_immediately() -> void:
	_tick_timer.paused = false
	_tick_timer.stop()
	_playing = false
	if get_tree().current_scene == self:
		get_tree().quit()
	closed.emit()


func _on_leave_pressed() -> void:
	if _playing:
		_tick_timer.paused = true
		_asking_leave = true
		LeaveConfirm.ask(self, leave_immediately, func() -> void:
			_asking_leave = false
			if is_instance_valid(_tick_timer):
				_tick_timer.paused = false)
		return
	leave_immediately()


# ================================================================== overlays

func _build_defender_overlay() -> void:
	_defender_overlay = Control.new()
	_defender_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_defender_overlay.visible = false
	_defender_overlay.z_index = 160
	_defender_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_defender_overlay)

	var dim := ColorRect.new()
	dim.color = Color("#121418", 0.74)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_defender_overlay.add_child(dim)

	var plate := NinePatchRect.new()
	plate.texture = load(UI_DIR + "shared/plate_asphalt_9slice.png") as Texture2D
	plate.patch_margin_left = 30
	plate.patch_margin_top = 30
	plate.patch_margin_right = 30
	plate.patch_margin_bottom = 39
	plate.axis_stretch_horizontal = NinePatchRect.AXIS_STRETCH_MODE_TILE_FIT
	plate.axis_stretch_vertical = NinePatchRect.AXIS_STRETCH_MODE_TILE_FIT
	plate.position = Vector2(210, 290)
	plate.size = Vector2(1500, 480)
	_defender_overlay.add_child(plate)

	var f_bold: Font = load(FONT_DIR + "PixelifyKanto-Bold.ttf") as Font
	var title := Label.new()
	title.text = "Choose your line"
	var tls := LabelSettings.new()
	tls.font = f_bold
	tls.font_size = 48
	tls.font_color = Color.WHITE
	tls.outline_size = 6
	tls.outline_color = Color("#2b1d14")
	tls.shadow_color = Color("#2b1d14")
	tls.shadow_offset = Vector2(0, 6)
	tls.shadow_size = 6
	title.label_settings = tls
	title.position = Vector2(0, 42)
	title.size = Vector2(1500, 62)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	plate.add_child(title)

	_defender_list = HBoxContainer.new()
	_defender_list.position = Vector2(60, 140)
	_defender_list.size = Vector2(1380, 190)
	_defender_list.alignment = BoxContainer.ALIGNMENT_CENTER
	_defender_list.add_theme_constant_override("separation", 20)
	plate.add_child(_defender_list)

	var back_btn := Button.new()
	back_btn.position = Vector2(560, 358)
	back_btn.size = Vector2(380, 81)
	back_btn.text = "Back to Pick your side"
	back_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	back_btn.add_theme_font_override("font", load(FONT_DIR + "PixelifyKanto-SemiBold.ttf") as Font)
	back_btn.add_theme_font_size_override("font_size", 30)
	back_btn.add_theme_color_override("font_color", Color("#f3efe4"))
	back_btn.add_theme_color_override("font_hover_color", Color.WHITE)
	back_btn.add_theme_color_override("font_pressed_color", Color.WHITE)
	var sb_n := _dark_btn_style("normal")
	var sb_h := _dark_btn_style("hover")
	var sb_p := _dark_btn_style("pressed")
	back_btn.add_theme_stylebox_override("normal", sb_n)
	back_btn.add_theme_stylebox_override("hover", sb_h)
	back_btn.add_theme_stylebox_override("focus", _view.call("focus_ring"))
	back_btn.add_theme_stylebox_override("pressed", sb_p)
	back_btn.pressed.connect(_on_defender_back)
	plate.add_child(back_btn)


func _dark_btn_style(state: String) -> StyleBoxTexture:
	var sb := StyleBoxTexture.new()
	sb.texture = load(UI_DIR + "shared/btn_dark_9slice_%s.png" % state) as Texture2D
	sb.texture_margin_left = 12.0
	sb.texture_margin_top = 15.0
	sb.texture_margin_right = 12.0
	sb.texture_margin_bottom = 21.0
	sb.content_margin_left = 20.0
	sb.content_margin_right = 20.0
	sb.content_margin_top = 16.0 if state != "pressed" else 22.0
	sb.content_margin_bottom = 20.0 if state != "pressed" else 14.0
	return sb


func _populate_defender_choices() -> void:
	for child: Node in _defender_list.get_children():
		child.queue_free()
	_first_defender_btn = null

	var sb_n := _dark_btn_style("normal")
	var sb_h := _dark_btn_style("hover")
	var sb_p := _dark_btn_style("pressed")
	var f_semi: Font = load(FONT_DIR + "PixelifyKanto-SemiBold.ttf") as Font

	var choices: Array = _session.call("get_defender_choices")
	for item: Variant in choices:
		var c: Dictionary = item as Dictionary
		var pick_btn := Button.new()
		pick_btn.text = "%s\n%s" % [c["title"], c["description"]]
		pick_btn.custom_minimum_size = Vector2(320, 172)
		pick_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		pick_btn.add_theme_font_override("font", f_semi)
		pick_btn.add_theme_font_size_override("font_size", 28)
		pick_btn.add_theme_color_override("font_color", Color("#f3efe4"))
		pick_btn.add_theme_color_override("font_hover_color", Color.WHITE)
		pick_btn.add_theme_color_override("font_focus_color", Color.WHITE)
		pick_btn.add_theme_color_override("font_pressed_color", Color.WHITE)
		pick_btn.add_theme_stylebox_override("normal", sb_n)
		pick_btn.add_theme_stylebox_override("hover", sb_h)
		pick_btn.add_theme_stylebox_override("focus", _view.call("focus_ring"))
		pick_btn.add_theme_stylebox_override("pressed", sb_p)
		pick_btn.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		pick_btn.accessibility_name = "%s guard. %s" % [c["title"], c["description"]]
		pick_btn.pressed.connect(_on_defender_picked.bind(int(c["index"]), String(c["title"])))
		_defender_list.add_child(pick_btn)

		if _first_defender_btn == null:
			_first_defender_btn = pick_btn


func _build_error_overlay() -> void:
	_error_overlay = Control.new()
	_error_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_error_overlay.visible = false
	_error_overlay.z_index = 170
	add_child(_error_overlay)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_error_overlay.add_child(center)

	var panel := PanelContainer.new()
	center.add_child(panel)

	var lbl := Label.new()
	lbl.text = "PatinteroSession C++ class is not registered.\nRebuild the game extension with scons -j8."
	lbl.add_theme_font_override("font", KantoTheme.font_ui_semibold())
	lbl.add_theme_font_size_override("font_size", 28)
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	panel.add_child(lbl)
