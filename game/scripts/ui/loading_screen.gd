class_name LoadingScreen
extends CanvasLayer
## Cool, dynamic pixel-art loading screen with walking MC, swaying banderitas,
## spinning pog emblem, scrolling road, threaded progress bar, and rotating tips.

const TIPS: Array[String] = [
	"Tip: In Pogs, a good aim and a full power needle flip more of the stack.",
	"Tip: The Sari-Sari Store has heavier Bigat and wider Gilid slammers.",
	"Tip: Bunot-Bunot is the only place to pull the 2 legendary pogs.",
	"Tip: Patintero pays ₱20 for each of your first 3 wins every day.",
	"Tip: The parols light up at dusk. Head home to Bahay when night falls!",
]

const WARM_LINE: String = "Christmas break has begun. The whole street is lit up. What will you do today?"

const BANDERITAS_COLORS: Array[Color] = [
	Color("d9453a"), Color("f2c14e"), Color("3aa6a0"), Color("f08a4b"), Color("f6e7c8"),
]

var _root: Control
var _bg_draw: _BackdropDraw
var _walker: AnimatedSprite2D
var _pog_icon: TextureRect
var _title_lbl: Label
var _pct_lbl: Label
var _tip_lbl: Label
var _bar: KitProgress
var _time: float = 0.0
var _progress: float = 0.0
var _target_progress: float = 0.0
var _tip_idx: int = 0


class _BackdropDraw extends Control:
	var anim_time: float = 0.0

	func _init() -> void:
		set_anchors_preset(Control.PRESET_FULL_RECT)
		mouse_filter = Control.MOUSE_FILTER_STOP

	func _draw() -> void:
		var w: float = size.x
		var h: float = size.y
		# Christmas-break night sky bands (50% darker deep midnight blue)
		draw_rect(Rect2(0.0, 0.0, w, h), XmasArt.MIDNIGHT.darkened(0.5))
		draw_rect(Rect2(0.0, 0.0, w, h * 0.55), Color("0f1a45").darkened(0.5))
		draw_rect(Rect2(0.0, h * 0.55, w, h * 0.22), XmasArt.NIGHT_BLUE.darkened(0.5))

		# Subtle scrolling diagonal pixel stripes in background
		var stripe_w: float = 48.0
		var offset: float = fmod(anim_time * 24.0, stripe_w * 2.0)
		for sx: float in range(-int(h), int(w + h), int(stripe_w * 2.0)):
			var x0: float = sx + offset
			var pts: PackedVector2Array = PackedVector2Array([
				Vector2(x0, 0.0),
				Vector2(x0 + stripe_w, 0.0),
				Vector2(x0 + stripe_w - h * 0.35, h * 0.77),
				Vector2(x0 - h * 0.35, h * 0.77),
			])
			draw_colored_polygon(pts, Color(1.0, 0.9, 0.72, 0.025))

		# A string of twinkling bulbs along the top, with a few parols swaying under it
		var count: int = 24
		var seg_w: float = w / float(count)
		var flip: int = int(floor(anim_time / 0.7))
		var colors: Array[Color] = [XmasArt.RED, XmasArt.GOLD, XmasArt.BULB_GREEN, XmasArt.BULB_WHITE]
		var wire: PackedVector2Array = PackedVector2Array()
		for i: int in range(count * 4 + 1):
			var u: float = float(i) / float(count * 4)
			wire.append(Vector2(u * w, 14.0 + sin(u * PI) * 14.0))
		draw_polyline(wire, Color(0.02, 0.03, 0.05), 3.0)
		for i: int in range(count + 1):
			var u: float = float(i) / float(count)
			var at: Vector2 = Vector2(u * w, 14.0 + sin(u * PI) * 14.0 + 8.0)
			var on: float = 1.0 if (i + flip) % 2 == 0 else 0.4
			var col: Color = colors[i % 4]
			draw_circle(at, 14.0, Color(col, 0.16 * on))
			draw_circle(at, 7.0, col.darkened(0.5).lerp(col, on))
		var parol: Texture2D = XmasUiArt.parol_icon(XmasArt.RED)
		for u: float in [0.07, 0.19, 0.81, 0.93]:
			var swing: float = sin(anim_time * 1.4 + u * 9.0) * 0.12
			var top: Vector2 = Vector2(u * w, 14.0 + sin(u * PI) * 14.0)
			draw_set_transform(top, swing, Vector2.ONE)
			draw_line(Vector2.ZERO, Vector2(0.0, 40.0), Color(0.02, 0.03, 0.05), 2.0)
			draw_texture_rect(parol, Rect2(Vector2(-39.0, 40.0), parol.get_size() * 3.0), false)
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

		# Asphalt street + curb + scrolling dashes at bottom
		var road_y: float = h * 0.77
		draw_rect(Rect2(0.0, road_y - 10.0, w, 10.0), Color("8b7d6b"))
		draw_rect(Rect2(0.0, road_y - 10.0, w, 2.0), KantoTheme.INK)
		draw_rect(Rect2(0.0, road_y, w, h - road_y), Color("2b2625"))
		draw_rect(Rect2(0.0, road_y, w, 3.0), KantoTheme.INK)
		var dash_step: float = 96.0
		var dash_scroll: float = fmod(anim_time * 160.0, dash_step)
		var dash_y: float = road_y + (h - road_y) * 0.48
		for dx: float in range(-int(dash_step), int(w + dash_step), int(dash_step)):
			draw_rect(Rect2(dx - dash_scroll, dash_y, 44.0, 6.0), Color("e6b84c"))


func _init() -> void:
	layer = 100
	process_mode = Node.PROCESS_MODE_ALWAYS


