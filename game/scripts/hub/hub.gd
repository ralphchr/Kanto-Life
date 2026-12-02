extends Node3D
## Grey-box kanto street extended with GameState, lighting, Pogs & Album overlays.

signal activity_requested(spot_id: StringName)

const POGS_MATCH_SCENE: PackedScene = preload("res://scenes/pogs/pogs_match.tscn")
const POGS_ALBUM_SCENE: PackedScene = preload("res://scenes/pogs/pogs_album.tscn")

@onready var _player: HubPlayer = $Player
@onready var _camera: Camera3D = $Camera3D
@onready var _prompt: Label = $UI/Prompt
@onready var _day_lighting: Node = $DayLighting
@onready var _hud_label: Label = %HudLabel
@onready var _flash_rect: ColorRect = %FlashRect
@onready var _splash_label: Label = %SplashLabel
@onready var _overlay_root: Control = %OverlayRoot

var _current_spot: Spot = null
var _game_state: Object = null
var _in_activity: bool = false
var _active_overlay: Control = null


func _ready() -> void:
	if ClassDB.class_exists(&"KantoGameState"):
		_game_state = ClassDB.instantiate(&"KantoGameState")
	for node: Node in $Spots.get_children():
		var spot := node as Spot
		spot.player_entered.connect(_on_spot_entered)
		spot.player_left.connect(_on_spot_left)
	_prompt.hide()
	_flash_rect.hide()
	_splash_label.hide()
	_apply_ground_textures()
	_refresh_hud()


func _apply_ground_textures() -> void:
	var ground: MeshInstance3D = get_node_or_null("Ground") as MeshInstance3D
	if ground != null:
		ground.set_surface_override_material(0, PixelTextures.make_material(PixelTextures.grass(), Vector3(22.0, 10.0, 1.0)))
	var road: MeshInstance3D = get_node_or_null("Road") as MeshInstance3D
	if road != null:
		road.set_surface_override_material(0, PixelTextures.make_material(PixelTextures.road(), Vector3(22.0, 4.0, 1.0)))


func _process(delta: float) -> void:
	# Fixed angle and zoom: the camera only slides along the street.
	_camera.position.x = lerpf(_camera.position.x, _player.position.x, 1.0 - exp(-8.0 * delta))
	if _in_activity or _game_state == null:
		return
	_game_state.call("advance_time", delta)
	var t: float = float(_game_state.call("get_time_of_day"))
	if _day_lighting != null and _day_lighting.has_method("apply_time_of_day"):
		_day_lighting.call("apply_time_of_day", t)
	_refresh_hud()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel") and _active_overlay != null:
		_close_overlay()
		get_viewport().set_input_as_handled()
		return
	if not _in_activity and event.is_action_pressed("interact") and _current_spot != null:
		print("Enter spot: %s" % _current_spot.spot_id)
		activity_requested.emit(_current_spot.spot_id)
		_handle_spot(_current_spot.spot_id)


func _handle_spot(spot_id: StringName) -> void:
	if spot_id == &"bahay":
		if _game_state != null:
			_game_state.call("sleep_to_dawn")
			_day_lighting.call("apply_time_of_day", 0.0)
			_refresh_hud()
		_prompt.text = "Good morning! Bagong araw sa kanto."
		_prompt.show()
		return

	if _game_state != null and bool(_game_state.call("is_night")):
		_prompt.text = "Gabi na! Uwi na sa Bahay para matulog."
		_prompt.show()
		return

	if spot_id == &"shed":
		await _play_pokemon_transition("Hinamon ka ni Buboy!")
		_open_pogs_match()


func _play_pokemon_transition(splash_text: String) -> void:
	_in_activity = true
	_player.set_physics_process(false)
	_prompt.hide()
	_flash_rect.show()
	_flash_rect.modulate.a = 0.0
	var tween: Tween = create_tween()
	for _i: int in range(2):
		tween.tween_property(_flash_rect, "modulate:a", 0.85, 0.08)
		tween.tween_property(_flash_rect, "modulate:a", 0.0, 0.08)
	await tween.finished
	_flash_rect.modulate.a = 0.92
	_splash_label.text = splash_text
	_splash_label.show()
	await get_tree().create_timer(0.85).timeout
	_splash_label.hide()
	_flash_rect.hide()


func _open_pogs_match() -> void:
	var match_ui: Control = POGS_MATCH_SCENE.instantiate() as Control
	if _game_state != null and match_ui.has_method("set_game_state"):
		match_ui.call("set_game_state", _game_state, 0)
	match_ui.connect("match_finished", func(_summary: Dictionary) -> void: _close_overlay())
	_overlay_root.add_child(match_ui)
	_active_overlay = match_ui


func _on_album_button_pressed() -> void:
	if _in_activity:
		return
	_in_activity = true
	_player.set_physics_process(false)
	var album_ui: Control = POGS_ALBUM_SCENE.instantiate() as Control
	if _game_state != null and album_ui.has_method("set_game_state"):
		album_ui.call("set_game_state", _game_state)
	album_ui.connect("closed", _close_overlay)
	_overlay_root.add_child(album_ui)
	_active_overlay = album_ui


func _close_overlay() -> void:
	if _active_overlay != null:
		_active_overlay.queue_free()
		_active_overlay = null
	_in_activity = false
	_player.set_physics_process(true)
	_refresh_hud()


func _refresh_hud() -> void:
	if _game_state == null:
		return
	var s: Dictionary = _game_state.call("get_hud_summary")
	var phase: String = "Night" if bool(s.get("is_night", false)) else (
		"Sunset" if float(s.get("time_of_day", 0.0)) >= 0.55 else "Afternoon"
	)
	_hud_label.text = "Day %d (%s) | P%d | Pogs: %d | Album: %d/30" % [
		int(s.get("day", 1)),
		phase,
		int(s.get("pesos", 50)),
		int(s.get("bag_count", 0)),
		int(s.get("album_count", 0)),
	]


func _on_spot_entered(spot: Spot) -> void:
	_current_spot = spot
	_prompt.text = "[E]  %s" % spot.title
	_prompt.show()


func _on_spot_left(spot: Spot) -> void:
	if _current_spot == spot:
		_current_spot = null
		_prompt.hide()
