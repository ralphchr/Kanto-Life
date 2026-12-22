extends Node3D
## Grey-box kanto street extended with GameState, lighting, Pogs & Album overlays.

signal activity_requested(spot_id: StringName)

const ScreenFlow = preload("res://scripts/flow/screen_flow.gd")
const POGS_MATCH_SCENE: PackedScene = preload("res://scenes/pogs/pogs_match.tscn")
const POGS_INTRO_SCENE: PackedScene = preload("res://scenes/pogs/pogs_intro.tscn")
const POGS_ALBUM_SCENE: PackedScene = preload("res://scenes/pogs/pogs_album.tscn")
const MAP_OVERLAY_SCENE: PackedScene = preload("res://scenes/ui/map_overlay.tscn")
const BAG_OVERLAY_SCENE: PackedScene = preload("res://scenes/ui/bag_overlay.tscn")
const STORE_SCREEN_SCRIPT = preload("res://scripts/store/store_screen.gd")
const TITLE_PATH: String = "res://scenes/flow/title_flow.tscn"
const PATINTERO_SCREEN_SCENE: PackedScene = preload("res://scenes/patintero/patintero_screen.tscn")
const BUNOT_SCREEN_SCENE: PackedScene = preload("res://scenes/bunot/bunot_screen.tscn")
const STORY_SCENE: PackedScene = preload("res://scenes/story/story_scene.tscn")

@onready var _player: HubPlayer = $Player
@onready var _prompt: Label = $UI/Prompt
@onready var _day_lighting: Node = $DayLighting
@onready var _hud: Control = %Hud
@onready var _pause_menu: Control = %PauseMenu
@onready var _overlay_root: Control = %OverlayRoot

var _current_spot: Spot = null
var _game_state: Object = null
var _store_session: Object = null
var _in_activity: bool = false
var _active_overlay: Control = null
var _is_night: bool = false
var _ambience: AudioStreamPlayer = null
var _npc_manager: NpcManager = null
var _weather: StreetWeather = null
var _rain_duck: float = 0.0
var _strays: StrayAnimals = null
var _laundry: SwayingLaundry = null
var _street_sounds: StreetSounds = null
var _last_unlocked_pog_id: int = 0
var _ending_played: bool = false
var _hangout: Hangout = null  # set from the moment E is pressed at the bench until the player stands up
var _last_lit_t: float = -1.0
var _last_hud_minute: int = -1
var _last_hud_day: int = -1
var _time_tween: Tween = null  # sweeps the light after a match; _process leaves the light alone meanwhile

## Hangout at the bench: game minutes pass this many times faster than normal (about 12 minutes per real second).
const HANGOUT_TIME_SCALE: float = 9.0
## Walkers, animals and laundry move this many times faster while hanging out (HubTime.speed).
const HANGOUT_WORLD_SPEED: float = 6.0
const BENCH_SEAT: Vector3 = Vector3(9.55, 0.0, -2.58)


