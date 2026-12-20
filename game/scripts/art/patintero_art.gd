class_name PatinteroArt
extends RefCounted
## Code-generated pixel art for Patintero: court tiles, top-down players, effects, HUD art, role cards.
## Everything is deterministic (hash noise, no random seeds) and nearest filtered. See docs/assets/patintero.md.

const TILE: int = 32
const SPRITE: int = 24
const INK: Color = Color("1a1020")
const CHALK: Color = Color("f4ecd8")
const ASPHALT: Color = Color("77726e")
const PAVEMENT: Color = Color("bcae9a")
const PAPER: Color = Color("f6e7c8")
const GOLD: Color = Color("f2c14e")
const SHOES: Color = Color("5a3a2a")
const ATTACK: Color = Color("3b78e0")
const DEFEND: Color = Color("d9433a")
const DIRS: Array[StringName] = [&"down", &"up", &"left", &"right"]
const TILE_NAMES: Array[StringName] = [
	&"road_a", &"road_b", &"road_c", &"line_h", &"line_v",
	&"corner_tl", &"corner_tr", &"corner_bl", &"corner_br",
	&"t_up", &"t_down", &"t_left", &"t_right", &"cross",
	&"start_zone", &"end_zone", &"curb_l", &"curb_r",
	&"detail_pebbles", &"detail_cap", &"detail_dust",
]
const OVERLAY_TILES: Array[StringName] = [&"curb_l", &"curb_r", &"detail_pebbles", &"detail_cap", &"detail_dust"]
const ATTACKER_VARIATIONS: int = 3
const DEFENDER_VARIATIONS: int = 4

static var _frames_cache: Dictionary = {}


# ================================================================== helpers

static func _img(w: int, h: int) -> Image:
	return Image.create_empty(w, h, false, Image.FORMAT_RGBA8)


static func _tex(image: Image) -> ImageTexture:
	return ImageTexture.create_from_image(image)


static func _hash(x: int, y: int, salt: int) -> int:
	var h: int = x * 374761393 + y * 668265263 + salt * 1442695041 + 1013904223
	h = (h ^ (h >> 13)) * 1274126177
	h = h ^ (h >> 16)
	return h & 0x7fffffff


static func _px(img: Image, x: int, y: int, c: Color) -> void:
	if x >= 0 and y >= 0 and x < img.get_width() and y < img.get_height():
		img.set_pixel(x, y, c)


static func _fill(img: Image, x: int, y: int, w: int, h: int, c: Color) -> void:
	img.fill_rect(Rect2i(x, y, w, h), c)


## Filled block with a darker right edge (same shading as PixelSprites).
static func _blk(img: Image, x: int, y: int, w: int, h: int, c: Color) -> void:
	if w <= 0 or h <= 0:
		return
	img.fill_rect(Rect2i(x, y, w, h), c)
	if w > 1:
		img.fill_rect(Rect2i(x + w - 1, y, 1, h), c.darkened(0.2))


static func _rounded(img: Image, x: int, y: int, w: int, h: int, c: Color) -> void:
	_blk(img, x + 1, y, w - 2, h, c)
	_blk(img, x, y + 1, w, h - 2, c)


static func _disc(img: Image, cx: float, cy: float, r: float, c: Color) -> void:
	for y: int in range(int(cy - r) - 1, int(cy + r) + 2):
		for x: int in range(int(cx - r) - 1, int(cx + r) + 2):
			if Vector2(x + 0.5 - cx, y + 0.5 - cy).length() <= r:
				_px(img, x, y, c)


static func _line(img: Image, a: Vector2, b: Vector2, c: Color, thick: int) -> void:
	var steps: int = int(a.distance_to(b)) * 2 + 1
	for i: int in range(steps + 1):
		var p: Vector2 = a.lerp(b, float(i) / steps)
		@warning_ignore("integer_division")
		_fill_c(img, int(round(p.x)) - thick / 2, int(round(p.y)) - thick / 2, thick, c)


static func _fill_c(img: Image, x: int, y: int, size: int, c: Color) -> void:
	for yy: int in range(y, y + size):
		for xx: int in range(x, x + size):
			_px(img, xx, yy, c)


static func _scaled(img: Image, factor: int) -> Image:
	var out: Image = img.duplicate() as Image
	out.resize(img.get_width() * factor, img.get_height() * factor, Image.INTERPOLATE_NEAREST)
	return out


static func _bitmap(rows: Array, palette: Dictionary) -> Image:
	var w: int = (rows[0] as String).length()
	var img: Image = _img(w, rows.size())
	for y: int in range(rows.size()):
		var row: String = rows[y]
		for x: int in range(row.length()):
			img.set_pixel(x, y, palette.get(row[x], Color(0, 0, 0, 0)))
	return img


static func _text(img: Image, text: String, y: int, color: Color, scale: int, outline: Color = Color(0, 0, 0, 0), cx: int = -1) -> void:
	@warning_ignore("integer_division")
	var left: int = (img.get_width() - PixelFont.width(text) * scale) / 2 if cx < 0 else cx - PixelFont.width(text) * scale / 2
	if outline.a > 0.0:
		for o: Vector2i in [Vector2i(-1, 0), Vector2i(1, 0), Vector2i(0, -1), Vector2i(0, 1), Vector2i(-1, -1), Vector2i(1, 1), Vector2i(-1, 1), Vector2i(1, -1), Vector2i(0, 2), Vector2i(1, 2)]:
			@warning_ignore("integer_division")
			PixelFont.draw_scaled(img, text, Vector2i(left, y) + o * maxi(1, scale / 2), outline, scale)
	PixelFont.draw_scaled(img, text, Vector2i(left, y), color, scale)


# ================================================================== court tiles

static func tile_names() -> Array[StringName]:
	return TILE_NAMES


## One 32x32 tile. Overlay tiles (curb_*, detail_*) are transparent unless `on_road` is true.
static func tile(kind: StringName, on_road: bool = false) -> ImageTexture:
	var key: String = "tile_%s_%s" % [kind, on_road]
	if not _frames_cache.has(key):
		var img: Image = _tile_image(kind, 0)
		if on_road and OVERLAY_TILES.has(kind):
			var base: Image = _asphalt(0)
			base.blend_rect(img, Rect2i(0, 0, TILE, TILE), Vector2i.ZERO)
			img = base
		_frames_cache[key] = _tex(img)
	return _frames_cache[key]


static func _asphalt(variant: int) -> Image:
	var img: Image = _img(TILE, TILE)
	for y: int in range(TILE):
		for x: int in range(TILE):
			var h: int = _hash(x, y, 11 + variant) % 100
			var c: Color = ASPHALT
			if h < 14:
				c = ASPHALT.lightened(0.07)
			elif h < 30:
				c = ASPHALT.darkened(0.08)
			elif h < 32:
				c = ASPHALT.lightened(0.18)
			img.set_pixel(x, y, c)
	var dark: Color = ASPHALT.darkened(0.5)
	if variant == 1:
		var x: int = 22
		for y: int in range(0, TILE):
			var step: int = _hash(y, 3, 5) % 3
			x += step - 1 if y % 2 == 0 else 0
			_px(img, x, y, dark)
			if y % 3 != 0:
				_px(img, x + 1, y, ASPHALT.darkened(0.25))
			if y == 15:
				for k: int in range(1, 9):
					@warning_ignore("integer_division")
					_px(img, x + k, y + k / 3, dark)
	elif variant == 2:
		_fill(img, 6, 9, 17, 11, ASPHALT.darkened(0.1))
		_fill(img, 6, 9, 17, 1, ASPHALT.darkened(0.3))
		_fill(img, 6, 19, 17, 1, ASPHALT.darkened(0.3))
		_fill(img, 6, 9, 1, 11, ASPHALT.darkened(0.3))
		_fill(img, 22, 9, 1, 11, ASPHALT.darkened(0.3))
		for i: int in range(0, 8):
			@warning_ignore("integer_division")
			_px(img, 25 + i / 2, 24 + i, dark)
	return img


