extends Control
## Visual-only title screen. Wire the five signals; call set_can_continue(true) when a save exists.
## Backdrop is generated pixel art (TitleArt) in parallax layers; the logo comes from LogoArt.

signal start_pressed
signal continue_pressed
signal how_to_play_pressed
signal credits_pressed
signal quit_pressed
signal sfx(id: StringName)

const ART_VIEW: Vector2 = Vector2(640, 360)
const MARGIN_X: float = 8.0
const JEEP_SPEED: float = 38.0  # art px per second

const ACTIVITIES: Array = [
	["pog", "Pogs (waiting shed)", "Pumusta, bato-bato-pik, i-slam. Sa'yo ang tumihaya."],
	["star", "Patintero (chalk court)", "Tumawid at bumalik nang hindi nataya. ₱20 bawat panalo."],
	["bag", "Sari-sari store", "Pumila at bumili ng merienda, blind pack at slammer."],
	["coin", "Bunot-Bunot", "₱5 isang bunot. Dito lang ang 2 legendary."],
]

var _stage: Control
var _layers: Array[TextureRect] = []
var _factors: Array[float] = []
var _clouds: Array[TextureRect] = []
var _jeep: TextureRect
var _sun_glow: TextureRect
var _menu: VBoxContainer
var _start: KitMenuButton
var _continue: KitMenuButton
var _how_panel: Control
var _credits_panel: Control
var _time: float = 0.0
var _jeep_x: float = 40.0
var _can_continue: bool = false


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	KitTheme.apply(self)
	clip_contents = true
	_build_backdrop()
	_build_menu()
	_how_panel = _build_how_to_play()
	_credits_panel = _build_credits()
	resized.connect(_fit_stage)
	_fit_stage()
	set_can_continue(_can_continue)
	_start.grab_focus.call_deferred()


func set_can_continue(can: bool) -> void:
	_can_continue = can
	if _continue != null:
		_continue.disabled = not can
		_continue.focus_mode = Control.FOCUS_ALL if can else Control.FOCUS_NONE


func show_how_to_play() -> void:
	_open(_how_panel)


func show_credits() -> void:
	_open(_credits_panel)


func hide_panels() -> void:
	_how_panel.hide()
	_credits_panel.hide()
	_menu.show()
	_start.grab_focus()


func _open(panel: Control) -> void:
	_how_panel.hide()
	_credits_panel.hide()
	_menu.hide()
	panel.show()
	sfx.emit(&"ui_open")
	(panel.find_child("Close", true, false) as Button).grab_focus()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel") and (_how_panel.visible or _credits_panel.visible):
		get_viewport().set_input_as_handled()
		sfx.emit(&"ui_close")
		hide_panels()


# ---------------------------------------------------------------- backdrop

func _build_backdrop() -> void:
	_stage = Control.new()
	_stage.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_stage)
	_add_layer(TitleArt.sky(), 0.0)
	_sun_glow = _picture(_glow_image())
	var add_mat: CanvasItemMaterial = CanvasItemMaterial.new()
	add_mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_sun_glow.material = add_mat
	_sun_glow.position = Vector2(TitleArt.SUN) - _sun_glow.size * 0.5 - Vector2(MARGIN_X, 0)
	_stage.add_child(_sun_glow)
	var clouds: ImageTexture = ImageTexture.create_from_image(TitleArt.clouds())
	for i: int in range(2):
		var c: TextureRect = _rect(clouds)
		_stage.add_child(c)
		_clouds.append(c)
	_add_layer(TitleArt.far(), 0.35)
	_add_layer(TitleArt.street(), 0.8)
	_add_layer(TitleArt.wires(), 1.0)
	var jeep: Image = SceneKit.jeepney(Color("d9534f"), Color("f2c14e"), "KANTO LOVE")
	SceneKit.grade(jeep, Color(Color("3a1c4a"), 0.3))
	SceneKit.rim(jeep, Color(Color("ffc070"), 0.8))
	_jeep = _picture(jeep)
	_stage.add_child(_jeep)
	_add_layer(TitleArt.front(), 1.6)