func _ready() -> void:
	_tip_idx = randi() % TIPS.size()
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.modulate.a = 0.0
	KantoTheme.apply(_root)
	add_child(_root)

	_bg_draw = _BackdropDraw.new()
	_root.add_child(_bg_draw)

	# Center stage card
	var center: CenterContainer = CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(center)

	var card: PanelContainer = PanelContainer.new()
	card.add_theme_stylebox_override("panel", KantoTheme.box(Color(0.05, 0.08, 0.2, 0.9), 3, 24))
	card.custom_minimum_size = Vector2(560, 0)
	center.add_child(card)

	var vbox: VBoxContainer = VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 14)
	card.add_child(vbox)

	# Header row with spinning pog emblem + "Loading Kanto..."
	var head_row: HBoxContainer = HBoxContainer.new()
	head_row.alignment = BoxContainer.ALIGNMENT_CENTER
	head_row.add_theme_constant_override("separation", 14)
	vbox.add_child(head_row)

	_pog_icon = TextureRect.new()
	_pog_icon.texture = PogFaces.texture_for(1, 3)
	_pog_icon.custom_minimum_size = Vector2(44, 44)
	_pog_icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_pog_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_pog_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_pog_icon.pivot_offset = Vector2(22, 22)
	head_row.add_child(_pog_icon)

	_title_lbl = Label.new()
	_title_lbl.text = "Loading Kanto."
	_title_lbl.theme_type_variation = &"Heading"
	_title_lbl.add_theme_font_size_override("font_size", 40)
	_title_lbl.add_theme_color_override("font_color", KantoTheme.GOLD)
	head_row.add_child(_title_lbl)

	var warm: Label = Label.new()
	warm.text = WARM_LINE
	warm.add_theme_font_override("font", KantoTheme.font_read())
	warm.add_theme_font_size_override("font_size", 28)
	warm.add_theme_color_override("font_color", XmasArt.BULB_WHITE)
	warm.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	warm.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vbox.add_child(warm)

	# Progress bar + percentage row
	var bar_row: HBoxContainer = HBoxContainer.new()
	bar_row.add_theme_constant_override("separation", 12)
	vbox.add_child(bar_row)

	_bar = KitProgress.new()
	_bar.kind = "gold"
	_bar.value = 0.0
	_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_bar.custom_minimum_size = Vector2(0, 22)
	bar_row.add_child(_bar)

	_pct_lbl = Label.new()
	_pct_lbl.text = "0%"
	_pct_lbl.theme_type_variation = &"Heading"
	_pct_lbl.add_theme_font_size_override("font_size", 30)
	_pct_lbl.add_theme_color_override("font_color", KantoTheme.CREAM)
	_pct_lbl.custom_minimum_size = Vector2(58, 0)
	_pct_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	bar_row.add_child(_pct_lbl)

	# Rotating Kanto tip
	_tip_lbl = Label.new()
	_tip_lbl.text = TIPS[_tip_idx]
	_tip_lbl.add_theme_font_override("font", KantoTheme.font_read())
	_tip_lbl.add_theme_font_size_override("font_size", 26)
	_tip_lbl.add_theme_color_override("font_color", KantoTheme.CREAM)
	_tip_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_tip_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vbox.add_child(_tip_lbl)

	# Walking MC on the street strip
	_walker = AnimatedSprite2D.new()
	_walker.sprite_frames = PixelSprites.character_frames(PixelSprites.preset_look(&"player"))
	_walker.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_walker.scale = Vector2(4.0, 4.0)
	_walker.play(&"walk_right")
	if PanelAnim.reduced_motion():
		_walker.pause()
	_root.add_child(_walker)
	_position_walker()
	_root.resized.connect(_position_walker)


func _position_walker() -> void:
	if _walker == null or _root == null:
		return
	var h: float = _root.size.y if _root.size.y > 0.0 else 720.0
	var w: float = _root.size.x if _root.size.x > 0.0 else 1280.0
	_walker.position = Vector2(w * 0.18, h * 0.77 - 48.0)


const REDRAW_STEP: float = 1.0 / 24.0
var _redraw_accum: float = 0.0
var _last_dots: int = -1


func _process(delta: float) -> void:
	if _root == null or not _root.visible:
		return
	_time += delta
	_progress = move_toward(_progress, _target_progress, delta * 1.6)
	_bar.value = _progress
	_pct_lbl.text = "%d%%" % roundi(_progress * 100.0)
	var dots: int = int(floorf(_time * 2.5)) % 3 + 1
	if dots != _last_dots:
		_last_dots = dots
		_title_lbl.text = "Loading Kanto" + ".".repeat(dots)
	_redraw_accum += delta
	if _redraw_accum >= REDRAW_STEP and not PanelAnim.reduced_motion():
		_redraw_accum = 0.0
		_bg_draw.anim_time = _time
		_bg_draw.queue_redraw()
		_pog_icon.scale.x = cos(_time * 4.0)
		_pog_icon.position.y = sin(_time * 6.0) * 3.0


func set_progress(p: float) -> void:
	_target_progress = clampf(p, 0.0, 1.0)


func play_in() -> void:
	if not is_node_ready():
		await ready
	var tw: Tween = create_tween()
	tw.tween_property(_root, "modulate:a", 1.0, 0.22)
	await tw.finished


func play_out() -> void:
	_target_progress = 1.0
	_progress = 1.0
	_bar.value = 1.0
	_pct_lbl.text = "100%"
	var tw: Tween = create_tween()
	tw.tween_property(_root, "modulate:a", 0.0, 0.28)
	await tw.finished
