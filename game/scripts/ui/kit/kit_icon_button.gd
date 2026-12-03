class_name KitIconButton
extends Button
## Square button with a PixelIcons icon (pause, back, close, sound...). Tooltip optional.

signal sfx(id: StringName)

@export var icon_name: String = "right":
	set(v):
		icon_name = v
		icon = PixelIcons.icon(v, 3)


func _init() -> void:
	theme_type_variation = &"IconButton"
	custom_minimum_size = Vector2(56, 56)
	icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	expand_icon = false
	icon = PixelIcons.icon(icon_name, 3)


func _ready() -> void:
	mouse_entered.connect(func() -> void: sfx.emit(&"ui_hover"))
	pressed.connect(func() -> void: sfx.emit(&"ui_click"))