static func _tile_image(kind: StringName, salt: int) -> Image:
	var variant: int = 0 if salt == 0 else _hash(salt, 1, 2) % 3
	match kind:
		&"road_a":
			return _asphalt(0)
		&"road_b":
			return _asphalt(1)
		&"road_c":
			return _asphalt(2)
		&"line_h":
			return _line_tile(true, true, false, false, variant, salt)
		&"line_v":
			return _line_tile(false, false, true, true, variant, salt)
		&"corner_tl":
			return _line_tile(false, true, false, true, variant, salt)
		&"corner_tr":
			return _line_tile(true, false, false, true, variant, salt)
		&"corner_bl":
			return _line_tile(false, true, true, false, variant, salt)
		&"corner_br":
			return _line_tile(true, false, true, false, variant, salt)
		&"t_up":
			return _line_tile(true, true, true, false, variant, salt)
		&"t_down":
			return _line_tile(true, true, false, true, variant, salt)
		&"t_left":
			return _line_tile(true, false, true, true, variant, salt)
		&"t_right":
			return _line_tile(false, true, true, true, variant, salt)
		&"cross":
			return _line_tile(true, true, true, true, variant, salt)
		&"start_zone":
			return _start_tile(variant, salt)
		&"end_zone":
			return _end_tile(variant, salt)
		&"curb_l":
			return _curb(true)
		&"curb_r":
			return _curb(false)
		&"detail_pebbles":
			return _pebbles()
		&"detail_cap":
			return _bottle_cap()
		&"detail_dust":
			return _chalk_dust()
	return _asphalt(0)


## Chalk arms from the tile center. Out-of-tile counts as "line continues" so seams have no edge shading.
static func _line_tile(l: bool, r: bool, u: bool, d: bool, variant: int, salt: int) -> Image:
	var img: Image = _asphalt(variant)
	var mask: PackedByteArray = PackedByteArray()
	mask.resize(TILE * TILE)
	_mrect(mask, 14, 14, 4, 4)
	if l:
		_mrect(mask, 0, 14, 15, 4)
	if r:
		_mrect(mask, 14, 14, 18, 4)
	if u:
		_mrect(mask, 14, 0, 4, 15)
	if d:
		_mrect(mask, 14, 14, 4, 18)
	_paint_chalk(img, mask, salt)
	return img


static func _mrect(m: PackedByteArray, x: int, y: int, w: int, h: int) -> void:
	for yy: int in range(y, y + h):
		for xx: int in range(x, x + w):
			if xx >= 0 and yy >= 0 and xx < TILE and yy < TILE:
				m[yy * TILE + xx] = 1


static func _on(m: PackedByteArray, x: int, y: int) -> bool:
	if x < 0 or y < 0 or x >= TILE or y >= TILE:
		return true
	return m[y * TILE + x] == 1


static func _paint_chalk(img: Image, m: PackedByteArray, salt: int) -> void:
	for y: int in range(TILE):
		for x: int in range(TILE):
			var here: bool = m[y * TILE + x] == 1
			var h: int = _hash(x, y, 31 + salt) % 100
			if not here:
				var near: bool = _on(m, x - 1, y) and x > 0 or _on(m, x + 1, y) and x < TILE - 1 or _on(m, x, y - 1) and y > 0 or _on(m, x, y + 1) and y < TILE - 1
				if near and h < 16:
					img.set_pixel(x, y, (img.get_pixel(x, y) as Color).lerp(CHALK, 0.4))
				continue
			var top: bool = not _on(m, x, y - 1)
			var left: bool = not _on(m, x - 1, y)
			var bottom: bool = not _on(m, x, y + 1)
			var right: bool = not _on(m, x + 1, y)
			var edge: bool = top or left or bottom or right
			if (edge and h < 20) or h < 4:
				continue
			var c: Color = CHALK
			if bottom or right:
				c = CHALK.darkened(0.17)
			elif h > 90:
				c = CHALK.darkened(0.06)
			img.set_pixel(x, y, c)


static func _start_tile(variant: int, salt: int) -> Image:
	var img: Image = _asphalt(variant)
	var m: PackedByteArray = PackedByteArray()
	m.resize(TILE * TILE)
	_mrect(m, 0, 0, TILE, 3)
	_mrect(m, 0, 29, TILE, 3)
	for k: int in range(0, 6):  # chevron pointing up (the way the attackers run), kept inside the tile
		_mrect(m, 15 - k * 2, 10 + k * 2, 3, 3)
		_mrect(m, 14 + k * 2, 10 + k * 2, 3, 3)
	_paint_chalk(img, m, salt + 7)
	return img


static func _end_tile(variant: int, salt: int) -> Image:
	var img: Image = _asphalt(variant)
	var m: PackedByteArray = PackedByteArray()
	m.resize(TILE * TILE)
	_mrect(m, 0, 9, TILE, 2)
	_mrect(m, 0, 21, TILE, 2)
	var dark: Color = Color("3a3438")
	for y: int in range(11, 21):
		for x: int in range(TILE):
			@warning_ignore("integer_division")
			var white: bool = (x / 5 + (y - 11) / 5) % 2 == 0
			if white:
				_mrect(m, x, y, 1, 1)
			else:
				img.set_pixel(x, y, dark)
	_paint_chalk(img, m, salt + 3)
	return img


## Curb strip on the left or right edge of the court (transparent overlay, 7 px wide).
static func _curb(left: bool) -> Image:
	var img: Image = _img(TILE, TILE)
	for y: int in range(TILE):
		for x: int in range(4):
			var h: int = _hash(x, y, 90) % 100
			var c: Color = PAVEMENT.darkened(0.1)
			if h < 20:
				c = PAVEMENT.lightened(0.06)
			elif h < 34:
				c = PAVEMENT.darkened(0.2)
			if y % 16 == 0:
				c = PAVEMENT.darkened(0.4)
			img.set_pixel(x, y, c)
		img.set_pixel(4, y, Color("d9cfbd"))
		img.set_pixel(5, y, Color(INK, 0.55))
		img.set_pixel(6, y, Color(INK, 0.22))
	if not left:
		img.flip_x()
	return img


static func _pebbles() -> Image:
	var img: Image = _img(TILE, TILE)
	for p: Vector3i in [Vector3i(6, 9, 2), Vector3i(22, 21, 2), Vector3i(13, 26, 1), Vector3i(26, 6, 1)]:
		_fill(img, p.x, p.y + 1, p.z + 1, 1, Color(INK, 0.4))
		_fill(img, p.x, p.y, p.z, p.z, Color("a39c94"))
		_px(img, p.x, p.y, Color("cfc8bd"))
	return img