func _ready() -> void:
	Engine.time_scale = 1.0
	HubTime.speed = 1.0
	if ClassDB.class_exists(&"KantoGameState"):
		_game_state = ClassDB.instantiate(&"KantoGameState")
	var load_failed: bool = false
	if _game_state != null and SaveStore.pending_load:
		SaveStore.pending_load = false
		load_failed = not SaveStore.load_into(_game_state)
	if _game_state != null and int(_game_state.call("get_album_count")) >= 30:
		_ending_played = true
	if _game_state != null and ClassDB.class_exists(&"StoreSession"):
		_store_session = ClassDB.instantiate(&"StoreSession")
		_store_session.call("bind_game_state", _game_state)
	for node: Node in $Spots.get_children():
		var spot := node as Spot
		spot.player_entered.connect(_on_spot_entered)
		spot.player_left.connect(_on_spot_left)
	_style_prompt()
	_prompt.hide()
	_hud.connect("album_pressed", _on_album_button_pressed)
	_hud.connect("settings_pressed", _on_settings_button_pressed)
	_hud.connect("bag_pressed", _on_bag_button_pressed)
	_hud.connect("map_pressed", _on_map_button_pressed)
	_pause_menu.visibility_changed.connect(_on_pause_visibility_changed)
	if _pause_menu.has_signal("leave_to_street_requested"):
		_pause_menu.connect("leave_to_street_requested", _on_pause_leave_to_street)
	_prompt.hide()
	_npc_manager = NpcManager.new()
	add_child(_npc_manager)
	_weather = StreetWeather.new()
	_weather.setup(_day_lighting, self)
	_weather.rain_changed.connect(_on_rain_changed)
	add_child(_weather)
	_strays = StrayAnimals.new()
	add_child(_strays)
	_laundry = SwayingLaundry.new()
	add_child(_laundry)
	_street_sounds = StreetSounds.new()
	add_child(_street_sounds)
	_apply_soundscape(false)
	if _game_state != null and _day_lighting != null and _day_lighting.has_method("apply_time_of_day"):
		_day_lighting.call("apply_time_of_day", float(_game_state.call("get_time_of_day")))
	UiSettings.load_and_apply.call_deferred(false, get_tree())
	_refresh_hud()
	if load_failed:
		_hud.call_deferred("show_toast", "Your saved game could not be read, so this is a new game.", "", &"normal")  # the toast node is not in the tree yet
	PerfOverlay.attach_if_requested(self)
	if _is_game_over():
		_begin_activity()  # nothing is playable, not even for the frame before the scene starts
		_play_champion_scene.call_deferred()


func _exit_tree() -> void:
	Engine.time_scale = 1.0
	HubTime.speed = 1.0


func _process(delta: float) -> void:
	if _in_activity or _game_state == null or (_pause_menu != null and _pause_menu.visible):
		return
	_game_state.call("advance_time", delta * (HANGOUT_TIME_SCALE if _hangout_running() else 1.0))
	var t: float = float(_game_state.call("get_time_of_day"))
	if _day_lighting != null and _day_lighting.has_method("apply_time_of_day"):
		var sweeping: bool = _time_tween != null and _time_tween.is_running()
		if not sweeping and (_hangout_running() or _last_lit_t < 0.0 or absf(t - _last_lit_t) >= 0.0005):
			_last_lit_t = t
			_day_lighting.call("apply_time_of_day", t)
		_day_lighting.call("update_nearest_lamp_shadow")
	var cur_min: int = int(_game_state.call("get_minute_of_day"))
	var cur_day: int = int(_game_state.call("get_day"))
	if cur_min != _last_hud_minute or cur_day != _last_hud_day:
		_last_hud_minute = cur_min
		_last_hud_day = cur_day
		_refresh_hud()
		_play_hub_music()
	_update_interact_prompt()
	_check_curfew()


