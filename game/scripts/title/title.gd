extends Control
## Visual-only title screen. Wire the five signals; call set_can_continue(true) when a save exists.
## Backdrop is generated pixel art (TitleArt) with moving clouds, people, vehicles and an aso;
## the buttons sit on the left, the signboard logo (LogoArt) on the right.

signal start_pressed
signal continue_pressed
signal settings_pressed
signal how_to_play_pressed
signal credits_pressed
signal quit_pressed
signal sfx(id: StringName)

const ART_VIEW: Vector2 = Vector2(640, 360)
const UI_VIEW: Vector2 = Vector2(1280, 720)
const TAGLINE: String = "Christmas Break"
const JEEP_SPEED: float = 38.0  # art px per second
const TRIKE_SPEED: float = 30.0
const DOG_SPEED: float = 20.0
const CLOUD_SPEEDS: Array[float] = [4.0, 9.0]  # far layer, near layer

## look, x, animation, feet y
const STANDERS: Array = [
	[&"ineng", 230, &"idle_up", 299],
	[&"cg", 452, &"idle_right", 300],
	[&"tisoy", 474, &"idle_left", 300],
]
## look, starting x, speed (negative walks left)
const WALKERS: Array = [
	[&"lola", 420.0, -9.0],
	[&"jogger", 60.0, 34.0],
	[&"customer_1", 600.0, -17.0],
]

const ACTIVITIES: Array = [
	["pog", "Pogs (Waiting Shed)", "Place a bet, play rock-paper-scissors, and slam. Face-up pogs are yours."],
	["star", "Patintero (Chalk Court)", "Cross the court and get back without getting tagged. ₱20 per win."],
	["bag", "Sari-Sari Store", "Wait in line to buy snacks, blind packs, and slammers."],
	["coin", "Bunot-Bunot", "₱5 per draw. The only place to find the 2 legendary pogs."],
]

var _stage: Control
var _clouds: Array[TextureRect] = []  # two copies per layer, so each layer wraps
var _walkers: Array[AnimatedSprite2D] = []
var _walker_x: Array[float] = []
var _jeep: TextureRect
var _trike: TextureRect
var _dog: AnimatedSprite2D
var _sun_glow: TextureRect
var _menu: Control
var _start: KitMenuButton
var _continue: KitMenuButton
var _how_btn: KitIconButton
var _settings_panel: Control
var _settings_view: SettingsView
var _how_panel: Control
var _how_view: HowToPlayView
var _credits_panel: Control
var _credits_view: CreditsView
var _adt_panel: Control
var _adt_view: AdtLabView
var _adt_closed_sfx: bool = false
var _cheat_step: int = 0  # how many letters of A, D, T have been typed in a row
var _time: float = 0.0
var _jeep_x: float = 250.0
var _trike_x: float = 520.0
var _dog_x: float = 360.0
var _dog_dir: float = 1.0
var _can_continue: bool = false
var _opener: Control = null
var _open_tween: Tween = null
var _logo_mat: ShaderMaterial
var _tag_holder: Control
var _tag: PanelContainer
var _buttons: Array[KitMenuButton] = []

const SHINE_SHADER: String = """
shader_type canvas_item;
uniform float sweep = 2.0;
void fragment() {
	vec4 c = texture(TEXTURE, UV);
	float d = (UV.x - UV.y * 0.35) - sweep;
	float band = step(abs(d), 0.03) + step(abs(d - 0.07), 0.01);
	COLOR = vec4(mix(c.rgb, vec3(1.0, 0.97, 0.85), clamp(band, 0.0, 1.0) * 0.55), c.a);
}
"""
## Type these in order on the title screen to open the ADT lab.
const ADT_CHEAT: Array[Key] = [KEY_A, KEY_D, KEY_T]
const SHINE_EVERY: float = 4.5
const SHINE_TIME: float = 0.9


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	KitTheme.apply(self)
	UiSettings.load_and_apply(false, get_tree())
	PerfOverlay.attach_if_requested(self)
	clip_contents = true
	_build_backdrop()
	_build_menu()
	_settings_panel = _build_settings()
	_how_panel = _build_how_to_play()
	_credits_panel = _build_credits()
	_adt_panel = _build_adt_lab()
	resized.connect(_fit_stage)
	_fit_stage()
	set_can_continue(_can_continue)


