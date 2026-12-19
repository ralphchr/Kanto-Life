class_name PogsChallengeUi
extends Control
## Pixel-art Pogs challenge screen matching the target layout, palette, depth recipe, and typography.
## Visual layer only; all state and rules stay in C++ PogsSession via pogs_match.gd.

signal opponent_selected(idx: int)
signal stake_selected(n: int)
signal challenge_pressed
signal leave_pressed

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

# Per-rival look: sky/ground colors, backdrop pattern (0 stripes, 1 dots, 2 diamonds, -1 none) and frame colors.
const PLAYER_THEME: Dictionary = {
	"sky": Color("c9ece6"), "ground": Color("a9ddd5"), "pattern": -1, "pattern_col": Color("c9ece6"),
	"frame": TEAL, "frame_hi": TEAL_HI, "frame_sh": TEAL_SH, "frame_fill": CREAM, "name": TEAL_SH,
}
const RIVAL_THEMES: Array[Dictionary] = [
	{"sky": Color("ffdcbf"), "ground": Color("f9c8a0"), "pattern": 0, "pattern_col": Color("ffc9a0"),
	"frame": ORANGE, "frame_hi": ORANGE_HI, "frame_sh": ORANGE_SH, "frame_fill": Color("fff1dc"), "name": Color("a8481c")},
	{"sky": Color("c4e4f4"), "ground": Color("9fcbe6"), "pattern": 1, "pattern_col": Color("e6f5fc"),
	"frame": Color("4a86c4"), "frame_hi": Color("8fbbe8"), "frame_sh": Color("2d5a8e"), "frame_fill": Color("eef6fb"), "name": Color("2d5a8e")},
	{"sky": Color("e3cdf0"), "ground": Color("cdaee2"), "pattern": 2, "pattern_col": Color("f2e4f9"),
	"frame": Color("9a5cc0"), "frame_hi": Color("c697e6"), "frame_sh": Color("653886"), "frame_fill": Color("f7eefb"), "name": Color("653886")},
]

const RIVAL_PRESETS: Array[StringName] = [&"buboy", &"tisoy", &"ineng"]

var _px_title: Font
var _px_bold: Font
var _px_semibold: Font
var _px_reg: Font
var _px_med: Font

var _opp_idx: int = 0
var _stake_n: int = 1
var _min_stake: int = 1
var _max_stake: int = 3
var _p_bag: int = 10
var _o_bag: int = 6
var _p_won: PackedInt32Array = PackedInt32Array()
var _o_won: PackedInt32Array = PackedInt32Array()
var _rival_names: Array[String] = []
var _opp_name_str: String = ""
var _opp_rank_str: String = "Newbie"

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
var _back_btn: Button


func _init() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	_load_fonts()
	_build_pog_textures()
	_rival_names = NamePool.rival_names()
	_opp_name_str = _rival_names[0]


func set_rival_names(names: Array[String]) -> void:
	if names.size() == 3:
		_rival_names = names.duplicate()
		_opp_name_str = _rival_names[clampi(_opp_idx, 0, 2)]
		queue_redraw()


func _ready() -> void:
	_back_btn = Button.new()
	_back_btn.theme_type_variation = &"TealButton"
	_back_btn.text = "Back to Street"
	_back_btn.focus_mode = Control.FOCUS_ALL
	_back_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_back_btn.add_theme_font_size_override("font_size", 26)
	_back_btn.pressed.connect(func() -> void: leave_pressed.emit())
	add_child(_back_btn)
	resized.connect(_layout_back_btn)
	_layout_back_btn()


func _layout_back_btn() -> void:
	if _back_btn == null:
		return
	var sx: float = size.x / 1280.0 if size.x > 0.0 else 1.0
	var sy: float = size.y / 720.0 if size.y > 0.0 else 1.0
	_back_btn.position = Vector2(34.0 * sx, 24.0 * sy)
	_back_btn.size = Vector2(214.0 * sx, 52.0 * sy)


func get_leave_button() -> Button:
	return _back_btn


