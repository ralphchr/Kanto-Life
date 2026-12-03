class_name KitToast
extends Control
## Toast host: full-rect, mouse-transparent. push("Panalo! +P20", "coin") slides a toast in from the right,
## stacks it under older ones, auto-dismisses. Tones: &"normal", &"good", &"bad".

signal sfx(id: StringName)

const SLOT: float = 64.0
const MARGIN: float = 20.0

var _toasts: Array[Control] = []


func _ready() -> void:
	KitTheme.apply(self)
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	process_mode = Node.PROCESS_MODE_ALWAYS


func push(text: String, icon_name: String = "", seconds: float = 2.6, tone: StringName = &"normal") -> void:
	var t: PanelContainer = PanelContainer.new()
	t.theme_type_variation = &"Toast"
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	if icon_name != "":
		row.add_child(PixelIcons.rect(icon_name, 3))
	var l: Label = Label.new()
	l.text = text
	l.theme_type_variation = &"OnDark"
	if tone == &"good":
		l.add_theme_color_override("font_color", Color("9be3a9"))
	elif tone == &"bad":
		l.add_theme_color_override("font_color", Color("ff9f8f"))
	row.add_child(l)
	t.add_child(row)
	t.modulate.a = 0.0
	add_child(t)
	_toasts.append(t)
	sfx.emit(&"ui_error" if tone == &"bad" else &"ui_toast")
	await get_tree().process_frame
	t.position = Vector2(size.x + 10.0, MARGIN + (_toasts.size() - 1) * SLOT)
	t.modulate.a = 1.0
	_layout()
	var tw: Tween = create_tween()
	tw.tween_interval(seconds)
	tw.tween_property(t, "position:x", size.x + 20.0, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	tw.tween_callback(func() -> void:
		_toasts.erase(t)
		t.queue_free()
		_layout())


func _layout() -> void:
	for i: int in range(_toasts.size()):
		var t: Control = _toasts[i]
		var target: Vector2 = Vector2(size.x - t.size.x - MARGIN, MARGIN + i * SLOT)
		create_tween().tween_property(t, "position", target, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
