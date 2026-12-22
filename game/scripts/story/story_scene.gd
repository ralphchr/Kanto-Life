extends Control
## Visual-only story scene (Until Then style): a layered 2D painting, a caption box with a typewriter effect.
##   show_scene(&"intro" | &"ending" | &"champion_<kid>")  builds the painting (takes a moment: it is generated in code)
##   show_caption(text, speaker)           types the line; caption_finished when fully shown
##   finish_caption()                      jump to the end of the line
##   advance_hint(visible)                 blinking key cap
## Signals: caption_finished, advance_pressed (accept/click after the line is done), skip_pressed (Skip / Esc).

signal caption_finished
signal advance_pressed
signal skip_pressed
signal sfx(id: StringName)

const ART_VIEW: Vector2 = Vector2(640, 360)
const MARGIN_X: float = 8.0
const CHARS_PER_SECOND: float = 40.0
const BAR_H: float = 30.0
const DIALOG_DIR: String = "res://ui/kanto_ui_1080p/dialogue/"
const DIALOG_LAYER: int = 20
const BOX_POS: Vector2 = Vector2(60, 822)
const BOX_SIZE: Vector2 = Vector2(1800, 237)
const TAG_POS: Vector2 = Vector2(112, 787)
const TAG_HEIGHT: float = 78.0
const TAG_PAD_X: float = 61.0
const TEXT_POS: Vector2 = Vector2(126, 879)
const TEXT_SIZE: Vector2 = Vector2(1458, 114)
const TEXT_LINE_PITCH: float = 57.0
const KEY_SPACE_POS: Vector2 = Vector2(1660, 960)
const ARROW_POS: Vector2 = Vector2(1780, 970)
const ARROW_BOB_PX: float = 3.0
const ARROW_BOB_PERIOD: float = 0.5
const COL_INK: Color = Color("2b1d14")
const COL_CREAM: Color = Color("fbefd5")

const DEMO_LINES: Dictionary = {
	&"intro": Dialogue.INTRO,
	&"ending": Dialogue.ENDING,
}

var kind: StringName = &""
var _stage: Control
var _layers: Array[Dictionary] = []  # {nodes: Array[TextureRect], textures, factor, fps, motion}
var _dialog_layer: CanvasLayer
var _dialog_root: Control
var _box: TextureRect
var _speaker_tag: NinePatchRect
var _speaker: Label
var _speaker_font: Font
var _text: Label
var _key_space: TextureRect
var _arrow: TextureRect
var _time: float = 0.0
var _chars: float = 0.0
var _typing: bool = false
var _hint_on: bool = false
var _demo_run: int = 0


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	KitTheme.apply(self)
	clip_contents = true
	var black: ColorRect = ColorRect.new()
	black.color = Color("0b0710")
	black.set_anchors_preset(Control.PRESET_FULL_RECT)
	black.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(black)
	_stage = Control.new()
	_stage.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_stage)
	_build_overlay()
	visibility_changed.connect(func() -> void:
		if _dialog_layer != null:
			_dialog_layer.visible = is_visible_in_tree())
	resized.connect(_layout)
	_layout()
	if get_tree().current_scene == self:
		demo()


# ---------------------------------------------------------------- public

func show_scene(scene_kind: StringName) -> void:
	kind = scene_kind
	_time = 0.0
	for child: Node in _stage.get_children():
		child.queue_free()
	_layers.clear()
	for layer: Dictionary in StoryArt.layers(kind):
		_add_layer(layer)
	var lights: XmasTitle = XmasTitle.new()  # string lights and drifting lantern lights over every story scene
	lights.with_stars = false
	lights.with_parol = false
	lights.position = Vector2(-MARGIN_X, 0.0)
	_stage.add_child(lights)
	_dialog_root.hide()
	_hint_on = false
	_stage.modulate.a = 0.0
	create_tween().tween_property(_stage, "modulate:a", 1.0, 0.8)
	sfx.emit(&"story_sting_ending" if kind == &"ending" else &"story_sting_intro")


func show_caption(text: String, speaker: String = "") -> void:
	_text.text = text
	_text.visible_characters = 0
	var has_speaker: bool = speaker != ""
	_speaker_tag.visible = has_speaker
	if has_speaker:
		_speaker.text = speaker
		var text_w: float = _speaker_font.get_string_size(speaker, HORIZONTAL_ALIGNMENT_LEFT, -1, 33).x
		var tag_w: float = roundf(text_w + TAG_PAD_X)
		_speaker_tag.position = TAG_POS
		_speaker_tag.size = Vector2(tag_w, TAG_HEIGHT)
		_speaker.position = Vector2(5, 5)
		_speaker.size = Vector2(tag_w - 10.0, 61.0)
	_dialog_root.show()
	_chars = 0.0
	_typing = true
	advance_hint(false)