static func _bottle_cap() -> Image:
	var img: Image = _img(TILE, TILE)
	_disc(img, 20.5, 12.5, 4.5, INK)
	_disc(img, 20.5, 12.5, 3.5, Color("c23a2e"))
	_disc(img, 20.5, 12.5, 1.6, Color("8e2a22"))
	_px(img, 18, 10, Color("f0a89a"))
	_px(img, 19, 10, Color("f0a89a"))
	_px(img, 18, 11, Color("f0a89a"))
	_fill(img, 17, 18, 8, 1, Color(INK, 0.3))
	return img


static func _chalk_dust() -> Image:
	var img: Image = _img(TILE, TILE)
	for y: int in range(TILE):
		for x: int in range(TILE):
			var d: float = Vector2(x - 12, (y - 20) * 1.6).length()
			if d < 10.0 and _hash(x, y, 77) % 100 < 26:
				img.set_pixel(x, y, Color(CHALK, 0.45))
	_fill(img, 16, 8, 7, 3, CHALK)
	_fill(img, 16, 10, 7, 1, CHALK.darkened(0.2))
	_fill(img, 15, 9, 1, 1, CHALK.darkened(0.2))
	return img


static func _kind_for(l: bool, r: bool, u: bool, d: bool) -> StringName:
	var key: String = "%d%d%d%d" % [int(l), int(r), int(u), int(d)]
	var table: Dictionary = {
		"1100": &"line_h", "0011": &"line_v", "0101": &"corner_tl", "1001": &"corner_tr",
		"0110": &"corner_bl", "1010": &"corner_br", "1110": &"t_up", "1101": &"t_down",
		"1011": &"t_left", "0111": &"t_right", "1111": &"cross",
	}
	return table.get(key, &"road_a")


## One assembled court: cols*32 x rows*32 px. Row 0 is the far end (finish), the last row the start zone.
## `line_rows` are full-width defender lines, `center_col` gets a vertical line between the first and last line row.
static func court_texture(cols: int, rows: int, line_rows: Array, center_col: int) -> ImageTexture:
	var key: String = "court_%d_%d_%s_%d" % [cols, rows, str(line_rows), center_col]
	if _frames_cache.has(key):
		return _frames_cache[key]
	var img: Image = _img(cols * TILE, rows * TILE)
	var first: int = 9999
	var last: int = -1
	for row: Variant in line_rows:
		first = mini(first, int(row))
		last = maxi(last, int(row))
	for r: int in range(rows):
		for c: int in range(cols):
			var salt: int = c * 13 + r * 7 + 1
			var kind: StringName = &"road_a"
			var on_line: bool = line_rows.has(r)
			var on_center: bool = c == center_col and r >= first and r <= last
			if r == 0:
				kind = &"end_zone"
			elif r == rows - 1:
				kind = &"start_zone"
			elif on_line and on_center:
				kind = _kind_for(true, true, r > first, r < last)
			elif on_line:
				kind = &"line_h"
			elif on_center:
				kind = &"line_v"
			var cell: Image = _tile_image(kind, salt)
			if kind == &"road_a":
				cell = _asphalt(1 + _hash(c, r, 4) % 2 if _hash(c, r, 6) % 6 == 0 else 0)
				var roll: int = _hash(c, r, 5) % 100
				var detail: StringName = &""
				if roll < 9:
					detail = &"detail_pebbles"
				elif roll < 11:
					detail = &"detail_cap"
				elif roll < 20:
					detail = &"detail_dust"
				if detail != &"":
					cell.blend_rect(_tile_image(detail, 0), Rect2i(0, 0, TILE, TILE), Vector2i.ZERO)
			img.blit_rect(cell, Rect2i(0, 0, TILE, TILE), Vector2i(c * TILE, r * TILE))
	for r: int in range(rows):
		img.blend_rect(_curb(true), Rect2i(0, 0, TILE, TILE), Vector2i(0, r * TILE))
		img.blend_rect(_curb(false), Rect2i(0, 0, TILE, TILE), Vector2i((cols - 1) * TILE, r * TILE))
	var tex: ImageTexture = _tex(img)
	_frames_cache[key] = tex
	return tex


## Sidewalk paver tile for the screen background (32x32, tileable).
static func backdrop_tile() -> ImageTexture:
	if _frames_cache.has("backdrop"):
		return _frames_cache["backdrop"]
	var base: Color = Color("5c5148")
	var img: Image = _img(TILE, TILE)
	for y: int in range(TILE):
		for x: int in range(TILE):
			var h: int = _hash(x, y, 55) % 100
			var c: Color = base
			if h < 12:
				c = base.lightened(0.06)
			elif h < 26:
				c = base.darkened(0.07)
			if x % 16 == 0 or y % 16 == 0:
				c = base.darkened(0.3)
			elif x % 16 == 1 or y % 16 == 1:
				c = base.lightened(0.1)
			img.set_pixel(x, y, c)
	var tex: ImageTexture = _tex(img)
	_frames_cache["backdrop"] = tex
	return tex


# ================================================================== players

static func team_color(team: StringName) -> Color:
	return ATTACK if team == &"attacker" else DEFEND


static func variation_count(team: StringName) -> int:
	return ATTACKER_VARIATIONS if team == &"attacker" else DEFENDER_VARIATIONS


static func _look(team: StringName, variation: int) -> Dictionary:
	if team == &"attacker":
		var looks: Array[Dictionary] = [
			{"skin": Color("c68a5a"), "hair": Color("1e1612"), "shirt": Color("3b78e0"), "shorts": Color("f0e8d0"), "style": 0, "stripe": Color("ffffff"), "cap": ATTACK},
			{"skin": Color("e2b28a"), "hair": Color("4a3222"), "shirt": Color("2f62c8"), "shorts": Color("2b3a5a"), "style": 1, "stripe": Color("ffffff"), "cap": ATTACK},
			{"skin": Color("9a6440"), "hair": Color("1a1020"), "shirt": Color("4f8cf2"), "shorts": Color("f0b838"), "style": 2, "stripe": Color("ffffff"), "cap": Color("2a4fa8")},
		]
		return looks[variation % looks.size()]
	var dl: Array[Dictionary] = [
		{"skin": Color("c68a5a"), "hair": Color("1e1612"), "shirt": Color("d9433a"), "shorts": Color("4a4450"), "style": 0, "stripe": GOLD, "cap": DEFEND},
		{"skin": Color("be7e52"), "hair": Color("1a1020"), "shirt": Color("c23a2e"), "shorts": Color("2b2230"), "style": 1, "stripe": GOLD, "cap": DEFEND},
		{"skin": Color("e2b28a"), "hair": Color("7a4a22"), "shirt": Color("e05a48"), "shorts": Color("4a4450"), "style": 3, "stripe": GOLD, "cap": DEFEND},
		{"skin": Color("8a5a3a"), "hair": Color("1e1612"), "shirt": Color("b8322a"), "shorts": Color("5a5a64"), "style": 2, "stripe": GOLD, "cap": Color("8e2220")},
	]
	return dl[variation % dl.size()]


