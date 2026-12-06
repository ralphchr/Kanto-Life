class_name PogsChallengeUi
extends Control
## Pixel-art Pogs challenge screen matching the target layout, palette, depth recipe, and typography.
## Visual layer only; all state and rules stay in C++ PogsSession via pogs_match.gd.

signal opponent_selected(idx: int)
signal stake_selected(n: int)
signal challenge_pressed

const INK: Color = Color("2b1d14")
const CREAM: Color = Color("fbefd5")
const PAPER: Color = Color("f3dfb6")
const TAN: Color = Color("e2c48e")
const TAN_DARK: Color = Color("c9a46a")
const ORANGE: Color = Color("f0884a")
const ORANGE_HI: Color = Color("ffb27a")
const ORANGE_SH: Color = Color("c25e2a")
const TEAL: Color = Color("38a8a2")
const TEAL_HI: Color = Color("7fd6cf")
const TEAL_SH: Color = Color("21746f")
const GOLD: Color = Color("f6c445")
const GOLD_HI: Color = Color("ffe592")
const GOLD_SH: Color = Color("c48d1c")
const WOOD_BASE: Color = Color("d9b67a")
const WOOD_HI: Color = Color("ecd09b")
const WOOD_SH: Color = Color("b88d4f")
const WELL_COL: Color = Color("c39b5f")
const SOCKET_COL: Color = Color("b08850")

const SKY_BANDS: Array[Color] = [
	Color("ffd9a0"), Color("ffcc8c"), Color("ffbd7a"),
	Color("f7a96c"), Color("ee9862"), Color("e68a5c"),
]

const POG_COMBOS: Array = [
	[Color("38a8a2"), Color("f6c445"), Color("fbefd5")],
	[Color("f0884a"), Color("38a8a2"), Color("ffe592")],
	[Color("d9534f"), Color("f6c445"), Color("fbefd5")],
	[Color("5b8cc4"), Color("f0884a"), Color("ffe592")],
	[Color("4caf6a"), Color("f6c445"), Color("fbefd5")],
]

var _px_bold: Font
var _px_semibold: Font
var _px_reg: Font
var _speech_panel: PanelContainer
var _speech_label: Label

var _opp_idx: int = 0
var _stake_n: int = 1
var _min_stake: int = 1
var _max_stake: int = 3
var _p_bag: int = 10
var _o_bag: int = 6
var _p_won: PackedInt32Array = PackedInt32Array()
var _o_won: PackedInt32Array = PackedInt32Array()
var _opp_name_str: String = "Buboy"
var _opp_rank_str: String = "NEWBIE"
var _opp_splash: String = "Buboy\nchallenges\nyou!"

var _pog_tex: Array[ImageTexture] = []
var _face_cache: Dictionary = {}
var _body_cache: Dictionary = {}

# Interactive hitboxes in 1280x720 coordinates
var _tab_rects: Array[Rect2] = []
var _chip_rects: Array[Rect2] = []
var _btn_rect: Rect2 = Rect2(330, 616, 620, 68)
var _hover_tab: int = -1
var _hover_chip: int = -1
var _hover_btn: bool = false
var _error_text: String = ""


func _init() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_load_fonts()
	_build_pog_textures()
	_build_speech_bubble()


func _load_fonts() -> void:
	_px_bold = load("res://fonts/pixelify_kanto/PixelifyKanto-Bold.ttf") as FontFile
	_px_semibold = load("res://fonts/pixelify_kanto/PixelifyKanto-SemiBold.ttf") as FontFile
	_px_reg = load("res://fonts/pixelify_kanto/PixelifyKanto-Regular.ttf") as FontFile


func _build_speech_bubble() -> void:
	_speech_panel = PanelContainer.new()
	_speech_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sb := StyleBoxTexture.new()
	sb.texture = load("res://ui/kanto_ui_1080p/hud/speech_bubble_9slice.png") as Texture2D
	sb.texture_margin_left = 12.0
	sb.texture_margin_top = 12.0
	sb.texture_margin_right = 12.0
	sb.texture_margin_bottom = 18.0
	sb.content_margin_left = 20.0
	sb.content_margin_top = 14.0
	sb.content_margin_right = 20.0
	sb.content_margin_bottom = 20.0
	_speech_panel.add_theme_stylebox_override("panel", sb)

	_speech_label = Label.new()
	_speech_label.custom_minimum_size = Vector2(200, 0)
	_speech_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_speech_label.add_theme_font_override("font", _px_bold)
	_speech_label.add_theme_font_size_override("font_size", 27)
	_speech_label.add_theme_color_override("font_color", INK)
	_speech_panel.add_child(_speech_label)
	add_child(_speech_panel)
	_layout_speech_bubble()