func set_can_continue(can: bool) -> void:
	_can_continue = can
	if _continue != null:
		_continue.disabled = not can
		_continue.focus_mode = Control.FOCUS_ALL if can else Control.FOCUS_NONE
		_wrap_buttons()
		if _menu.visible and is_inside_tree():
			(_continue if can else _start).grab_focus()  # a gamepad needs to see where it is


func show_settings() -> void:
	if _settings_view != null:
		_settings_view.sync_from_settings()
	_open(_settings_panel)


func show_how_to_play() -> void:
	_open(_how_panel)


func show_credits() -> void:
	_open(_credits_panel)


func show_adt_lab() -> void:
	_open(_adt_panel)


func hide_panels() -> void:
	_adt_closed_sfx = false
	if _settings_view != null:
		_settings_view.flush_save()
	_settings_panel.hide()
	_how_panel.hide()
	_credits_panel.hide()
	_adt_panel.hide()
	_menu.show()
	if _opener != null and not (_opener as BaseButton).disabled:
		_opener.grab_focus()


func _open(panel: Control) -> void:
	_settings_panel.hide()
	_how_panel.hide()
	_credits_panel.hide()
	_adt_panel.hide()
	_menu.hide()
	panel.show()
	sfx.emit(&"ui_open")
	var dlg: Control = panel.get_child(1)
	dlg.pivot_offset = get_viewport_rect().size * 0.5
	dlg.scale = Vector2.ONE if PanelAnim.reduced_motion() else Vector2(PanelAnim.FROM_SCALE, PanelAnim.FROM_SCALE)
	dlg.modulate.a = 0.0
	if _open_tween != null:
		_open_tween.kill()
	_open_tween = create_tween().set_parallel(true)
	_open_tween.tween_property(dlg, "scale", Vector2.ONE, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_open_tween.tween_property(dlg, "modulate:a", 1.0, 0.12)
	if panel == _settings_panel and _settings_view != null:
		_settings_view.first_focus_control().grab_focus()
	elif panel == _how_panel and _how_view != null:
		_how_view.first_focus_control().grab_focus()
	elif panel == _credits_panel and _credits_view != null:
		_credits_view.first_focus_control().grab_focus()
	elif panel == _adt_panel and _adt_view != null:
		_adt_view.first_focus_control().grab_focus()


func _unhandled_input(event: InputEvent) -> void:
	if _menu.visible and event is InputEventKey and event.pressed and not event.echo:
		_track_cheat((event as InputEventKey).keycode)
	# if focus was lost somehow, the first arrow or accept key brings it back instead of doing nothing
	if get_viewport().gui_get_focus_owner() == null and _menu.visible and (event.is_action_pressed("ui_left") \
			or event.is_action_pressed("ui_right") or event.is_action_pressed("ui_up") \
			or event.is_action_pressed("ui_down") or event.is_action_pressed("ui_accept")):
		_start.grab_focus()
		get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("ui_cancel") and (_settings_panel.visible or _how_panel.visible \
			or _credits_panel.visible or _adt_panel.visible):
		get_viewport().set_input_as_handled()
		if _how_panel.visible and _how_view != null and _how_view.is_closing():
			return
		sfx.emit(&"ui_close")
		hide_panels()


## Counts A, D, T typed in a row. Any other key starts over (an A still counts as a fresh first letter).
func _track_cheat(keycode: Key) -> void:
	if keycode == ADT_CHEAT[_cheat_step]:
		_cheat_step += 1
	else:
		_cheat_step = 1 if keycode == ADT_CHEAT[0] else 0
	if _cheat_step == ADT_CHEAT.size():
		_cheat_step = 0
		var focused: Control = get_viewport().gui_get_focus_owner()
		_opener = focused if focused is BaseButton else _start
		show_adt_lab()


# ---------------------------------------------------------------- backdrop

func _build_backdrop() -> void:
	_stage = Control.new()
	_stage.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_stage)
	_add_picture(TitleArt.night_sky())
	_sun_glow = _add_picture(_glow_image())
	var add_mat: CanvasItemMaterial = CanvasItemMaterial.new()
	add_mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_sun_glow.material = add_mat
	_sun_glow.position = Vector2(96.0, 74.0) - _sun_glow.size * 0.5  # a pale moon
	var band: Vector2i = Vector2i(TitleArt.VIEW.x, 190)
	for layer: Image in [
		CloudKit.layer(band, CloudKit.Kind.CUMULUS, 6, 5, CloudKit.Tone.NIGHT, 80, 180, 48),
		CloudKit.layer(band, CloudKit.Kind.CUMULUS, 4, 3, CloudKit.Tone.NIGHT, 40, 120, 96),
	]:
		for i: int in range(2):
			_clouds.append(_add_picture(layer))
	_add_picture(TitleArt.far())
	_add_picture(TitleArt.street())  # the street never shifts: the houses stay put
	for s: Array in STANDERS:
		_add_person(s[0], s[2], Vector2(s[1], s[3]))
	for w: Array in WALKERS:
		var walker: AnimatedSprite2D = _add_person(w[0], &"walk_left" if w[2] < 0.0 else &"walk_right", Vector2(w[1], 304))
		walker.speed_scale = clampf(absf(w[2]) / 18.0, 0.6, 1.6)
		_walkers.append(walker)
		_walker_x.append(w[1])
	_add_picture(TitleArt.wires())
	# far lane drives left, near lane drives right; the aso trots along the near edge, in front of both
	_trike = _add_picture(TitleArt.tricycle())
	var jeep: Image = SceneKit.jeepney(Color("d9453a"), Color("f2c14e"), "KANTO LOVE")
	SceneKit.rim(jeep, Color(Color("fff6cc"), 0.8))
	_jeep = _add_picture(jeep)
	_dog = _add_dog()
	_add_night_tint()
	_stage.add_child(XmasTitle.new())
	_move_street(0.0)