func _load_fonts() -> void:
	_px_title = KantoTheme.font_ui()
	_px_bold = KantoTheme.font_ui()
	_px_semibold = KantoTheme.font_ui_semibold()
	_px_reg = KantoTheme.font_ui_regular()
	_px_med = KantoTheme.font_ui_semibold()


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
		_splash: String, p_won: PackedInt32Array, o_won: PackedInt32Array, err_msg: String = "") -> void:
	_opp_idx = opp_idx
	_stake_n = stake_n
	_min_stake = min_s
	_max_stake = max_s
	_p_bag = p_bag
	_o_bag = o_bag
	_opp_name_str = opp_name
	if _rival_names.size() != 3:
		_rival_names = NamePool.rival_names()
	if not opp_name.is_empty():
		_rival_names[clampi(opp_idx, 0, 2)] = opp_name
	_opp_rank_str = opp_rank.capitalize()
	_p_won = p_won
	_o_won = o_won
	_error_text = err_msg
	queue_redraw()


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
		draw_string(_px_bold, Vector2(330, 608), _error_text, HORIZONTAL_ALIGNMENT_CENTER, 620, 20, Color("d9453a"))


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
	var s1: String = "Pogs "
	var s2: String = "vs "
	var s3: String = _opp_name_str
	var title_sz: int = 46
	var w1: float = _px_title.get_string_size(s1, HORIZONTAL_ALIGNMENT_LEFT, -1, title_sz).x
	var w2: float = _px_title.get_string_size(s2, HORIZONTAL_ALIGNMENT_LEFT, -1, title_sz).x
	var w3: float = _px_title.get_string_size(s3, HORIZONTAL_ALIGNMENT_LEFT, -1, title_sz).x
	while (w1 + w2 + w3) > 470.0 and title_sz > 34:
		title_sz -= 2
		w1 = _px_title.get_string_size(s1, HORIZONTAL_ALIGNMENT_LEFT, -1, title_sz).x
		w2 = _px_title.get_string_size(s2, HORIZONTAL_ALIGNMENT_LEFT, -1, title_sz).x
		w3 = _px_title.get_string_size(s3, HORIZONTAL_ALIGNMENT_LEFT, -1, title_sz).x
	var text_w: float = w1 + w2 + w3
	var rib_w: float = clampf(maxf(532.0, text_w + 152.0), 532.0, 640.0)
	var rib_x: float = 640.0 - rib_w * 0.5
	var rib: Rect2 = Rect2(rib_x, 24, rib_w, 66)
	# Left & right folded tails (#c25e2a)
	var l_tail: PackedVector2Array = PackedVector2Array([
		Vector2(rib_x - 48.0, 36), Vector2(rib_x + 4.0, 36), Vector2(rib_x + 4.0, 96), Vector2(rib_x - 48.0, 96), Vector2(rib_x - 30.0, 66)
	])
	var r_tail: PackedVector2Array = PackedVector2Array([
		Vector2(rib.end.x - 4.0, 36), Vector2(rib.end.x + 48.0, 36), Vector2(rib.end.x + 30.0, 66), Vector2(rib.end.x + 48.0, 96), Vector2(rib.end.x - 4.0, 96)
	])
	draw_colored_polygon(l_tail, ORANGE_SH)
	draw_polyline(l_tail + PackedVector2Array([l_tail[0]]), INK, 3.0)
	draw_colored_polygon(r_tail, ORANGE_SH)
	draw_polyline(r_tail + PackedVector2Array([r_tail[0]]), INK, 3.0)

	_draw_depth_box(rib, ORANGE, ORANGE_HI, ORANGE_SH, 4, 7)

	# Tilted pogs on both sides (-12 deg and +12 deg)
	_draw_tilted_pog(Vector2(rib.position.x + 46.0, 57), deg_to_rad(-12.0), 3.0, 0)
	_draw_tilted_pog(Vector2(rib.end.x - 46.0, 57), deg_to_rad(12.0), 3.0, 1)

	# "Pogs vs <name>" with gold "vs", 3px ink outline, drop shadow
	var title_y: float = 72.0 - float(46 - title_sz) * 0.25
	var tx: float = 640.0 - text_w * 0.5
	_draw_outlined_text(_px_title, Vector2(tx, title_y), s1, HORIZONTAL_ALIGNMENT_LEFT, -1, title_sz, CREAM, 3, 5)
	_draw_outlined_text(_px_title, Vector2(tx + w1, title_y), s2, HORIZONTAL_ALIGNMENT_LEFT, -1, title_sz, GOLD, 3, 5)
	_draw_outlined_text(_px_title, Vector2(tx + w1 + w2, title_y), s3, HORIZONTAL_ALIGNMENT_LEFT, -1, title_sz, CREAM, 3, 5)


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

	# Header bar (You / rival name Bold white + ink outline/shadow; dynamic size so long names never collide with score)
	var hdr: Rect2 = Rect2(rect.position.x + 14, rect.position.y + 18, rect.size.x - 28, 42)
	var h_col: Color = TEAL if is_you else ORANGE
	var h_hi: Color = TEAL_HI if is_you else ORANGE_HI
	var h_sh: Color = TEAL_SH if is_you else ORANGE_SH
	_draw_depth_box(hdr, h_col, h_hi, h_sh, 3, 4)
	var hdr_name: String = "You" if is_you else _opp_name_str
	var score_str: String = str(score)
	var score_w: float = _px_bold.get_string_size(score_str, HORIZONTAL_ALIGNMENT_LEFT, -1, 28).x
	var max_name_w: float = hdr.size.x - score_w - 30.0
	var hdr_sz: int = 22
	while _px_bold.get_string_size(hdr_name, HORIZONTAL_ALIGNMENT_LEFT, -1, hdr_sz).x > max_name_w and hdr_sz > 14:
		hdr_sz -= 1
	_draw_outlined_text(_px_bold, Vector2(hdr.position.x + 10, hdr.position.y + 29), hdr_name, HORIZONTAL_ALIGNMENT_LEFT, -1, hdr_sz, Color.WHITE, 3, 2)
	_draw_outlined_text(_px_bold, Vector2(hdr.position.x, hdr.position.y + 31), score_str, HORIZONTAL_ALIGNMENT_RIGHT, hdr.size.x - 10, 28, Color.WHITE, 3, 2)

	# "Pogs won" (SemiBold 26/1.5=17, #3d2a18)
	draw_string(_px_semibold, Vector2(rect.position.x, rect.position.y + 82), "Pogs won", HORIZONTAL_ALIGNMENT_CENTER, rect.size.x, 18, Color("3d2a18"))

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
	var hint_sz: int = 18
	for line_txt: String in lines:
		while _px_semibold.get_string_size(line_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, hint_sz).x > rect.size.x - 20.0 and hint_sz > 13:
			hint_sz -= 1
	draw_string(_px_semibold, Vector2(rect.position.x, div_y + 24), lines[0], HORIZONTAL_ALIGNMENT_CENTER, rect.size.x, hint_sz, Color("3d2a18"))
	if lines.size() > 1:
		draw_string(_px_semibold, Vector2(rect.position.x, div_y + 44), lines[1], HORIZONTAL_ALIGNMENT_CENTER, rect.size.x, hint_sz, Color("3d2a18"))