func finish_caption() -> void:
	if not _typing:
		return
	_typing = false
	_text.visible_characters = -1
	advance_hint(true)
	caption_finished.emit()


func advance_hint(shown: bool) -> void:
	_hint_on = shown
	_key_space.visible = shown
	_arrow.visible = shown
	if shown:
		_arrow.position = ARROW_POS


## Plays the two sample lines of one scene, or (no argument) the intro and then the ending.
func demo(scene_kind: StringName = &"") -> void:
	_demo_run += 1
	var run: int = _demo_run
	var kinds: Array[StringName] = [scene_kind] if scene_kind != &"" else StoryArt.KINDS
	for k: StringName in kinds:
		show_scene(k)
		await get_tree().create_timer(1.0).timeout
		for line: String in DEMO_LINES[k]:
			if run != _demo_run:
				return
			show_caption(line, Dialogue.SPEAKER_ME)
			if _typing:
				await caption_finished
			advance_hint(true)
			await get_tree().create_timer(2.2).timeout
		if run != _demo_run:
			return


# ---------------------------------------------------------------- build

func _add_layer(layer: Dictionary) -> void:
	var textures: Array[ImageTexture] = []
	for img: Image in layer["frames"]:
		textures.append(ImageTexture.create_from_image(img))
	var nodes: Array[TextureRect] = []
	var copies: int = 2 if layer["motion"] == &"scroll" else 1
	var mat: CanvasItemMaterial = null
	if layer["add"]:
		mat = CanvasItemMaterial.new()
		mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	for i: int in range(copies):
		var r: TextureRect = TextureRect.new()
		r.name = String(layer["name"]) + str(i)
		r.texture = textures[0]
		r.size = textures[0].get_size()
		r.position = Vector2(-MARGIN_X, 0)
		r.mouse_filter = Control.MOUSE_FILTER_IGNORE
		r.material = mat
		_stage.add_child(r)
		nodes.append(r)
	_layers.append({"nodes": nodes, "textures": textures, "factor": layer["factor"], "fps": layer["fps"], "motion": layer["motion"]})