func _layout_speech_bubble() -> void:
	if _speech_panel == null or _speech_label == null:
		return
	var txt: String = _opp_splash.replace("\n", " ")
	_speech_label.text = txt
	var natural_w: float = _px_bold.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 27).x
	_speech_label.custom_minimum_size = Vector2(minf(190.0, maxf(130.0, natural_w + 4.0)), 0.0)
	_speech_panel.reset_size()
	var sx: float = size.x / 1280.0 if size.x > 0.0 else 1.5
	var sy: float = size.y / 720.0 if size.y > 0.0 else 1.5
	_speech_panel.position = Vector2(718.0 * sx, 224.0 * sy)


func _build_pog_textures() -> void:
	for combo: Array in POG_COMBOS:
		var img: Image = Image.create(16, 16, false, Image.FORMAT_RGBA8)
		img.fill(Color(0, 0, 0, 0))
		var c_out: Color = combo[0]
		var c_mid: Color = combo[1]
		var c_in: Color = combo[2]
		for y: int in range(16):
			for x: int in range(16):
				var d: float = Vector2(float(x) - 7.5, float(y) - 7.5).length()
				if d <= 7.4:
					if d >= 6.1:
						img.set_pixel(x, y, INK)
					elif d >= 4.2:
						img.set_pixel(x, y, c_out)
					elif d >= 2.4:
						img.set_pixel(x, y, c_mid)
					else:
						img.set_pixel(x, y, c_in)
		# Single-pixel white highlight on upper-left of outer ring
		img.set_pixel(4, 3, Color.WHITE)
		img.set_pixel(3, 4, Color.WHITE)
		_pog_tex.append(ImageTexture.create_from_image(img))


func _char_body_tex(preset: StringName) -> Texture2D:
	if not _body_cache.has(preset):
		var frames: SpriteFrames = PixelSprites.character_frames(PixelSprites.preset_look(preset))
		_body_cache[preset] = frames.get_frame_texture(&"idle_down", 0)
	return _body_cache[preset] as Texture2D


func _char_face_tex(preset: StringName) -> ImageTexture:
	if not _face_cache.has(preset):
		var full: Texture2D = _char_body_tex(preset)
		var img: Image = full.get_image()
		var sub: Image = img.get_region(Rect2i(5, 3, 14, 13))
		_face_cache[preset] = ImageTexture.create_from_image(sub)
	return _face_cache[preset] as ImageTexture


func update_state(opp_idx: int, stake_n: int, min_s: int, max_s: int,
		p_bag: int, o_bag: int, opp_name: String, opp_rank: String,
		splash: String, p_won: PackedInt32Array, o_won: PackedInt32Array, err_msg: String = "") -> void:
	_opp_idx = opp_idx
	_stake_n = stake_n
	_min_stake = min_s
	_max_stake = max_s
	_p_bag = p_bag
	_o_bag = o_bag
	_opp_name_str = opp_name
	_opp_rank_str = opp_rank.capitalize()
	_opp_splash = splash
	_p_won = p_won
	_o_won = o_won
	_error_text = err_msg
	_layout_speech_bubble()
	queue_redraw()


func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED:
		_layout_speech_bubble()


static func _wrap_3(txt: String) -> String:
	var words: PackedStringArray = txt.split(" ", false)
	if words.size() <= 1:
		return txt
	var lines: Array[String] = []
	var cur: String = ""
	for w: String in words:
		if cur.is_empty():
			cur = w
		elif cur.length() + 1 + w.length() <= 12:
			cur += " " + w
		else:
			lines.append(cur)
			cur = w
	if not cur.is_empty():
		lines.append(cur)
	return "\n".join(lines)


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		var mp: Vector2 = _to_base((event as InputEventMouseMotion).position)
		var ht: int = -1
		for i: int in range(_tab_rects.size()):
			if _tab_rects[i].has_point(mp):
				ht = i
				break
		var hc: int = -1
		for i: int in range(_chip_rects.size()):
			if _chip_rects[i].has_point(mp) and (i + 1) >= _min_stake and (i + 1) <= _max_stake:
				hc = i
				break
		var hb: bool = _btn_rect.has_point(mp)
		if ht != _hover_tab or hc != _hover_chip or hb != _hover_btn:
			_hover_tab = ht
			_hover_chip = hc
			_hover_btn = hb
			queue_redraw()
	elif event is InputEventMouseButton:
		var mb: InputEventMouseButton = event as InputEventMouseButton
		if mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
			var mp: Vector2 = _to_base(mb.position)
			for i: int in range(_tab_rects.size()):
				if _tab_rects[i].has_point(mp):
					opponent_selected.emit(i)
					accept_event()
					return
			for i: int in range(_chip_rects.size()):
				var n: int = i + 1
				if _chip_rects[i].has_point(mp) and n >= _min_stake and n <= _max_stake:
					stake_selected.emit(n)
					accept_event()
					return
			if _btn_rect.has_point(mp):
				challenge_pressed.emit()
				accept_event()
				return