func _draw_rival_tabs() -> void:
	draw_string(_px_semibold, Vector2(268, 111), "Choose your rival", HORIZONTAL_ALIGNMENT_CENTER, 744, 22, INK)
	var names: Array[String] = _rival_names if _rival_names.size() == 3 else NamePool.rival_names()
	var ranks: Array[String] = ["Newbie", "Steady", "Sharp"]
	var pad: float = 9.0
	var face_w: float = 40.0
	var face_h: float = 40.0
	var tab_h: float = face_h + pad * 2.0
	var gap: float = 14.0
	var name_sz: int = 24
	var rank_sz: int = 18
	var widths: Array[float] = []
	var total_w: float = 0.0
	for _attempt: int in range(6):
		widths.clear()
		total_w = gap * 2.0
		for i: int in range(3):
			var nw: float = _px_semibold.get_string_size(names[i], HORIZONTAL_ALIGNMENT_LEFT, -1, name_sz).x
			var rw: float = 3.0 * 13.0 + 4.0 + _px_med.get_string_size(ranks[i], HORIZONTAL_ALIGNMENT_LEFT, -1, rank_sz).x
			var w: float = pad * 2.0 + face_w + 20.0 + maxf(nw, rw)
			widths.append(w)
			total_w += w
		if total_w <= 748.0:
			break
		if gap > 10.0:
			gap = 10.0
		elif name_sz > 18:
			name_sz -= 2
		else:
			rank_sz = maxi(15, rank_sz - 1)
	var cur_x: float = 640.0 - total_w * 0.5
	_tab_rects.clear()
	for i: int in range(3):
		var sel: bool = i == _opp_idx
		var hov: bool = i == _hover_tab and not sel
		var lift: float = 0.0
		var r: Rect2 = Rect2(cur_x, 118.0 + lift, widths[i], tab_h)
		cur_x += widths[i] + gap
		_tab_rects.append(r)
		var th: Dictionary = RIVAL_THEMES[i]
		var fill: Color = th["frame"] if sel else (Color.WHITE if hov else CREAM)
		var hi: Color = th["frame_hi"] if sel else Color.WHITE
		var sh: Color = th["frame_sh"] if sel else (th["frame"] if hov else TAN_DARK)
		if sel:
			draw_rect(r.grow(3.0), GOLD)  # clear selected outline
		_draw_depth_box(r, fill, hi, sh, 3, 8 if sel else 5)
		var f_rect: Rect2 = Rect2(r.position.x + pad, r.position.y + pad, face_w, face_h)
		draw_rect(f_rect, th["sky"])
		draw_rect(f_rect, INK, false, 2.0)
		draw_texture_rect(_char_face_tex(RIVAL_PRESETS[i]), Rect2(f_rect.position + Vector2(3, 3), Vector2(face_w - 6, face_h - 6)), false)
		var text_x: float = f_rect.end.x + 10.0
		if sel:
			_draw_outlined_text(_px_semibold, Vector2(text_x, r.position.y + pad + 16), names[i], HORIZONTAL_ALIGNMENT_LEFT, -1, name_sz, Color.WHITE, 3, 2)
		else:
			draw_string(_px_semibold, Vector2(text_x, r.position.y + pad + 16), names[i], HORIZONTAL_ALIGNMENT_LEFT, -1, name_sz, INK)
		for p: int in range(3):
			var px: float = text_x + float(p) * 13.0
			var py: float = r.position.y + pad + 22
			var pcol: Color = (GOLD if sel else ORANGE) if p <= i else Color(0.17, 0.11, 0.08, 0.25)
			draw_rect(Rect2(px, py, 11, 11), pcol)
			draw_rect(Rect2(px, py, 11, 11), INK, false, 1.5)
		if sel:
			_draw_outlined_text(_px_med, Vector2(text_x + 43.0, r.position.y + pad + 35), ranks[i], HORIZONTAL_ALIGNMENT_LEFT, -1, rank_sz, Color.WHITE, 2, 1)
		else:
			draw_string(_px_med, Vector2(text_x + 43.0, r.position.y + pad + 35), ranks[i], HORIZONTAL_ALIGNMENT_LEFT, -1, rank_sz, INK)