## Multiplies the street (not the sky) with a deep blue, so the daytime houses read as a night street.
func _add_night_tint() -> void:
	var ramp: Gradient = Gradient.new()
	ramp.offsets = PackedFloat32Array([0.0, 0.45, 0.62, 1.0])
	ramp.colors = PackedColorArray([Color.WHITE, Color.WHITE, Color(0.40, 0.46, 0.76), Color(0.34, 0.40, 0.70)])
	var texture: GradientTexture2D = GradientTexture2D.new()
	texture.gradient = ramp
	texture.fill_from = Vector2(0.0, 0.0)
	texture.fill_to = Vector2(0.0, 1.0)
	texture.width = int(ART_VIEW.x)
	texture.height = int(ART_VIEW.y)
	var tint: TextureRect = TextureRect.new()
	tint.texture = texture
	tint.size = ART_VIEW
	tint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var multiply: CanvasItemMaterial = CanvasItemMaterial.new()
	multiply.blend_mode = CanvasItemMaterial.BLEND_MODE_MUL
	tint.material = multiply
	_stage.add_child(tint)


func _glow_image() -> Image:
	var img: Image = Image.create_empty(240, 160, false, Image.FORMAT_RGBA8)
	PixelPaint.glow(img, 120, 80, 118, Color("c9d8ff", 0.35), 0.7, 0.65, 8)
	return img


func _add_picture(img: Image) -> TextureRect:
	var r: TextureRect = TextureRect.new()
	r.texture = ImageTexture.create_from_image(img)
	r.size = r.texture.get_size()
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_stage.add_child(r)
	return r


## An animated sprite whose position is its feet.
func _add_sprite(frames: SpriteFrames, anim: StringName, feet: Vector2) -> AnimatedSprite2D:
	var sprite: AnimatedSprite2D = AnimatedSprite2D.new()
	sprite.sprite_frames = frames
	var frame_size: Vector2 = frames.get_frame_texture(anim, 0).get_size()
	sprite.centered = false
	sprite.offset = Vector2(-floorf(frame_size.x / 2.0), -frame_size.y)
	sprite.position = feet
	_stage.add_child(sprite)
	sprite.play(anim)
	return sprite


func _add_person(look: StringName, anim: StringName, feet: Vector2) -> AnimatedSprite2D:
	return _add_sprite(PixelSprites.character_frames(PixelSprites.preset_look(look)), anim, feet)


