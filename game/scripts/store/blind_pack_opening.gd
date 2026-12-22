class_name BlindPackOpening
extends Control
## Full-screen blind pack opening (1920x1080): the pack drops in, the player tears it,
## the cards fly out and flip one by one, best card last.
##
##   var s := BlindPackOpening.new()
##   s.cards = [
##       {"number": 4, "name": "Teks", "rarity": "Common", "art": teks_texture, "owned_before": 1},
##       {"number": 9, "name": "Karinderya", "rarity": "Common", "art": pot_texture, "owned_before": 0},
##   ]
##   s.collected_before = 6                  # different pogs in the album BEFORE this pack
##   s.total = 30                            # pogs in the whole album, 0 hides the counter
##   ui_layer.add_child(s)
##   await s.finished                        # give control back
##
## It only shows what it is given. Pick and save the pogs before you add it.
## Space, Enter, Esc or a click: tear the pack, then flip everything at once, then close.

signal pack_landed                       ## Sound: soft thud.
signal pack_torn                         ## Sound: foil rip.
signal rare_started                      ## Sound: build-up, about 0.7 s. Not sent if skipped.
signal card_flipped(rarity: String)      ## Sound: card flip, or something bigger for a rare.
signal finished                          ## Closed. The node removes itself right after.

const MAX_CARDS := 5

## One dictionary per pog: number, name, rarity, art, owned_before. 1 to 5 of them, in any order.
var cards: Array = []
@export var collected_before := 0
@export var total := 30
@export var tear_text := "Tear it open"
@export var continue_text := "Continue"
@export var key_text := "Space"
@export var asset_dir := "res://ui/blind_pack/assets/"
@export var font_path := "res://fonts/pixelify_kanto/PixelifyKanto-Bold.ttf"

## From worst to best. The order decides which card flips last. special = gold light and the slow flip.
## window: the card_front image. chip, shade: colours of the rarity label.
const RARITIES := {
	"Common": {"window": "common", "chip": "#dfe6d6", "shade": "#b9c7ad", "special": false},
	"Uncommon": {"window": "common", "chip": "#dfe6d6", "shade": "#b9c7ad", "special": false},
	"Rare": {"window": "rare", "chip": "#f6c445", "shade": "#c98f1c", "special": true},
}

const FPS := 25.0
const PX := 6.0                          # one art pixel = 6 screen pixels
const INK := Color("#2b1d14")
const CREAM := Color("#fbefd5")
const FLASH := Color("#fff6dc")
const CARD := Vector2(60, 84)            # art pixels, like every position below
const CARD_Y := 45.0
const PACK := Vector2(66, 96)
const PACK_POS := Vector2(127, 40)
const TEAR_ROW := 15.0

# Timeline, in frames
const DROP := 4
const READY := 15                        # the pack has landed and can be torn
const PROMPT := 19
const IDLE := 37                         # waits here for the player
const PRESS := 38
const TEAR := 41
const TEAR_LEN := 11
const BURST := 55
const OUT := 56

var _tex := {}
var _font: FontFile
var _items: Array = []                   # sorted cards, see _prepare()
var _new_count := 0
var _landed := 0
var _end := 0
var _count_at := 0
var _continue_at := 0
var _lucky := false
var _f := 0
var _wait := 0
var _acc := 0.0
var _closing := false
var _still := false                      # reduced motion: one finished frame, no animation
var _bits := {}
var _backdrop: ColorRect
var _rays_back: ColorRect
var _rays_front: ColorRect
var _under: Control
var _over: Control


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS          # keeps running if the game is paused behind it
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_font = load(font_path).duplicate()
	_font.antialiasing = TextServer.FONT_ANTIALIASING_NONE
	for n: String in ["pack", "pack_strip", "pack_open", "card_back", "card_front_common", "card_front_rare", "card_mask", "album_icon"]:
		_tex[n] = load(asset_dir + n + ".png")
	_prepare()
	_build()
	if _items.is_empty():
		push_error("BlindPackOpening: no cards were given.")
		_close()
		return
	_still = PanelAnim.reduced_motion()
	if _still:
		_f = _continue_at + 40               # past every pop, burst and count-up
	_refresh()


