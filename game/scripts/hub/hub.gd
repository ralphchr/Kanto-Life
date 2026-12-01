extends Node3D
## Main Kanto street hub: connects 5 spots, HUD, clock/lighting, Pogs & Album overlays.

const POGS_MATCH_SCENE: PackedScene = preload("res://scenes/pogs/pogs_match.tscn")
const POGS_ALBUM_SCENE: PackedScene = preload("res://scenes/pogs/pogs_album.tscn")

var _game_state: Object = null
var _in_activity: bool = false
var _active_overlay: Control = null

@onready var _player: CharacterBody3D = $Player
@onready var _day_lighting: Node = $DayLighting
@onready var _hud_label: Label = %HudLabel
@onready var _toast_label: Label = %ToastLabel
@onready var _flash_rect: ColorRect = %FlashRect
@onready var _splash_label: Label = %SplashLabel
@onready var _overlay_root: Control = %OverlayRoot


func _ready() -> void:
	if ClassDB.class_exists(&"KantoGameState"):
		_game_state = ClassDB.instantiate(&"KantoGameState")

	for child: Node in $Spots.get_children():
		if child.has_signal("activity_requested"):
			child.connect("activity_requested", _on_activity_requested)

	_toast_label.visible = false
	_flash_rect.visible = false
	_splash_label.visible = false
	_refresh_hud()


func _process(delta: float) -> void:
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


func _on_activity_requested(spot_id: String) -> void:
	if _in_activity:
		return

	if spot_id == "bahay":
		if _game_state != null:
			_game_state.call("sleep_to_dawn")
			_refresh_hud()
		_show_toast("Good morning! Bagong araw sa kanto.")
		return

	if _game_state != null and bool(_game_state.call("is_night")):
		_show_toast("Gabi na! Uwi na muna sa Bahay para matulog.")
		return

	if spot_id == "waiting_shed":
		await _play_pokemon_transition("Hinamon ka ni Buboy!")
		_open_pogs_match()
	elif spot_id == "tambayan":
		_show_toast("Tambay muna sa kanto...")
	elif spot_id == "sari_sari":
		_show_toast("Sari-Sari Store & Bunot-Bunot (Member D)")
	elif spot_id == "patintero":
		_show_toast("Patintero Court (Member C)")


func _play_pokemon_transition(splash_text: String) -> void:
	_in_activity = true
	_player.can_move = false
	_flash_rect.visible = true
	_flash_rect.modulate.a = 0.0
	var tween: Tween = create_tween()
	for _i: int in range(2):
		tween.tween_property(_flash_rect, "modulate:a", 0.85, 0.08)
		tween.tween_property(_flash_rect, "modulate:a", 0.0, 0.08)
	await tween.finished
	_flash_rect.modulate.a = 0.92
	_splash_label.text = splash_text
	_splash_label.visible = true
	await get_tree().create_timer(0.85).timeout
	_splash_label.visible = false
	_flash_rect.visible = false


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
	_player.can_move = false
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
	_player.can_move = true
	_refresh_hud()


func _refresh_hud() -> void:
	if _game_state == null:
		_hud_label.text = "P50 | Pogs: 10 | Album: 6/30 (GDExtension not built)"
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


func _show_toast(msg: String) -> void:
	_toast_label.text = msg
	_toast_label.visible = true
	await get_tree().create_timer(2.0).timeout
	_toast_label.visible = false