func _to_base(p: Vector2) -> Vector2:
	var sx: float = size.x / 1280.0 if size.x > 0.0 else 1.0
	var sy: float = size.y / 720.0 if size.y > 0.0 else 1.0
	return Vector2(p.x / sx, p.y / sy)


func _draw() -> void:
	var sx: float = size.x / 1280.0 if size.x > 0.0 else 1.0
	var sy: float = size.y / 720.0 if size.y > 0.0 else 1.0
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(sx, sy))

	_draw_backdrop()
	_draw_title_ribbon()
	_draw_board(Rect2(34, 136, 214, 550), true, _p_won.size(), _p_won)
	_draw_board(Rect2(1032, 136, 214, 550), false, _o_won.size(), _o_won)
	_draw_rival_tabs()
	_draw_arena()
	_draw_stake_panel()
	_draw_challenge_button()
	if not _error_text.is_empty():
		draw_string(_px_bold, Vector2(330, 608), _error_text, HORIZONTAL_ALIGNMENT_CENTER, 620, 18, Color("d9453a"))


func _draw_backdrop() -> void:
	# Outer dark frame with 4px checker dither
	draw_rect(Rect2(0, 0, 1280, 720), Color("24170f"))
	var dcol: Color = Color("2e1f15")
	for y: int in range(0, 720, 8):
		for x: int in range(0, 1280, 8):
			if x >= 14 and x < 1266 and y >= 14 and y < 706:
				continue
			draw_rect(Rect2(x, y, 4, 4), dcol)
			draw_rect(Rect2(x + 4, y + 4, 4, 4), dcol)

	var play: Rect2 = Rect2(14, 14, 1252, 692)
	# Hard-banded sunset sky (top 268px of play area)
	var band_h: float = 268.0 / float(SKY_BANDS.size())
	for i: int in range(SKY_BANDS.size()):
		draw_rect(Rect2(play.position.x, play.position.y + float(i) * band_h, play.size.x, ceilf(band_h)), SKY_BANDS[i])

	# Muted pixel skyline (houses + lit windows + utility/palm posts)
	var horizon_y: float = play.position.y + 268.0
	var wall_col: Color = Color("c9774f")
	var roof_col: Color = Color("b0623f")
	var win_col: Color = Color("ffd58f")
	var houses: Array = [
		[40, 90, 56], [140, 110, 68], [265, 80, 52], [360, 120, 62],
		[500, 96, 58], [620, 116, 72], [755, 88, 54], [860, 118, 66],
		[995, 92, 56], [1110, 110, 64],
	]
	for h: Array in houses:
		var hx: float = float(h[0])
		var hw: float = float(h[1])
		var hh: float = float(h[2])
		var hy: float = horizon_y - hh
		draw_rect(Rect2(hx, hy, hw, hh), wall_col)
		var roof: PackedVector2Array = PackedVector2Array([
			Vector2(hx - 6, hy), Vector2(hx + hw * 0.5, hy - 22), Vector2(hx + hw + 6, hy)
		])
		draw_colored_polygon(roof, roof_col)
		for wx: float in range(int(hx + 14), int(hx + hw - 18), 24):
			draw_rect(Rect2(wx, hy + 16, 10, 12), win_col)
	# Thin utility posts
	for px: float in [248.0, 488.0, 742.0, 982.0]:
		draw_rect(Rect2(px, horizon_y - 84, 5, 84), roof_col)
		draw_rect(Rect2(px - 10, horizon_y - 76, 25, 4), roof_col)

	# Floor: 4px ink line, 8px #cfae73 strip, #e9cf9c with 32px tile grid
	draw_rect(Rect2(play.position.x, horizon_y, play.size.x, 4), INK)
	draw_rect(Rect2(play.position.x, horizon_y + 4, play.size.x, 8), Color("cfae73"))
	var floor_rect: Rect2 = Rect2(play.position.x, horizon_y + 12, play.size.x, play.end.y - (horizon_y + 12))
	draw_rect(floor_rect, Color("e9cf9c"))
	var grid_col: Color = Color(0.0, 0.0, 0.0, 0.055)
	for gx: int in range(int(floor_rect.position.x), int(floor_rect.end.x), 32):
		draw_line(Vector2(gx, floor_rect.position.y), Vector2(gx, floor_rect.end.y), grid_col, 1.0)
	for gy: int in range(int(floor_rect.position.y), int(floor_rect.end.y), 32):
		draw_line(Vector2(floor_rect.position.x, gy), Vector2(floor_rect.end.x, gy), grid_col, 1.0)

	# Play area 4px ink border
	draw_rect(play, INK, false, 4.0)