func _prepare() -> void:
	var order := RARITIES.keys()
	var list := cards.duplicate()
	if list.size() > MAX_CARDS:
		push_error("BlindPackOpening: only %d of %d cards fit on the screen." % [MAX_CARDS, list.size()])
		list.resize(MAX_CARDS)
	for i in list.size():
		var c: Dictionary = list[i]
		var rarity := str(c.get("rarity", "Common"))
		if not RARITIES.has(rarity):
			push_warning("BlindPackOpening: rarity \"%s\" is not in RARITIES, shown like Common." % rarity)
		var look: Dictionary = RARITIES.get(rarity, RARITIES["Common"])
		_items.append({"number": int(c.get("number", 0)), "name": str(c.get("name", "")), "rarity": rarity, "art": c.get("art"),
			"owned": int(c.get("owned_before", 0)), "look": look, "rank": maxi(0, order.find(rarity)) * 100 + i, "special": look.special})
	_items.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.rank < b.rank)

	var n := _items.size()
	var step: float = [80.0, 80.0, 80.0, 80.0, 70.0, 62.0][n]
	var seen := {}
	_landed = OUT + (n - 1) * 4 + 14
	var at := _landed + 4
	for i in n:
		var it: Dictionary = _items[i]
		var id := "%d %s" % [it.number, it.name]
		it.copies = it.owned + seen.get(id, 0) + 1   # the same new pog twice: NEW! first, then x2
		seen[id] = seen.get(id, 0) + 1
		if it.copies == 1:
			_new_count += 1
		it.x = 130.0 + (i - (n - 1) / 2.0) * step
		it.charge = -1
		it.turns = 1
		it.length = 8
		if it.special:
			_lucky = true
			it.charge = at - 3 if i > 0 else at
			at = it.charge + 17
			it.turns = 3
			it.length = 16
		it.flip = at
		at += 13 if not it.special else 22
	_set_end(14, 22)


func _set_end(count_delay: int, continue_delay: int) -> void:
	_end = 0
	for it: Dictionary in _items:
		_end = maxi(_end, it.flip + it.length + 4)
	_count_at = _end + count_delay
	_continue_at = _end + continue_delay


func _build() -> void:
	_backdrop = _shader_rect("""shader_type canvas_item;
uniform sampler2D screen : hint_screen_texture, repeat_disable, filter_linear_mipmap;
void fragment() {
	vec3 c = vec3(0.0);
	float n = 0.0;
	for (int y = -1; y <= 1; y++) {
		for (int x = -1; x <= 1; x++) {
			float w = exp(-float(x * x + y * y) / 1.5);
			c += textureLod(screen, SCREEN_UV + vec2(float(x), float(y)) * 9.0 / vec2(1920.0, 1080.0), 3.0).rgb * w;
			n += w;
		}
	}
	COLOR = vec4(mix(c / n, vec3(0.114, 0.078, 0.063), 0.74), COLOR.a);
}""")
	var rays := """shader_type canvas_item;
uniform vec2 center;
uniform float radius;
uniform float spin;
uniform float count;
uniform vec4 inner : source_color;
uniform vec4 outer : source_color;
uniform float strength;
void fragment() {
	vec2 cell = floor(UV * vec2(320.0, 180.0));
	vec2 d = cell + 0.5 - center;
	float q = length(d);
	float wedge = floor(mod(atan(d.y, d.x) + spin, TAU) / (PI / count));
	bool on = q <= radius && mod(wedge, 2.0) < 0.5 && !(q > radius * 0.86 && mod(cell.x + cell.y, 2.0) > 0.5);
	vec4 c = q < radius * 0.45 ? inner : outer;
	COLOR = vec4(c.rgb, on ? strength * COLOR.a : 0.0);
}"""
	_rays_back = _shader_rect(rays)
	_under = _canvas(_draw_under)
	_rays_front = _shader_rect(rays)
	_over = _canvas(_draw_over)


func _process(delta: float) -> void:
	if _closing or _still or _items.is_empty():
		return
	_acc += minf(delta, 0.1)
	while _acc >= 1.0 / FPS:
		_acc -= 1.0 / FPS
		if _f == IDLE:
			_wait += 1
		else:
			_f += 1
			_send_signals()
		_refresh()


func _send_signals() -> void:
	if _f == DROP + 7:
		pack_landed.emit()
	elif _f == TEAR:
		pack_torn.emit()
	for it: Dictionary in _items:
		if it.special and _f == it.charge:
			rare_started.emit()
		if _f == it.flip + (4 if it.turns == 1 else 13):
			card_flipped.emit(it.rarity)


