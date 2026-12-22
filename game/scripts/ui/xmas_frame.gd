class_name XmasFrame
extends Control
## Christmas trim drawn on top of a screen: holly corners, a gold and red line inside the page edge and a
## string of twinkling bulbs along the top. Decoration only: it never takes the mouse and sits where
## the pages have empty margin.
## Pages: XmasFrame.attach(self, Rect2(page_x, page_y, page_w, page_h)).
## HUD:   XmasFrame.attach_hud(self, parol_center) puts it BEHIND the HUD, with a parol icon that glows at night.

const BULB_COLORS: Array[Color] = [XmasArt.RED, XmasArt.GOLD, XmasArt.BULB_GREEN, XmasArt.BULB_WHITE]
const BULB_GAP: float = 64.0
const WIRE: Color = Color("2b1d14")
const FADE_IN_DELAY: float = 0.14
const FADE_IN_TIME: float = 0.36
const REDUCED_FADE_TIME: float = 0.12

var page: Rect2 = Rect2()
var trim: bool = true
var corners: bool = true
var parol_center: Vector2 = Vector2(-1.0, -1.0)
## Delay before the border starts fading in once the page becomes visible.
var fade_in_delay: float = FADE_IN_DELAY
## 0 = day, 1 = full night: how brightly the little parol glows.
var night: float = 0.0
var _time: float = 0.0
var _glow: TextureRect = null
var _fade_tween: Tween = null
var _fade_gen: int = 0


static func attach(host: Control, page_rect: Rect2, with_trim: bool = true) -> XmasFrame:
	var frame: XmasFrame = XmasFrame.new()
	frame.page = page_rect
	frame.trim = with_trim
	frame.name = "XmasFrame"
	frame.modulate.a = 0.0
	host.add_child(frame)
	return frame


## The HUD version: lights along the whole top edge, holly in the two top corners, a parol by the clock.
static func attach_hud(host: Control, parol_at: Vector2) -> XmasFrame:
	var frame: XmasFrame = XmasFrame.new()
	frame.page = Rect2(0.0, 0.0, 1920.0, 1080.0)
	frame.trim = false
	frame.parol_center = parol_at
	frame.name = "XmasHudTrim"
	host.add_child(frame)
	host.move_child(frame, 0)
	return frame


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)
	if _is_hud():
		# the glow is an additive picture: it adds light on top of whatever is behind the clock
		_glow = TextureRect.new()
		_glow.texture = XmasArt.halo(XmasArt.GOLD, 64)
		_glow.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		_glow.size = Vector2(150.0, 150.0)
		_glow.position = parol_center - _glow.size / 2.0 + Vector2(0.0, 8.0)
		_glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var add: CanvasItemMaterial = CanvasItemMaterial.new()
		add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		_glow.material = add
		add_child(_glow)
	else:
		modulate.a = 0.0
		visibility_changed.connect(_on_visibility_changed)
		if is_visible_in_tree():
			_play_fade_in()


func restart_fade_in(delay_override: float = -1.0) -> void:
	if _is_hud():
		return
	_play_fade_in(delay_override)


func _on_visibility_changed() -> void:
	if is_visible_in_tree():
		_play_fade_in()
	else:
		_fade_gen += 1
		if _fade_tween != null and _fade_tween.is_valid():
			_fade_tween.kill()
		_fade_tween = null
		modulate.a = 0.0


func _play_fade_in(delay_override: float = -1.0) -> void:
	_fade_gen += 1
	var gen: int = _fade_gen
	if _fade_tween != null and _fade_tween.is_valid():
		_fade_tween.kill()
	_fade_tween = null
	modulate.a = 0.0
	if not is_inside_tree() or not is_visible_in_tree():
		return
	var calm: int = 0
	for _i: int in 6:
		if gen != _fade_gen or not is_inside_tree() or not is_visible_in_tree():
			return
		await get_tree().process_frame
		if gen != _fade_gen or not is_inside_tree() or not is_visible_in_tree():
			return
		calm = calm + 1 if get_process_delta_time() < 0.04 else 0
		if calm >= 2:
			break
	if gen != _fade_gen or not is_inside_tree() or not is_visible_in_tree():
		return
	var reduced: bool = PanelAnim.reduced_motion()
	var dur: float = REDUCED_FADE_TIME if reduced else FADE_IN_TIME
	var delay: float = 0.0 if reduced else (delay_override if delay_override >= 0.0 else fade_in_delay)
	_fade_tween = create_tween()
	_fade_tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	_fade_tween.set_ignore_time_scale(true)
	_fade_tween.tween_property(self, "modulate:a", 1.0, dur).set_delay(delay).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