## SpriteFrames for one player look. Animations: idle_<dir> (2 frames), walk_<dir> (4), crossing_<dir> (2),
## tagged (2), cheer (2), with dir in down/up/left/right. Frames are 24x24, feet near the bottom center.
static func character_frames(team: StringName, variation: int) -> SpriteFrames:
	var key: String = "frames_%s_%d" % [team, variation]
	if _frames_cache.has(key):
		return _frames_cache[key]
	var frames: SpriteFrames = SpriteFrames.new()
	frames.remove_animation(&"default")
	var look: Dictionary = _look(team, variation)
	for dir: StringName in DIRS:
		_add_anim(frames, StringName("idle_%s" % dir), 2.0, team, look, "idle", String(dir), 2)
		_add_anim(frames, StringName("walk_%s" % dir), 8.0, team, look, "walk", String(dir), 4)
		_add_anim(frames, StringName("crossing_%s" % dir), 10.0, team, look, "crossing", String(dir), 2)
	_add_anim(frames, &"tagged", 3.0, team, look, "tagged", "down", 2)
	_add_anim(frames, &"cheer", 6.0, team, look, "cheer", "down", 2)
	_frames_cache[key] = frames
	return frames


static func _add_anim(frames: SpriteFrames, anim: StringName, fps: float, team: StringName, look: Dictionary, kind: String, dir: String, count: int) -> void:
	frames.add_animation(anim)
	frames.set_animation_speed(anim, fps)
	frames.set_animation_loop(anim, true)
	for step: int in range(count):
		frames.add_frame(anim, _tex(char_image(team, look, kind, dir, step)))


## One composed 24x24 frame (team ring + shadow + outlined body).
static func char_image(team: StringName, look: Dictionary, kind: String, dir: String, step: int) -> Image:
	var img: Image = _img(SPRITE, SPRITE)
	match kind:
		"tagged":
			_body_tagged(img, look, step)
		"cheer":
			var jump: int = 2 if step == 1 else 0
			_body_fb(img, look, false, 0, false, -jump, 21 - jump, true)
		_:
			var walking: bool = kind != "idle"
			var crouch: int = 2 if kind == "crossing" else 0
			var s: int = step * 2 if kind == "crossing" else step
			if dir == "left" or dir == "right":
				_body_side(img, look, s, walking, crouch, 21, -1 if kind == "crossing" else 0)
			else:
				_body_fb(img, look, dir == "up", s, walking, crouch, 21, false)
	PixelTextures.outline(img, INK)
	if kind == "tagged":
		_stars(img, step)
	if kind == "crossing":
		_speed_lines(img, dir)
	if dir == "right":
		img.flip_x()
	var out: Image = _img(SPRITE, SPRITE)
	_team_ring(out, team)
	out.blend_rect(img, Rect2i(0, 0, SPRITE, SPRITE), Vector2i.ZERO)
	return out


static func _team_ring(img: Image, team: StringName) -> void:
	var c: Color = team_color(team)
	for y: int in range(SPRITE):
		for x: int in range(SPRITE):
			var nd: float = pow((x + 0.5 - 12.0) / 10.8, 2.0) + pow((y + 0.5 - 21.0) / 3.3, 2.0)
			if nd <= 0.5:
				img.set_pixel(x, y, Color(c.darkened(0.45), 0.8))
			elif nd <= 1.0:
				img.set_pixel(x, y, Color(c.lightened(0.15), 0.95))


static func _hair_front(img: Image, look: Dictionary, ht: int) -> void:
	var hair: Color = look["hair"]
	var cap: Color = look["cap"]
	var stripe: Color = look["stripe"]
	match int(look["style"]):
		0:
			_rounded(img, 7, ht, 10, 4, hair)
			_blk(img, 7, ht + 4, 1, 2, hair)
			_blk(img, 16, ht + 4, 1, 2, hair)
			_blk(img, 8, ht + 3, 3, 1, hair)
			_px(img, 9, ht + 1, hair.lightened(0.3))
		1:
			_rounded(img, 7, ht, 10, 4, hair)
			_blk(img, 6, ht + 2, 2, 10, hair)
			_blk(img, 16, ht + 2, 2, 10, hair)
			_blk(img, 8, ht + 3, 4, 1, hair)
			_px(img, 9, ht + 1, hair.lightened(0.3))
		2:
			_blk(img, 7, ht + 4, 1, 2, hair)
			_blk(img, 16, ht + 4, 1, 2, hair)
			_rounded(img, 7, ht - 1, 10, 4, cap)
			_blk(img, 6, ht + 3, 12, 1, cap.darkened(0.35))
			_px(img, 10, ht, cap.lightened(0.35))
		_:
			_rounded(img, 7, ht, 10, 3, hair)
			_blk(img, 7, ht + 3, 10, 1, stripe if stripe != Color("ffffff") else GOLD)
			_px(img, 9, ht + 1, hair.lightened(0.3))


static func _hair_back(img: Image, look: Dictionary, ht: int) -> void:
	var hair: Color = look["hair"]
	var cap: Color = look["cap"]
	match int(look["style"]):
		0:
			_rounded(img, 7, ht, 10, 8, hair)
		1:
			_rounded(img, 7, ht, 10, 9, hair)
			_blk(img, 6, ht + 3, 12, 9, hair)
		2:
			_rounded(img, 7, ht + 2, 10, 6, hair)
			_rounded(img, 7, ht - 1, 10, 5, cap)
			_blk(img, 7, ht + 3, 10, 1, cap.darkened(0.3))
		_:
			_rounded(img, 7, ht, 10, 8, hair)
			_blk(img, 7, ht + 3, 10, 1, GOLD)
	_px(img, 9, ht + 1, hair.lightened(0.3))


static func _hair_side(img: Image, look: Dictionary, ht: int, lean: int) -> void:
	var hair: Color = look["hair"]
	var cap: Color = look["cap"]
	var x: int = 7 + lean
	match int(look["style"]):
		0:
			_rounded(img, x, ht, 10, 4, hair)
			_blk(img, x + 5, ht + 3, 5, 5, hair)
		1:
			_rounded(img, x, ht, 10, 4, hair)
			_blk(img, x + 5, ht + 2, 5, 11, hair)
		2:
			_blk(img, x + 5, ht + 4, 5, 3, hair)
			_rounded(img, x, ht - 1, 10, 4, cap)
			_blk(img, x - 3, ht + 3, 9, 1, cap.darkened(0.35))
		_:
			_rounded(img, x, ht, 10, 3, hair)
			_blk(img, x + 5, ht + 3, 5, 4, hair)
			_blk(img, x, ht + 3, 10, 1, GOLD)
	_px(img, x + 3, ht + 1, hair.lightened(0.3))


static func _face_front(img: Image, look: Dictionary, ht: int, open_mouth: bool) -> void:
	var skin: Color = look["skin"]
	_rounded(img, 7, ht, 10, 9, skin)
	_fill(img, 9, ht + 8, 6, 1, skin.darkened(0.25))
	_blk(img, 9, ht + 5, 1, 2, INK)
	_blk(img, 14, ht + 5, 1, 2, INK)
	var blush: Color = skin.lerp(Color("e0605a"), 0.45)
	_px(img, 8, ht + 7, blush)
	_px(img, 15, ht + 7, blush)
	if open_mouth:
		_fill(img, 10, ht + 7, 4, 2, INK)
		_fill(img, 11, ht + 8, 2, 1, Color("e0605a"))
	else:
		_fill(img, 11, ht + 7, 2, 1, skin.darkened(0.45))