func _unhandled_input(event: InputEvent) -> void:
	if _hangout != null and event is InputEventKey and event.is_pressed() and not (event as InputEventKey).echo:
		var wants_up: bool = _is_use(event) or event.is_action_pressed("ui_cancel")
		if wants_up:
			_stand_up()  # Escape still goes on to open the pause menu below
		if not event.is_action_pressed("ui_cancel"):
			get_viewport().set_input_as_handled()  # other keys are ignored while seated
			return
	if event.is_action_pressed("ui_cancel") and _active_overlay != null:
		for t: Node in get_tree().get_nodes_in_group(&"tutorial_overlay"):
			if t is CanvasItem and (t as CanvasItem).is_visible_in_tree():
				return  # the tutorial handles Escape itself
		if _active_overlay.has_signal("match_finished") or bool(_active_overlay.get_meta(&"is_activity", false)):
			var in_round: bool = _active_overlay.has_method("is_round_in_progress") and bool(_active_overlay.call("is_round_in_progress"))
			_pause_menu.call("open", 0, true, in_round)  # activities pause; leaving is done with their own Leave button or Pause -> Back to Street
		elif _active_overlay.has_method("close"):
			_active_overlay.call("close")  # the album plays its own close sound
		else:
			_close_overlay()
		get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("ui_cancel") and not _in_activity:
		_pause_menu.call("open")
		get_viewport().set_input_as_handled()
		return
	if not _in_activity and event is InputEventKey:
		var kev: InputEventKey = event as InputEventKey
		if kev.pressed and not kev.echo:
			if kev.keycode == KEY_J:
				_on_album_button_pressed()
				get_viewport().set_input_as_handled()
				return
			elif kev.keycode == KEY_I:
				_on_bag_button_pressed()
				get_viewport().set_input_as_handled()
				return
			elif kev.keycode == KEY_M:
				_on_map_button_pressed()
				get_viewport().set_input_as_handled()
				return
	if not _in_activity and _is_use(event) and _current_spot != null:
		activity_requested.emit(_current_spot.spot_id)
		_handle_spot(_current_spot.spot_id)


## E, or Enter and Space like every menu. The gamepad's A button arrives here as Enter (GamepadKeys).
func _is_use(event: InputEvent) -> bool:
	return event.is_action_pressed("interact") or event.is_action_pressed("ui_accept")


func _handle_spot(spot_id: StringName) -> void:
	if _in_activity:
		return
	if spot_id == &"bahay":
		_sleep()
		return
	if spot_id == &"bench":
		_start_hangout()
		return

	if _game_state != null and not bool(_game_state.call("is_npc_available", String(spot_id))):
		SoundBank.play_sfx(&"ui_error", self)
		_hud.call("show_toast", String(_game_state.call("get_closed_hint", String(spot_id))), "", &"normal")
		return

	SoundBank.play_sfx(&"ui_confirm", self)
	if spot_id == &"store":
		_begin_activity()
		_open_store_choice()
		return
	if spot_id == &"court":
		_begin_activity()
		var fx: TransitionFx = ScreenFlow.new_fx(get_tree())
		await fx.play_in(&"fade")
		_open_patintero()
		await fx.play_out(&"fade")
		fx.queue_free()
		return
	if spot_id == &"shed":
		_begin_activity()
		var intro: PogsIntro = POGS_INTRO_SCENE.instantiate() as PogsIntro
		var tak: AudioStreamPlayer = AudioStreamPlayer.new()  # one voice: a landing cuts the last flip instead of stacking on it
		intro.add_child(tak)
		intro.pog_landed.connect(func(_i: int) -> void: SfxSynth.play(tak, &"pogs_flip"))
		_overlay_root.add_child(intro)
		await intro.finished  # the intro is now solid black
		_open_pogs_match()
		_overlay_root.move_child(intro, -1)
		var reveal: Tween = intro.create_tween()
		reveal.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)  # the first visit pauses for the tutorial
		reveal.tween_property(intro, "modulate:a", 0.0, 0.15)
		await reveal.finished
		intro.queue_free()


## The bench is open all day: sitting there does not depend on the kids' hours.
func _spot_open(spot_id: StringName) -> bool:
	return spot_id == &"bench" or _game_state == null or bool(_game_state.call("is_npc_available", String(spot_id)))


func _hangout_running() -> bool:
	return _hangout != null and _hangout.is_seated()


func _start_hangout() -> void:
	if _hangout != null:
		return
	SoundBank.play_sfx(&"ui_confirm", self)
	_hangout = Hangout.new()
	_hangout.position = BENCH_SEAT
	add_child(_hangout)
	_player.set_process(false)
	_prompt.hide()
	_hud.call("hide_interact_prompt")
	_hangout.seated.connect(_on_hangout_seated)
	_hangout.begin(_player, get_node_or_null("Npcs"))


