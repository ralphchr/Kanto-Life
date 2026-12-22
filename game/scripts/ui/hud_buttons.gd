class_name HudButtons
extends HBoxContainer
## Bottom-left sticker hotbar at 1920x1080: Album (J), Bag (I), Map (M), Settings (Esc).

signal album_pressed
signal settings_pressed
signal bag_pressed
signal map_pressed

const GAP: int = 21
const ASSET_DIR := "res://ui/kanto_ui_1080p/hud/"

var _buttons: Dictionary = {}
var _album_badge: TextureRect = null


func _init() -> void:
	add_theme_constant_override("separation", GAP)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _ready() -> void:
	var album_btn: TextureButton = _add_btn(&"album", "hotbar_album.png", func() -> void:
		set_album_badge(false)
		album_pressed.emit())
	_album_badge = TextureRect.new()
	_album_badge.texture = load(ASSET_DIR + "hotbar_badge_new.png") as Texture2D
	_album_badge.stretch_mode = TextureRect.STRETCH_KEEP
	_album_badge.position = Vector2(-9.0, -12.0)
	_album_badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_album_badge.visible = false
	album_btn.add_child(_album_badge)

	_add_btn(&"bag", "hotbar_bag.png", func() -> void:
		bag_pressed.emit())
	_add_btn(&"map", "hotbar_map.png", func() -> void:
		map_pressed.emit())
	_add_btn(&"settings", "hotbar_settings.png", func() -> void:
		settings_pressed.emit())


func set_album_badge(on: bool) -> void:
	if _album_badge != null:
		_album_badge.visible = on


func get_button(id: StringName) -> BaseButton:
	return _buttons.get(id) as BaseButton


## One scale tween per button: a new one replaces the running one, so quick hover/click changes never fight.
func _scale_to(btn: Control, target: float, time: float, trans: Tween.TransitionType) -> void:
	if btn.has_meta(&"scale_tween"):
		(btn.get_meta(&"scale_tween") as Tween).kill()
	if PanelAnim.reduced_motion():
		btn.scale = Vector2.ONE
		return
	var tw: Tween = btn.create_tween()
	tw.tween_property(btn, "scale", Vector2(target, target), time).set_trans(trans).set_ease(Tween.EASE_OUT)
	btn.set_meta(&"scale_tween", tw)


func _add_btn(id: StringName, png_name: String, on_press: Callable) -> TextureButton:
	var tex: Texture2D = load(ASSET_DIR + png_name) as Texture2D
	var btn: TextureButton = TextureButton.new()
	btn.name = String(id).capitalize() + "Btn"
	btn.texture_normal = tex
	btn.stretch_mode = TextureButton.STRETCH_KEEP
	btn.ignore_texture_size = false
	if tex != null:
		btn.custom_minimum_size = tex.get_size()
		btn.size = tex.get_size()
	btn.pivot_offset = btn.size * 0.5
	btn.focus_mode = Control.FOCUS_NONE
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	btn.resized.connect(func() -> void:
		btn.pivot_offset = btn.size * 0.5)
	btn.mouse_entered.connect(func() -> void:
		SoundBank.play_sfx(&"ui_hover", self)
		_scale_to(btn, 1.1, 0.1, Tween.TRANS_QUAD))
	btn.mouse_exited.connect(func() -> void:
		_scale_to(btn, 1.0, 0.12, Tween.TRANS_QUAD))
	btn.button_down.connect(func() -> void:
		_scale_to(btn, 0.88, 0.06, Tween.TRANS_QUAD))
	btn.button_up.connect(func() -> void:
		# springs past the hover size and settles
		_scale_to(btn, 1.1 if btn.is_hovered() else 1.0, 0.2, Tween.TRANS_BACK))
	btn.pressed.connect(func() -> void:
		SoundBank.play_sfx(&"ui_click", self)
		on_press.call())
	add_child(btn)
	_buttons[id] = btn
	return btn
