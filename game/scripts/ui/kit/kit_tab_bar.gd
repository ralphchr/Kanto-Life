class_name KitTabBar
extends HBoxContainer
## Row of toggle tabs. set_tabs(["Bag", "Album"]); signal tab_changed(index).

signal tab_changed(index: int)
signal sfx(id: StringName)

var current: int = 0
var _buttons: Array[Button] = []


func set_tabs(names: PackedStringArray, selected: int = 0) -> void:
	for b: Button in _buttons:
		b.queue_free()
	_buttons.clear()
	add_theme_constant_override("separation", 4)
	var group: ButtonGroup = ButtonGroup.new()
	for i: int in range(names.size()):
		var b: Button = Button.new()
		b.theme_type_variation = &"Tab"
		b.text = names[i]
		b.toggle_mode = true
		b.button_group = group
		b.custom_minimum_size = Vector2(120, 48)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.toggled.connect(func(on: bool) -> void:
			if on:
				current = i
				sfx.emit(&"ui_click")
				tab_changed.emit(i))
		add_child(b)
		_buttons.append(b)
	select(selected)


func select(index: int) -> void:
	if index >= 0 and index < _buttons.size():
		_buttons[index].button_pressed = true