func _draw_arena() -> void:
	# Left fighter card: YOU (250x226)
	var left_card: Rect2 = Rect2(316, 206, 250, 226)
	_draw_fighter_card(left_card, true, &"player", "You", "", _p_bag)

	# Right fighter card: OPPONENT (250x226)
	var right_card: Rect2 = Rect2(714, 206, 250, 226)
	var opp_preset: StringName = RIVAL_PRESETS[clampi(_opp_idx, 0, RIVAL_PRESETS.size() - 1)]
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
	var bet_w: float = _px_bold.get_string_size(bet_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x + 22.0
	var bet_pill: Rect2 = Rect2(640.0 - bet_w * 0.5, 362, bet_w, 26)
	draw_rect(bet_pill, INK)
	draw_string(_px_bold, Vector2(bet_pill.position.x, bet_pill.position.y + 19), bet_txt, HORIZONTAL_ALIGNMENT_CENTER, bet_pill.size.x, 18, GOLD_HI)


func _draw_stage_pattern(r: Rect2, kind: int, col: Color) -> void:
	if kind == 0:  # vertical stripes
		var x: float = r.position.x + 8.0
		while x + 10.0 <= r.end.x:
			draw_rect(Rect2(x, r.position.y, 10, r.size.y), col)
			x += 24.0
	elif kind == 1:  # dots
		var y: float = r.position.y + 10.0
		var row: int = 0
		while y < r.end.y - 6.0:
			var x: float = r.position.x + 12.0 + (12.0 if row % 2 == 1 else 0.0)
			while x < r.end.x - 6.0:
				draw_rect(Rect2(x - 3, y - 3, 6, 6), col)
				x += 24.0
			y += 20.0
			row += 1
	elif kind == 2:  # diamonds
		var y: float = r.position.y + 14.0
		while y < r.end.y - 10.0:
			var x: float = r.position.x + 16.0
			while x < r.end.x - 10.0:
				draw_colored_polygon(PackedVector2Array([Vector2(x, y - 8), Vector2(x + 8, y), Vector2(x, y + 8), Vector2(x - 8, y)]), col)
				x += 32.0
			y += 24.0


func _draw_fighter_card(rect: Rect2, is_player: bool, preset: StringName, cname: String, rank_badge: String, bag_n: int) -> void:
	var th: Dictionary = PLAYER_THEME if is_player else RIVAL_THEMES[clampi(_opp_idx, 0, 2)]
	_draw_depth_box(rect, th["frame_fill"], Color.WHITE, th["frame"], 4, 7)
	var stage_r: Rect2 = Rect2(rect.position.x + 4, rect.position.y + 4, rect.size.x - 8, 134)
	var sky_r: Rect2 = Rect2(stage_r.position.x, stage_r.position.y, stage_r.size.x, 94)
	draw_rect(sky_r, th["sky"])
	_draw_stage_pattern(sky_r, int(th["pattern"]), th["pattern_col"])
	draw_rect(Rect2(stage_r.position.x, stage_r.position.y + 94, stage_r.size.x, 40), th["ground"])
	draw_line(Vector2(stage_r.position.x, stage_r.end.y), Vector2(stage_r.end.x, stage_r.end.y), INK, 3.0)

	var cx: float = stage_r.position.x + stage_r.size.x * 0.5
	var feet_y: float = stage_r.position.y + 126.0
	draw_circle(Vector2(cx, feet_y), 16.0, Color(0.17, 0.11, 0.08, 0.22))
	var btex: Texture2D = _char_body_tex(preset)
	var bw: float = float(btex.get_width()) * 3.5
	var bh: float = float(btex.get_height()) * 3.5
	draw_texture_rect(btex, Rect2(cx - bw * 0.5, feet_y - bh, bw, bh), false)

	var tag_txt: String = "P1" if is_player else "CPU"
	var tag_w: float = maxf(44.0, _px_bold.get_string_size(tag_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x + 16.0)
	var tag_r: Rect2 = Rect2(rect.position.x + 12 if is_player else rect.end.x - tag_w - 12, rect.position.y - 10, tag_w, 24)
	_draw_depth_box(tag_r, th["frame"], th["frame_hi"], th["frame_sh"], 2, 3)
	_draw_outlined_text(_px_bold, Vector2(tag_r.position.x, tag_r.position.y + 17), tag_txt, HORIZONTAL_ALIGNMENT_CENTER, tag_r.size.x, 18, Color.WHITE, 2, 2)

	var name_y: float = stage_r.end.y + 32.0
	var name_col: Color = th["name"]
	if rank_badge.is_empty():
		draw_string(_px_semibold, Vector2(rect.position.x, name_y), cname, HORIZONTAL_ALIGNMENT_CENTER, rect.size.x, 28, name_col)
	else:
		var name_sz: int = 28
		var rank_sz: int = 18
		var nw: float = _px_semibold.get_string_size(cname, HORIZONTAL_ALIGNMENT_LEFT, -1, name_sz).x
		var rw: float = _px_med.get_string_size(rank_badge, HORIZONTAL_ALIGNMENT_LEFT, -1, rank_sz).x + 14.0
		var max_row_w: float = rect.size.x - 20.0
		while (nw + 8.0 + rw) > max_row_w and name_sz > 18:
			name_sz -= 2
			nw = _px_semibold.get_string_size(cname, HORIZONTAL_ALIGNMENT_LEFT, -1, name_sz).x
		if (nw + 8.0 + rw) > max_row_w:
			rank_sz = 16
			rw = _px_med.get_string_size(rank_badge, HORIZONTAL_ALIGNMENT_LEFT, -1, rank_sz).x + 12.0
		var bx: float = rect.position.x + (rect.size.x - (nw + 8.0 + rw)) * 0.5
		draw_string(_px_semibold, Vector2(bx, name_y), cname, HORIZONTAL_ALIGNMENT_LEFT, -1, name_sz, name_col)
		var br: Rect2 = Rect2(bx + nw + 8, name_y - 20, rw, 24)
		draw_rect(br, CREAM)
		draw_rect(br, name_col, false, 2.0)
		draw_string(_px_med, Vector2(br.position.x, br.position.y + 18), rank_badge, HORIZONTAL_ALIGNMENT_CENTER, br.size.x, rank_sz, INK)

	# Bag row: pog icons + "Pogs: N"
	var bag_y: float = name_y + 30.0
	var bag_str: String = "Pogs: %d" % bag_n
	var bag_w: float = _px_semibold.get_string_size(bag_str, HORIZONTAL_ALIGNMENT_LEFT, -1, 24).x
	var icons_w: float = 44.0
	var start_px: float = rect.position.x + (rect.size.x - (icons_w + 8.0 + bag_w)) * 0.5
	for k: int in range(3):
		draw_texture_rect(_pog_tex[k % _pog_tex.size()], Rect2(start_px + float(k) * 11.0, bag_y - 19, 22, 22), false)
	draw_string(_px_semibold, Vector2(start_px + icons_w + 8.0, bag_y), bag_str, HORIZONTAL_ALIGNMENT_LEFT, -1, 24, INK)


func _draw_stake_panel() -> void:
	var sr: Rect2 = Rect2(330, 496, 620, 88)
	_draw_depth_box(sr, PAPER, CREAM, TAN_DARK, 4, 7)

	# Left: Stake / pogs per side (Bold 33/1.5=22, SemiBold 24/1.5=16 #5a3d22)
	draw_string(_px_bold, Vector2(sr.position.x + 22, sr.position.y + 38), "Stake", HORIZONTAL_ALIGNMENT_LEFT, -1, 22, INK)
	draw_string(_px_semibold, Vector2(sr.position.x + 22, sr.position.y + 60), "pogs per side", HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color("5a3d22"))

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
	draw_string(_px_bold, Vector2(vx + 72, sr.position.y + 32), "Pot", HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color("5a3d22"))
	var pot_str: String = str(_stake_n * 2)
	var pot_w: float = _px_bold.get_string_size(pot_str, HORIZONTAL_ALIGNMENT_LEFT, -1, 30).x
	draw_string(_px_bold, Vector2(vx + 72, sr.position.y + 64), pot_str, HORIZONTAL_ALIGNMENT_LEFT, -1, 30, INK)
	draw_string(_px_semibold, Vector2(vx + 72 + pot_w + 7.0, sr.position.y + 62), "pogs", HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color("5a3d22"))


func _draw_challenge_button() -> void:
	var br: Rect2 = _btn_rect
	if _hover_btn:
		br.position.y -= 2.0
	_draw_depth_box(br, ORANGE, ORANGE_HI, ORANGE_SH, 4, 8)
	draw_texture_rect(_pog_tex[1], Rect2(br.position.x + 150, br.position.y + 18, 32, 32), false)
	_draw_outlined_text(_px_title, Vector2(br.position.x + 194, br.position.y + 44), "CHALLENGE!", HORIZONTAL_ALIGNMENT_LEFT, -1, 32, CREAM, 3, 2)

	# Cream Enter keycap with pixel return arrow (Bold 26/1.5=17)
	var kr: Rect2 = Rect2(br.position.x + 412, br.position.y + 17, 102, 34)
	_draw_depth_box(kr, CREAM, Color.WHITE, TAN_DARK, 2, 3)
	draw_string(_px_bold, Vector2(kr.position.x + 14, kr.position.y + 23), "Enter", HORIZONTAL_ALIGNMENT_LEFT, -1, 20, INK)
	var ax: float = kr.position.x + 82.0
	var ay: float = kr.position.y + 18.0
	draw_line(Vector2(ax, ay - 6), Vector2(ax, ay), INK, 2.0)
	draw_line(Vector2(ax, ay), Vector2(ax - 10, ay), INK, 2.0)
	draw_line(Vector2(ax - 10, ay), Vector2(ax - 6, ay - 4), INK, 2.0)
	draw_line(Vector2(ax - 10, ay), Vector2(ax - 6, ay + 4), INK, 2.0)