static func _leg(img: Image, x: int, hip: int, foot: int, skin: Color, wide: int = 3) -> void:
	if foot > hip:
		_blk(img, x, hip, wide, foot - hip, skin)
	_blk(img, x, foot, wide, 1, SHOES)


## Front (down) or back (up) view.
static func _body_fb(img: Image, look: Dictionary, back: bool, step: int, walking: bool, shift: int, feet: int, arms_up: bool) -> void:
	var skin: Color = look["skin"]
	var shirt: Color = look["shirt"]
	var shorts: Color = look["shorts"]
	var stripe: Color = look["stripe"]
	var bob: int = 0
	if walking and step % 2 == 1:
		bob = -1
	elif not walking and step == 1:
		bob = 1
	var ht: int = 3 + shift + bob
	var tt: int = ht + 9
	var hip: int = tt + 7
	_leg(img, 8, hip, feet - (1 if walking and step == 0 else 0), skin)
	_leg(img, 13, hip, feet - (1 if walking and step == 2 else 0), skin)
	_blk(img, 7, tt + 5, 10, 2, shorts)
	_blk(img, 6, tt, 12, 5, shirt)
	_fill(img, 6, tt + 4, 12, 1, shirt.darkened(0.22))
	_fill(img, 7, tt + 2, 10, 1, stripe)
	for side: int in range(2):
		var x: int = 4 + side * 14
		var swing: int = 0
		if walking and step == side * 2:
			swing = 1
		elif walking and step == (1 - side) * 2:
			swing = -1
		if arms_up:
			_blk(img, x - 1 + side * 2, tt - 6, 2, 8, skin)
			_blk(img, x, tt, 2, 2, shirt.darkened(0.12))
		else:
			_blk(img, x, tt + swing, 2, 2, shirt.darkened(0.12))
			_blk(img, x, tt + 2 + swing, 2, 3, skin)
	if back:
		_rounded(img, 7, ht, 10, 9, skin)
		_hair_back(img, look, ht)
	else:
		_face_front(img, look, ht, arms_up)
		_hair_front(img, look, ht)


## Left-facing view (the right view is this one flipped).
static func _body_side(img: Image, look: Dictionary, step: int, walking: bool, shift: int, feet: int, lean: int) -> void:
	var skin: Color = look["skin"]
	var shirt: Color = look["shirt"]
	var shorts: Color = look["shorts"]
	var bob: int = 0
	if walking and step % 2 == 1:
		bob = -1
	elif not walking and step == 1:
		bob = 1
	var ht: int = 3 + shift + bob
	var tt: int = ht + 9
	var hip: int = tt + 7
	var near_x: int = 10
	var far_x: int = 11
	if walking and step % 4 == 0:
		near_x = 6
		far_x = 14
	elif walking and step % 4 == 2:
		near_x = 14
		far_x = 6
	_leg(img, far_x, hip, feet, skin.darkened(0.25))
	_leg(img, near_x, hip, feet, skin)
	_blk(img, 8, tt + 5, 8, 2, shorts)
	_blk(img, 8, tt, 8, 5, shirt)
	_fill(img, 8, tt + 4, 8, 1, shirt.darkened(0.22))
	_fill(img, 8, tt + 2, 8, 1, look["stripe"])
	var arm_x: int = clampi(11 - (near_x - 10), 7, 14)
	_blk(img, arm_x, tt, 2, 2, shirt.darkened(0.25))
	_blk(img, arm_x, tt + 2, 2, 3, skin)
	var x: int = 7 + lean
	_rounded(img, x, 3 + shift + bob, 10, 9, skin)
	_fill(img, x + 3, 3 + shift + bob + 8, 5, 1, skin.darkened(0.25))
	_blk(img, x + 2, 3 + shift + bob + 5, 1, 2, INK)
	_px(img, x - 1, 3 + shift + bob + 6, skin)
	_px(img, x + 1, 3 + shift + bob + 7, skin.lerp(Color("e0605a"), 0.45))
	_fill(img, x + 1, 3 + shift + bob + 8, 2, 1, skin.darkened(0.45))
	_hair_side(img, look, 3 + shift + bob, lean)


static func _body_tagged(img: Image, look: Dictionary, step: int) -> void:
	var skin: Color = look["skin"]
	var shirt: Color = (look["shirt"] as Color).lerp(Color(0.5, 0.5, 0.5), 0.45)
	var shorts: Color = look["shorts"]
	var ht: int = 7 + step
	_blk(img, 3, 20, 5, 2, skin)
	_blk(img, 16, 20, 5, 2, skin)
	_blk(img, 2, 21, 3, 1, SHOES)
	_blk(img, 19, 21, 3, 1, SHOES)
	_blk(img, 7, 19, 10, 2, shorts)
	_blk(img, 6, ht + 9, 12, 5, shirt)
	_fill(img, 6, ht + 13, 12, 1, shirt.darkened(0.22))
	_fill(img, 7, ht + 11, 10, 1, (look["stripe"] as Color).lerp(Color(0.5, 0.5, 0.5), 0.4))
	_face_front(img, look, ht, false)
	_fill(img, 10, ht + 6, 4, 2, skin)
	_fill(img, 10, ht + 7, 4, 1, INK)
	for ex: int in [8, 13]:  # X eyes
		_fill(img, ex, ht + 4, 3, 3, skin)
		_px(img, ex, ht + 4, INK)
		_px(img, ex + 2, ht + 4, INK)
		_px(img, ex + 1, ht + 5, INK)
		_px(img, ex, ht + 6, INK)
		_px(img, ex + 2, ht + 6, INK)
	_hair_front(img, look, ht)
	# hands on head
	_blk(img, 4, ht + 3, 2, 8, skin)
	_blk(img, 18, ht + 3, 2, 8, skin)
	_blk(img, 4, ht + 9, 2, 2, shirt.darkened(0.15))
	_blk(img, 18, ht + 9, 2, 2, shirt.darkened(0.15))
	_blk(img, 5, ht + 1, 3, 3, skin.lightened(0.1))
	_blk(img, 16, ht + 1, 3, 3, skin.lightened(0.1))


static func _stars(img: Image, step: int) -> void:
	for p: Vector2i in [Vector2i(3 + step * 2, 4), Vector2i(19 - step * 2, 3 + step)]:
		_px(img, p.x, p.y, GOLD)
		_px(img, p.x - 1, p.y, Color("fbe58a"))
		_px(img, p.x + 1, p.y, Color("fbe58a"))
		_px(img, p.x, p.y - 1, Color("fbe58a"))
		_px(img, p.x, p.y + 1, Color("fbe58a"))


static func _speed_lines(img: Image, dir: String) -> void:
	var c: Color = Color(1, 1, 1, 0.8)
	match dir:
		"left", "right":
			for y: int in [9, 13, 17]:
				_fill(img, 18 + (y % 3), y, 5 - (y % 3), 1, c)
		"down":
			for x: int in [8, 12, 15]:
				_fill(img, x, 0, 1, 4, c)
		_:
			for x: int in [8, 12, 15]:
				_fill(img, x, 20, 1, 3, c)