func _add_dog() -> AnimatedSprite2D:
	var frames: SpriteFrames = SpriteFrames.new()
	frames.set_animation_speed(&"default", 8.0)
	for i: int in range(4):
		frames.add_frame(&"default", ImageTexture.create_from_image(TitleArt.dog(i)))
	return _add_sprite(frames, &"default", Vector2(_dog_x, 359))


## Scales the 640x360 art to cover the window; the 1280x720 menu is scaled to fit inside it.
func _fit_stage() -> void:
	var s: float = maxf(size.x / ART_VIEW.x, size.y / ART_VIEW.y)
	_stage.scale = Vector2(s, s)
	_stage.position = ((size - ART_VIEW * s) * 0.5).round()
	var u: float = minf(size.x / UI_VIEW.x, size.y / UI_VIEW.y)
	_menu.scale = Vector2(u, u)
	_menu.position = ((size - UI_VIEW * u) * 0.5).round()


func _process(delta: float) -> void:
	# reduced motion: the street, clouds, shine and tagline hold still
	var reduced: bool = PanelAnim.reduced_motion()
	for c: Node in _stage.get_children():
		if c is AnimatedSprite2D:
			c.process_mode = Node.PROCESS_MODE_DISABLED if reduced else Node.PROCESS_MODE_INHERIT
	if reduced:
		delta = 0.0
	_time += delta
	for i: int in range(_clouds.size()):
		@warning_ignore("integer_division")
		var scroll: float = fmod(_time * CLOUD_SPEEDS[i / 2], ART_VIEW.x)
		_clouds[i].position.x = roundf(scroll) - ART_VIEW.x * (i % 2)
	_move_street(delta)
	_sun_glow.modulate.a = 0.55 + sin(_time * 1.3) * 0.25
	# logo shine: a pale diagonal bar sweeps across for 0.9 s every 4.5 s
	var st: float = fmod(_time, SHINE_EVERY) / SHINE_TIME
	_logo_mat.set_shader_parameter("sweep", lerpf(-0.3, 1.3, st) if st < 1.0 and not reduced else 2.0)
	# tagline bob: 2 px up and down, in whole pixels so the text stays crisp
	_tag.position = Vector2(roundf((_tag_holder.size.x - _tag.size.x) * 0.5), 4.0 + roundf(sin(_time * 2.2) * 2.0))


## Walkers, vehicles and the dog. Whoever leaves one side comes back on the other.
func _move_street(delta: float) -> void:
	for i: int in range(_walkers.size()):
		_walker_x[i] = wrapf(_walker_x[i] + WALKERS[i][2] * delta, -30.0, ART_VIEW.x + 30.0)
		_walkers[i].position.x = roundf(_walker_x[i])
	var bump: float = 1.0 if fmod(_time, 0.3) < 0.15 else 0.0
	_jeep_x = wrapf(_jeep_x + JEEP_SPEED * delta, -220.0, ART_VIEW.x + 40.0)
	_jeep.position = Vector2(roundf(_jeep_x), 296.0 + bump)
	_trike_x = wrapf(_trike_x - TRIKE_SPEED * delta, -90.0, ART_VIEW.x + 160.0)
	_trike.position = Vector2(roundf(_trike_x), 285.0 + (1.0 - bump))
	# the aso turns around at either end instead of wrapping
	_dog_x += DOG_SPEED * _dog_dir * delta
	if _dog_x > 610.0 or _dog_x < 30.0:
		_dog_x = clampf(_dog_x, 30.0, 610.0)
		_dog_dir = -_dog_dir
	_dog.flip_h = _dog_dir < 0.0
	_dog.position.x = roundf(_dog_x)


# ---------------------------------------------------------------- menu