func _input(event: InputEvent) -> void:
	# Pad buttons pass through: GamepadKeys turns them into the keys handled here.
	if not (event is InputEventKey or event is InputEventMouseButton):
		return
	get_viewport().set_input_as_handled()            # nothing behind this screen reacts
	if _closing or not event.is_pressed() or event.is_echo():
		return
	var click: bool = event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT
	var space: bool = event is InputEventKey and (event.keycode == KEY_SPACE or event.physical_keycode == KEY_SPACE)
	if click or space or event.is_action_pressed("ui_accept") or event.is_action_pressed("ui_cancel"):
		_advance()


func _advance() -> void:
	if _f < READY:
		return
	if _f < PRESS:
		_f = PRESS
	elif _f >= TEAR and _f < _end:
		_flip_all()
	elif _f >= _continue_at:
		_close()
		return
	_refresh()


## Turns over every card that is still face down, at the same moment.
func _flip_all() -> void:
	var waiting := _items.filter(func(it: Dictionary) -> bool: return it.flip > _f)
	if waiting.is_empty():
		return
	_f = maxi(_f, _landed)
	for it: Dictionary in waiting:
		it.flip = _f + 1
		it.turns = 1
		it.length = 8
		if it.special and (it.charge < 0 or it.charge > _f):
			it.charge = _f                           # already past, so rare_started stays silent
	_set_end(4, 8)


func _close() -> void:
	if _closing:
		return
	_closing = true
	var tw := create_tween()
	tw.tween_property(self, "modulate:a", 0.0, 0.2)
	await tw.finished
	finished.emit()
	queue_free()


# ------------------------------------------------------------------ one frame

func _refresh() -> void:
	_backdrop.modulate.a = clampf((_f + 1) / 5.0, 0.0, 1.0)
	var t := _f - TEAR
	_rays_back.visible = t > 1 and _f < BURST
	if _rays_back.visible:
		_set_rays(_rays_back, Vector2(160, PACK_POS.y + TEAR_ROW + 2), 24 + t * 5, t * 0.05, 11,
			"#ffe590" if _lucky else "#fffaf0", "#f6c445" if _lucky else "#e8dcc0", 200)
	var b := _f - BURST
	_rays_front.visible = b >= 0 and b < 3
	if _rays_front.visible:
		_set_rays(_rays_front, Vector2(160, PACK_POS.y + TEAR_ROW), [90, 120, 140][b], 0.2, 9,
			"#fff6dc", "#ffe590" if _lucky else "#e8dcc0", [230, 190, 110][b])
	for it: Dictionary in _items:                    # behind the newest special card
		if it.special and _f >= it.charge and _f >= _landed:
			var r := minf(96, 20 + (_f - it.charge) * 3.6)
			if _f >= _end:
				var rest := 66.0 if absf(it.x - 130) > 75 else 53.0      # keeps clear of the title and the count
				r = minf(r, maxf(rest, 96 - (_f - _end) * 3))
			_rays_front.visible = true
			_set_rays(_rays_front, Vector2(it.x, CARD_Y) + CARD / 2, r, _f * 0.022, 10, "#ffe590", "#f6c445", 185 if _f < _end else 140)
	_under.queue_redraw()
	_over.queue_redraw()


func _set_rays(rect: ColorRect, center: Vector2, radius: float, spin: float, count: int, inner: String, outer: String, strength: int) -> void:
	var m := rect.material as ShaderMaterial
	m.set_shader_parameter("center", center)
	m.set_shader_parameter("radius", radius)
	m.set_shader_parameter("spin", spin)
	m.set_shader_parameter("count", float(count))
	m.set_shader_parameter("inner", Color(inner))
	m.set_shader_parameter("outer", Color(outer))
	m.set_shader_parameter("strength", strength / 255.0)