func _style_prompt() -> void:
	if _prompt == null:
		return
	_prompt.add_theme_font_override("font", KantoTheme.font_ui_semibold())
	_prompt.add_theme_font_size_override("font_size", 30)
	_prompt.add_theme_color_override("font_color", KantoTheme.INK)
	_prompt.add_theme_constant_override("outline_size", 0)
	_prompt.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0))
	_prompt.add_theme_constant_override("shadow_offset_x", 0)
	_prompt.add_theme_constant_override("shadow_offset_y", 0)
	var sb: StyleBox = _prompt.get_theme_stylebox("normal")
	if sb is StyleBoxFlat:
		var styled: StyleBoxFlat = (sb as StyleBoxFlat).duplicate() as StyleBoxFlat
		styled.content_margin_left = 22.0
		styled.content_margin_right = 22.0
		styled.content_margin_top = 10.0
		styled.content_margin_bottom = 10.0
		_prompt.add_theme_stylebox_override("normal", styled)
	_prompt.offset_left = -330.0
	_prompt.offset_right = 330.0
	_prompt.offset_top = -102.0
	_prompt.offset_bottom = -36.0


func _on_hangout_seated() -> void:
	HubTime.speed = HANGOUT_WORLD_SPEED
	_prompt.add_theme_color_override("font_color", KantoTheme.INK)  # dark text on the cream strip
	_prompt.text = "Time passes... press E to stand up"
	_prompt.show()


func _stand_up() -> void:
	if _hangout == null:
		return
	HubTime.speed = 1.0
	_hangout.end()
	_hangout = null
	_prompt.hide()
	_player.set_process(true)


func _sleep() -> void:
	_begin_activity()
	SoundBank.play_sfx(&"sleep_chime", self)
	var screen: SleepTransition = SleepTransition.open(self)
	await screen.covered
	if _game_state != null:
		_game_state.call("sleep_to_dawn")
		SaveStore.save(_game_state)
		_day_lighting.call("apply_time_of_day", float(_game_state.call("get_time_of_day")))
		_refresh_hud()
		screen.show_day(_game_state)
	await screen.finished
	if _is_game_over():
		_play_champion_scene()
		return
	_hud.call("show_toast", "Good morning! It may rain this afternoon. Merry Christmas!" if (_game_state != null and bool(_game_state.call("get_weather_for_day", int(_game_state.call("get_day"))).get("has_rain", false))) else "Good morning! Merry Christmas from the Kanto!", "sun", &"good")
	SoundBank.play_sfx(&"dawn_chime", self)
	_end_activity()


func _begin_activity() -> void:
	_stand_up()  # the HUD buttons and the curfew can start an activity while the player is on the bench
	_in_activity = true
	_set_street_active(false)
	if _weather != null:
		_weather.set_blocked(true)
	if _street_sounds != null:
		_street_sounds.set_blocked(true)
	if _player != null and _player.has_method("stop_walking"):
		_player.call("stop_walking")
	_player.set_process(false)
	_prompt.hide()
	_hud.call("hide_interact_prompt")
	_hud.call("set_hud_visible", false)


func _end_activity() -> void:
	_in_activity = false
	_set_street_active(true)
	if _weather != null:
		_weather.set_blocked(false)
	if _street_sounds != null:
		_street_sounds.set_blocked(false)
	_player.set_process(true)
	_hud.call("set_hud_visible", true)


func _set_street_active(active: bool) -> void:
	for n: Node in [_strays, _laundry, get_node_or_null("StreetDressing/StreetMotion")]:
		if n != null:
			n.set_process(active)
	for grp: StringName in [&"ambient_life", &"xmas_street", &"sky_backdrop"]:
		for n: Node in get_tree().get_nodes_in_group(grp):
			n.set_process(active)