func _build_menu() -> void:
	_menu = Control.new()
	_menu.size = UI_VIEW
	_menu.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_menu)

	var painter: LogoArt = LogoArt.new()
	_menu.add_child(painter)
	var logo: TextureRect = TextureRect.new()
	logo.texture = painter.get_texture()
	logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	logo.position = Vector2(578, 36)
	logo.size = Vector2(LogoArt.SIZE) * 2.0
	logo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var shader: Shader = Shader.new()
	shader.code = SHINE_SHADER
	_logo_mat = ShaderMaterial.new()
	_logo_mat.shader = shader
	logo.material = _logo_mat
	_menu.add_child(logo)

	var pixel: Font = KantoTheme.font_ui()

	_tag = PanelContainer.new()
	_tag.add_theme_stylebox_override("panel", KantoTheme.box(Color("23807c"), 3, 8))
	var tag_label: Label = Label.new()
	tag_label.text = "  %s  " % TAGLINE
	tag_label.add_theme_font_override("font", pixel)
	tag_label.add_theme_font_size_override("font_size", 36)
	tag_label.add_theme_color_override("font_color", KantoTheme.CREAM)
	_tag.add_child(tag_label)
	# the tagline lives in a holder so its bob is not undone by a container layout
	_tag_holder = Control.new()
	_tag_holder.position = Vector2(608, 400)
	_tag_holder.size = Vector2(600, 68)
	_tag_holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tag_holder.add_child(_tag)
	_menu.add_child(_tag_holder)

	var column: VBoxContainer = VBoxContainer.new()
	column.position = Vector2(72, 164)
	column.add_theme_constant_override("separation", 20)
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_menu.add_child(column)
	_start = _menu_button("Start", &"orange", func() -> void: start_pressed.emit())
	_continue = _menu_button("Continue", &"teal", func() -> void: continue_pressed.emit())
	var settings_btn: KitMenuButton = _menu_button("Settings", &"dark", func() -> void:
		show_settings()
		settings_pressed.emit())
	var cred: KitMenuButton = _menu_button("Credits", &"dark", func() -> void:
		show_credits()
		credits_pressed.emit())
	var quit: KitMenuButton = _menu_button("Quit", &"dark", func() -> void: quit_pressed.emit())
	_buttons = [_start, _continue, settings_btn, cred, quit]
	for b: KitMenuButton in _buttons:
		_signboard(b, pixel)
		column.add_child(b)
	_wrap_buttons()

	_how_btn = KitIconButton.new()
	_how_btn.icon_name = "help"
	_how_btn.tooltip_text = "How to Play"
	_how_btn.custom_minimum_size = Vector2(60, 60)
	_how_btn.position = Vector2(UI_VIEW.x - 88, UI_VIEW.y - 88)
	for state: String in ["hover", "focus"]:  # red like the signboards, so the focus is easy to find
		_how_btn.add_theme_stylebox_override(state, KantoTheme.classic_box(Color("d9453a"), 3, 0, 6))
	_how_btn.sfx.connect(func(id: StringName) -> void: sfx.emit(id))
	_how_btn.pressed.connect(func() -> void:
		_opener = _how_btn
		show_how_to_play()
		how_to_play_pressed.emit())
	_how_btn.mouse_entered.connect(func() -> void:
		if _how_btn.is_visible_in_tree():
			_how_btn.grab_focus())
	_how_btn.mouse_exited.connect(func() -> void:
		if _how_btn.has_focus():
			_how_btn.release_focus())
	_menu.add_child(_how_btn)


## Left-column look: a cream signboard that turns jeepney red when it has focus.
func _signboard(b: KitMenuButton, font: Font) -> void:
	b.custom_minimum_size = Vector2(330, 60)
	b.add_theme_font_override("font", font)
	b.add_theme_font_size_override("font_size", 36)
	var red: Color = Color("d9453a")
	b.classic_ring = true
	# the shared theme outlines and shadows button text; the old title look had neither
	b.add_theme_constant_override("outline_size", 0)
	b.add_theme_constant_override("shadow_offset_x", 0)
	b.add_theme_constant_override("shadow_offset_y", 0)
	b.add_theme_stylebox_override("normal", KantoTheme.classic_box(KantoTheme.CREAM, 3, 0, 6))
	for state: String in ["hover", "focus", "pressed"]:
		b.add_theme_stylebox_override(state, KantoTheme.classic_box(red.darkened(0.12) if state == "pressed" else red, 3, 0, 6))
	b.add_theme_stylebox_override("disabled", KantoTheme.classic_box(Color("d8cdb4"), 1, 0, 6))
	b.add_theme_color_override("font_color", KantoTheme.INK)
	for state: String in ["font_hover_color", "font_focus_color", "font_pressed_color", "font_hover_pressed_color"]:
		b.add_theme_color_override(state, KantoTheme.CREAM)
	b.add_theme_color_override("font_disabled_color", Color("8d7f6a"))