## The pack until it opens, and the strip.
func _draw_under() -> void:
	var ci := _under
	if _f < DROP or _f >= BURST + 32:
		return
	var u := _f - DROP
	var y := PACK_POS.y
	if u < 7:
		y -= 150 * (1 - pow(u / 7.0, 1.6))
	elif u < 10:
		y += [3, 1, 0][u - 7]
	elif u < 15:
		y -= [2, 4, 4, 2, 0][u - 10]
	if _f < TEAR:
		var k := _f - 21 if _f < IDLE else _wait % 50 - 39     # wiggles again every two seconds
		var wiggle: int = [1, 2, 1, -1, -2, -1, 1, 2, 0, -1, 0][k] if k >= 0 and k < 11 else 0
		if _f >= PRESS:
			wiggle = 0
			y += 1
		_image(ci, _tex.pack, Vector2(PACK_POS.x + wiggle, y - absi(wiggle)))
		return
	var t := _f - TEAR
	if _f < BURST:
		if _f >= BURST - 3:
			y += _f - BURST + 4
		var x := PACK_POS.x + (t % 2 if t < TEAR_LEN else 0)
		_image(ci, _tex.pack_open, Vector2(x, y))
		if t < TEAR_LEN:
			_draw_tear(ci, x, y, (t + 1.0) / TEAR_LEN * PACK.x)
			_burst(ci, "tear%d" % (t / 4), Vector2(PACK_POS.x + (t + 1.0) / TEAR_LEN * PACK.x, y + TEAR_ROW), t % 4, 5,
				["#ffe590" if _lucky else "#fffaf0", "#ffffff", "#f2887c"], 3.0, 6)
	if t >= TEAR_LEN:
		var q := t - TEAR_LEN + 1
		if q < 16:
			_image(ci, _tex.pack_strip, Vector2(PACK_POS.x + q * 7, PACK_POS.y - 11 - q * 5 + q * q * 0.75))
	if _f > BURST:
		_draw_open_pack(ci)


## The strip peels off from left to right, one art pixel column at a time.
func _draw_tear(ci: CanvasItem, x: float, y: float, edge: float) -> void:
	var strip: Texture2D = _tex.pack_strip
	for c in int(PACK.x):
		var lift := 0.0
		if c < edge:
			lift = minf(11, pow((edge - c) / PACK.x, 1.3) * 20)
		var at := _snap(Vector2(x + c + lift * 0.25, y - lift))
		ci.draw_texture_rect_region(strip, Rect2(at, Vector2(PX, strip.get_height())), Rect2(c * PX, 0, PX, strip.get_height()))
		if c < edge:
			var row := TEAR_ROW + (1 if c % 4 == 1 or c % 4 == 2 else 0)
			ci.draw_rect(Rect2(_snap(Vector2(x + c, y + row)), Vector2(PX, PX)), Color.WHITE)


func _draw_open_pack(ci: CanvasItem) -> void:
	var b := _f - BURST
	var y: float = [2, 1, 0][b] if b < 3 else pow(maxf(0, b - _items.size() * 4 - 1), 1.75) * 0.95
	_image(ci, _tex.pack_open, PACK_POS + Vector2(0, y))


## Cards, stickers and text.
func _draw_over() -> void:
	var ci := _over
	_burst(ci, "burst", Vector2(160, PACK_POS.y + 10), _f - BURST, 34, ["#ffe590", "#f6c445", "#ffffff", "#38a8a2", "#d9473b"], 9.0, 24)
	if _f == BURST:
		_draw_open_pack(ci)
	for i in _items.size():
		_draw_card(ci, i)
	for i in _items.size():                          # after every card, so a neighbour never covers a sticker
		_draw_extras(ci, i)
	if _f >= PROMPT and _f < TEAR:
		_pop(ci, _f - PROMPT, Vector2(960, 975 + (6 if _f >= PRESS else 0)), tear_text, 39, "#38a8a2", "#1f6d69", "#7fd6cf", 30, 84, 9, key_text)
	var title := "No new pogs" if _new_count == 0 else "1 new pog!" if _new_count == 1 else "%d new pogs!" % _new_count
	_pop(ci, _f - _end, Vector2(960, 144), title, 66, "#f0884a", "#c4622b", "#ffb183", 42, 108, 9)
	if _f >= _end + 5 and total > 0:
		_draw_counter(ci)
	_pop(ci, _f - _continue_at, Vector2(960, 975), continue_text, 39, "#38a8a2", "#1f6d69", "#7fd6cf", 30, 84, 9, key_text)