## Hub music and the quiet ambient loop for day or night.
func _apply_soundscape(night: bool) -> void:
	_is_night = night
	if _weather != null:
		_weather.set_night(night)
	if _street_sounds != null:
		_street_sounds.set_night(night)
	_play_hub_music()
	if _ambience != null:
		_ambience.queue_free()
	_ambience = SoundBank.play_sfx(&"amb_night" if night else &"amb_day", self)
	if _ambience != null:
		_ambience.volume_db = -14.0 - _rain_duck * 10.0


func set_rain_duck(amount: float) -> void:
	_rain_duck = clampf(amount, 0.0, 1.0)
	if is_instance_valid(_ambience):
		_ambience.volume_db = -14.0 - _rain_duck * 10.0


func _on_rain_changed(on: bool) -> void:
	if _npc_manager != null:
		_npc_manager.set_shelter(on)
	if _laundry != null:
		_laundry.set_raining(on)
	var dressing: Node = get_node_or_null("StreetDressing")
	if dressing != null and dressing.has_method("set_raining"):
		dressing.call("set_raining", on)
	var npcs_node: Node = get_node_or_null("Npcs")
	if npcs_node != null:
		for npc: Node in npcs_node.get_children():
			if npc.has_method("set_raining"):
				npc.call("set_raining", on)


func demo_set_state(t: float, rain_on: bool = false) -> void:
	var night: bool = t >= (20.0 / 24.0) or t < (5.0 / 24.0)
	if _day_lighting != null and _day_lighting.has_method("apply_time_of_day"):
		_day_lighting.call("apply_time_of_day", t)
	if _npc_manager != null:
		_npc_manager.update_clock(t, night)
	_on_rain_changed(rain_on)
	if _weather != null:
		_weather.set_night(night)
		_weather.force_rain(rain_on, true)


func _play_hub_music() -> void:
	# Crossfades smoothly when the time-of-day band changes or when returning from an activity.
	var t: float = float(_game_state.call("get_time_of_day")) if _game_state != null else (0.9 if _is_night else 0.375)
	var ctx: StringName = MusicPlayer.hub_context_for_time(t)
	MusicPlayer.play_context(ctx, self)


func _open_store_choice() -> void:
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	KitTheme.apply(root)
	var dim := ColorRect.new()
	dim.color = Color(0.06, 0.04, 0.03, 0.55)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(center)
	var panel := PaperPage.new()
	panel.title = "Sari-Sari Store"
	center.add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 22)
	panel.add_child(box)

	var shop_btn := KitMenuButton.new()
	shop_btn.text = "Shop"
	shop_btn.tone = &"teal"
	shop_btn.custom_minimum_size = Vector2(400, 72)
	shop_btn.pressed.connect(func() -> void:
		if _active_overlay != root:
			return  # a second press in the same frame
		_active_overlay.queue_free()
		_active_overlay = null
		if _store_session == null:
			_hud.call("show_toast", "Store extension unavailable.", "", &"normal")
			_end_activity()
			return
		_open_store())
	box.add_child(shop_btn)

	var bunot_btn := KitMenuButton.new()
	bunot_btn.text = "Bunot-Bunot"
	bunot_btn.tone = &"orange"
	bunot_btn.custom_minimum_size = Vector2(400, 72)
	bunot_btn.pressed.connect(func() -> void:
		if _active_overlay != root:
			return
		_active_overlay.queue_free()
		_active_overlay = null
		_open_bunot())
	box.add_child(bunot_btn)

	var back_btn := KitMenuButton.new()
	back_btn.text = "Back"
	back_btn.tone = &"dark"
	back_btn.custom_minimum_size = Vector2(400, 72)
	back_btn.pressed.connect(_close_overlay)
	box.add_child(back_btn)

	_overlay_root.add_child(root)
	_active_overlay = root
	PanelAnim.pop_in(root)
	shop_btn.grab_focus.call_deferred()


