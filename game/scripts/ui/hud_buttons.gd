class_name HudButtons
extends HBoxContainer
## Bottom-left sticker hotbar: Album (J), Bag (I), Map (M), Settings (Esc).

signal album_pressed
signal settings_pressed
signal bag_pressed
signal map_pressed

const GAP: int = 14
const ASSET_DIR := "res://assets/ui/hud/"

var _buttons: Dictionary = {}
var _album_badge: TextureRect = null


func _init() -> void:
	add_theme_constant_override("separation", GAP)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _ready() -> void:
	var album_btn: TextureButton = _add_btn(&"album", "hotbar_album.png", -4.0, func() -> void:
		set_album_badge(false)
		album_pressed.emit())
	_album_badge = TextureRect.new()
	_album_badge.texture = load(ASSET_DIR + "hotbar_badge_new.png") as Texture2D
	_album_badge.stretch_mode = TextureRect.STRETCH_KEEP
	_album_badge.position = Vector2(-6.0, -8.0)
	_album_badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_album_badge.visible = false
	album_btn.add_child(_album_badge)

	_add_btn(&"bag", "hotbar_bag.png", 3.0, func() -> void:
		bag_pressed.emit())
	_add_btn(&"map", "hotbar_map.png", -2.0, func() -> void:
		map_pressed.emit())
	_add_btn(&"settings", "hotbar_settings.png", 3.0, func() -> void:
		settings_pressed.emit())


func set_album_badge(on: bool) -> void:
	if _album_badge != null:
		_album_badge.visible = on


func get_button(id: StringName) -> BaseButton:
	return _buttons.get(id) as BaseButton


func _add_btn(id: StringName, png_name: String, tilt_deg: float, on_press: Callable) -> TextureButton:
	var tex: Texture2D = load(ASSET_DIR + png_name) as Texture2D
	var btn: TextureButton = TextureButton.new()
	btn.name = String(id).capitalize() + "Btn"
	btn.texture_normal = tex
	btn.stretch_mode = TextureButton.STRETCH_KEEP
	btn.ignore_texture_size = false
	if tex != null:
		btn.custom_minimum_size = tex.get_size()
		btn.size = tex.get_size()
	btn.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	btn.pivot_offset = btn.size * 0.5
	btn.rotation_degrees = tilt_deg
	btn.focus_mode = Control.FOCUS_NONE
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	btn.resized.connect(func() -> void:
		btn.pivot_offset = btn.size * 0.5)
	btn.mouse_entered.connect(func() -> void:
		SoundBank.play_sfx(&"ui_hover", self)
		btn.scale = Vector2(1.06, 1.06))
	btn.mouse_exited.connect(func() -> void:
		btn.scale = Vector2.ONE)
	btn.button_down.connect(func() -> void:
		btn.scale = Vector2(0.95, 0.95))
	btn.button_up.connect(func() -> void:
		btn.scale = Vector2(1.06, 1.06) if btn.is_hovered() else Vector2.ONE)
	btn.pressed.connect(func() -> void:
		SoundBank.play_sfx(&"ui_click", self)
		on_press.call())
	add_child(btn)
	_buttons[id] = btn
	return btn
