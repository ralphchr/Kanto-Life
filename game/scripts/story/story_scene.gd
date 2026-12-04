extends Control
## Visual-only story scene (Until Then style): a layered 2D painting, a caption box with a typewriter effect.
##   show_scene(&"intro" | &"ending")      builds the painting (takes a moment: it is generated in code)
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
const CHARS_PER_SECOND: float = 34.0
const BAR_H: float = 30.0
const BOX_H: float = 100.0

const DEMO_LINES: Dictionary = {
	&"intro": ["Bakasyon na! Isang buong tag-init sa kanto.", "May ₱50 at 10 pogs ako. Sapat na iyon... sa ngayon."],
	&"ending": ["Kumpleto na ang album!", "Pinakamasayang bakasyon ng buhay ko."],
}

var kind: StringName = &""
var _stage: Control
var _layers: Array[Dictionary] = []  # {nodes: Array[TextureRect], textures, factor, fps, motion}
var _box: PanelContainer
var _speaker_tag: PanelContainer
var _speaker: Label
var _text: Label
var _hint: HBoxContainer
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
	_box.hide()
	_hint_on = false
	_stage.modulate.a = 0.0
	create_tween().tween_property(_stage, "modulate:a", 1.0, 0.8)
	sfx.emit(&"story_sting_ending" if kind == &"ending" else &"story_sting_intro")


func show_caption(text: String, speaker: String = "") -> void:
	_text.text = text
	_text.visible_characters = 0
	_speaker.text = speaker
	_speaker_tag.visible = speaker != ""
	_box.show()
	_chars = 0.0
	_typing = true
	advance_hint(false)


func finish_caption() -> void:
	if not _typing:
		return
	_typing = false
	_text.visible_characters = -1
	caption_finished.emit()


func advance_hint(shown: bool) -> void:
	_hint_on = shown
	_hint.modulate.a = 1.0 if shown else 0.0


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
			show_caption(line, "Ako")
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
	skip.add_theme_font_override("font", KantoTheme.font_read())
	skip.add_theme_font_size_override("font_size", KantoTheme.FS_BODY)
	skip.focus_mode = Control.FOCUS_NONE
	skip.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	skip.offset_left = -124
	skip.offset_right = -16
	skip.offset_top = BAR_H + 10
	skip.offset_bottom = BAR_H + 54
	skip.pressed.connect(func() -> void:
		sfx.emit(&"ui_cancel")
		skip_pressed.emit())
	add_child(skip)

	_box = PanelContainer.new()
	_box.theme_type_variation = &"Toast"
	_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_box)
	var margin: MarginContainer = MarginContainer.new()
	for side: String in ["left", "right"]:
		margin.add_theme_constant_override("margin_" + side, 18)
	margin.add_theme_constant_override("margin_top", 6)
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_box.add_child(margin)
	var col: VBoxContainer = VBoxContainer.new()
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	margin.add_child(col)
	_text = Label.new()
	_text.theme_type_variation = &"Caption"
	_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_text.size_flags_vertical = Control.SIZE_EXPAND_FILL
	# lay the whole line out first so words do not jump to the next row while typing
	_text.visible_characters_behavior = TextServer.VC_CHARS_AFTER_SHAPING
	col.add_child(_text)
	_hint = HBoxContainer.new()
	_hint.alignment = BoxContainer.ALIGNMENT_END
	_hint.add_theme_constant_override("separation", 8)
	_hint.add_child(PixelIcons.key_cap("Space"))
	_hint.add_child(PixelIcons.rect("right", 2))
	_hint.get_child(1).modulate = Color(3.0, 2.6, 1.6)
	_hint.modulate.a = 0.0
	col.add_child(_hint)

	_speaker_tag = PanelContainer.new()
	_speaker_tag.theme_type_variation = &"Banner"
	_speaker_tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_speaker = Label.new()
	_speaker.theme_type_variation = &"OnDark"
	_speaker_tag.add_child(_speaker)
	var holder: Control = Control.new()  # lets the name tag float above the panel
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.add_child(_speaker_tag)
	_box.add_child(holder)
	_speaker_tag.position = Vector2(8, -30)
	_box.hide()


## Scales the 640x360 art to cover the window and places the caption box above the bottom bar.
func _layout() -> void:
	var s: float = maxf(size.x / ART_VIEW.x, size.y / ART_VIEW.y)
	_stage.scale = Vector2(s, s)
	_stage.position = ((size - ART_VIEW * s) * 0.5).round()
	var w: float = minf(940.0, size.x - 80.0)
	_box.size = Vector2(w, BOX_H)
	_box.position = Vector2(roundf((size.x - w) * 0.5), size.y - BOX_H - 12)


# ---------------------------------------------------------------- run

func _process(delta: float) -> void:
	_time += delta
	var drift: float = sin(_time * 0.21) * 3.0
	for layer: Dictionary in _layers:
		var nodes: Array[TextureRect] = layer["nodes"]
		var textures: Array[ImageTexture] = layer["textures"]
		var fps: float = layer["fps"]
		if fps > 0.0:
			nodes[0].texture = textures[int(_time * fps) % textures.size()]
		var x: float = -MARGIN_X - clampf(drift * float(layer["factor"]), -MARGIN_X, MARGIN_X)
		match layer["motion"]:
			&"scroll":
				var w: float = textures[0].get_width()
				var off: float = fmod(_time * 3.0, w)
				nodes[0].position.x = off
				nodes[1].position.x = off - w
			&"depart":
				# pulls away slowly at first, then faster, climbing a little toward the horizon
				var t: float = maxf(_time - 0.6, 0.0)
				var d: float = 7.0 * t + 4.0 * t * t
				nodes[0].position = Vector2(roundf(-MARGIN_X + d), -roundf(minf(d * 0.03, 10.0)))
			_:
				nodes[0].position.x = x
	if _typing:
		var before: int = int(_chars)
		_chars += delta * CHARS_PER_SECOND
		if int(_chars) >= _text.get_total_character_count():
			finish_caption()
		else:
			_text.visible_characters = int(_chars)
			if int(_chars) / 3 != before / 3:
				sfx.emit(&"story_text_blip")
	if _hint_on:
		_hint.modulate.a = 1.0 if fmod(_time, 0.9) < 0.6 else 0.25


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		skip_pressed.emit()
		return
	var click: bool = event is InputEventMouseButton and (event as InputEventMouseButton).pressed \
		and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT
	if _box.visible and (click or event.is_action_pressed("ui_accept") or event.is_action_pressed("interact")):
		get_viewport().set_input_as_handled()
		if _typing:
			finish_caption()
		else:
			sfx.emit(&"ui_click")
			advance_pressed.emit()