## One 24x24 frame as a texture (used by the gallery and by role cards).
static func character_texture(team: StringName, variation: int, anim: StringName, frame: int = 0) -> Texture2D:
	return character_frames(team, variation).get_frame_texture(anim, frame)


# ================================================================== effects

static func _frames_from(images: Array[Image], fps: float, loop: bool) -> SpriteFrames:
	var frames: SpriteFrames = SpriteFrames.new()
	frames.set_animation_speed(&"default", fps)
	frames.set_animation_loop(&"default", loop)
	for image: Image in images:
		frames.add_frame(&"default", _tex(image))
	return frames


## 4-frame tag burst, 40x40, centered on the tag tile (not looping).
static func tag_slap_frames() -> SpriteFrames:
	if _frames_cache.has("slap"):
		return _frames_cache["slap"]
	var images: Array[Image] = []
	var radii: Array[float] = [9.0, 14.0, 18.0, 19.0]
	for f: int in range(4):
		var img: Image = _img(40, 40)
		var center: Vector2 = Vector2(20, 20)
		var spikes: int = 8
		for pass_index: int in range(2):
			for i: int in range(spikes):
				var ang: float = TAU * i / spikes + 0.2
				var long: bool = i % 2 == 0
				var r: float = radii[f] * (1.0 if long else 0.65)
				var inner: float = 3.0 + f * 3.5
				if inner >= r - 1.0:
					continue
				var a: Vector2 = center + Vector2.from_angle(ang) * inner
				var b: Vector2 = center + Vector2.from_angle(ang) * r
				@warning_ignore("integer_division")
				var thick: int = 4 - f / 2 if long else 3 - f / 3
				if pass_index == 0:
					_line(img, a, b, INK, thick + 2)
				else:
					_line(img, a, b, Color("fff6d0") if f < 2 else GOLD, thick)
		if f < 3:
			_disc(img, 20, 20, 7.0 - f * 2.0, INK)
			_disc(img, 20, 20, 5.0 - f * 1.6, Color("fffaf0") if f == 0 else Color("fbe58a"))
		images.append(img)
	var frames: SpriteFrames = _frames_from(images, 14.0, false)
	_frames_cache["slap"] = frames
	return frames


## 4-frame dust puff, 24x24 (not looping).
static func dust_puff_frames() -> SpriteFrames:
	if _frames_cache.has("dust"):
		return _frames_cache["dust"]
	var images: Array[Image] = []
	var alphas: Array[float] = [0.95, 0.8, 0.55, 0.3]
	for f: int in range(4):
		var img: Image = _img(24, 24)
		var light: Color = Color(Color("e6dccb"), alphas[f])
		var shade: Color = Color(Color("b5a995"), alphas[f])
		for p: Vector3 in [Vector3(7, 16, 3), Vector3(12, 14, 4), Vector3(17, 16, 3)]:
			var r: float = p.z + f * 1.1
			var cx: float = 12.0 + (p.x - 12.0) * (1.0 + f * 0.35)
			var cy: float = p.y - f * 1.2
			_disc(img, cx, cy, r, shade)
			_disc(img, cx - 0.8, cy - 0.8, r - 1.0, light)
		images.append(img)
	var frames: SpriteFrames = _frames_from(images, 10.0, false)
	_frames_cache["dust"] = frames
	return frames


## 32x32 tile cursor. valid = green brackets, blocked = red brackets with an X.
static func cursor_texture(valid: bool) -> ImageTexture:
	var key: String = "cursor_%s" % valid
	if _frames_cache.has(key):
		return _frames_cache[key]
	var c: Color = Color("6be08a") if valid else Color("ff6a5a")
	var img: Image = _img(TILE, TILE)
	_fill(img, 2, 2, 28, 28, Color(c, 0.22))
	for corner: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 1)]:
		var ox: int = 1 if corner.x == 0 else 31
		var oy: int = 1 if corner.y == 0 else 31
		var dx: int = 1 if corner.x == 0 else -1
		var dy: int = 1 if corner.y == 0 else -1
		for i: int in range(8):
			for t: int in range(-1, 4):
				_px(img, ox + dx * i - (0 if corner.x == 0 else 0), oy + dy * t, INK if (t < 0 or t == 3) else c)
				_px(img, ox + dx * t, oy + dy * i, INK if (t < 0 or t == 3) else c)
	if not valid:
		_line(img, Vector2(11, 11), Vector2(20, 20), INK, 4)
		_line(img, Vector2(20, 11), Vector2(11, 20), INK, 4)
		_line(img, Vector2(11, 11), Vector2(20, 20), c, 2)
		_line(img, Vector2(20, 11), Vector2(11, 20), c, 2)
	var tex: ImageTexture = _tex(img)
	_frames_cache[key] = tex
	return tex


## Finish line flash, `width` x 32, 4 frames (not looping).
static func finish_flash_frames(width: int = 224) -> SpriteFrames:
	var key: String = "finish_%d" % width
	if _frames_cache.has(key):
		return _frames_cache[key]
	var images: Array[Image] = []
	var heights: Array[int] = [8, 16, 26, 30]
	var alphas: Array[float] = [1.0, 0.85, 0.55, 0.25]
	for f: int in range(4):
		var img: Image = _img(width, TILE)
		var h: int = heights[f]
		@warning_ignore("integer_division")
		var top: int = (TILE - h) / 2
		_fill(img, 0, top, width, h, Color(GOLD, alphas[f] * 0.5))
		@warning_ignore("integer_division")
		_fill(img, 0, top + h / 4, width, h / 2, Color(Color("fff6d0"), alphas[f]))
		@warning_ignore("integer_division")
		for i: int in range(width / 28):
			var sx: int = 10 + i * 28 + _hash(i, f, 3) % 10
			var sy: int = 4 + _hash(i, f, 4) % 24
			var r: int = 2 + (f % 2) * 2
			for k: int in range(-r, r + 1):
				_px(img, sx + k, sy, Color(1, 1, 1, alphas[f]))
				_px(img, sx, sy + k, Color(1, 1, 1, alphas[f]))
		images.append(img)
	var frames: SpriteFrames = _frames_from(images, 12.0, false)
	_frames_cache[key] = frames
	return frames


## "Your player" arrow, 14x16, pointing down. Place it above the head.
static func player_arrow() -> ImageTexture:
	if _frames_cache.has("arrow"):
		return _frames_cache["arrow"]
	var img: Image = _img(14, 16)
	_fill(img, 4, 1, 5, 6, GOLD)
	for i: int in range(6):
		_fill(img, 1 + i, 7 + i, 11 - i * 2, 1, GOLD)
	_fill(img, 4, 1, 1, 6, Color("fbe58a"))
	_fill(img, 8, 1, 1, 6, Color("b9832a"))
	PixelTextures.outline(img, INK)
	var tex: ImageTexture = _tex(img)
	_frames_cache["arrow"] = tex
	return tex