func _menu_button(text: String, tone: StringName, on_press: Callable) -> KitMenuButton:
	var b: KitMenuButton = KitMenuButton.new()
	b.text = text
	b.tone = tone
	b.custom_minimum_size = Vector2(340, 56)
	b.sfx.connect(func(id: StringName) -> void: sfx.emit(id))
	b.pressed.connect(func() -> void:
		if b.name != &"Close":
			_opener = b
		on_press.call())
	b.mouse_entered.connect(func() -> void:
		if not b.disabled and b.is_visible_in_tree():
			b.grab_focus())  # one highlighted button at a time, mouse and keyboard agree
	b.mouse_exited.connect(func() -> void:
		if b.has_focus():
			b.release_focus())
	return b


## Up/down (and left/right) walk the column and wrap at both ends; the disabled Continue is skipped.
func _wrap_buttons() -> void:
	var live: Array[Control] = []
	for b: KitMenuButton in _buttons:
		if not b.disabled:
			live.append(b)
	if _how_btn != null:
		live.append(_how_btn)  # the ? in the corner, or a gamepad could never reach it
	for i: int in range(live.size()):
		var prev: NodePath = live[i].get_path_to(live[(i - 1 + live.size()) % live.size()])
		var next: NodePath = live[i].get_path_to(live[(i + 1) % live.size()])
		live[i].focus_neighbor_left = prev
		live[i].focus_neighbor_top = prev
		live[i].focus_neighbor_right = next
		live[i].focus_neighbor_bottom = next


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
	var close: KitMenuButton = _menu_button("Back", &"teal", func() -> void:
		sfx.emit(&"ui_close")
		hide_panels())
	close.name = "Close"
	close.custom_minimum_size = Vector2(220, 52)
	close.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	for side: StringName in [&"focus_neighbor_left", &"focus_neighbor_right", &"focus_neighbor_top", &"focus_neighbor_bottom"]:
		close.set(side, NodePath("."))  # the only button: arrows keep focus on it
	box.add_child(close)
	add_child(root)
	root.hide()
	return [root, body]


func _build_settings() -> Control:
	var root: Control = Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	var dim: ColorRect = ColorRect.new()
	dim.color = Color(0.08, 0.03, 0.1, 0.6)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(dim)
	_settings_view = SettingsView.new()
	_settings_view.sfx.connect(func(id: StringName) -> void: sfx.emit(id))
	_settings_view.back_pressed.connect(hide_panels)
	root.add_child(_settings_view)
	add_child(root)
	root.hide()
	return root


func _build_how_to_play() -> Control:
	var root: Control = Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	var dim: ColorRect = ColorRect.new()
	dim.color = Color(0.08, 0.03, 0.1, 0.6)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(dim)
	_how_view = HowToPlayView.new()
	_how_view.sfx.connect(func(id: StringName) -> void: sfx.emit(id))
	_how_view.back_pressed.connect(hide_panels)
	root.add_child(_how_view)
	add_child(root)
	root.hide()
	return root


func _build_adt_lab() -> Control:
	var root: Control = Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	var dim: ColorRect = ColorRect.new()
	dim.color = Color(0.08, 0.03, 0.1, 0.6)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(dim)
	_adt_view = AdtLabView.new()
	_adt_view.sfx.connect(func(id: StringName) -> void:
		if id == &"ui_close":
			_adt_closed_sfx = true
		sfx.emit(id))
	_adt_view.back_pressed.connect(func() -> void:
		if not _adt_closed_sfx:
			sfx.emit(&"ui_close")
		_adt_closed_sfx = false
		hide_panels())
	root.add_child(_adt_view)
	add_child(root)
	root.hide()
	return root


func _build_credits() -> Control:
	var root: Control = Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	var dim: ColorRect = ColorRect.new()
	dim.color = Color(0.08, 0.03, 0.1, 0.6)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(dim)
	_credits_view = CreditsView.new()
	_credits_view.sfx.connect(func(id: StringName) -> void: sfx.emit(id))
	_credits_view.back_pressed.connect(hide_panels)
	root.add_child(_credits_view)
	add_child(root)
	root.hide()
	return root
