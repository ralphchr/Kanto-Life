class_name KitDialog
extends Control
## Modal dialog: dim backdrop, banner title, text, one or two buttons. Esc = cancel.
## open_dialog("Bili na?", "P10 para sa 3 pogs.", "Bili", "Huwag")   (cancel_text "" = single button)
## Signals: confirmed, cancelled, closed. Add it to a full-rect parent (e.g. a CanvasLayer's Control).

signal confirmed
signal cancelled
signal closed
signal sfx(id: StringName)

var _title: Label
var _body: Label
var _ok: Button
var _cancel: Button
var _panel: PanelContainer
var _dim: ColorRect


func _ready() -> void:
	KitTheme.apply(self)
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	process_mode = Node.PROCESS_MODE_ALWAYS
	_dim = ColorRect.new()
	_dim.color = Color(0.05, 0.03, 0.02, 0.65)
	_dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_dim)
	var center: CenterContainer = CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	_panel = PanelContainer.new()
	_panel.theme_type_variation = &"Dialog"
	_panel.custom_minimum_size = Vector2(480, 0)
	center.add_child(_panel)
	var box: VBoxContainer = VBoxContainer.new()
	box.add_theme_constant_override("separation", 14)
	_panel.add_child(box)
	var banner: PanelContainer = PanelContainer.new()
	banner.theme_type_variation = &"Banner"
	_title = Label.new()
	_title.theme_type_variation = &"OnBar"
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	banner.add_child(_title)
	box.add_child(banner)
	_body = Label.new()
	_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_body.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_body.custom_minimum_size = Vector2(420, 0)
	box.add_child(_body)
	var row: HBoxContainer = HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 16)
	box.add_child(row)
	_cancel = Button.new()
	_cancel.custom_minimum_size = Vector2(170, 52)
	_cancel.theme_type_variation = &"BigDark"
	_cancel.pressed.connect(func() -> void: _finish(false))
	row.add_child(_cancel)
	_ok = Button.new()
	_ok.custom_minimum_size = Vector2(170, 52)
	_ok.theme_type_variation = &"BigTeal"
	_ok.pressed.connect(func() -> void: _finish(true))
	row.add_child(_ok)
	hide()


func open_dialog(title: String, text: String, ok_text: String = "OK", cancel_text: String = "") -> void:
	_title.text = title
	_body.text = text
	_ok.text = ok_text
	_cancel.text = cancel_text
	_cancel.visible = cancel_text != ""
	show()
	sfx.emit(&"ui_open")
	_dim.modulate.a = 0.0
	_panel.modulate.a = 0.0
	await get_tree().process_frame
	_panel.pivot_offset = _panel.size * 0.5
	_panel.scale = Vector2(0.86, 0.86)
	var tw: Tween = create_tween().set_parallel(true)
	tw.tween_property(_dim, "modulate:a", 1.0, 0.15)
	tw.tween_property(_panel, "modulate:a", 1.0, 0.12)
	tw.tween_property(_panel, "scale", Vector2.ONE, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_ok.grab_focus()


func _finish(ok: bool) -> void:
	sfx.emit(&"ui_confirm" if ok else &"ui_cancel")
	sfx.emit(&"ui_close")
	hide()
	if ok:
		confirmed.emit()
	else:
		cancelled.emit()
	closed.emit()


func _unhandled_input(event: InputEvent) -> void:
	if visible and event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_finish(false)
