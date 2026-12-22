extends Control
## Character gallery: shows every preset character in 4 directions (idle + walk) at 1x and 4x,
## on cream and road backgrounds, plus a night-tinted row and silhouette toggle.

const IDS: Array[StringName] = [
	&"player", &"buboy", &"tisoy", &"ineng", &"cg",
	&"aling_nena", &"mom", &"lola", &"mang_tonyo", &"vendor", &"tambay", &"tito",
	&"crowd_0", &"crowd_1", &"crowd_2", &"crowd_3",
	&"customer_0", &"customer_1", &"customer_2", &"customer_3",
	&"jogger", &"kite_kid",
]
const DIRS: Array[StringName] = [&"idle_down", &"idle_up", &"idle_left", &"idle_right", &"walk_down", &"walk_left"]

@onready var _rows: VBoxContainer = %Rows
@onready var _sil_btn: CheckButton = %SilhouetteToggle

var _silhouette: bool = false


func _ready() -> void:
	_rebuild()


func set_silhouette(on: bool) -> void:
	_silhouette = on
	if _sil_btn != null:
		_sil_btn.button_pressed = on
	_rebuild()


func _on_silhouette_toggled(toggled_on: bool) -> void:
	_silhouette = toggled_on
	_rebuild()


func _rebuild() -> void:
	for child: Node in _rows.get_children():
		child.queue_free()

	for idx: int in range(IDS.size()):
		var id: StringName = IDS[idx]
		var look: CharacterLook = PixelSprites.preset_look(id)
		var frames: SpriteFrames = PixelSprites.character_frames(look)

		var row_panel: PanelContainer = PanelContainer.new()
		var style: StyleBoxFlat = StyleBoxFlat.new()
		style.bg_color = PixelTextures.CONCRETE if idx % 2 == 1 else PixelTextures.CHALK
		row_panel.add_theme_stylebox_override("panel", style)

		var hbox: HBoxContainer = HBoxContainer.new()
		hbox.add_theme_constant_override("separation", 10)
		row_panel.add_child(hbox)

		var name_lbl: Label = Label.new()
		name_lbl.text = String(id).to_upper()
		name_lbl.custom_minimum_size = Vector2(90, 0)
		name_lbl.add_theme_color_override("font_color", PixelTextures.INK)
		hbox.add_child(name_lbl)

		# 1x idle_down
		var tex_1x: Texture2D = frames.get_frame_texture(&"idle_down", 0)
		hbox.add_child(_make_tex_rect(tex_1x, 1.0, Color.WHITE))

		# 4x all directions + walk
		for anim: StringName in DIRS:
			var frame_idx: int = 1 if String(anim).begins_with("walk") else 0
			var tex: Texture2D = frames.get_frame_texture(anim, frame_idx)
			hbox.add_child(_make_tex_rect(tex, 2.0, Color.WHITE))

		# Night-tinted 2x sample
		hbox.add_child(_make_tex_rect(tex_1x, 2.0, Color(0.62, 0.66, 0.9)))

		_rows.add_child(row_panel)


func _make_tex_rect(tex: Texture2D, scale_mult: float, tint: Color) -> TextureRect:
	var rect: TextureRect = TextureRect.new()
	rect.texture = tex
	rect.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	rect.custom_minimum_size = Vector2(24.0 * scale_mult, 48.0 * scale_mult)
	rect.modulate = Color(0.05, 0.05, 0.05, 1.0) if _silhouette else tint
	return rect