func _draw_depth_box(rect: Rect2, fill: Color, hi: Color, shade: Color, border: int = 4, shadow_y: int = 7) -> void:
	if shadow_y > 0:
		draw_rect(Rect2(rect.position.x, rect.position.y + shadow_y, rect.size.x, rect.size.y), INK)
	draw_rect(rect, fill)
	# Inner top/left highlight
	draw_rect(Rect2(rect.position.x + border, rect.position.y + border, rect.size.x - border * 2, 3), hi)
	draw_rect(Rect2(rect.position.x + border, rect.position.y + border, 3, rect.size.y - border * 2), hi)
	# Inner bottom/right shade
	draw_rect(Rect2(rect.position.x + border, rect.end.y - border - 5, rect.size.x - border * 2, 5), shade)
	draw_rect(Rect2(rect.end.x - border - 4, rect.position.y + border, 4, rect.size.y - border * 2), shade)
	# Solid ink border
	draw_rect(Rect2(rect.position.x + border * 0.5, rect.position.y + border * 0.5, rect.size.x - border, rect.size.y - border), INK, false, float(border))


func _draw_outlined_text(font: Font, pos: Vector2, text: String, align: HorizontalAlignment, width: float, sz: int, fill: Color, outline_px: int = 3, shadow_y: int = 0) -> void:
	if shadow_y > 0:
		draw_string(font, pos + Vector2(0, shadow_y), text, align, width, sz, INK)
	for oy: int in range(-outline_px, outline_px + 1):
		for ox: int in range(-outline_px, outline_px + 1):
			if ox != 0 or oy != 0:
				draw_string(font, pos + Vector2(ox, oy), text, align, width, sz, INK)
	draw_string(font, pos, text, align, width, sz, fill)


func _draw_title_ribbon() -> void:
	var rib: Rect2 = Rect2(374, 24, 532, 66)
	# Left & right folded tails (#c25e2a)
	var l_tail: PackedVector2Array = PackedVector2Array([
		Vector2(326, 36), Vector2(378, 36), Vector2(378, 96), Vector2(326, 96), Vector2(344, 66)
	])
	var r_tail: PackedVector2Array = PackedVector2Array([
		Vector2(902, 36), Vector2(954, 36), Vector2(936, 66), Vector2(954, 96), Vector2(902, 96)
	])
	draw_colored_polygon(l_tail, ORANGE_SH)
	draw_polyline(l_tail + PackedVector2Array([l_tail[0]]), INK, 3.0)
	draw_colored_polygon(r_tail, ORANGE_SH)
	draw_polyline(r_tail + PackedVector2Array([r_tail[0]]), INK, 3.0)

	_draw_depth_box(rib, ORANGE, ORANGE_HI, ORANGE_SH, 4, 7)

	# Tilted pogs on both sides (-12 deg and +12 deg)
	_draw_tilted_pog(Vector2(422, 57), deg_to_rad(-12.0), 3.0, 0)
	_draw_tilted_pog(Vector2(858, 57), deg_to_rad(12.0), 3.0, 1)

	# "Pogs vs Buboy" with gold "vs", 3px ink outline, 7px drop shadow
	var title_y: float = 72.0
	var s1: String = "Pogs "
	var s2: String = "vs "
	var s3: String = _opp_name_str
	var w1: float = _px_bold.get_string_size(s1, HORIZONTAL_ALIGNMENT_LEFT, -1, 46).x
	var w2: float = _px_bold.get_string_size(s2, HORIZONTAL_ALIGNMENT_LEFT, -1, 46).x
	var w3: float = _px_bold.get_string_size(s3, HORIZONTAL_ALIGNMENT_LEFT, -1, 46).x
	var tx: float = 640.0 - (w1 + w2 + w3) * 0.5
	_draw_outlined_text(_px_bold, Vector2(tx, title_y), s1, HORIZONTAL_ALIGNMENT_LEFT, -1, 46, CREAM, 3, 5)
	_draw_outlined_text(_px_bold, Vector2(tx + w1, title_y), s2, HORIZONTAL_ALIGNMENT_LEFT, -1, 46, GOLD, 3, 5)
	_draw_outlined_text(_px_bold, Vector2(tx + w1 + w2, title_y), s3, HORIZONTAL_ALIGNMENT_LEFT, -1, 46, CREAM, 3, 5)


func _draw_tilted_pog(center: Vector2, angle: float, sc: float, idx: int) -> void:
	var sx: float = size.x / 1280.0 if size.x > 0.0 else 1.0
	var sy: float = size.y / 720.0 if size.y > 0.0 else 1.0
	draw_set_transform(center * Vector2(sx, sy), angle, Vector2(sc * sx, sc * sy))
	draw_texture(_pog_tex[idx % _pog_tex.size()], Vector2(-8, -8))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(sx, sy))


