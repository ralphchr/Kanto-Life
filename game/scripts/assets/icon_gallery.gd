extends Control
## Icon gallery: every 16x16 PixelIcons entry at 1x, 2x, and 3x on light, dark, and street-tinted panels.

func _ready() -> void:
	KantoTheme.apply(self)
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var bg: ColorRect = ColorRect.new()
	bg.color = Color("2b1d14")
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	var scroll: ScrollContainer = ScrollContainer.new()
	scroll.set_anchors_preset(Control.PRESET_FULL_RECT)
	scroll.offset_left = 16
	scroll.offset_top = 16
	scroll.offset_right = -16
	scroll.offset_bottom = -16
	add_child(scroll)

	var root_box: VBoxContainer = VBoxContainer.new()
	root_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	root_box.add_theme_constant_override("separation", 12)
	scroll.add_child(root_box)

	var title: Label = Label.new()
	title.text = "PixelIcons 16x16 Gallery (1x / 2x / 3x)"
	title.theme_type_variation = &"Title"
	title.add_theme_color_override("font_color", KantoTheme.CREAM)
	root_box.add_child(title)

	var grid: GridContainer = GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 10)
	root_box.add_child(grid)

	for icon_name: String in PixelIcons.names():
		var card: PanelContainer = PanelContainer.new()
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var col: VBoxContainer = VBoxContainer.new()
		col.add_theme_constant_override("separation", 6)
		card.add_child(col)

		var lbl: Label = Label.new()
		lbl.text = icon_name
		lbl.add_theme_font_override("font", KantoTheme.font_read_bold())
		col.add_child(lbl)

		for bg_info: Array in [[KantoTheme.PAPER, "Light"], [Color("2b1d14"), "Dark"], [Color("595652"), "Street"]]:
			var strip: PanelContainer = PanelContainer.new()
			strip.add_theme_stylebox_override("panel", KantoTheme.flat(bg_info[0], KantoTheme.INK, 1, 4))
			var row: HBoxContainer = HBoxContainer.new()
			row.add_theme_constant_override("separation", 10)
			for s: int in [1, 2, 3]:
				row.add_child(PixelIcons.rect(icon_name, s))
			strip.add_child(row)
			col.add_child(strip)

		grid.add_child(card)
