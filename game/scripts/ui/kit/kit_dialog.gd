class_name KitDialog
extends Control
## Modal dialog: dim backdrop, banner title, text, one or two buttons. Esc = cancel.
## open_dialog("Bili na?", "P10 para sa 3 pogs.", "Bili", "Huwag")   (cancel_text "" = single button)
## Signals: confirmed, cancelled, closed. Add it to a full-rect parent (e.g. a CanvasLayer's Control).

signal confirmed
signal cancelled
signal closed
signal sfx(id: StringName)

var _page: PaperPage
var _body: Label
var _ok: Button
var _cancel: Button
var _panel: PanelContainer
var _dim: ColorRect
var _focus_before: Control = null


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
	_page = PaperPage.new()
	_panel = _page
	_panel.custom_minimum_size = Vector2(600, 0)
	center.add_child(_panel)
	var box: VBoxContainer = VBoxContainer.new()
	box.add_theme_constant_override("separation", 26)
	_panel.add_child(box)
	_body = Label.new()
	_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_body.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_body.custom_minimum_size = Vector2(480, 0)
	_body.add_theme_font_size_override("font_size", 30)
	box.add_child(_body)
	var row: HBoxContainer = HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 24)
	box.add_child(row)
	_cancel = Button.new()
	_cancel.custom_minimum_size = Vector2(200, 72)
	_cancel.theme_type_variation = &"BigDark"
	_cancel.pressed.connect(func() -> void: _finish(false))
	row.add_child(_cancel)
	_ok = Button.new()
	_ok.custom_minimum_size = Vector2(200, 72)
	_ok.theme_type_variation = &"BigTeal"
	_ok.pressed.connect(func() -> void: _finish(true))
	row.add_child(_ok)
	hide()


func open_dialog(title: String, text: String, ok_text: String = "OK", cancel_text: String = "") -> void:
	_page.title = title
	_body.text = text
	_ok.text = ok_text
	_cancel.text = cancel_text
	_cancel.visible = cancel_text != ""
	_trap_focus()
	_focus_before = get_viewport().gui_get_focus_owner()
	show()
	sfx.emit(&"ui_open")
	_dim.modulate.a = 0.0
	_panel.modulate.a = 0.0
	await get_tree().process_frame
	if not visible:
		return  # answered before it finished opening
	_panel.pivot_offset = _panel.size * 0.5
	var reduced: bool = PanelAnim.reduced_motion()
	_panel.scale = Vector2.ONE if reduced else Vector2(0.86, 0.86)
	var tw: Tween = create_tween().set_parallel(true)
	tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tw.set_ignore_time_scale(true)
	tw.tween_property(_dim, "modulate:a", 1.0, 0.10 if reduced else 0.18)
	tw.tween_property(_panel, "modulate:a", 1.0, 0.10 if reduced else 0.15)
	if not reduced:
		tw.tween_property(_panel, "scale", Vector2.ONE, 0.24).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	(_cancel if _cancel.visible else _ok).grab_focus()  # a stray press must not leave or quit


func _finish(ok: bool) -> void:
	sfx.emit(&"ui_confirm" if ok else &"ui_cancel")
	sfx.emit(&"ui_close")
	hide()
	if is_instance_valid(_focus_before) and _focus_before.is_visible_in_tree():
		_focus_before.grab_focus()
	if ok:
		confirmed.emit()
	else:
		cancelled.emit()
	closed.emit()


## Arrows and Tab stay on the dialog's own buttons, never on what is behind it.
func _trap_focus() -> void:
	var other: Button = _cancel if _cancel.visible else _ok
	for pair: Array in [[_ok, other], [_cancel, _ok]]:
		var from: Button = pair[0]
		var to: NodePath = from.get_path_to(pair[1])
		for side: StringName in [&"focus_neighbor_left", &"focus_neighbor_right", &"focus_neighbor_top",
				&"focus_neighbor_bottom", &"focus_next", &"focus_previous"]:
			from.set(side, to)


func _unhandled_input(event: InputEvent) -> void:
	if not visible or not (event is InputEventKey or event.is_action("ui_cancel")):
		return
	get_viewport().set_input_as_handled()  # modal: no key reaches the screen behind
	if event.is_action_pressed("ui_cancel"):
		_finish(false)