func _open_store() -> void:
	var store_ui: Control = STORE_SCREEN_SCRIPT.new() as Control
	store_ui.set_meta(&"is_activity", true)
	store_ui.call("set_store_session", _store_session)
	store_ui.connect("closed", _close_overlay)
	store_ui.connect("purchased", func() -> void:
		if _game_state != null:
			SaveStore.save(_game_state))
	_overlay_root.add_child(store_ui)
	_active_overlay = store_ui
	MusicPlayer.play_context(&"store", self)


func _open_bunot() -> void:
	var bunot_ui: Control = BUNOT_SCREEN_SCENE.instantiate() as Control
	bunot_ui.set_meta(&"is_activity", true)
	if _game_state != null and bunot_ui.has_method("set_game_state"):
		bunot_ui.call("set_game_state", _game_state)
	bunot_ui.connect("progress_changed", func(_summary: Dictionary) -> void: _refresh_hud())
	bunot_ui.connect("closed", _close_overlay)
	_overlay_root.add_child(bunot_ui)
	_active_overlay = bunot_ui
	MusicPlayer.play_context(&"bunot", self)


func _open_patintero() -> void:
	var pat_ui: Control = PATINTERO_SCREEN_SCENE.instantiate() as Control
	pat_ui.set_meta(&"is_activity", true)
	if _game_state != null and pat_ui.has_method("set_game_state"):
		pat_ui.call("set_game_state", _game_state)
	pat_ui.connect("closed", _close_overlay)
	_overlay_root.add_child(pat_ui)
	_active_overlay = pat_ui


func _open_pogs_match() -> void:
	var match_ui: Control = POGS_MATCH_SCENE.instantiate() as Control
	if _game_state != null and match_ui.has_method("set_game_state"):
		match_ui.call("set_game_state", _game_state, 0)
	match_ui.connect("match_finished", func(summary: Dictionary) -> void:
		var nid: int = int(summary.get("newest_id", 0))
		if nid > 0:
			_last_unlocked_pog_id = nid
		_close_overlay())
	_overlay_root.add_child(match_ui)
	_active_overlay = match_ui


func _on_album_button_pressed() -> void:
	if _in_activity:
		return
	_begin_activity()
	_hud.call("clear_album_badge")
	var album_ui: Control = POGS_ALBUM_SCENE.instantiate() as Control
	if _game_state != null and album_ui.has_method("set_game_state"):
		album_ui.call("set_game_state", _game_state)
	if _last_unlocked_pog_id > 0 and album_ui.has_method("highlight_design"):
		album_ui.call("highlight_design", _last_unlocked_pog_id)
		_last_unlocked_pog_id = 0
	album_ui.connect("closed", _close_overlay)
	_overlay_root.add_child(album_ui)
	_active_overlay = album_ui


func _on_settings_button_pressed() -> void:
	if _in_activity:
		return
	_pause_menu.call("open_settings")


func _on_bag_button_pressed() -> void:
	if _in_activity:
		return
	_begin_activity()
	var bag_ui: Control = BAG_OVERLAY_SCENE.instantiate() as Control
	if _game_state != null and bag_ui.has_method("set_game_state"):
		bag_ui.call("set_game_state", _game_state)
	bag_ui.connect("closed", _close_overlay)
	_overlay_root.add_child(bag_ui)
	_active_overlay = bag_ui


func _on_map_button_pressed() -> void:
	if _in_activity:
		return
	_begin_activity()
	var map_ui: Control = MAP_OVERLAY_SCENE.instantiate() as Control
	if map_ui.has_method("set_from_hub"):
		map_ui.call("set_from_hub", $Spots, _player)
	map_ui.connect("closed", _close_overlay)
	_overlay_root.add_child(map_ui)
	_active_overlay = map_ui


func _on_pause_visibility_changed() -> void:
	if _pause_menu == null or _hud == null:
		return
	if _weather != null:
		_weather.set_blocked(_pause_menu.visible or _in_activity)
	if _pause_menu.visible:
		_hud.call("set_hud_visible", false)
	elif not _in_activity:
		_hud.call("set_hud_visible", true)


