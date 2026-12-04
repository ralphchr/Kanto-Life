extends Control
## Every UI-kit component with its states (normal, hover, pressed, disabled, focus), on four tabbed pages.
## Run scenes/assets/ui_kit_gallery.tscn. show_page(i) jumps to a page (screenshot tests use it).

const STATES: Array[String] = ["normal", "hover", "pressed", "disabled", "focus"]
const PAGES: PackedStringArray = ["Buttons", "Inputs", "Feedback", "Misc"]

var _pages: Array[Control] = []
var _tabs: KitTabBar
var _toast: KitToast
var _dialog: KitDialog
var _tip: KitTooltip
var _cursor_on: bool = false


func _ready() -> void:
	KitTheme.apply(self)
	var bg: Panel = Panel.new()
	bg.add_theme_stylebox_override("panel", KantoTheme.checker_bg(Color("4f7f7a"), Color("558781")))
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var margin: MarginContainer = MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	for side: String in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 24)
	add_child(margin)
	var col: VBoxContainer = VBoxContainer.new()
	col.add_theme_constant_override("separation", 12)
	margin.add_child(col)
	var head: HBoxContainer = HBoxContainer.new()
	head.add_theme_constant_override("separation", 18)
	col.add_child(head)
	var title: Label = Label.new()
	title.text = "KANTO UI KIT"
	title.theme_type_variation = &"OnBar"
	head.add_child(title)
	_tabs = KitTabBar.new()
	_tabs.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(_tabs)
	var holder: Control = Control.new()
	holder.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_child(holder)
	_toast = KitToast.new()
	add_child(_toast)
	_dialog = KitDialog.new()
	add_child(_dialog)
	_tip = KitTooltip.new()
	add_child(_tip)
	_pages = [_page_buttons(), _page_inputs(), _page_feedback(), _page_misc()]
	for p: Control in _pages:
		p.set_anchors_preset(Control.PRESET_FULL_RECT)
		holder.add_child(p)
	_tabs.set_tabs(PAGES)
	_tabs.tab_changed.connect(show_page)
	show_page(0)


func show_page(i: int) -> void:
	for k: int in range(_pages.size()):
		_pages[k].visible = k == i
	_tabs.select(i)


# ---------------------------------------------------------------- pages

func _page_buttons() -> Control:
	var grid: GridContainer = _grid(6)
	_header(grid, ["", "normal", "hover", "pressed", "disabled", "focus"])
	for tone: Array in [[&"orange", "BigButton"], [&"teal", "BigTeal"], [&"dark", "BigDark"]]:
		_row_label(grid, String(tone[1]))
		for st: String in STATES:
			var b: KitMenuButton = KitMenuButton.new()
			b.tone = tone[0]
			b.text = "Start"
			b.custom_minimum_size = Vector2(170, 56)
			_apply_state(b, st, String(tone[1]))
			grid.add_child(b)
	_row_label(grid, "IconButton")
	for st: String in STATES:
		var ib: KitIconButton = KitIconButton.new()
		ib.icon_name = ["coin", "bag", "star", "lock", "album"][STATES.find(st)]
		_apply_state(ib, st, "IconButton")
		var c: CenterContainer = CenterContainer.new()
		c.add_child(ib)
		grid.add_child(c)
	_row_label(grid, "Tab (toggle)")
	for st: String in STATES:
		var tb: Button = Button.new()
		tb.theme_type_variation = &"Tab"
		tb.text = "Pogs"
		tb.custom_minimum_size = Vector2(150, 44)
		if st == "pressed":
			tb.toggle_mode = true
			tb.button_pressed = true
		_apply_state(tb, st if st != "pressed" else "normal", "Tab")
		grid.add_child(tb)
	_row_label(grid, "Row")
	for st: String in STATES:
		var r: KitListRow = KitListRow.new().setup("pog", "Araw Pog", "Rare", "x2")
		r.custom_minimum_size = Vector2(178, 56)
		if st == "pressed":
			r.button_pressed = true
		_apply_state(r, st if st != "pressed" else "normal", "Row")
		grid.add_child(r)
	return grid