func _draw_board(rect: Rect2, is_you: bool, score: int, won_ids: PackedInt32Array) -> void:
	_draw_depth_box(rect, WOOD_BASE, WOOD_HI, WOOD_SH, 4, 7)
	# Corner nails
	for np: Vector2 in [
		Vector2(rect.position.x + 9, rect.position.y + 9),
		Vector2(rect.end.x - 13, rect.position.y + 9),
		Vector2(rect.position.x + 9, rect.end.y - 13),
		Vector2(rect.end.x - 13, rect.end.y - 13),
	]:
		draw_rect(Rect2(np, Vector2(4, 4)), INK)
		draw_rect(Rect2(np + Vector2(1, 1), Vector2(2, 2)), WOOD_HI)

	# Header bar (You / rival name Bold 33/1.5=22, white, outline 6/1.5=4; Score Bold 42/1.5=28)
	var hdr: Rect2 = Rect2(rect.position.x + 14, rect.position.y + 18, rect.size.x - 28, 42)
	var h_col: Color = TEAL if is_you else ORANGE
	var h_hi: Color = TEAL_HI if is_you else ORANGE_HI
	var h_sh: Color = TEAL_SH if is_you else ORANGE_SH
	_draw_depth_box(hdr, h_col, h_hi, h_sh, 3, 4)
	_draw_outlined_text(_px_bold, Vector2(hdr.position.x + 10, hdr.position.y + 29), "You" if is_you else _opp_name_str, HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color.WHITE, 4)
	_draw_outlined_text(_px_bold, Vector2(hdr.position.x, hdr.position.y + 31), str(score), HORIZONTAL_ALIGNMENT_RIGHT, hdr.size.x - 10, 28, Color.WHITE, 4)

	# "Pogs won" (SemiBold 26/1.5=17, #3d2a18)
	draw_string(_px_semibold, Vector2(rect.position.x, rect.position.y + 82), "Pogs won", HORIZONTAL_ALIGNMENT_CENTER, rect.size.x, 17, Color("3d2a18"))

	# Recessed socket well (4x6 = 24 circular sockets)
	var well: Rect2 = Rect2(rect.position.x + 14, rect.position.y + 92, rect.size.x - 28, 368)
	draw_rect(well, WELL_COL)
	draw_rect(Rect2(well.position.x, well.position.y, well.size.x, 4), Color("946f3c"))
	draw_rect(Rect2(well.position.x, well.position.y, 4, well.size.y), Color("946f3c"))
	draw_rect(well, INK, false, 3.0)

	var cols: int = 4
	var rows: int = 6
	var cell_w: float = (well.size.x - 16.0) / float(cols)
	var cell_h: float = (well.size.y - 16.0) / float(rows)
	for r: int in range(rows):
		for c: int in range(cols):
			var idx: int = r * cols + c
			var cx: float = well.position.x + 8.0 + (float(c) + 0.5) * cell_w
			var cy: float = well.position.y + 8.0 + (float(r) + 0.5) * cell_h
			if idx < won_ids.size():
				var tex: Texture2D = _pog_tex[won_ids[idx] % _pog_tex.size()]
				draw_texture_rect(tex, Rect2(cx - 16, cy - 16, 32, 32), false)
			else:
				draw_circle(Vector2(cx, cy - 1), 15.0, Color("8a6638"))
				draw_circle(Vector2(cx, cy + 1), 14.0, SOCKET_COL)

	# Dashed divider & hint (SemiBold 24/1.5=16, #3d2a18)
	var div_y: float = rect.end.y - 68.0
	for dx: int in range(int(rect.position.x + 16), int(rect.end.x - 16), 10):
		draw_rect(Rect2(dx, div_y, 5, 2), Color("7a4a24"))
	var hint: String = "Win a round to\nstart your stack" if is_you else ("Don't let %s\nfill this up" % _opp_name_str)
	var lines: PackedStringArray = hint.split("\n")
	draw_string(_px_semibold, Vector2(rect.position.x, div_y + 24), lines[0], HORIZONTAL_ALIGNMENT_CENTER, rect.size.x, 16, Color("3d2a18"))
	if lines.size() > 1:
		draw_string(_px_semibold, Vector2(rect.position.x, div_y + 44), lines[1], HORIZONTAL_ALIGNMENT_CENTER, rect.size.x, 16, Color("3d2a18"))