func _build_overlay() -> void:
	for top: bool in [true, false]:
		var bar: ColorRect = ColorRect.new()
		bar.color = Color("0b0710")
		bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		bar.set_anchors_preset(Control.PRESET_TOP_WIDE if top else Control.PRESET_BOTTOM_WIDE)
		if top:
			bar.offset_bottom = BAR_H
		else:
			bar.offset_top = -BAR_H
		add_child(bar)

	var skip: Button = Button.new()
	skip.text = "Skip"
	skip.theme_type_variation = &"BigDark"
	skip.add_theme_font_override("font", KantoTheme.font_ui())
	skip.add_theme_font_size_override("font_size", 30)
	skip.focus_mode = Control.FOCUS_NONE
	skip.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	skip.offset_left = -152
	skip.offset_right = -20
	skip.offset_top = BAR_H + 12
	skip.offset_bottom = BAR_H + 76
	skip.pressed.connect(func() -> void:
		sfx.emit(&"ui_cancel")
		skip_pressed.emit())
	add_child(skip)

	_dialog_layer = CanvasLayer.new()
	_dialog_layer.name = "DialogueLayer"
	_dialog_layer.layer = DIALOG_LAYER
	add_child(_dialog_layer)

	_dialog_root = Control.new()
	_dialog_root.name = "DialogueRoot"
	_dialog_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_dialog_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_dialog_root.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_dialog_root.hide()
	_dialog_layer.add_child(_dialog_root)

	_box = TextureRect.new()
	_box.name = "WoodBox"
	_box.texture = load(DIALOG_DIR + "dialog_box_wood.png") as Texture2D
	_box.stretch_mode = TextureRect.STRETCH_KEEP
	_box.position = BOX_POS
	_box.size = BOX_SIZE
	_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_dialog_root.add_child(_box)

	_speaker_tag = NinePatchRect.new()
	_speaker_tag.name = "NameTag"
	_speaker_tag.texture = load(DIALOG_DIR + "name_tag_orange_9slice.png") as Texture2D
	_speaker_tag.position = TAG_POS
	_speaker_tag.size = Vector2(156, TAG_HEIGHT)
	_speaker_tag.patch_margin_left = 12
	_speaker_tag.patch_margin_top = 15
	_speaker_tag.patch_margin_right = 12
	_speaker_tag.patch_margin_bottom = 24
	_speaker_tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_dialog_root.add_child(_speaker_tag)

	_speaker_font = KantoTheme.font_ui()
	_speaker = Label.new()
	_speaker.name = "NameLabel"
	_speaker.position = Vector2(5, 5)
	_speaker.size = Vector2(146, 61)
	_speaker.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_speaker.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_speaker.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_speaker.add_theme_font_override("font", _speaker_font)
	_speaker.add_theme_font_size_override("font_size", 33)
	_speaker.add_theme_color_override("font_color", Color.WHITE)
	_speaker.add_theme_color_override("font_outline_color", COL_INK)
	_speaker.add_theme_constant_override("outline_size", 6)
	_speaker.add_theme_color_override("font_shadow_color", COL_INK)
	_speaker.add_theme_constant_override("shadow_offset_x", 0)
	_speaker.add_theme_constant_override("shadow_offset_y", 4)
	_speaker.add_theme_constant_override("shadow_outline_size", 6)
	_speaker_tag.add_child(_speaker)

	var text_font: Font = KantoTheme.font_ui_semibold()
	var line_sp: int = int(roundf(TEXT_LINE_PITCH - text_font.get_height(36)))
	_text = Label.new()
	_text.name = "BodyText"
	_text.position = TEXT_POS
	_text.size = TEXT_SIZE
	_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_text.max_lines_visible = 2
	# lay the whole line out first so words do not jump to the next row while typing
	_text.visible_characters_behavior = TextServer.VC_CHARS_AFTER_SHAPING
	_text.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_text.add_theme_font_override("font", text_font)
	_text.add_theme_font_size_override("font_size", 36)
	_text.add_theme_color_override("font_color", COL_CREAM)
	_text.add_theme_constant_override("outline_size", 0)
	_text.add_theme_color_override("font_shadow_color", COL_INK)
	_text.add_theme_constant_override("shadow_offset_x", 0)
	_text.add_theme_constant_override("shadow_offset_y", 4)
	_text.add_theme_constant_override("shadow_outline_size", 0)
	_text.add_theme_constant_override("line_spacing", line_sp)
	_dialog_root.add_child(_text)

	_key_space = TextureRect.new()
	_key_space.name = "KeySpace"
	_key_space.texture = load(DIALOG_DIR + "key_space.png") as Texture2D
	_key_space.stretch_mode = TextureRect.STRETCH_KEEP
	_key_space.position = KEY_SPACE_POS
	_key_space.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_key_space.hide()
	_dialog_root.add_child(_key_space)

	_arrow = TextureRect.new()
	_arrow.name = "ContinueArrow"
	_arrow.texture = load(DIALOG_DIR + "continue_arrow.png") as Texture2D
	_arrow.stretch_mode = TextureRect.STRETCH_KEEP
	_arrow.position = ARROW_POS
	_arrow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_arrow.hide()
	_dialog_root.add_child(_arrow)


## Scales the 640x360 art to cover the window. The dialogue box uses fixed 1080p pixel positions.
func _layout() -> void:
	var s: float = maxf(size.x / ART_VIEW.x, size.y / ART_VIEW.y)
	_stage.scale = Vector2(s, s)
	_stage.position = ((size - ART_VIEW * s) * 0.5).round()


# ---------------------------------------------------------------- run

func _process(delta: float) -> void:
	_time += delta
	for layer: Dictionary in _layers:
		var nodes: Array[TextureRect] = layer["nodes"]
		var textures: Array[ImageTexture] = layer["textures"]
		var fps: float = layer["fps"]
		if fps > 0.0 and not PanelAnim.reduced_motion():
			nodes[0].texture = textures[int(_time * fps) % textures.size()]
		nodes[0].position.x = -MARGIN_X
	if _typing:
		var before: int = int(_chars)
		_chars += delta * CHARS_PER_SECOND
		if int(_chars) >= _text.get_total_character_count():
			finish_caption()
		else:
			_text.visible_characters = int(_chars)
			@warning_ignore("integer_division")
			if int(_chars) / 3 != before / 3:
				sfx.emit(&"story_text_blip")
	if _hint_on:
		var bob: float = 0.0 if PanelAnim.reduced_motion() else (ARROW_BOB_PX if fmod(_time, ARROW_BOB_PERIOD) >= ARROW_BOB_PERIOD * 0.5 else 0.0)
		_arrow.position.y = ARROW_POS.y + bob


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		skip_pressed.emit()
		return
	var click: bool = event is InputEventMouseButton and (event as InputEventMouseButton).pressed \
		and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT
	if _dialog_root.visible and (click or event.is_action_pressed("ui_accept") or event.is_action_pressed("interact")):
		get_viewport().set_input_as_handled()
		if _typing:
			finish_caption()
		else:
			sfx.emit(&"ui_click")
			advance_pressed.emit()