func _page_inputs() -> Control:
	var grid: GridContainer = _grid(6)
	_header(grid, ["", "off / 0", "on / 50%", "full", "disabled", "focus"])
	_row_label(grid, "Toggle")
	for st: Array in [[false, false, false], [true, false, false], [true, false, false], [true, true, false], [false, false, true]]:
		var t: KitToggle = KitToggle.new()
		t.label = "Music"
		t.button_pressed = st[0]
		t.disabled = st[1]
		grid.add_child(t)
		if st[2]:
			t.grab_focus.call_deferred()
	_row_label(grid, "CheckBox")
	for st: Array in [[false, false], [true, false], [true, false], [false, true], [false, false]]:
		var cb: CheckBox = CheckBox.new()
		cb.text = "Taglish"
		cb.button_pressed = st[0]
		cb.disabled = st[1]
		grid.add_child(cb)
	_row_label(grid, "Slider")
	for v: Array in [[0.0, false], [0.5, false], [1.0, false], [0.4, true], [0.7, false]]:
		var s: KitSlider = KitSlider.new()
		s.custom_minimum_size = Vector2(170, 36)
		s.value = v[0]
		s.editable = not v[1]
		grid.add_child(s)
	_row_label(grid, "teal / gold")
	for pair: Array in [["teal", 0.0], ["teal", 0.55], ["gold", 1.0], ["gold", 0.3]]:
		grid.add_child(_bar(pair[0], pair[1], "%d%%" % int(float(pair[1]) * 100.0)))
	grid.add_child(Control.new())
	_row_label(grid, "red / green")
	for pair: Array in [["red", 0.12], ["red", 0.6], ["green", 0.85], ["green", 1.0]]:
		grid.add_child(_bar(pair[0], pair[1], "%d%%" % int(float(pair[1]) * 100.0)))
	grid.add_child(Control.new())
	_row_label(grid, "striped / seg.")
	grid.add_child(_bar("striped", 0.4, "loading"))
	grid.add_child(_bar("striped", 0.8, "loading"))
	var s1: KitProgress = _bar("segments", 12.0 / 30.0, "12/30")
	s1.segments = 15
	grid.add_child(s1)
	var s2: KitProgress = _bar("segments", 1.0, "30/30")
	s2.segments = 15
	grid.add_child(s2)
	var s3: KitProgress = _bar("segments", 0.0, "0/30")
	s3.segments = 15
	grid.add_child(s3)
	grid.add_child(Control.new())
	return grid


func _page_feedback() -> Control:
	var grid: GridContainer = _grid(3)
	grid.add_theme_constant_override("h_separation", 28)
	grid.add_theme_constant_override("v_separation", 18)
	# col 1: dialog / toast triggers
	var c1: VBoxContainer = _card("Dialog + toast")
	c1.add_child(_btn("Open dialog (2 buttons)", func() -> void: _dialog.open_dialog("Buy this?", "₱10 for 3 pogs. Are you sure?", "Buy", "Cancel")))
	c1.add_child(_btn("Open dialog (1 button)", func() -> void: _dialog.open_dialog("Nighttime!", "Everything is closed. Head home and sleep.", "OK")))
	c1.add_child(_btn("Toast: +₱20", func() -> void: _toast.push("You win! +₱20", "coin", 2.6, &"good")))
	c1.add_child(_btn("Toast: album", func() -> void: _toast.push("New pog in the album!", "album")))
	c1.add_child(_btn("Toast: error", func() -> void: _toast.push("Not enough pesos", "lock", 2.6, &"bad")))
	grid.add_child(c1.get_parent())
	# col 2: tooltip + prompt + spinner
	var c2: VBoxContainer = _card("Tooltip / prompt / spinner")
	var tip_btn: Button = Button.new()
	tip_btn.text = "Hover me (tooltip)"
	c2.add_child(tip_btn)
	KitTooltip.attach(_tip, tip_btn, "Legendary", "Sa Bunot-Bunot lang makukuha.")
	var static_tip: PanelContainer = PanelContainer.new()
	static_tip.theme_type_variation = &"Tooltip"
	var tl: Label = Label.new()
	tl.text = "Rare: mahirap hanapin."
	tl.theme_type_variation = &"OnDark"
	static_tip.add_child(tl)
	c2.add_child(static_tip)
	var prompt: KitInteractPrompt = KitInteractPrompt.new()
	prompt.set_prompt("E", "Kausapin si Aling Nena")
	c2.add_child(prompt)
	var sp_row: HBoxContainer = HBoxContainer.new()
	sp_row.add_theme_constant_override("separation", 20)
	sp_row.add_child(KitSpinner.new())
	var sl: Label = Label.new()
	sl.text = "Loading..."
	sl.theme_type_variation = &"OnDark"
	sp_row.add_child(sl)
	c2.add_child(sp_row)
	grid.add_child(c2.get_parent())
	# col 3: speech bubbles
	var c3: VBoxContainer = _card("Speech bubble (3D texture)")
	for line: String in ["Come buy something!", "Bet up! Who's the best on the street?"]:
		var vp: KitSpeechBubble = KitSpeechBubble.new()
		c3.add_child(vp)
		vp.set_text(line)
		var tr: TextureRect = TextureRect.new()
		tr.texture = vp.get_texture()
		tr.stretch_mode = TextureRect.STRETCH_KEEP
		tr.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		vp.texture_ready.connect(func() -> void: tr.custom_minimum_size = Vector2(vp.size))
		c3.add_child(tr)
	grid.add_child(c3.get_parent())
	return grid


