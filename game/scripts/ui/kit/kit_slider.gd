class_name KitSlider
extends HSlider
## Pixel slider (theme variation KitSlider: inset groove, teal fill, orange handle). `sfx` ticks while dragging
## (at most every 0.08 s, so dragging does not machine-gun). The arrow keys move it by one step.

signal sfx(id: StringName)

var _last_tick: int = 0


func _init() -> void:
	theme_type_variation = &"KitSlider"
	custom_minimum_size = Vector2(240, 36)
	step = 0.05
	max_value = 1.0
	value = 0.5
	focus_mode = Control.FOCUS_ALL
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND


func _ready() -> void:
	value_changed.connect(func(_v: float) -> void:
		var now: int = Time.get_ticks_msec()
		if now - _last_tick >= 80:
			_last_tick = now
			sfx.emit(&"ui_hover"))