func _glow_image() -> Image:
	var img: Image = Image.create_empty(240, 160, false, Image.FORMAT_RGBA8)
	PixelPaint.glow(img, 120, 80, 118, Color("ff9a40", 0.5), 0.7, 0.65, 8)
	return img


func _picture(img: Image) -> TextureRect:
	return _rect(ImageTexture.create_from_image(img))


func _rect(tex: Texture2D) -> TextureRect:
	var r: TextureRect = TextureRect.new()
	r.texture = tex
	r.size = tex.get_size()
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return r


func _add_layer(img: Image, factor: float) -> void:
	var r: TextureRect = _picture(img)
	r.position = Vector2(-MARGIN_X, 0)
	_stage.add_child(r)
	_layers.append(r)
	_factors.append(factor)


## Scales the 640x360 art to cover the window and keeps it centered.
func _fit_stage() -> void:
	var s: float = maxf(size.x / ART_VIEW.x, size.y / ART_VIEW.y)
	_stage.scale = Vector2(s, s)
	_stage.position = ((size - ART_VIEW * s) * 0.5).round()


func _process(delta: float) -> void:
	_time += delta
	var mouse: float = clampf(get_local_mouse_position().x / maxf(size.x, 1.0) * 2.0 - 1.0, -1.0, 1.0)
	var drift: float = sin(_time * 0.17) * 2.0 + mouse * 2.5
	for i: int in range(_layers.size()):
		_layers[i].position.x = -MARGIN_X - clampf(drift * _factors[i], -MARGIN_X, MARGIN_X)
	var scroll: float = fmod(_time * 4.0, float(TitleArt.SIZE.x))
	for i: int in range(_clouds.size()):
		_clouds[i].position.x = scroll - TitleArt.SIZE.x * i
	_jeep_x += delta * JEEP_SPEED
	if _jeep_x > ART_VIEW.x + 40.0:
		_jeep_x = -220.0
	_jeep.position = Vector2(roundf(_jeep_x), 258.0 + (1.0 if fmod(_time, 0.3) < 0.15 else 0.0))
	_sun_glow.modulate.a = 0.55 + sin(_time * 1.3) * 0.25


# ---------------------------------------------------------------- menu

func _build_menu() -> void:
	_menu = VBoxContainer.new()
	_menu.set_anchors_preset(Control.PRESET_FULL_RECT)
	_menu.offset_top = 18
	_menu.offset_bottom = -18
	_menu.add_theme_constant_override("separation", 8)
	_menu.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_menu)

	var logo: TextureRect = TextureRect.new()
	logo.texture = LogoArt.texture()
	logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	logo.custom_minimum_size = logo.texture.get_size() * 3.0
	logo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_menu.add_child(logo)

	var tag: PanelContainer = PanelContainer.new()
	tag.theme_type_variation = &"Toast"
	tag.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var tag_label: Label = Label.new()
	tag_label.text = "  Isang tag-init sa kanto  "
	tag_label.theme_type_variation = &"OnDark"
	tag_label.add_theme_color_override("font_color", KantoTheme.GOLD)
	tag.add_child(tag_label)
	_menu.add_child(tag)

	var gap: Control = Control.new()
	gap.size_flags_vertical = Control.SIZE_EXPAND_FILL
	gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_menu.add_child(gap)

	var row: HBoxContainer = HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 12)
	_menu.add_child(row)
	_start = _menu_button("Start", &"orange", func() -> void: start_pressed.emit())
	_continue = _menu_button("Continue", &"teal", func() -> void: continue_pressed.emit())
	var how: KitMenuButton = _menu_button("How to Play", &"dark", func() -> void:
		show_how_to_play()
		how_to_play_pressed.emit())
	var cred: KitMenuButton = _menu_button("Credits", &"dark", func() -> void:
		show_credits()
		credits_pressed.emit())
	var quit: KitMenuButton = _menu_button("Quit", &"dark", func() -> void: quit_pressed.emit())
	var buttons: Array[KitMenuButton] = [_start, _continue, how, cred, quit]
	var widths: Array[int] = [220, 220, 220, 180, 150]
	for i: int in range(buttons.size()):
		buttons[i].custom_minimum_size = Vector2(widths[i], 60)
		row.add_child(buttons[i])


