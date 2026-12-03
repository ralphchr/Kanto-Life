extends Control
## Bag overlay: displays only what KantoGameState exposes (pesos and pogs-in-bag count).

signal closed

var _pesos: int = 0
var _bag_count: int = 0
var _pesos_lbl: Label = null
var _pogs_lbl: Label = null
var _close_btn: KitMenuButton = null


func _ready() -> void:
	KantoTheme.apply(self)
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var dim: ColorRect = ColorRect.new()
	dim.color = Color(0.08, 0.03, 0.1, 0.6)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(dim)

	var center: CenterContainer = CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	var panel: PanelContainer = PanelContainer.new()
	panel.theme_type_variation = &"Dialog"
	center.add_child(panel)

	var box: VBoxContainer = VBoxContainer.new()
	box.custom_minimum_size = Vector2(400, 0)
	box.add_theme_constant_override("separation", 12)
	panel.add_child(box)

	var banner: PanelContainer = PanelContainer.new()
	banner.theme_type_variation = &"Banner"
	var head: Label = Label.new()
	head.text = "Bag"
	head.theme_type_variation = &"OnBar"
	head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	banner.add_child(head)
	box.add_child(banner)

	var inset: PanelContainer = PanelContainer.new()
	inset.theme_type_variation = &"Inset"
	box.add_child(inset)

	var rows: VBoxContainer = VBoxContainer.new()
	rows.add_theme_constant_override("separation", 10)
	inset.add_child(rows)

	_pesos_lbl = _add_stat_row(rows, "coin", "Pesos: ₱%d" % _pesos)
	_pogs_lbl = _add_stat_row(rows, "pog", "Pogs in bag: %d" % _bag_count)

	var note: Label = Label.new()
	note.text = "Items from the tindahan will show up here"
	note.theme_type_variation = &"Hint"
	note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(note)

	_close_btn = KitMenuButton.new()
	_close_btn.text = "Balik [Esc]"
	_close_btn.tone = &"teal"
	_close_btn.custom_minimum_size = Vector2(200, 48)
	_close_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_close_btn.sfx.connect(func(id: StringName) -> void: SoundBank.play_sfx(id, self))
	_close_btn.pressed.connect(close)
	box.add_child(_close_btn)

	SoundBank.play_sfx(&"ui_open", self)
	_close_btn.grab_focus.call_deferred()


func _add_stat_row(parent: VBoxContainer, icon_name: String, text: String) -> Label:
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	row.add_child(PixelIcons.rect(icon_name, 3))
	var lbl: Label = Label.new()
	lbl.text = text
	lbl.theme_type_variation = &"Heading"
	row.add_child(lbl)
	parent.add_child(row)
	return lbl


func set_game_state(gs: Object) -> void:
	if gs == null:
		return
	var s: Dictionary = gs.call("get_hud_summary")
	_pesos = int(s.get("pesos", 0))
	_bag_count = int(s.get("bag_count", 0))
	if _pesos_lbl != null:
		_pesos_lbl.text = "Pesos: ₱%d" % _pesos
	if _pogs_lbl != null:
		_pogs_lbl.text = "Pogs in bag: %d" % _bag_count


func close() -> void:
	SoundBank.play_sfx(&"ui_close", self)
	closed.emit()
