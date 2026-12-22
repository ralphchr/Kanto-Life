class_name SpeechBubble
extends Node3D
## One-line 2D sticker speech bubble projected above the NPC's head when the player is within ~3 units.
## Attached from npc_patrol.gd; reuses the 9-slice + tail sticker assets.

const SHOW_RADIUS: float = 3.2
const HIDE_RADIUS: float = 3.6
const TAIL_X: float = 45.0
const INK := Color("2b1d14")

static var _cached_style: StyleBoxTexture = null
static var _cached_font: Font = null
static var _cached_tail_tex: Texture2D = null

var npc_id: StringName = &"buboy"

var _layer: CanvasLayer = null
var _bubble_root: Control = null
var _panel: PanelContainer = null
var _label: Label = null
var _tail: TextureRect = null
var _player: Node3D = null
var _line_index: int = 0
var _showing: bool = false


static func _get_bubble_style() -> StyleBoxTexture:
	if _cached_style == null:
		var sb := StyleBoxTexture.new()
		sb.texture = load("res://ui/kanto_ui_1080p/hud/speech_bubble_9slice.png") as Texture2D
		sb.texture_margin_left = 12.0
		sb.texture_margin_top = 12.0
		sb.texture_margin_right = 12.0
		sb.texture_margin_bottom = 18.0
		sb.content_margin_left = 22.0
		sb.content_margin_top = 14.0
		sb.content_margin_right = 22.0
		sb.content_margin_bottom = 20.0
		sb.axis_stretch_horizontal = StyleBoxTexture.AXIS_STRETCH_MODE_STRETCH
		sb.axis_stretch_vertical = StyleBoxTexture.AXIS_STRETCH_MODE_STRETCH
		_cached_style = sb
	return _cached_style


static func _get_bubble_font() -> Font:
	if _cached_font == null:
		_cached_font = KantoTheme.font_ui_semibold()
	return _cached_font


static func _get_tail_tex() -> Texture2D:
	if _cached_tail_tex == null:
		_cached_tail_tex = load("res://ui/kanto_ui_1080p/hud/speech_bubble_tail.png") as Texture2D
	return _cached_tail_tex


## Builds a reusable sticker speech bubble hierarchy on a CanvasLayer(layer=0).
static func create_sticker_bubble(owner_node: Node) -> Dictionary:
	var layer := CanvasLayer.new()
	layer.layer = 0
	owner_node.add_child(layer)

	var root := Control.new()
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.visible = false
	layer.add_child(root)

	var panel := PanelContainer.new()
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_theme_stylebox_override("panel", _get_bubble_style())
	root.add_child(panel)

	var lbl := Label.new()
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lbl.autowrap_mode = TextServer.AUTOWRAP_OFF
	lbl.add_theme_font_override("font", _get_bubble_font())
	lbl.add_theme_font_size_override("font_size", 30)
	lbl.add_theme_color_override("font_color", INK)
	lbl.add_theme_constant_override("outline_size", 0)
	lbl.add_theme_constant_override("shadow_offset_x", 0)
	lbl.add_theme_constant_override("shadow_offset_y", 0)
	lbl.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0))
	panel.add_child(lbl)

	var tail := TextureRect.new()
	tail.texture = _get_tail_tex()
	tail.stretch_mode = TextureRect.STRETCH_KEEP
	tail.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(tail)

	return {
		"layer": layer,
		"root": root,
		"panel": panel,
		"label": lbl,
		"tail": tail,
	}


static func update_bubble_layout(parts: Dictionary, text: String) -> void:
	var panel: PanelContainer = parts["panel"] as PanelContainer
	var lbl: Label = parts["label"] as Label
	var tail: TextureRect = parts["tail"] as TextureRect
	if lbl.text != text:
		lbl.text = text
	panel.reset_size()
	var psz: Vector2 = panel.get_combined_minimum_size()
	panel.size = psz
	tail.position = Vector2(TAIL_X, psz.y - 6.0)


## Short fade in and a quicker one out. Safe to call every frame.
static func show_bubble(root: Control, on: bool) -> void:
	if bool(root.get_meta(&"shown", false)) == on:
		return
	root.set_meta(&"shown", on)
	if root.has_meta(&"fade"):
		(root.get_meta(&"fade") as Tween).kill()
	if on and not root.visible:
		root.modulate.a = 0.0
		root.visible = true
	var tw: Tween = root.create_tween()
	tw.tween_property(root, "modulate:a", 1.0 if on else 0.0, 0.16 if on else 0.12)
	if not on:
		tw.tween_callback(root.hide)
	root.set_meta(&"fade", tw)


## For when the speaker itself disappears: no fade over an empty spot.
static func hide_now(root: Control) -> void:
	root.set_meta(&"shown", false)
	if root.has_meta(&"fade"):
		(root.get_meta(&"fade") as Tween).kill()
	root.visible = false


static func position_bubble_over_world(parts: Dictionary, viewport: Viewport, world_pos: Vector3) -> void:
	var root: Control = parts["root"] as Control
	var panel: PanelContainer = parts["panel"] as PanelContainer
	if viewport == null:
		hide_now(root)
		return
	var cam: Camera3D = viewport.get_camera_3d()
	if cam == null or cam.is_position_behind(world_pos):
		hide_now(root)
		return
	var psz: Vector2 = panel.size
	if psz == Vector2.ZERO:
		psz = panel.get_combined_minimum_size()
	var screen_pt: Vector2 = cam.unproject_position(world_pos)
	var width: float = viewport.get_visible_rect().size.x
	if screen_pt.x < 0.0 or screen_pt.x > width:
		show_bubble(root, false)  # nobody on screen is talking
		return
	# The box stays on screen; the tail keeps pointing at the speaker.
	var at: Vector2 = screen_pt - Vector2(TAIL_X + 6.0, psz.y + 19.0)
	at.x = clampf(at.x, 8.0, maxf(8.0, width - psz.x - 8.0))
	root.position = at.round()
	(parts["tail"] as TextureRect).position.x = clampf(round(screen_pt.x - at.x - 6.0), 8.0, maxf(8.0, psz.x - 34.0))
	show_bubble(root, true)


func _ready() -> void:
	position = Vector3(0.0, 2.05, 0.0)
	var parts: Dictionary = create_sticker_bubble(self)
	_layer = parts["layer"] as CanvasLayer
	_bubble_root = parts["root"] as Control
	_panel = parts["panel"] as PanelContainer
	_label = parts["label"] as Label
	_tail = parts["tail"] as TextureRect


func _process(_delta: float) -> void:
	if not is_visible_in_tree():
		if _bubble_root != null:
			_showing = false
			hide_now(_bubble_root)
		return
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
	elif _showing and dist >= HIDE_RADIUS:
		_showing = false
		if _bubble_root != null:
			show_bubble(_bubble_root, false)

	if _showing:
		var parts: Dictionary = {"root": _bubble_root, "panel": _panel, "label": _label, "tail": _tail}
		position_bubble_over_world(parts, get_viewport(), global_position)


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
	var parts: Dictionary = {"root": _bubble_root, "panel": _panel, "label": _label, "tail": _tail}
	update_bubble_layout(parts, text)