func _draw_card(ci: CanvasItem, i: int) -> void:
	var it: Dictionary = _items[i]
	var u := _f - OUT - i * 4
	if u < 0:
		return
	# slides out of the pack, then flies to its place
	var top := PACK_POS.y - 46
	var pos := Vector2(130, PACK_POS.y + 8 + (top - PACK_POS.y - 8) * (u + 1) / 5.0)
	if u >= 4:
		var p := clampf((u - 4) / 10.0, 0, 1)
		var o := p - 1
		pos.x = 130 + (it.x - 130) * (o * o * (2.9 * o + 1.9) + 1)
		pos.y = top + (CARD_Y - top) * pow(p, 1.4)
	var t: int = _f - it.flip
	var slow: bool = it.turns > 1
	var face := false
	var flash := 0.0
	var width := 1.0
	if it.special and _f >= it.charge and t < 0:     # a rare shakes and lights up first
		var q: int = _f - it.charge
		if q > 4:
			pos.x += [0, 1, 0, -1][q % 4]
		pos.y -= mini(5, q / 2)
		if q % 2 == 1 or q > 12:
			flash = [0.0, 0.18, 0.4, 0.65][mini(3, q / 4)]
	elif t >= 0 and t < it.length:
		var a: float = (t + 1.0) / it.length
		var turn := cos(PI * a * it.turns)
		face = turn < 0
		flash = 0.5 if slow and not face else 0.0
		width = maxf(0.08, absf(turn))
		pos.y -= (9 if slow else 6) * sin(PI * a) + (5 * (1 - a) if slow else 0.0)
	elif t >= it.length:
		var b: int = t - it.length
		face = true
		pos.y += [2, 1, 0][mini(b, 2)]
		flash = [0.8, 0.35, 0.0][mini(b, 2)]

	var w := maxf(2, roundf(CARD.x * width / 2) * 2)
	var at := (pos + Vector2((CARD.x - w) / 2, 0)).round()
	var squash := Vector2(w / CARD.x, 1)
	var full := Rect2(Vector2.ZERO, CARD * PX)
	ci.draw_set_transform((at + Vector2(1, 2)) * PX, 0, squash)
	ci.draw_texture_rect(_tex.card_mask, full, false, Color8(20, 12, 8, 120))
	ci.draw_set_transform(at * PX, 0, squash)
	if face:
		_draw_face(ci, it)
	else:
		ci.draw_texture_rect(_tex.card_back, full, false)
	if flash > 0:
		ci.draw_texture_rect(_tex.card_mask, full, false, Color(FLASH, flash))
	ci.draw_set_transform(Vector2.ZERO)
	if u < 4:
		_draw_open_pack(ci)                          # still coming out, so the pack stays in front


## Confetti, the NEW! or x2 sticker, and twinkles on a rare.
func _draw_extras(ci: CanvasItem, i: int) -> void:
	var it: Dictionary = _items[i]
	var since: int = _f - it.flip - it.length + 1
	var middle := Vector2(it.x, CARD_Y) + CARD / 2
	if it.special:
		_burst(ci, "card%d" % i, middle, since, 60, ["#ffe590", "#f6c445", "#ffffff", "#f0884a"], 10.0, 30)
	else:
		_burst(ci, "card%d" % i, middle, since, 16, ["#ffffff", "#dfe6d6", "#7fd6cf"], 6.5, 14)
	var corner := _snap(Vector2(it.x + CARD.x - 5, CARD_Y + 1))
	if it.copies == 1:
		_pop(ci, since - 4, corner, "NEW!", 36, "#d9473b", "#a92f2a", "#f2887c", 18, 60, 6)
	else:
		_pop(ci, since - 4, corner, "x%d" % it.copies, 36, "#fbefd5", "#c9a46a", "#fffaf0", 18, 60, 6, "", false)
	if it.special and since > 3:                     # twinkles around the edge
		var spots := [Vector2(-5, 12), Vector2(64, 30), Vector2(6, 87), Vector2(46, -6), Vector2(-7, 58), Vector2(65, 70)]
		for j in spots.size():
			var q := (_f + j * 7) % 30
			if q < 8:
				_star(ci, Vector2(it.x, CARD_Y) + spots[j], [0, 1, 2, 3, 3, 2, 1, 0][q])