## Teal shimmer over a safe zone tile, 32x32, 4 looping frames.
static func safe_zone_frames() -> SpriteFrames:
	if _frames_cache.has("safe"):
		return _frames_cache["safe"]
	var images: Array[Image] = []
	for f: int in range(4):
		var img: Image = _img(TILE, TILE)
		_fill(img, 0, 0, TILE, TILE, Color(Color("5fe0d4"), 0.14))
		for y: int in range(TILE):
			for x: int in range(TILE):
				var band: int = (x + y + f * 8) % 32
				if band < 4:
					img.set_pixel(x, y, Color(Color("d8fff8"), 0.3 if band > 0 else 0.18))
		for i: int in range(3):
			var sx: int = 5 + _hash(i, 9, 2) % 22
			var sy: int = 5 + _hash(i, 8, 2) % 22
			if (f + i) % 4 < 2:
				for k: int in range(-1, 2):
					_px(img, sx + k, sy, Color(1, 1, 1, 0.9))
					_px(img, sx, sy + k, Color(1, 1, 1, 0.9))
		images.append(img)
	var frames: SpriteFrames = _frames_from(images, 5.0, true)
	_frames_cache["safe"] = frames
	return frames


# ================================================================== HUD art

static func clock_icon(scale: int = 2) -> ImageTexture:
	var img: Image = _img(16, 16)
	for y: int in range(16):
		for x: int in range(16):
			var d: float = Vector2(x + 0.5 - 8.0, y + 0.5 - 8.5).length()
			if d <= 7.2:
				img.set_pixel(x, y, INK if d > 6.2 else (Color("f08a4b") if d > 4.9 else Color("fff6e0")))
	_fill(img, 7, 4, 2, 5, INK)
	_fill(img, 8, 8, 4, 2, INK)
	_fill(img, 7, 2, 2, 1, Color("f08a4b"))
	_fill(img, 2, 1, 3, 2, INK)
	_fill(img, 11, 1, 3, 2, INK)
	_px(img, 3, 1, Color("f08a4b"))
	_px(img, 12, 1, Color("f08a4b"))
	return _tex(_scaled(img, scale))


static func whistle_icon(scale: int = 2) -> ImageTexture:
	var img: Image = _img(16, 16)
	var silver: Color = Color("c9d2d8")
	_disc(img, 5.0, 10.0, 4.5, silver)
	_fill(img, 8, 6, 8, 4, silver)
	_fill(img, 8, 9, 8, 1, silver.darkened(0.25))
	_fill(img, 3, 8, 2, 2, silver.lightened(0.5))
	_fill(img, 6, 5, 3, 1, INK)
	_disc(img, 5.0, 11.0, 1.6, INK)
	_fill(img, 2, 2, 2, 4, Color("d9534f"))
	_fill(img, 3, 1, 4, 2, Color("d9534f"))
	PixelTextures.outline(img, INK)
	return _tex(_scaled(img, scale))


static func check_icon(scale: int = 2) -> ImageTexture:
	var img: Image = _img(12, 12)
	_fill(img, 0, 0, 12, 12, INK)
	_fill(img, 1, 1, 10, 10, Color("4caf6a"))
	_fill(img, 1, 1, 10, 1, Color("7ad494"))
	for p: Vector2i in [Vector2i(2, 6), Vector2i(3, 7), Vector2i(4, 8), Vector2i(5, 7), Vector2i(6, 6), Vector2i(7, 5), Vector2i(8, 4), Vector2i(9, 3)]:
		_px(img, p.x, p.y, Color("fffaf0"))
		_px(img, p.x, p.y + 1, Color("fffaf0"))
	return _tex(_scaled(img, scale))


## Round role badge, 40x40: blue arrow for attackers, red shield with a chalk line for defenders.
static func role_badge(attacker: bool) -> ImageTexture:
	var key: String = "badge_%s" % attacker
	if _frames_cache.has(key):
		return _frames_cache[key]
	var c: Color = ATTACK if attacker else DEFEND
	var img: Image = _img(40, 40)
	_disc(img, 20, 20, 19.5, INK)
	_disc(img, 20, 20, 17.5, c.darkened(0.25))
	_disc(img, 20, 19, 16.0, c)
	_disc(img, 20, 20, 13.5, c.darkened(0.15))
	var rows: Array = []
	if attacker:
		rows = ["............", ".....ww.....", "....wwww....", "...wwwwww...", "..wwwwwwww..", ".wwwwwwwwww.",
			"....wwww....", "....wwww....", "....wwww....", "....wwww....", "....wwww....", "............"]
	else:
		rows = [".wwwwwwwwww.", ".wwwwwwwwww.", ".wwwwwwwwww.", ".wwwwwwwwww.", ".wwwwwwwwww.", ".wwwwwwwwww.",
			"..wwwwwwww..", "..wwwwwwww..", "...wwwwww...", "....wwww....", ".....ww.....", "............"]
	var glyph: Image = _bitmap(rows, {"w": Color("fffaf0")})
	if not attacker:
		for y: int in range(2, 8):  # inner red shield
			var inset: int = maxi(0, y - 5)
			for x: int in range(3 + inset, 9 - inset):
				glyph.set_pixel(x, y, DEFEND.darkened(0.05))
	glyph = _scaled(glyph, 2)
	var shadow: Image = glyph.duplicate() as Image
	for y: int in range(shadow.get_height()):
		for x: int in range(shadow.get_width()):
			if shadow.get_pixel(x, y).a > 0.0:
				shadow.set_pixel(x, y, Color(INK, 0.6))
	img.blend_rect(shadow, Rect2i(Vector2i.ZERO, shadow.get_size()), Vector2i(9, 10))
	img.blend_rect(glyph, Rect2i(Vector2i.ZERO, glyph.get_size()), Vector2i(8, 8))
	var tex: ImageTexture = _tex(img)
	_frames_cache[key] = tex
	return tex


## A row of little players: `alive` in team color, then `tagged` greyed with X eyes. Each pip 16x16 x scale.
static func team_pips(alive: int, tagged: int, team: StringName, scale: int = 2) -> ImageTexture:
	var total: int = maxi(alive + tagged, 1)
	var img: Image = _img(total * 16, 16)
	var look: Dictionary = _look(team, 0)
	for i: int in range(alive + tagged):
		var out: bool = i >= alive
		var pip: Image = _img(16, 16)
		var shirt: Color = Color("8a8890") if out else team_color(team)
		var skin: Color = Color("9a9298") if out else Color(look["skin"])
		_blk(pip, 3, 9, 10, 5, shirt)
		_fill(pip, 3, 12, 10, 1, shirt.darkened(0.25))
		_rounded(pip, 4, 1, 8, 8, skin)
		_fill(pip, 4, 1, 8, 2, Color("4a4450") if out else Color(look["hair"]))
		if out:
			for ex: int in [5, 9]:
				_px(pip, ex, 5, INK)
				_px(pip, ex + 2, 5, INK)
				_px(pip, ex + 1, 6, INK)
				_px(pip, ex, 7, INK)
				_px(pip, ex + 2, 7, INK)
		else:
			_fill(pip, 5, 5, 1, 2, INK)
			_fill(pip, 10, 5, 1, 2, INK)
		PixelTextures.outline(pip, INK)
		img.blend_rect(pip, Rect2i(0, 0, 16, 16), Vector2i(i * 16, 0))
	return _tex(_scaled(img, scale))


