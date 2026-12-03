class_name KitSlider
extends HSlider
## Pixel slider (theme variation KitSlider: inset groove, teal fill, orange handle). `sfx` ticks while dragging.

signal sfx(id: StringName)


func _init() -> void:
	theme_type_variation = &"KitSlider"
	custom_minimum_size = Vector2(240, 36)
	step = 0.05
	max_value = 1.0
	value = 0.5
	focus_mode = Control.FOCUS_ALL


func _ready() -> void:
	value_changed.connect(func(_v: float) -> void: sfx.emit(&"ui_hover"))