func _draw_face(ci: CanvasItem, it: Dictionary) -> void:
	ci.draw_texture_rect(_tex["card_front_" + it.look.window], Rect2(Vector2.ZERO, CARD * PX), false)
	if it.art is Texture2D:
		ci.draw_texture_rect(it.art, Rect2(84, 84, 192, 192), false)
	var mid := CARD.x * PX / 2
	if it.number > 0:
		_text(ci, "#%02d" % it.number, 33, Vector2(24, 20 + _line(33) / 2), INK, false)
	var size := 45
	while size > 33 and _width(it.name, size) > 316:
		size -= 1
	if _width(it.name, size) <= 316:
		_text(ci, it.name, size, Vector2(mid, 351), INK)
	else:                                            # long name: two even lines
		var words: PackedStringArray = it.name.split(" ", false)
		var best := [it.name, ""]
		var widest := _width(it.name, 36)
		for k in range(1, words.size()):
			var a := " ".join(words.slice(0, k))
			var b := " ".join(words.slice(k))
			var wide := maxf(_width(a, 36), _width(b, 36))
			if wide < widest:
				widest = wide
				best = [a, b]
		size = 36
		while size > 27 and maxf(_width(best[0], size), _width(best[1], size)) > 316:
			size -= 1
		_text(ci, best[0], size, Vector2(mid, 334), INK)
		_text(ci, best[1], size, Vector2(mid, 367), INK)
	var w := floorf(_width(it.rarity, 33)) + 48
	var x := floorf((CARD.x * PX - w) / 2)
	ci.draw_rect(Rect2(x, 390, w, 60), INK)
	ci.draw_rect(Rect2(x + 6, 396, w - 12, 48), Color(it.look.chip))
	ci.draw_rect(Rect2(x + 6, 438, w - 12, 6), Color(it.look.shade))
	_text(ci, it.rarity, 33, Vector2(mid, 417), INK)


## Album icon, "8/30" and the bar. Counts up once per new pog.
func _draw_counter(ci: CanvasItem) -> void:
	var ticks := clampi((_f - _count_at) / 6 + 1, 0, _new_count) if _f >= _count_at else 0
	var since := _f - _count_at - maxi(0, ticks - 1) * 6
	var hop := 6 if ticks > 0 and since < 2 else 0
	var have := mini(collected_before + ticks, total)
	var icon: Texture2D = _tex.album_icon
	var icon_size := icon.get_size() * 2
	var label_w := _width("%d/%d" % [mini(collected_before + _new_count, total), total], 51)
	var x := roundf(960 - (icon_size.x + 16 + label_w + 36 + 375) / 2)
	ci.draw_texture_rect(icon, Rect2(Vector2(x, roundf(866 - icon_size.y / 2)), icon_size), false)
	x += icon_size.x + 16
	_text(ci, "%d/%d" % [have, total], 51, Vector2(x, 866 - hop), CREAM, false)
	x += roundf(label_w) + 36
	ci.draw_rect(Rect2(x, 846, 375, 41), INK)
	ci.draw_rect(Rect2(x + 6, 852, 363, 29), Color("#fffbe6"))
	var w := roundf(363.0 * have / total / PX) * PX if have < total else 363.0
	ci.draw_rect(Rect2(x + 6, 852, w, 29), Color("#38a8a2"))
	ci.draw_rect(Rect2(x + 6, 852, w, 6), Color("#7fd6cf"))
	ci.draw_rect(Rect2(x + 6, 875, w, 6), Color("#1f6d69"))


# ------------------------------------------------------------------ drawing helpers

func _snap(p: Vector2) -> Vector2:
	return p.round() * PX


func _image(ci: CanvasItem, tex: Texture2D, pos: Vector2) -> void:
	ci.draw_texture(tex, _snap(pos))


func _width(text: String, size: int) -> float:
	return _font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x


func _line(size: int) -> float:
	return _font.get_ascent(size) + _font.get_descent(size)


## pos.y is the middle of the line. pos.x is the middle, or the left edge if centered is false.
func _text(ci: CanvasItem, text: String, size: int, pos: Vector2, color: Color, centered := true) -> void:
	var x := pos.x - _width(text, size) / 2 if centered else pos.x
	var base := pos.y - _line(size) / 2 + _font.get_ascent(size)
	ci.draw_string(_font, Vector2(roundf(x), roundf(base)), text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, color)