func _draw_rival_tabs() -> void:
	# "Choose your rival": Bold 27/1.5=18, #2b1d14, 15/1.5=10px above tabs
	draw_string(_px_bold, Vector2(268, 122), "Choose your rival", HORIZONTAL_ALIGNMENT_CENTER, 744, 18, INK)
	var names: Array[String] = ["Buboy", "Tisoy", "Ineng"]
	var presets: Array[StringName] = [&"buboy", &"tisoy", &"ineng"]
	var pad_x: float = 14.0  # 21 / 1.5
	var pad_y: float = 8.0   # 12 / 1.5
	var portrait_w: float = 28.0
	var inner_gap: float = 8.0
	var tab_h: float = 26.0 + pad_y * 2.0
	var gap: float = 12.0
	var widths: Array[float] = []
	var total_w: float = gap * 2.0
	for i: int in range(3):
		var nw: float = _px_bold.get_string_size(names[i], HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x
		var w: float = pad_x * 2.0 + portrait_w + inner_gap + maxf(nw, 34.0)
		widths.append(w)
		total_w += w
	var cur_x: float = 640.0 - total_w * 0.5
	_tab_rects.clear()
	for i: int in range(3):
		var sel: bool = i == _opp_idx
		var lift: float = -4.0 if sel else (-2.0 if i == _hover_tab else 0.0)
		var r: Rect2 = Rect2(cur_x, 134.0 + lift, widths[i], tab_h)
		cur_x += widths[i] + gap
		_tab_rects.append(r)
		var fill: Color = ORANGE if sel else CREAM
		var hi: Color = ORANGE_HI if sel else Color.WHITE
		var sh: Color = ORANGE_SH if sel else TAN_DARK
		_draw_depth_box(r, fill, hi, sh, 3, 8 if sel else 5)
		# Framed pixel face
		var f_rect: Rect2 = Rect2(r.position.x + pad_x, r.position.y + pad_y, 28, 26)
		draw_rect(f_rect, CREAM)
		draw_rect(f_rect, INK, false, 2.0)
		draw_texture_rect(_char_face_tex(presets[i]), Rect2(f_rect.position + Vector2(2, 2), Vector2(24, 22)), false)
		# Name (Bold 30/1.5=20; selected white with outline 4, others #5a3d22)
		var text_x: float = f_rect.end.x + inner_gap
		if sel:
			_draw_outlined_text(_px_bold, Vector2(text_x, r.position.y + pad_y + 15), names[i], HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color.WHITE, 4)
		else:
			draw_string(_px_bold, Vector2(text_x, r.position.y + pad_y + 15), names[i], HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color("5a3d22"))
		# 3 difficulty pips below name
		for p: int in range(3):
			var px: float = text_x + float(p) * 11.0
			var py: float = r.position.y + pad_y + 20
			var filled: bool = p <= i
			var pcol: Color = (GOLD if sel else ORANGE) if filled else Color(0.17, 0.11, 0.08, 0.25)
			draw_rect(Rect2(px, py, 8, 8), pcol)
			draw_rect(Rect2(px, py, 8, 8), INK, false, 1.5)


func _draw_arena() -> void:
	# Left fighter card: YOU (250x226)
	var left_card: Rect2 = Rect2(316, 206, 250, 226)
	_draw_fighter_card(left_card, true, &"player", "You", "", _p_bag)

	# Right fighter card: OPPONENT (250x226)
	var right_card: Rect2 = Rect2(714, 206, 250, 226)
	var opp_preset: StringName = StringName(_opp_name_str.to_lower())
	_draw_fighter_card(right_card, false, opp_preset, _opp_name_str, _opp_rank_str, _o_bag)

	# VS 16-point starburst + BETS pill
	var vc: Vector2 = Vector2(640, 300)
	var pts: PackedVector2Array = PackedVector2Array()
	for i: int in range(32):
		var a: float = float(i) * TAU / 32.0
		var rad: float = 42.0 if i % 2 == 0 else 28.0
		pts.append(vc + Vector2(cos(a), sin(a)) * rad)
	draw_colored_polygon(pts, GOLD)
	draw_polyline(pts + PackedVector2Array([pts[0]]), INK, 3.0)
	_draw_outlined_text(_px_bold, Vector2(vc.x - 30, vc.y + 10), "VS", HORIZONTAL_ALIGNMENT_CENTER, 60, 28, CREAM, 3, 2)

	var bet_txt: String = "Bets %d-%d" % [_min_stake, _max_stake]
	var bet_w: float = _px_bold.get_string_size(bet_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 17).x + 22.0
	var bet_pill: Rect2 = Rect2(640.0 - bet_w * 0.5, 362, bet_w, 26)
	draw_rect(bet_pill, INK)
	draw_string(_px_bold, Vector2(bet_pill.position.x, bet_pill.position.y + 19), bet_txt, HORIZONTAL_ALIGNMENT_CENTER, bet_pill.size.x, 17, GOLD_HI)


func _draw_fighter_card(rect: Rect2, is_player: bool, preset: StringName, cname: String, rank_badge: String, bag_n: int) -> void:
	_draw_depth_box(rect, CREAM, Color.WHITE, TAN_DARK, 4, 7)
	var stage_r: Rect2 = Rect2(rect.position.x + 4, rect.position.y + 4, rect.size.x - 8, 134)
	var sky_c: Color = Color("c9ece6") if is_player else Color("ffdcbf")
	var gnd_c: Color = Color("a9ddd5") if is_player else Color("f9c8a0")
	draw_rect(Rect2(stage_r.position.x, stage_r.position.y, stage_r.size.x, 94), sky_c)
	draw_rect(Rect2(stage_r.position.x, stage_r.position.y + 94, stage_r.size.x, 40), gnd_c)
	draw_line(Vector2(stage_r.position.x, stage_r.end.y), Vector2(stage_r.end.x, stage_r.end.y), INK, 3.0)

	# Ground shadow & character sprite inside stage
	var cx: float = stage_r.position.x + (stage_r.size.x * 0.5 if is_player else stage_r.size.x * 0.72)
	var feet_y: float = stage_r.position.y + 126.0
	draw_circle(Vector2(cx, feet_y), 16.0, Color(0.17, 0.11, 0.08, 0.22))
	var btex: Texture2D = _char_body_tex(preset)
	var bw: float = float(btex.get_width()) * 3.5
	var bh: float = float(btex.get_height()) * 3.5
	draw_texture_rect(btex, Rect2(cx - bw * 0.5, feet_y - bh, bw, bh), false)

	# Overlapping P1 / CPU tag (Bold 24/1.5=16, white with 2px ink shadow)
	var tag_txt: String = "P1" if is_player else "CPU"
	var tag_w: float = maxf(44.0, _px_bold.get_string_size(tag_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x + 16.0)
	var tag_r: Rect2 = Rect2(rect.position.x + 12 if is_player else rect.end.x - tag_w - 12, rect.position.y - 10, tag_w, 24)
	_draw_depth_box(tag_r, TEAL if is_player else ORANGE, TEAL_HI if is_player else ORANGE_HI, TEAL_SH if is_player else ORANGE_SH, 2, 3)
	draw_string(_px_bold, Vector2(tag_r.position.x, tag_r.position.y + 19), tag_txt, HORIZONTAL_ALIGNMENT_CENTER, tag_r.size.x, 16, INK)
	draw_string(_px_bold, Vector2(tag_r.position.x, tag_r.position.y + 17), tag_txt, HORIZONTAL_ALIGNMENT_CENTER, tag_r.size.x, 16, Color.WHITE)

	# Name + optional Rank badge (Bold 22/1.5=15, padding 2/7, 2px border)
	var name_y: float = stage_r.end.y + 32.0
	var name_col: Color = TEAL_SH if is_player else ORANGE_SH
	if rank_badge.is_empty():
		draw_string(_px_bold, Vector2(rect.position.x, name_y), cname, HORIZONTAL_ALIGNMENT_CENTER, rect.size.x, 24, name_col)
	else:
		var nw: float = _px_bold.get_string_size(cname, HORIZONTAL_ALIGNMENT_LEFT, -1, 24).x
		var rw: float = _px_bold.get_string_size(rank_badge, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x + 14.0
		var bx: float = rect.position.x + (rect.size.x - (nw + 8.0 + rw)) * 0.5
		draw_string(_px_bold, Vector2(bx, name_y), cname, HORIZONTAL_ALIGNMENT_LEFT, -1, 24, name_col)
		var br: Rect2 = Rect2(bx + nw + 8, name_y - 18, rw, 22)
		draw_rect(br, CREAM)
		draw_rect(br, ORANGE_SH, false, 2.0)
		draw_string(_px_bold, Vector2(br.position.x, br.position.y + 16), rank_badge, HORIZONTAL_ALIGNMENT_CENTER, br.size.x, 15, ORANGE_SH)

	# Bag row (SemiBold 24/1.5=16, number Bold 30/1.5=20, dynamic HBox layout)
	var bag_y: float = name_y + 28.0
	var bag_lbl_w: float = _px_semibold.get_string_size("Bag", HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x
	var bag_num_str: String = str(bag_n)
	var bag_num_w: float = _px_bold.get_string_size(bag_num_str, HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x
	var icons_w: float = 44.0
	var total_bag_w: float = icons_w + 6.0 + bag_lbl_w + 6.0 + bag_num_w
	var start_px: float = rect.position.x + (rect.size.x - total_bag_w) * 0.5
	for k: int in range(3):
		draw_texture_rect(_pog_tex[k % _pog_tex.size()], Rect2(start_px + float(k) * 11.0, bag_y - 17, 22, 22), false)
	draw_string(_px_semibold, Vector2(start_px + icons_w + 6.0, bag_y), "Bag", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, INK)
	draw_string(_px_bold, Vector2(start_px + icons_w + 6.0 + bag_lbl_w + 6.0, bag_y), bag_num_str, HORIZONTAL_ALIGNMENT_LEFT, -1, 20, INK)


func _draw_stake_panel() -> void:
	var sr: Rect2 = Rect2(330, 496, 620, 88)
	_draw_depth_box(sr, PAPER, CREAM, TAN_DARK, 4, 7)

	# Left: Stake / pogs per side (Bold 33/1.5=22, SemiBold 24/1.5=16 #5a3d22)
	draw_string(_px_bold, Vector2(sr.position.x + 22, sr.position.y + 38), "Stake", HORIZONTAL_ALIGNMENT_LEFT, -1, 22, INK)
	draw_string(_px_semibold, Vector2(sr.position.x + 22, sr.position.y + 60), "pogs per side", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color("5a3d22"))

	# Middle: 5 round chips 1..5
	_chip_rects.clear()
	for i: int in range(5):
		var n: int = i + 1
		var allowed: bool = n >= _min_stake and n <= _max_stake
		var sel: bool = n == _stake_n
		var lift: float = -4.0 if sel else (-2.0 if i == _hover_chip else 0.0)
		var cc: Vector2 = Vector2(sr.position.x + 178.0 + float(i) * 56.0, sr.position.y + 44.0 + lift)
		_chip_rects.append(Rect2(cc - Vector2(22, 22), Vector2(44, 44)))
		if sel:
			draw_circle(cc + Vector2(0, 4), 24.0, INK)
			draw_circle(cc, 24.0, INK)
			draw_circle(cc, 21.0, Color.WHITE)
			draw_circle(cc, 18.0, GOLD)
			draw_circle(cc, 15.0, GOLD_HI)
		elif allowed:
			draw_circle(cc + Vector2(0, 3), 20.0, INK)
			draw_circle(cc, 20.0, INK)
			draw_circle(cc + Vector2(0, 2), 17.0, TAN_DARK)
			draw_circle(cc, 16.0, CREAM)
		else:
			draw_circle(cc, 18.0, Color("d6c3a0"))
			draw_circle(cc, 18.0, Color("9a8564"), false, 2.0)
			draw_line(cc + Vector2(-10, 10), cc + Vector2(10, -10), Color("8a7554"), 2.5)
		draw_string(_px_bold, Vector2(cc.x - 16, cc.y + 7), str(n), HORIZONTAL_ALIGNMENT_CENTER, 32, 22, INK if allowed else Color("8a7554"))

	# Dashed vertical divider
	var vx: float = sr.position.x + 446.0
	for dy: int in range(int(sr.position.y + 14), int(sr.end.y - 14), 8):
		draw_rect(Rect2(vx, dy, 2, 4), Color("8a623a"))

	# Right: 2 overlapping pogs + Pot + total (dynamic HBox gap so "10 pogs" never collides)
	draw_texture_rect(_pog_tex[0], Rect2(vx + 16, sr.position.y + 28, 30, 30), false)
	draw_texture_rect(_pog_tex[1], Rect2(vx + 32, sr.position.y + 32, 30, 30), false)
	draw_string(_px_bold, Vector2(vx + 72, sr.position.y + 32), "Pot", HORIZONTAL_ALIGNMENT_LEFT, -1, 17, Color("5a3d22"))
	var pot_str: String = str(_stake_n * 2)
	var pot_w: float = _px_bold.get_string_size(pot_str, HORIZONTAL_ALIGNMENT_LEFT, -1, 30).x
	draw_string(_px_bold, Vector2(vx + 72, sr.position.y + 64), pot_str, HORIZONTAL_ALIGNMENT_LEFT, -1, 30, INK)
	draw_string(_px_semibold, Vector2(vx + 72 + pot_w + 7.0, sr.position.y + 62), "pogs", HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color("5a3d22"))


func _draw_challenge_button() -> void:
	var br: Rect2 = _btn_rect
	if _hover_btn:
		br.position.y -= 2.0
	_draw_depth_box(br, ORANGE, ORANGE_HI, ORANGE_SH, 4, 8)
	draw_texture_rect(_pog_tex[1], Rect2(br.position.x + 150, br.position.y + 18, 32, 32), false)
	_draw_outlined_text(_px_bold, Vector2(br.position.x + 194, br.position.y + 44), "CHALLENGE!", HORIZONTAL_ALIGNMENT_LEFT, -1, 32, CREAM, 3, 2)

	# Cream Enter keycap with pixel return arrow (Bold 26/1.5=17)
	var kr: Rect2 = Rect2(br.position.x + 412, br.position.y + 17, 102, 34)
	_draw_depth_box(kr, CREAM, Color.WHITE, TAN_DARK, 2, 3)
	draw_string(_px_bold, Vector2(kr.position.x + 14, kr.position.y + 23), "Enter", HORIZONTAL_ALIGNMENT_LEFT, -1, 17, INK)
	var ax: float = kr.position.x + 82.0
	var ay: float = kr.position.y + 18.0
	draw_line(Vector2(ax, ay - 6), Vector2(ax, ay), INK, 2.0)
	draw_line(Vector2(ax, ay), Vector2(ax - 10, ay), INK, 2.0)
	draw_line(Vector2(ax - 10, ay), Vector2(ax - 6, ay - 4), INK, 2.0)
	draw_line(Vector2(ax - 10, ay), Vector2(ax - 6, ay + 4), INK, 2.0)
