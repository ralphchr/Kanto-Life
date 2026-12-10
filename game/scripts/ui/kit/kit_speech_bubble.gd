class_name KitSpeechBubble
extends SubViewport
## NPC speech bubble rendered to a texture, for Sprite3D / Label3D-style use over a character's head.
##   var b := KitSpeechBubble.new(); add_child(b); b.set_text("Bili na!")
##   await b.texture_ready; sprite3d.texture = b.get_texture(); sprite3d.texture_filter = NEAREST
## Nine-patch frame (2px ink outline, notched corners) + a tail pointing down. Size follows the text.

signal texture_ready

const MAX_TEXT_WIDTH: float = 260.0

var _root: Control
var _panel: PanelContainer
var _label: Label
var _tail: TextureRect


func _init() -> void:
	transparent_bg = true
	disable_3d = true
	render_target_update_mode = SubViewport.UPDATE_ALWAYS
	size = Vector2i(64, 64)


func _ready() -> void:
	_root = Control.new()
	KitTheme.apply(_root)
	add_child(_root)
	_panel = PanelContainer.new()
	_panel.theme_type_variation = &"Bubble"
	_root.add_child(_panel)
	_label = Label.new()
	_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label.add_theme_constant_override("line_spacing", -4)
	_panel.add_child(_label)
	_tail = TextureRect.new()
	_tail.texture = KitArt.bubble_tail()
	_tail.stretch_mode = TextureRect.STRETCH_KEEP
	_root.add_child(_tail)


## Sets the line and resizes the viewport to fit. Emits texture_ready when the new size is in place.
func set_text(text: String) -> void:
	if _label == null:
		await ready
	var f: Font = KantoTheme.font_read()
	var w: float = clampf(f.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, KantoTheme.FS_BODY).x + 2.0, 40.0, MAX_TEXT_WIDTH)
	_label.text = text
	_label.custom_minimum_size = Vector2(w, 0.0)
	_panel.reset_size()
	await get_tree().process_frame
	var ps: Vector2 = _panel.get_combined_minimum_size()
	_panel.size = ps
	var tail_size: Vector2 = _tail.texture.get_size()
	_tail.position = Vector2(roundf(ps.x * 0.5 - tail_size.x * 0.5), ps.y - 2.0)
	size = Vector2i(int(ps.x), int(ps.y + tail_size.y - 2.0))
	await get_tree().process_frame
	texture_ready.emit()
