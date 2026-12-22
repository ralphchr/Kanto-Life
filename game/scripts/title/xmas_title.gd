class_name XmasTitle
extends Control
## The Christmas-break lights for the title backdrop, drawn in the 640x360 art space on top of the street:
## twinkling stars, two strings of bulbs, a huge hanging parol with a soft glow, and fireflies / lantern lights
## drifting up (no snow). Decoration only.

const VIEW: Vector2 = Vector2(640.0, 360.0)
const PAROL_AT: Vector2 = Vector2(272.0, 132.0)
const PAROL_SCALE: float = 3.0
const STAR_COUNT: int = 46
const FIREFLY_COUNT: int = 16
const BULB_COLORS: Array[Color] = [XmasArt.RED, XmasArt.GOLD, XmasArt.BULB_GREEN, XmasArt.BULB_WHITE]

## The story scenes reuse the string lights and fireflies, without the night sky extras.
var with_stars: bool = true
var with_parol: bool = true
var _time: float = 0.0
var _stars: Array[Vector3] = []   # x, y, phase
var _flies: Array[Vector4] = []   # x, y, speed, phase
var _glow: TextureRect = null


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size = VIEW
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 1225
	for i: int in range(STAR_COUNT):
		_stars.append(Vector3(rng.randf() * VIEW.x, rng.randf() * 150.0, rng.randf() * TAU))
	for i: int in range(FIREFLY_COUNT):
		_flies.append(Vector4(rng.randf() * VIEW.x, 190.0 + rng.randf() * 150.0, 3.0 + rng.randf() * 5.0, rng.randf() * TAU))
	if not with_parol:
		return
	# the parol's glow is an additive picture, so it lights up whatever is behind it
	_glow = TextureRect.new()
	_glow.texture = XmasArt.halo(XmasArt.GOLD, 96)
	_glow.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_glow.size = Vector2(340.0, 340.0)
	_glow.position = PAROL_AT + Vector2(0.0, 22.0) - _glow.size / 2.0
	_glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var add: CanvasItemMaterial = CanvasItemMaterial.new()
	add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_glow.material = add
	add_child(_glow)


const REDRAW_STEP: float = 1.0 / 24.0
var _redraw_accum: float = 0.0


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	if not PanelAnim.reduced_motion():
		_time += delta  # held: no twinkling, swaying or drifting
	_redraw_accum += delta
	if _redraw_accum < REDRAW_STEP:
		return
	_redraw_accum = 0.0
	if _glow != null:
		_glow.modulate = Color(1.0, 0.62, 0.4, 0.55 + 0.15 * sin(_time * 3.8))
	queue_redraw()


func _draw() -> void:
	if with_stars:
		_draw_stars()
	_draw_string(Vector2(-10.0, 38.0), Vector2(650.0, 52.0), 30.0, 0.0)
	_draw_string(Vector2(-10.0, 186.0), Vector2(650.0, 182.0), 16.0, 1.7)
	if with_parol:
		_draw_parol()
	_draw_fireflies()


func _draw_stars() -> void:
	for star: Vector3 in _stars:
		var twinkle: float = 0.5 + 0.5 * sin(_time * 1.6 + star.z)
		var color: Color = Color(XmasArt.BULB_WHITE, 0.25 + 0.7 * twinkle)
		draw_rect(Rect2(floorf(star.x), floorf(star.y), 1.0, 1.0), color)
		if twinkle > 0.85:
			# a few stars flash a little cross
			draw_rect(Rect2(floorf(star.x) - 1.0, floorf(star.y), 3.0, 1.0), Color(color, 0.5))
			draw_rect(Rect2(floorf(star.x), floorf(star.y) - 1.0, 1.0, 3.0), Color(color, 0.5))


## A sagging wire of bulbs. The three patterns of the street: here the bulbs swap brightness every 0.7 s.
func _draw_string(from: Vector2, to: Vector2, sag: float, phase: float) -> void:
	var count: int = 30
	var points: PackedVector2Array = PackedVector2Array()
	for i: int in range(count + 1):
		points.append(_wire_point(from, to, sag, float(i) / float(count)))
	draw_polyline(points, Color(0.02, 0.03, 0.05), 1.0)
	var flip: int = int(floor(_time / 0.7 + phase))
	for i: int in range(1, count):
		var at: Vector2 = points[i]
		var on: float = 1.0 if (i + flip) % 2 == 0 else 0.4
		var color: Color = BULB_COLORS[i % 4]
		draw_circle(at + Vector2(0.0, 2.0), 5.0, Color(color, (0.16 if with_stars else 0.4) * on))
		draw_circle(at + Vector2(0.0, 2.0), 2.0, color.darkened(0.5).lerp(color, on))
		draw_rect(Rect2(at.x, at.y + 3.0, 1.0, 1.0), Color(XmasArt.CREAM, 0.7 * on))


func _wire_point(from: Vector2, to: Vector2, sag: float, t: float) -> Vector2:
	return from.lerp(to, t) + Vector2(0.0, sin(t * PI) * sag)


## A huge parol on a cord: it sways a little and breathes.
func _draw_parol() -> void:
	var pivot: Vector2 = Vector2(PAROL_AT.x, 0.0)
	var angle: float = sin(_time * 0.8) * 0.045
	draw_set_transform(pivot, angle, Vector2.ONE)
	draw_line(Vector2.ZERO, Vector2(0.0, PAROL_AT.y - 70.0), Color(0.05, 0.05, 0.08), 1.0)
	var texture: Texture2D = XmasUiArt.parol_icon(XmasArt.RED)
	var size_px: Vector2 = texture.get_size() * PAROL_SCALE
	var top_left: Vector2 = Vector2(-size_px.x / 2.0, PAROL_AT.y - 70.0)
	draw_texture_rect(texture, Rect2(top_left, size_px), false)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## Warm lights that rise slowly and fade, like paper lanterns far away.
func _draw_fireflies() -> void:
	for fly: Vector4 in _flies:
		var t: float = fly.w + _time * 0.6
		var x: float = fly.x + sin(t) * 10.0
		var y: float = fmod(fly.y - _time * fly.z * 0.6 + 400.0 * 4.0, 160.0) + 190.0
		var pulse: float = 0.5 + 0.5 * sin(_time * 2.2 + fly.w * 3.0)
		draw_circle(Vector2(x, y), 3.5, Color(XmasArt.GOLD, 0.12 * pulse))
		draw_rect(Rect2(floorf(x), floorf(y), 1.0, 1.0), Color(XmasArt.BULB_WHITE, 0.4 + 0.6 * pulse))
