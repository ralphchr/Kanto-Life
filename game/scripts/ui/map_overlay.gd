extends Control
## View-only neighborhood street map overlay: shows the five spots and the player's position.

signal closed

const SPOT_COLORS: Dictionary = {
	&"bahay": Color("f08a4b"),
	&"store": Color("d9534f"),
	&"shed": Color("3aa6a0"),
	&"bench": Color("8a5a36"),
	&"court": Color("4caf6a"),
}

const SPOT_LABELS: Dictionary = {
	&"bahay": "Bahay",
	&"store": "Sari-sari",
	&"shed": "Waiting Shed",
	&"bench": "Tambayan",
	&"court": "Patintero",
}

var _spots: Array[Dictionary] = []
var _player_pos: Vector3 = Vector3.ZERO
var _canvas: _MapCanvas = null
var _close_btn: KitMenuButton = null


class _MapCanvas extends Control:
	var spots: Array[Dictionary] = []
	var player_pos: Vector3 = Vector3.ZERO

	func _init() -> void:
		custom_minimum_size = Vector2(580, 210)
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _world_to_map(pos: Vector3) -> Vector2:
		var nx: float = clampf((pos.x + 18.0) / 38.0, 0.04, 0.96)
		var nz: float = clampf((pos.z + 3.0) / 6.5, 0.15, 0.85)
		return Vector2(24.0 + nx * (size.x - 48.0), 24.0 + nz * (size.y - 52.0))

	func _draw() -> void:
		var full: Rect2 = Rect2(Vector2.ZERO, size)
		draw_rect(full, KantoTheme.INK)
		var inner: Rect2 = full.grow(-3.0)
		# Grass / yard band
		draw_rect(inner, Color("4b6e44"))
		# Sidewalk band
		var walk_y: float = inner.position.y + 42.0
		draw_rect(Rect2(inner.position.x, walk_y, inner.size.x, 36.0), Color("c9b48a"))
		draw_rect(Rect2(inner.position.x, walk_y + 34.0, inner.size.x, 2.0), KantoTheme.INK)
		# Asphalt street
		var road_y: float = walk_y + 36.0
		draw_rect(Rect2(inner.position.x, road_y, inner.size.x, 82.0), Color("4b4745"))
		# Yellow dashed center line
		var line_y: float = road_y + 40.0
		var x: float = inner.position.x + 12.0
		while x < inner.end.x - 16.0:
			draw_rect(Rect2(x, line_y, 18.0, 3.0), KantoTheme.GOLD)
			x += 32.0

		var f: Font = KantoTheme.font()
		# Draw spots
		for s: Dictionary in spots:
			var sid: StringName = s["id"]
			var p: Vector2 = _world_to_map(s["pos"])
			var col: Color = SPOT_COLORS.get(sid, KantoTheme.ORANGE)
			var box: Rect2 = Rect2(p - Vector2(10.0, 10.0), Vector2(20.0, 20.0))
			draw_rect(box, KantoTheme.INK)
			draw_rect(box.grow(-2.0), col)
			var label: String = String(SPOT_LABELS.get(sid, String(s["title"])))
			var ts: Vector2 = f.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, 18)
			var ly: float = p.y + 26.0 if sid == &"court" else p.y - 18.0
			var lp: Vector2 = Vector2(clampf(p.x - ts.x * 0.5, 8.0, size.x - ts.x - 8.0), ly)
			draw_string_outline(f, lp, label, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, 4, KantoTheme.INK)
			draw_string(f, lp, label, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, KantoTheme.CREAM)

		# Draw player dot
		var pp: Vector2 = _world_to_map(player_pos)
		draw_circle(pp, 9.0, KantoTheme.INK)
		draw_circle(pp, 7.0, KantoTheme.GOLD)
		draw_circle(pp, 3.0, KantoTheme.CREAM)
		var you_pos: Vector2 = Vector2(pp.x - 14.0, pp.y + 24.0)
		draw_string_outline(f, you_pos, "Ikaw", HORIZONTAL_ALIGNMENT_LEFT, -1, 18, 4, KantoTheme.INK)
		draw_string(f, you_pos, "Ikaw", HORIZONTAL_ALIGNMENT_LEFT, -1, 18, KantoTheme.GOLD)


func _ready() -> void:
	KantoTheme.apply(self)
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var dim: ColorRect = ColorRect.new()
	dim.color = Color(0.08, 0.03, 0.1, 0.6)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(dim)

	var center: CenterContainer = CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	var panel: PanelContainer = PanelContainer.new()
	panel.theme_type_variation = &"Dialog"
	center.add_child(panel)

	var box: VBoxContainer = VBoxContainer.new()
	box.add_theme_constant_override("separation", 12)
	panel.add_child(box)

	var banner: PanelContainer = PanelContainer.new()
	banner.theme_type_variation = &"Banner"
	var head: Label = Label.new()
	head.text = "Kanto Street Map"
	head.theme_type_variation = &"OnBar"
	head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	banner.add_child(head)
	box.add_child(banner)

	_canvas = _MapCanvas.new()
	_canvas.spots = _spots
	_canvas.player_pos = _player_pos
	box.add_child(_canvas)

	_close_btn = KitMenuButton.new()
	_close_btn.text = "Balik [Esc]"
	_close_btn.tone = &"teal"
	_close_btn.custom_minimum_size = Vector2(200, 48)
	_close_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_close_btn.sfx.connect(func(id: StringName) -> void: SoundBank.play_sfx(id, self))
	_close_btn.pressed.connect(close)
	box.add_child(_close_btn)

	SoundBank.play_sfx(&"ui_open", self)
	_close_btn.grab_focus.call_deferred()


func set_from_hub(spots_node: Node3D, player_node: Node3D) -> void:
	_spots.clear()
	if spots_node != null:
		for c: Node in spots_node.get_children():
			if c is Spot:
				var sp: Spot = c as Spot
				_spots.append({"id": sp.spot_id, "title": sp.title, "pos": sp.position})
	if player_node != null:
		_player_pos = player_node.position
	if _canvas != null:
		_canvas.spots = _spots
		_canvas.player_pos = _player_pos
		_canvas.queue_redraw()


func close() -> void:
	SoundBank.play_sfx(&"ui_close", self)
	closed.emit()