## A sticker button or label that pops in around its centre. age: frames since it appeared.
func _pop(ci: CanvasItem, age: int, center: Vector2, text: String, size: int, fill: String, shade: String, light: String,
		pad: float, height: float, edge: float, key := "", outlined := true) -> void:
	if age < 0:
		return
	var s: float = [0.5, 1.25, 0.92, 1.0][mini(age, 3)]
	var text_w := floorf(_width(text, size))
	var key_w := floorf(_width(key, 30)) + 36 if key != "" else 0.0
	var w := text_w + pad * 2 + (key_w + 20 if key != "" else 0.0)
	var box := Vector2(w + edge * 2, height + edge * 2 + 6)
	ci.draw_set_transform((center - box * s / 2).floor(), 0, Vector2(s, s))
	ci.draw_rect(Rect2(0, box.y - 6, box.x, 6), Color8(43, 29, 20, 110))
	ci.draw_rect(Rect2(0, 0, box.x, box.y - 6), Color.WHITE)
	ci.draw_rect(Rect2(edge, edge, w, height), INK)
	ci.draw_rect(Rect2(edge + 6, edge + 6, w - 12, height - 12), Color(fill))
	ci.draw_rect(Rect2(edge + 6, edge + 6, w - 12, 6), Color(light))
	ci.draw_rect(Rect2(edge + 6, edge + height - 15, w - 12, 9), Color(shade))
	var x := edge + pad
	var y := edge + floorf(height / 2) - 3
	if outlined:
		for ox: int in [-4, 0, 4]:
			for oy: int in [-4, 0, 4, 8]:
				_text(ci, text, size, Vector2(x + ox, y + oy), INK, false)
	_text(ci, text, size, Vector2(x, y), Color.WHITE if outlined else INK, false)
	if key != "":
		x += text_w + 20
		ci.draw_rect(Rect2(x, y - 24, key_w, 50), INK)
		ci.draw_rect(Rect2(x + 6, y - 18, key_w - 12, 38), CREAM)
		ci.draw_rect(Rect2(x + 6, y + 12, key_w - 12, 8), Color("#c9a46a"))
		_text(ci, key, 30, Vector2(x + floorf(key_w / 2), y - 3), INK)
	ci.draw_set_transform(Vector2.ZERO)


## Square confetti. The pieces are picked once per id, so every frame moves the same ones.
func _burst(ci: CanvasItem, id: String, center: Vector2, age: int, count: int, colors: Array, speed: float, life: int) -> void:
	if age < 0 or age >= life:
		return
	if not _bits.has(id):
		var list := []
		for i in count:
			list.append([Vector2.from_angle(randf() * TAU) * randf_range(0.45, 1.0) * speed, life * randf_range(0.6, 1.0),
				Color(colors.pick_random()), [1, 2, 2, 3].pick_random()])
		_bits[id] = list
	var reach := (1 - pow(0.86, age)) / 0.14
	for i in count:
		var b: Array = _bits[id][i]
		if age > b[1]:
			continue
		var p: Vector2 = center + b[0] * Vector2(1, 0.85) * reach + Vector2(0, 0.08 * age * age)
		var s: int = 1 if age > b[1] * 0.7 else b[3]
		var h := s if s < 2 or (i + age / 3) % 2 == 1 else s - 1
		ci.draw_rect(Rect2(_snap(p), Vector2(s, h) * PX), b[2])


func _star(ci: CanvasItem, p: Vector2, r: int) -> void:
	ci.draw_rect(Rect2(_snap(p - Vector2(0, r)), Vector2(1, 2 * r + 1) * PX), Color.WHITE)
	ci.draw_rect(Rect2(_snap(p - Vector2(r, 0)), Vector2(2 * r + 1, 1) * PX), Color.WHITE)
	if r > 1:
		ci.draw_rect(Rect2(_snap(p - Vector2.ONE), Vector2(3, 3) * PX), Color.WHITE)


func _canvas(painter: Callable) -> Control:
	var c := Control.new()
	c.size = Vector2(1920, 1080)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(c)
	c.draw.connect(painter)
	return c


func _shader_rect(code: String) -> ColorRect:
	var r := ColorRect.new()
	r.size = Vector2(1920, 1080)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sh := Shader.new()
	sh.code = code
	r.material = ShaderMaterial.new()
	(r.material as ShaderMaterial).shader = sh
	add_child(r)
	return r
