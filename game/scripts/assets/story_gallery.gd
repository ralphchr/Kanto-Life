extends Control
## Both story paintings side by side (flattened first frames). Click a painting to play it full screen.

const STORY: PackedScene = preload("res://scenes/story/story_scene.tscn")


func _ready() -> void:
	KitTheme.apply(self)
	var bg: Panel = Panel.new()
	bg.add_theme_stylebox_override("panel", KantoTheme.checker_bg())
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var row: HBoxContainer = HBoxContainer.new()
	row.set_anchors_preset(Control.PRESET_FULL_RECT)
	row.offset_left = 20
	row.offset_right = -20
	row.add_theme_constant_override("separation", 20)
	add_child(row)
	for kind: StringName in StoryArt.KINDS:
		var col: VBoxContainer = VBoxContainer.new()
		col.alignment = BoxContainer.ALIGNMENT_CENTER
		col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(col)
		var title: Label = Label.new()
		title.text = String(kind)
		title.theme_type_variation = &"OnBar"
		title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		col.add_child(title)
		var art: TextureRect = TextureRect.new()
		art.texture = ImageTexture.create_from_image(flatten(kind))
		art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		art.custom_minimum_size = Vector2(0, 340)
		art.gui_input.connect(func(event: InputEvent) -> void:
			if event is InputEventMouseButton and (event as InputEventMouseButton).pressed:
				play(kind))
		col.add_child(art)
		var button: Button = Button.new()
		button.text = "Play " + String(kind)
		button.pressed.connect(func() -> void: play(kind))
		col.add_child(button)


## Every non-additive layer's first frame, composited.
static func flatten(kind: StringName) -> Image:
	var out: Image = Image.create_empty(StoryArt.SIZE.x, StoryArt.SIZE.y, false, Image.FORMAT_RGBA8)
	for layer: Dictionary in StoryArt.layers(kind):
		if not layer["add"]:
			var img: Image = (layer["frames"] as Array)[0]
			out.blend_rect(img, Rect2i(Vector2i.ZERO, img.get_size()), Vector2i.ZERO)
	return out


func play(kind: StringName) -> void:
	var scene: Control = STORY.instantiate()
	add_child(scene)
	scene.skip_pressed.connect(scene.queue_free)
	scene.demo(kind)
