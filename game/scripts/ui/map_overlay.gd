extends Control
## Pad-paper + stickers Kanto Street Map overlay at 1920x1080.

signal closed

const MAP_DIR := "res://ui/kanto_ui_1080p/map/"
const SHARED_DIR := "res://ui/kanto_ui_1080p/shared/"
const MAP_AREA := Rect2(507.0, 303.0, 972.0, 417.0)

var _spots: Array[Dictionary] = []
var _player_pos: Vector3 = Vector3.ZERO
var _has_player_pos: bool = false
var _pin_you: TextureRect = null
var _tag_you: Label = null
var _back_btn: TextureButton = null


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP

	var dim := ColorRect.new()
	dim.color = Color(0.08, 0.03, 0.1, 0.6)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	PanelAnim.pop_in(self)

	# Draw order: paper first, then the ribbon title, then the board, then the parol pins & tags
	_add_picture(XmasUiArt.map_page(), 336, 135)
	_add_picture(XmasUiArt.ribbon(646, 126), 637, 121)
	_add_title("Kanto Street Map")
	_add_picture(XmasUiArt.map_board(), 496, 292)

	# Each spot keeps its place on the board; the pin is now a parol of its own color.
	_add_pin(608, 376, XmasArt.GOLD)
	_add_tex(MAP_DIR + "tag_home.png", 601, 448)

	_add_pin(806, 376, XmasArt.RED)
	_add_tex(MAP_DIR + "tag_sari_sari.png", 777, 448)

	_add_pin(1013, 376, XmasArt.BULB_GREEN)
	_add_tex(MAP_DIR + "tag_waiting_shed.png", 966, 448)

	_add_pin(1205, 376, XmasArt.BULB_WHITE)
	_add_tex(MAP_DIR + "tag_hangout.png", 1180, 448)

	_add_pin(1311, 568, XmasArt.VIOLET)
	_add_tex(MAP_DIR + "tag_patintero.png", 1276, 640)

	_pin_you = _add_picture(XmasUiArt.star(), 962, 490)
	_pin_you.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_pin_you.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_pin_you.size = Vector2(80.0, 80.0)
	_tag_you = _make_you_tag()
	if _has_player_pos:
		_update_player_marker()

	# Back button (rect 808, 801 -> texture at rect - (11, 12))
	_back_btn = TextureButton.new()
	_back_btn.name = "BackBtn"
	_back_btn.position = Vector2(808 - 11, 801 - 12)
	_back_btn.size = Vector2(337, 112)
	_back_btn.texture_normal = load(SHARED_DIR + "btn_back_normal.png") as Texture2D
	_back_btn.texture_hover = XmasUiArt.glow_texture(load(SHARED_DIR + "btn_back_hover.png") as Texture2D)
	_back_btn.texture_focused = XmasUiArt.glow_texture(load(SHARED_DIR + "btn_back_hover.png") as Texture2D)
	_back_btn.texture_pressed = XmasUiArt.glow_texture(load(SHARED_DIR + "btn_back_pressed.png") as Texture2D, XmasArt.DEEP_GOLD)
	_back_btn.stretch_mode = TextureButton.STRETCH_KEEP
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
	var px: float = roundf(MAP_AREA.position.x + nx * MAP_AREA.size.x - 40.0)
	var py: float = roundf(MAP_AREA.position.y + nz * MAP_AREA.size.y - 42.0)
	_pin_you.position = Vector2(px, py)
	_tag_you.size = _tag_you.get_combined_minimum_size()
	_tag_you.position = Vector2(roundf(px + 40.0 - _tag_you.size.x * 0.5), py - _tag_you.size.y)  # above the pin: below it hides the spot name


func _add_picture(texture: Texture2D, x: int, y: int) -> TextureRect:
	var tr := TextureRect.new()
	tr.texture = texture
	tr.stretch_mode = TextureRect.STRETCH_KEEP
	tr.position = Vector2(x, y)
	tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(tr)
	return tr


## A glowing parol where a spot is: a soft additive halo behind a small lantern.
func _add_pin(x: int, y: int, color: Color) -> void:
	var halo := _add_picture(XmasArt.halo(color, 64), x - 4, y - 4)
	halo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	halo.size = Vector2(88.0, 88.0)
	var material := CanvasItemMaterial.new()
	material.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	halo.material = material
	var lantern := _add_picture(XmasUiArt.parol_icon(color), x, y)
	lantern.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	lantern.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	lantern.size = Vector2(80.0, 80.0)


func _add_title(text: String) -> void:
	var label := Label.new()
	label.text = text
	label.add_theme_font_override("font", KantoTheme.font_ui())
	label.add_theme_font_size_override("font_size", 56)
	label.add_theme_color_override("font_color", XmasArt.CREAM)
	label.add_theme_color_override("font_shadow_color", XmasArt.INK)
	label.add_theme_constant_override("shadow_offset_x", 3)
	label.add_theme_constant_override("shadow_offset_y", 3)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.position = Vector2(637.0, 121.0)
	label.size = Vector2(646.0, 108.0)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(label)


func _make_you_tag() -> Label:
	var label := Label.new()
	label.text = "You are here"
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_font_override("font", KantoTheme.font_ui())
	label.add_theme_font_size_override("font_size", 28)
	label.add_theme_color_override("font_color", XmasArt.INK)
	label.add_theme_stylebox_override("normal", KantoTheme.box(XmasArt.GOLD, 2, 6))
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(label)
	label.size = label.get_combined_minimum_size()
	label.position = Vector2(roundf(1002.0 - label.size.x * 0.5), 565.0)
	return label


func _add_tex(path: String, x: int, y: int) -> TextureRect:
	var tr := TextureRect.new()
	tr.texture = load(path) as Texture2D
	tr.stretch_mode = TextureRect.STRETCH_KEEP
	tr.position = Vector2(x, y)
	tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(tr)
	return tr


## The key that opens the map also closes it.
func _unhandled_key_input(event: InputEvent) -> void:
	if event.is_pressed() and not event.is_echo() and (event as InputEventKey).keycode == KEY_M:
		get_viewport().set_input_as_handled()
		close()


func close() -> void:
	if has_meta(&"closing"):
		return
	SoundBank.play_sfx(&"ui_close", self)
	await PanelAnim.pop_out(self)
	closed.emit()