func _page_misc() -> Control:
	var grid: GridContainer = _grid(2)
	grid.add_theme_constant_override("h_separation", 28)
	var help: KitControlsHelp = KitControlsHelp.new()
	grid.add_child(help)
	var c: VBoxContainer = _card("Cursor / key caps / icons")
	c.add_child(_btn("Toggle pixel cursor", func() -> void:
		_cursor_on = not _cursor_on
		if _cursor_on:
			KitCursor.install()
		else:
			KitCursor.uninstall()))
	var cur_row: HBoxContainer = HBoxContainer.new()
	cur_row.add_theme_constant_override("separation", 24)
	for rows: Array[String] in [KitArt.ARROW, KitArt.HAND]:
		var tr: TextureRect = TextureRect.new()
		tr.texture = KitArt.texture(rows, 4)
		tr.stretch_mode = TextureRect.STRETCH_KEEP
		cur_row.add_child(tr)
	c.add_child(cur_row)
	var keys: HBoxContainer = HBoxContainer.new()
	keys.add_theme_constant_override("separation", 6)
	for k: String in ["W", "A", "S", "D", "E", "Esc", "Space", "1", "2", "3"]:
		keys.add_child(PixelIcons.key_cap(k))
	c.add_child(keys)
	var icons: HBoxContainer = HBoxContainer.new()
	icons.add_theme_constant_override("separation", 8)
	for n: String in ["coin", "peso", "pog", "album", "sun", "moon", "clock", "bag", "star", "lock", "check"]:
		icons.add_child(PixelIcons.rect(n, 2))
	c.add_child(icons)
	grid.add_child(c.get_parent())
	return grid


# ---------------------------------------------------------------- helpers

func _grid(cols: int) -> GridContainer:
	var g: GridContainer = GridContainer.new()
	g.columns = cols
	g.add_theme_constant_override("h_separation", 12)
	g.add_theme_constant_override("v_separation", 14)
	return g


func _header(grid: GridContainer, names: Array) -> void:
	for n: String in names:
		var l: Label = Label.new()
		l.text = n
		l.theme_type_variation = &"Dim"
		grid.add_child(l)


func _row_label(grid: GridContainer, text: String) -> void:
	var l: Label = Label.new()
	l.text = text
	l.theme_type_variation = &"OnDark"
	l.custom_minimum_size = Vector2(110, 0)
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	grid.add_child(l)


func _card(title: String) -> VBoxContainer:
	var p: PanelContainer = PanelContainer.new()
	p.theme_type_variation = &"Dark"
	var v: VBoxContainer = VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	var l: Label = Label.new()
	l.text = title
	l.theme_type_variation = &"OnDark"
	l.add_theme_color_override("font_color", KantoTheme.GOLD)
	v.add_child(l)
	p.add_child(v)
	p.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	return v


func _btn(text: String, on_press: Callable) -> Button:
	var b: Button = Button.new()
	b.text = text
	b.pressed.connect(on_press)
	return b


func _bar(kind: String, v: float, text: String) -> KitProgress:
	var b: KitProgress = KitProgress.new()
	b.kind = kind
	b.value = v
	b.text = text
	b.custom_minimum_size = Vector2(170, 28)
	return b


## Shows a state without a real mouse: swap the normal box for the hover/pressed one, or overlay a focus ring.
func _apply_state(b: Control, state: String, variation: String) -> void:
	var theme: Theme = KitTheme.build()
	match state:
		"hover":
			b.add_theme_stylebox_override("normal", theme.get_stylebox("hover", variation))
			if b is KitMenuButton:
				(b as KitMenuButton).forced_hot = true
		"pressed":
			b.add_theme_stylebox_override("normal", theme.get_stylebox("pressed", variation))
			if b is KitMenuButton:
				(b as KitMenuButton).forced_hot = true
		"disabled":
			(b as Button).disabled = true
		"focus":
			b.add_child(_focus_ring(variation, false))


func _focus_ring(variation: String, toggle: bool) -> Panel:
	var ring: Panel = Panel.new()
	ring.set_anchors_preset(Control.PRESET_FULL_RECT)
	ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var box: StyleBox = KitTheme.build().get_stylebox("focus", variation)
	if box == null or toggle:
		box = KantoTheme._tex_box(Color(0, 0, 0, 0), 0, 0, 0, false, KantoTheme.GOLD)
	ring.add_theme_stylebox_override("panel", box)
	return ring
