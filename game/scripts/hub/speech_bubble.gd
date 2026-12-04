class_name SpeechBubble
extends Node3D
## One-line billboard bark shown when the player is within ~3 units.
## Attached from npc_patrol.gd; zero per-frame allocations.

const SHOW_RADIUS: float = 3.2
const HIDE_RADIUS: float = 3.6

var npc_id: StringName = &"buboy"

var _label: Label3D = null
var _bg: Sprite3D = null
var _player: Node3D = null
var _line_index: int = 0
var _showing: bool = false


func _ready() -> void:
	position = Vector3(0.0, 2.05, 0.0)
	_bg = Sprite3D.new()
	_bg.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_bg.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	_bg.pixel_size = 0.015
	_bg.shaded = false
	_bg.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_bg.texture = _bubble_bg_tex()
	_bg.render_priority = 10
	add_child(_bg)

	_label = Label3D.new()
	_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_label.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	_label.pixel_size = 0.0075
	_label.font = KantoTheme.font_read()
	_label.font_size = 30
	_label.modulate = PixelTextures.CHALK
	_label.outline_modulate = PixelTextures.INK
	_label.outline_size = 2
	_label.shaded = false
	_label.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_label.render_priority = 11
	add_child(_label)
	visible = false


func _process(_delta: float) -> void:
	if _player == null or not is_instance_valid(_player):
		_player = get_tree().get_first_node_in_group(&"player") as Node3D
		if _player == null:
			var hub: Node = get_tree().current_scene
			if hub != null:
				_player = hub.get_node_or_null("Player") as Node3D
		if _player == null:
			return

	var dist: float = global_position.distance_to(_player.global_position + Vector3(0.0, 1.5, 0.0))
	if not _showing and dist <= SHOW_RADIUS:
		_showing = true
		_advance_line()
		visible = true
	elif _showing and dist >= HIDE_RADIUS:
		_showing = false
		visible = false


func _current_phase() -> StringName:
	var hub: Node = get_tree().current_scene
	if hub != null:
		var gs: Variant = hub.get("_game_state")
		if gs is Object:
			var s: Dictionary = (gs as Object).call("get_hud_summary")
			if bool(s.get("is_night", false)):
				return &"night"
			if float(s.get("time_of_day", 0.0)) >= 0.55:
				return &"sunset"
	return &"afternoon"


func _advance_line() -> void:
	var pool: Array[String] = Dialogue.get_barks(npc_id, _current_phase())
	var text: String = pool[_line_index % pool.size()]
	_line_index += 1
	_label.text = text
	var width_px: float = maxf(64.0, float(text.length()) * 9.0 + 16.0)
	_bg.scale = Vector3(width_px / 64.0, 1.0, 1.0)


static func _bubble_bg_tex() -> ImageTexture:
	var img: Image = Image.create(64, 20, false, Image.FORMAT_RGBA8)
	img.fill(Color(0.10, 0.06, 0.14, 0.88))
	for x: int in range(64):
		img.set_pixel(x, 0, PixelTextures.CHALK)
		img.set_pixel(x, 19, PixelTextures.CHALK)
	for y: int in range(20):
		img.set_pixel(0, y, PixelTextures.CHALK)
		img.set_pixel(63, y, PixelTextures.CHALK)
	return ImageTexture.create_from_image(img)
