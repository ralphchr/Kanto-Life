class_name KitListRow
extends Button
## One row of a scroll list: icon, title (+ small subtitle), right-aligned value. Toggle it for "selected".
## setup("pog", "Pikachu Pog", "Common", "x3")

signal sfx(id: StringName)


func _init() -> void:
	theme_type_variation = &"Row"
	toggle_mode = true
	custom_minimum_size = Vector2(300, 56)
	focus_mode = Control.FOCUS_ALL


func setup(icon_name: String, title: String, subtitle: String = "", value: String = "") -> KitListRow:
	var row: HBoxContainer = HBoxContainer.new()
	row.set_anchors_preset(Control.PRESET_FULL_RECT)
	row.offset_left = 12
	row.offset_right = -12
	row.add_theme_constant_override("separation", 10)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if icon_name != "":
		var r: TextureRect = TextureRect.new()
		r.texture = PixelIcons.icon_24(icon_name)
		r.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		r.stretch_mode = TextureRect.STRETCH_KEEP
		r.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		r.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(r)
	var col: VBoxContainer = VBoxContainer.new()
	col.add_theme_constant_override("separation", -4)
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var t: Label = Label.new()
	t.text = title
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(t)
	if subtitle != "":
		var s: Label = Label.new()
		s.text = subtitle
		s.theme_type_variation = &"Hint"
		s.add_theme_font_size_override("font_size", 20)
		s.mouse_filter = Control.MOUSE_FILTER_IGNORE
		col.add_child(s)
	row.add_child(col)
	if value != "":
		var v: Label = Label.new()
		v.text = value
		v.theme_type_variation = &"Heading"
		v.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(v)
	add_child(row)
	return self


func _ready() -> void:
	mouse_entered.connect(func() -> void: sfx.emit(&"ui_hover"))
	pressed.connect(func() -> void: sfx.emit(&"ui_click"))