func _on_pause_leave_to_street() -> void:
	if _active_overlay == null:
		Engine.time_scale = 1.0
		_end_activity()
		_play_hub_music()
		return
	if _active_overlay.has_method("leave_immediately"):
		_active_overlay.call("leave_immediately")
	elif _active_overlay.has_method("close"):
		_active_overlay.call("close")
	else:
		_close_overlay()


func _close_overlay() -> void:
	if _active_overlay == null:
		return
	var was_match: bool = _active_overlay.has_signal("match_finished")
	var was_activity: bool = was_match or bool(_active_overlay.get_meta(&"is_activity", false))
	var match_slams: int = 0
	if was_match and _active_overlay.has_method("get_slam_count"):
		match_slams = int(_active_overlay.call("get_slam_count"))
	_active_overlay.queue_free()
	_active_overlay = null

	var added_minutes: int = 0
	var old_t: float = 0.0
	var new_t: float = 0.0
	if was_match and match_slams > 0 and _game_state != null:
		old_t = float(_game_state.call("get_time_of_day"))
		added_minutes = int(_game_state.call("minutes_for_hits", match_slams))
		_game_state.call("apply_activity_time", added_minutes)
		new_t = float(_game_state.call("get_time_of_day"))

	if was_activity and _game_state != null:
		SaveStore.save(_game_state)

	_play_hub_music()  # no-op unless the overlay changed the music
	_refresh_hud()
	if was_match:
		var fx: TransitionFx = ScreenFlow.new_fx(get_tree())
		await fx.play_out(&"flash")  # starts covered, then reveals the street
		fx.queue_free()
	_end_activity()

	if added_minutes > 0:
		if _day_lighting != null and _day_lighting.has_method("apply_time_of_day") and new_t > old_t:
			_time_tween = create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
			_time_tween.tween_method(func(val: float) -> void:
				_day_lighting.call("apply_time_of_day", val), old_t, new_t, 0.85)
		if _hud != null and _hud.has_method("show_clock_toast"):
			_hud.call("show_clock_toast", "+%d min" % added_minutes)
	if _game_state != null and not _ending_played and int(_game_state.call("get_album_count")) >= 30:
		_ending_played = true
		await _play_ending_scene()
	_check_curfew()


func _play_ending_scene() -> void:
	await _play_story(&"ending", Dialogue.ENDING, &"bgm_story_ending")
	_end_activity()


func _is_game_over() -> bool:
	return _game_state != null and bool(_game_state.call("is_game_over"))


## The deadline passed: the rival is hailed, then back to the title. The street never comes back.
func _play_champion_scene() -> void:
	var champion: StringName = StringName(_game_state.call("get_champion"))
	var lines: Array[String] = []
	for line: String in Dialogue.CHAMPION:
		lines.append(line.replace("%s", NamePool.rival_name(champion)))
	await _play_story(StringName("champion_" + champion), lines, &"bgm_story_intro")
	ScreenFlow.change_scene(get_tree(), TITLE_PATH)