const REDRAW_STEP: float = 1.0 / 12.0
var _redraw_accum: float = 0.0


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	if not PanelAnim.reduced_motion():
		_time += delta  # held: no flicker or blinking bulbs
	_redraw_accum += delta
	if _redraw_accum < REDRAW_STEP:
		return
	_redraw_accum = 0.0
	if _glow != null:
		_glow.modulate = Color(1.0, 0.75, 0.5, night * (0.65 + 0.2 * sin(_time * 3.8)))
	queue_redraw()


func _draw() -> void:
	if page.size.x <= 0.0:
		return
	if trim:
		_draw_trim()
	_draw_lights()
	if corners:
		_draw_holly()
	if parol_center.x >= 0.0:
		_draw_parol()


func _is_hud() -> bool:
	return parol_center.x >= 0.0


func _draw_trim() -> void:
	draw_rect(page.grow(-6.0), XmasArt.GOLD, false, 3.0)
	draw_rect(page.grow(-10.0), XmasArt.RED, false, 2.0)
	draw_rect(page.grow(-13.0), XmasArt.DEEP_GOLD, false, 1.0)


## Holly in the corners (the top-left picture, flipped). Pages hang it over the edge a little.
func _draw_holly() -> void:
	var texture: Texture2D = XmasUiArt.holly_corner()
	var scale: float = 1.0 if _is_hud() else 2.0
	var lift: float = 0.0 if _is_hud() else 8.0
	# x, y, flip x, flip y
	var spots: Array[Vector4] = [
		Vector4(page.position.x - lift, page.position.y - lift, 1.0, 1.0),
		Vector4(page.end.x + lift, page.position.y - lift, -1.0, 1.0),
	]
	if not _is_hud():
		spots.append(Vector4(page.position.x - lift, page.end.y + lift, 1.0, -1.0))
		spots.append(Vector4(page.end.x + lift, page.end.y + lift, -1.0, -1.0))
	for spot: Vector4 in spots:
		draw_set_transform(Vector2(spot.x, spot.y), 0.0, Vector2(scale * spot.z, scale * spot.w))
		draw_texture(texture, Vector2.ZERO)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## Bulbs on a sagging wire along the top edge, swapping brightness every 0.7 s like the street lights.
func _draw_lights() -> void:
	var y: float = page.position.y + (6.0 if _is_hud() else -2.0)
	var margin: float = 40.0 if _is_hud() else 70.0
	var from_x: float = page.position.x + margin
	var to_x: float = page.end.x - margin
	var count: int = int((to_x - from_x) / BULB_GAP)
	if count < 2:
		return
	var step: float = (to_x - from_x) / float(count)
	var flip: int = int(floor(_time / 0.7))
	for i: int in range(count + 1):
		var x: float = from_x + step * float(i)
		# the page title hangs over the top edge: leave that stretch of wire out
		if not _is_hud() and absf(x + step / 2.0 - page.get_center().x) < 260.0:
			continue
		if i < count:
			var points: PackedVector2Array = PackedVector2Array()
			for k: int in range(9):
				var t: float = float(k) / 8.0
				points.append(Vector2(x + step * t, y + sin(t * PI) * 7.0))
			draw_polyline(points, WIRE, 2.0)
		var on: float = 1.0 if (i + flip) % 2 == 0 else 0.45
		var color: Color = BULB_COLORS[i % 4]
		var at: Vector2 = Vector2(x, y + 4.0)
		draw_circle(at, 9.0, Color(color, 0.16 * on))
		draw_circle(at, 6.0, WIRE)
		draw_circle(at, 4.6, color.darkened(0.45).lerp(color, on))
		draw_circle(at + Vector2(-1.4, -1.4), 1.2, Color(XmasArt.CREAM, 0.8 * on))


func _draw_parol() -> void:
	var texture: Texture2D = XmasUiArt.parol_icon(XmasArt.RED)
	var size: Vector2 = texture.get_size() * 2.0
	draw_texture_rect(texture, Rect2(parol_center - size / 2.0, size), false)