func _menu_button(text: String, tone: StringName, on_press: Callable) -> KitMenuButton:
	var b: KitMenuButton = KitMenuButton.new()
	b.text = text
	b.tone = tone
	b.custom_minimum_size = Vector2(340, 56)
	b.sfx.connect(func(id: StringName) -> void: sfx.emit(id))
	b.pressed.connect(on_press)
	return b


# ---------------------------------------------------------------- panels

## Dim backdrop + dialog panel with a banner title and a Close button; returns [root, body box].
func _panel_shell(title: String) -> Array:
	var root: Control = Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	var dim: ColorRect = ColorRect.new()
	dim.color = Color(0.08, 0.03, 0.1, 0.6)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(dim)
	var center: CenterContainer = CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(center)
	var panel: PanelContainer = PanelContainer.new()
	panel.theme_type_variation = &"Dialog"
	center.add_child(panel)
	var box: VBoxContainer = VBoxContainer.new()
	box.add_theme_constant_override("separation", 14)
	panel.add_child(box)
	var banner: PanelContainer = PanelContainer.new()
	banner.theme_type_variation = &"Banner"
	var head: Label = Label.new()
	head.text = title
	head.theme_type_variation = &"OnBar"
	head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	banner.add_child(head)
	box.add_child(banner)
	var body: VBoxContainer = VBoxContainer.new()
	body.add_theme_constant_override("separation", 10)
	box.add_child(body)
	var close: KitMenuButton = _menu_button("Balik", &"teal", func() -> void:
		sfx.emit(&"ui_close")
		hide_panels())
	close.name = "Close"
	close.custom_minimum_size = Vector2(220, 52)
	close.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	box.add_child(close)
	add_child(root)
	root.hide()
	return [root, body]


func _build_how_to_play() -> Control:
	var shell: Array = _panel_shell("How to Play")
	var body: VBoxContainer = shell[1]
	var cols: HBoxContainer = HBoxContainer.new()
	cols.add_theme_constant_override("separation", 22)
	body.add_child(cols)
	cols.add_child(KitControlsHelp.new())
	var acts: VBoxContainer = VBoxContainer.new()
	acts.add_theme_constant_override("separation", 10)
	cols.add_child(acts)
	for a: Array in ACTIVITIES:
		var line: HBoxContainer = HBoxContainer.new()
		line.add_theme_constant_override("separation", 12)
		line.add_child(PixelIcons.rect(a[0], 4))
		var text: VBoxContainer = VBoxContainer.new()
		text.add_theme_constant_override("separation", -2)
		var name_label: Label = Label.new()
		name_label.text = a[1]
		text.add_child(name_label)
		var desc: Label = Label.new()
		desc.text = a[2]
		desc.theme_type_variation = &"Hint"
		desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		desc.custom_minimum_size = Vector2(390, 0)
		desc.add_theme_constant_override("line_spacing", -2)
		text.add_child(desc)
		line.add_child(text)
		acts.add_child(line)
	var goal: Label = Label.new()
	goal.text = "Layunin: kumpletuhin ang album, 30 pogs!"
	goal.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	body.add_child(goal)
	return shell[0]


func _build_credits() -> Control:
	var shell: Array = _panel_shell("Credits")
	var body: VBoxContainer = shell[1]
	body.custom_minimum_size = Vector2(620, 0)
	for pair: Array in [
		["Kanto Life", "A DSA class project by a team of four."],
		["Font", "Jersey 10 by The Soft Type Project (SIL Open Font License)."],
		["Art and sound", "Adapted from Laro, Pogs!"],
		["Engine", "Godot 4."],
	]:
		var head: Label = Label.new()
		head.text = pair[0]
		head.theme_type_variation = &"Heading"
		head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		body.add_child(head)
		var l: Label = Label.new()
		l.text = pair[1]
		l.theme_type_variation = &"Hint"
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		body.add_child(l)
	return shell[0]