## Check boxes for lines crossed: `crossed` ticked green, the rest empty.
static func line_pips(crossed: int, total: int, scale: int = 2) -> ImageTexture:
	var img: Image = _img(maxi(total, 1) * 14, 14)
	for i: int in range(total):
		var x: int = i * 14 + 1
		_fill(img, x, 1, 12, 12, INK)
		if i < crossed:
			_fill(img, x + 1, 2, 10, 10, Color("4caf6a"))
			_fill(img, x + 1, 2, 10, 1, Color("7ad494"))
			for p: Vector2i in [Vector2i(2, 7), Vector2i(3, 8), Vector2i(4, 9), Vector2i(5, 8), Vector2i(6, 7), Vector2i(7, 6), Vector2i(8, 5), Vector2i(9, 4)]:
				_px(img, x + p.x, p.y, Color("fffaf0"))
				_px(img, x + p.x, p.y + 1, Color("fffaf0"))
		else:
			_fill(img, x + 1, 2, 10, 10, Color("4a3426"))
			_fill(img, x + 1, 2, 10, 1, Color("2b1d14"))
	return _tex(_scaled(img, scale))


## PANALO! / TALO! ribbon, 240x72.
static func result_banner(won: bool) -> ImageTexture:
	var key: String = "banner_%s" % won
	if _frames_cache.has(key):
		return _frames_cache[key]
	var fill: Color = GOLD if won else Color("d9534f")
	var tail: Color = fill.darkened(0.22)
	var img: Image = _img(240, 72)
	for t: Vector2i in [Vector2i(0, 14), Vector2i(196, 14)]:
		_fill(img, t.x, t.y, 44, 44, tail)
		_fill(img, t.x, t.y, 44, 3, tail.lightened(0.15))
		var left: bool = t.x == 0
		for x: int in range(0, 14):
			var half: int = int((14 - x) * 1.5)
			var px: int = x if left else t.x + 43 - x
			_fill(img, px, 36 - half, 1, half * 2 + 1, Color(0, 0, 0, 0))
	for i: int in range(7):
		_fill(img, 28 + i, 55 + i, 12 - i, 1, tail.darkened(0.3))
		_fill(img, 200 - i + 0, 55 + i, 12 - i, 1, tail.darkened(0.3))
	_fill(img, 28, 4, 184, 52, fill)
	_fill(img, 28, 4, 184, 3, fill.lightened(0.3))
	_fill(img, 28, 52, 184, 4, fill.darkened(0.28))
	for x: int in range(34, 206, 8):
		_fill(img, x, 9, 4, 2, fill.lightened(0.2))
	PixelTextures.outline(img, INK)
	var word: String = "PANALO!" if won else "TALO!"
	_text(img, word, 15, Color("fff6e0"), 5, INK)
	var tex: ImageTexture = _tex(img)
	_frames_cache[key] = tex
	return tex


# ================================================================== role cards

## 192x176 illustrated scene on asphalt (without the old title banner), for the Pick your side cards.
static func role_scene(attacker: bool) -> ImageTexture:
	var key: String = "role_scene_%s" % attacker
	if _frames_cache.has(key):
		return _frames_cache[key]
	var tex: ImageTexture = _tex(_role_scene_image(attacker))
	_frames_cache[key] = tex
	return tex


static func _role_scene_image(attacker: bool) -> Image:
	var scene: Image = _img(192, 176)
	for y: int in range(176):
		for x: int in range(192):
			var h: int = _hash(x, y, 21) % 100
			var a: Color = ASPHALT
			if h < 14:
				a = ASPHALT.lightened(0.07)
			elif h < 30:
				a = ASPHALT.darkened(0.08)
			scene.set_pixel(x, y, a)
	var line_y: int = 50 if attacker else 74
	for x: int in range(192):
		for t: int in range(5):
			if _hash(x, t, 8) % 100 > 6:
				scene.set_pixel(x, line_y + t, CHALK if t < 3 else CHALK.darkened(0.17))
	if attacker:
		for k: int in range(7):  # chalk arrow up
			_fill(scene, 94 - k, 66 + k * 2, 5 + k * 2, 2, CHALK.darkened(0.1))
		_fill(scene, 93, 80, 7, 40, CHALK.darkened(0.1))
	var items: Array = []
	if attacker:
		items = [[&"defender", 0, "idle", "down", 0, 48, 56, 2], [&"defender", 2, "idle", "down", 1, 144, 56, 2],
			[&"attacker", 0, "walk", "up", 1, 36, 150, 3], [&"attacker", 1, "walk", "up", 3, 96, 160, 3], [&"attacker", 2, "walk", "up", 0, 156, 148, 3]]
	else:
		items = [[&"defender", 0, "idle", "down", 0, 28, 94, 3], [&"defender", 1, "idle", "down", 1, 76, 96, 3],
			[&"defender", 2, "idle", "down", 0, 124, 94, 3], [&"defender", 3, "idle", "down", 1, 172, 96, 3],
			[&"attacker", 1, "walk", "up", 1, 96, 164, 2]]
	items.sort_custom(func(p: Array, q: Array) -> bool: return int(p[6]) < int(q[6]))
	for it: Array in items:
		var t: StringName = it[0]
		var look: Dictionary = _look(t, int(it[1]))
		var spr: Image = _scaled(char_image(t, look, String(it[2]), String(it[3]), int(it[4])), int(it[7]))
		var sc: int = int(it[7])
		scene.blend_rect(spr, Rect2i(Vector2i.ZERO, spr.get_size()), Vector2i(int(it[5]) - 12 * sc, int(it[6]) - 22 * sc))
	if attacker:
		var puff: Image = _scaled(dust_puff_frames().get_frame_texture(&"default", 1).get_image(), 2)
		for px: int in [36, 156]:
			scene.blend_rect(puff, Rect2i(Vector2i.ZERO, puff.get_size()), Vector2i(px - 24, 150))
	return scene


## Illustrated role card, 208x232. Title band + a little scene on asphalt.
static func role_card(attacker: bool) -> ImageTexture:
	var key: String = "card_%s" % attacker
	if _frames_cache.has(key):
		return _frames_cache[key]
	var W: int = 208
	var H: int = 232
	var team: StringName = &"attacker" if attacker else &"defender"
	var c: Color = team_color(team)
	var img: Image = _img(W, H)
	_fill(img, 1, 0, W - 2, H, INK)
	_fill(img, 0, 1, W, H - 2, INK)
	_fill(img, 2, 2, W - 4, H - 4, PAPER)
	_fill(img, 2, 2, W - 4, 2, PAPER.lightened(0.4))
	_fill(img, 2, H - 5, W - 4, 3, PAPER.darkened(0.25))
	_fill(img, 6, 6, W - 12, 36, INK)
	_fill(img, 8, 8, W - 16, 32, c)
	_fill(img, 8, 8, W - 16, 3, c.lightened(0.3))
	_fill(img, 8, 36, W - 16, 4, c.darkened(0.3))
	_text(img, "RUNNER" if attacker else "GUARD", 15, Color("fff6e0"), 3, INK)
	var scene: Image = _role_scene_image(attacker)
	_fill(img, 6, 46, 196, 180, INK)
	img.blit_rect(scene, Rect2i(0, 0, 192, 176), Vector2i(8, 48))
	_fill(img, 8, 48, 192, 2, Color(INK, 0.35))
	var tex: ImageTexture = _tex(img)
	_frames_cache[key] = tex
	return tex