## Plays a story scene over the street. It returns with the story still up for the champion, gone for the ending.
func _play_story(kind: StringName, lines: Array[String], music: StringName) -> void:
	_begin_activity()
	var fx: TransitionFx = ScreenFlow.new_fx(get_tree())
	await fx.play_in(&"fade")
	SoundBank.stop_music()
	var story: Control = STORY_SCENE.instantiate() as Control
	# arrays, because a lambda only gets its own copy of an int or a bool
	var line_at: Array[int] = [0]
	var done_flag: Array[bool] = [false]
	story.connect("sfx", func(id: StringName) -> void:
		if id != &"story_sting_ending" and id != &"story_sting_intro":
			SoundBank.play_sfx(id, self))
	story.connect("caption_finished", func() -> void: story.call("advance_hint", true))
	story.connect("advance_pressed", func() -> void:
		line_at[0] += 1
		if line_at[0] < lines.size():
			story.call("show_caption", lines[line_at[0]], Dialogue.SPEAKER_ME)
		else:
			done_flag[0] = true)
	story.connect("skip_pressed", func() -> void: done_flag[0] = true)
	_overlay_root.add_child(story)
	story.mouse_filter = Control.MOUSE_FILTER_IGNORE
	story.call("show_scene", kind)
	await get_tree().process_frame
	await get_tree().process_frame
	SoundBank.play_music(music, self)
	await fx.play_out(&"fade")
	fx.queue_free()
	story.call("show_caption", lines[0], Dialogue.SPEAKER_ME)
	while not done_flag[0]:
		await get_tree().process_frame
	if kind != &"ending":
		return
	var out_fx: TransitionFx = ScreenFlow.new_fx(get_tree())
	await out_fx.play_in(&"fade")
	story.queue_free()
	_play_hub_music()
	await out_fx.play_out(&"fade")
	out_fx.queue_free()


func _check_curfew() -> void:
	if _in_activity or _active_overlay != null or _game_state == null:
		return
	if not bool(_game_state.call("consume_curfew_reached")):
		return
	_stand_up()  # the mom scene needs a standing player
	_begin_activity()
	var bahay_spot: Node3D = $Spots.get_node_or_null("Bahay") as Node3D
	var bahay_pos: Vector3 = bahay_spot.global_position if bahay_spot != null else Vector3(-13.0, 0.0, -2.0)
	var scene := MomScene.new()
	add_child(scene)
	await scene.play(self, _player, bahay_pos, _game_state, _day_lighting)
	scene.queue_free()
	if _is_game_over():
		_play_champion_scene()
		return
	_end_activity()


func _refresh_hud() -> void:
	if _game_state == null:
		return
	var s: Dictionary = _game_state.call("get_hud_summary")
	_hud.call("update_summary", s)
	var night: bool = bool(s.get("is_night", false))
	if _npc_manager != null:
		_npc_manager.update_clock(float(s.get("time_of_day", 0.0)), night)
		_npc_manager.update_availability(_game_state)
	var shed_avail: bool = bool(_game_state.call("is_npc_available", "shed"))
	var npcs_node: Node = get_node_or_null("Npcs")
	if npcs_node != null:
		for npc: Node in npcs_node.get_children():
			if npc.has_method("set_available"):
				npc.call("set_available", shed_avail)
	if night != _is_night:
		if night:
			SoundBank.play_sfx(&"night_fall", self)
		_apply_soundscape(night)
	if _weather != null:
		_weather.apply_schedule(
			bool(s.get("is_raining", false)),
			float(s.get("rain_amount", 0.0)),
			float(s.get("overcast_amount", 0.0)))
	if _current_spot != null and not _in_activity:
		_update_interact_prompt()


func _update_interact_prompt() -> void:
	if _hud == null or _current_spot == null or _in_activity or _hangout != null:
		return
	if not _spot_open(_current_spot.spot_id):
		_hud.call("hide_interact_prompt")
		return
	var cam: Camera3D = get_viewport().get_camera_3d()
	if cam == null:
		return
	var world_pos: Vector3 = _current_spot.global_position + Vector3(0.0, 1.85, 0.0)
	if cam.is_position_behind(world_pos):
		_hud.call("hide_interact_prompt")
		return
	_hud.call("show_interact_prompt", cam.unproject_position(world_pos), _current_spot.title)


func _on_spot_entered(spot: Spot) -> void:
	_current_spot = spot
	_update_interact_prompt()
	if not _spot_open(spot.spot_id):
		_hud.call("show_toast", String(_game_state.call("get_closed_hint", String(spot.spot_id))), "", &"normal")
	SoundBank.play_sfx(&"ui_open", self).volume_db = -10.0


func _on_spot_left(spot: Spot) -> void:
	if _current_spot == spot:
		_current_spot = null
		_hud.call("hide_interact_prompt")
