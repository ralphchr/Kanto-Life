extends Control
## Pad-paper + stickers Kanto Street Map overlay: shows map_board, place pins/tags, and player pin.

signal closed

const MAP_DIR := "res://ui/kanto_ui_final/map/"
const SHARED_DIR := "res://ui/kanto_ui_final/shared/"
const MAP_AREA := Rect2(338.0, 202.0, 648.0, 278.0)

var _spots: Array[Dictionary] = []
var _player_pos: Vector3 = Vector3.ZERO
var _has_player_pos: bool = false
var _pin_you: TextureRect = null
var _tag_you: TextureRect = null
var _back_btn: TextureButton = null


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST

	var dim := ColorRect.new()
	dim.color = Color(0.08, 0.03, 0.1, 0.6)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(dim)

	# Draw order: page first, then title, then board, then pins & tags
	_add_tex(MAP_DIR + "map_page.png", 224, 90)
	_add_tex(MAP_DIR + "map_title.png", 425, 81)
	_add_tex(MAP_DIR + "map_board.png", 331, 195)

	# Place pins & centered tags
	_add_tex(MAP_DIR + "pin_home.png", 406, 251)
	_add_tex(MAP_DIR + "tag_home.png", 401, 299)

	_add_tex(MAP_DIR + "pin_sari_sari.png", 537, 251)
	_add_tex(MAP_DIR + "tag_sari_sari.png", 518, 299)

	_add_tex(MAP_DIR + "pin_waiting_shed.png", 675, 251)
	_add_tex(MAP_DIR + "tag_waiting_shed.png", 644, 299)

	_add_tex(MAP_DIR + "pin_hangout.png", 804, 251)
	_add_tex(MAP_DIR + "tag_hangout.png", 787, 299)

	_add_tex(MAP_DIR + "pin_patintero.png", 874, 379)
	_add_tex(MAP_DIR + "tag_patintero.png", 851, 427)

	_pin_you = _add_tex(MAP_DIR + "pin_you.png", 642, 327)
	_tag_you = _add_tex(MAP_DIR + "tag_you.png", 644, 377)
	if _has_player_pos:
		_update_player_marker()

	# Back button (rect 539, 534 -> texture at rect - 7)
	_back_btn = TextureButton.new()
	_back_btn.name = "BackBtn"
	_back_btn.position = Vector2(539 - 7, 534 - 7)
	_back_btn.size = Vector2(224, 73)
	_back_btn.texture_normal = load(SHARED_DIR + "btn_back_normal.png") as Texture2D
	_back_btn.texture_hover = load(SHARED_DIR + "btn_back_hover.png") as Texture2D
	_back_btn.texture_focused = load(SHARED_DIR + "btn_back_hover.png") as Texture2D
	_back_btn.texture_pressed = load(SHARED_DIR + "btn_back_pressed.png") as Texture2D
	_back_btn.stretch_mode = TextureButton.STRETCH_KEEP
	_back_btn.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_back_btn.focus_mode = Control.FOCUS_ALL
	_back_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_back_btn.pressed.connect(close)
	add_child(_back_btn)

	SoundBank.play_sfx(&"ui_open", self)
	_back_btn.grab_focus.call_deferred()


func set_from_hub(spots_node: Node, player_node: Node3D) -> void:
	_spots.clear()
	if spots_node != null:
		for n: Node in spots_node.get_children():
			var s := n as Spot
			if s != null:
				_spots.append({"id": s.spot_id, "title": s.title, "pos": s.global_position})
	if player_node != null:
		_player_pos = player_node.global_position
		_has_player_pos = true
		_update_player_marker()


func _update_player_marker() -> void:
	if _pin_you == null or _tag_you == null:
		return
	var nx: float = clampf((_player_pos.x + 18.0) / 38.0, 0.06, 0.94)
	var nz: float = clampf((_player_pos.z + 3.0) / 6.5, 0.18, 0.82)
	var px: float = roundf(MAP_AREA.position.x + nx * MAP_AREA.size.x - 26.0)
	var py: float = roundf(MAP_AREA.position.y + nz * MAP_AREA.size.y - 28.0)
	_pin_you.position = Vector2(px, py)
	_tag_you.position = Vector2(px + 2.0, py + 50.0)


func _add_tex(path: String, x: int, y: int) -> TextureRect:
	var tr := TextureRect.new()
	tr.texture = load(path) as Texture2D
	tr.stretch_mode = TextureRect.STRETCH_KEEP
	tr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	tr.position = Vector2(x, y)
	tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(tr)
	return tr


func close() -> void:
	SoundBank.play_sfx(&"ui_close", self)
	closed.emit()
