extends Control
## Main scene: title screen -> intro story -> hub. The title and story views stay view-only.
## Continue is enabled when user://save.json exists (SaveStore); the hub loads it.

const ScreenFlow = preload("res://scripts/flow/screen_flow.gd")
const TITLE_SCENE: PackedScene = preload("res://scenes/title/title.tscn")
const STORY_SCENE: PackedScene = preload("res://scenes/story/story_scene.tscn")
const HUB_PATH: String = "res://scenes/hub/hub.tscn"
const SPEAKER: String = Dialogue.SPEAKER_ME
const LINES: Array[String] = Dialogue.INTRO

var _title: Control = null
var _story: Control = null
var _quit_dialog: KitDialog
var _new_game_dialog: KitDialog
var _line: int = 0
var _starting: bool = false
var _leaving: bool = false
var _cancelled: bool = false


func _ready() -> void:
	UiSettings.load_and_apply()  # saved volumes apply before the first sound
	print("Window size: ", get_window().size)
	_title = TITLE_SCENE.instantiate() as Control
	_title.connect("sfx", _on_title_sfx)
	_title.connect("start_pressed", _on_start_pressed)
	_title.connect("continue_pressed", _on_continue_pressed)
	add_child(_title)
	_quit_dialog = KitDialog.new()  # added after the title so it draws on top
	_quit_dialog.sfx.connect(func(id: StringName) -> void: SoundBank.play_sfx(id, self))
	_quit_dialog.confirmed.connect(func() -> void: get_tree().quit())
	add_child(_quit_dialog)
	_new_game_dialog = KitDialog.new()
	_new_game_dialog.sfx.connect(func(id: StringName) -> void: SoundBank.play_sfx(id, self))
	_new_game_dialog.confirmed.connect(_start_new_game)
	add_child(_new_game_dialog)
	_title.connect("quit_pressed", func() -> void:
		_quit_dialog.open_dialog("Quit to desktop?", "Close the game?", "Quit", "Back"))
	_title.call("set_can_continue", SaveStore.exists())
	SoundBank.crossfade_music(&"bgm_title", self, 1.2)
	if get_tree().root.has_meta(&"boot_cover"):
		_fade_out_boot_cover()


## The boot screen leaves its loading picture on the root while this scene is built.
func _fade_out_boot_cover() -> void:
	var cover: CanvasLayer = get_tree().root.get_meta(&"boot_cover") as CanvasLayer
	get_tree().root.remove_meta(&"boot_cover")
	await get_tree().process_frame
	await get_tree().process_frame  # building this scene stalls a frame; do not let the fade skip over it
	var tw: Tween = cover.create_tween()
	tw.tween_property(cover.get_child(0), "modulate:a", 0.0, 0.3)
	tw.tween_callback(cover.queue_free)


## One sound per press: buttons confirm, closing a panel cancels (the Back button reports both).
func _on_title_sfx(id: StringName) -> void:
	match id:
		&"ui_hover":
			SoundBank.play_sfx(id, self)
		&"ui_close":
			_cancelled = true
			set_deferred("_cancelled", false)
			SoundBank.play_sfx(&"ui_cancel", self)
		&"ui_click":
			if not _cancelled:
				SoundBank.play_sfx(&"ui_confirm", self)


## There is one save slot, so a new game over an existing save is confirmed first.
func _on_start_pressed() -> void:
	if _starting:
		return
	if SaveStore.exists():
		_new_game_dialog.open_dialog("Start a new game?", "Your saved game will be replaced at the next save.", "New game", "Back")
	else:
		_start_new_game()


func _start_new_game() -> void:
	if _starting:
		return
	_starting = true
	SaveStore.pending_load = false
	var fx: TransitionFx = ScreenFlow.new_fx(get_tree())
	await fx.play_in(&"fade")
	_title.queue_free()
	SoundBank.stop_music()
	_story = STORY_SCENE.instantiate() as Control
	_story.connect("sfx", _on_story_sfx)
	_story.connect("caption_finished", func() -> void: _story.call("advance_hint", true))
	_story.connect("advance_pressed", _on_advance_pressed)
	_story.connect("skip_pressed", _go_to_hub)
	add_child(_story)
	_story.mouse_filter = Control.MOUSE_FILTER_IGNORE  # otherwise it eats the click before it can advance
	_story.call("show_scene", &"intro")  # paints the art (about 1 s) while the screen is covered
	await get_tree().process_frame
	await get_tree().process_frame
	SoundBank.play_music(&"bgm_story_intro", self)
	await fx.play_out(&"fade")
	fx.queue_free()
	_story.call("show_caption", LINES[0], SPEAKER)


func _on_continue_pressed() -> void:
	if _starting:
		return
	_starting = true
	SaveStore.pending_load = true
	SoundBank.stop_music()
	ScreenFlow.change_scene(get_tree(), HUB_PATH)


## The intro music is already the stinger, so the view's own sting would double it.
func _on_story_sfx(id: StringName) -> void:
	if id != &"story_sting_intro":
		SoundBank.play_sfx(id, self)


func _on_advance_pressed() -> void:
	_line += 1
	if _line < LINES.size():
		_story.call("show_caption", LINES[_line], SPEAKER)
	else:
		_go_to_hub()


func _go_to_hub() -> void:
	if _leaving:
		return
	_leaving = true
	ScreenFlow.change_scene(get_tree(), HUB_PATH)
