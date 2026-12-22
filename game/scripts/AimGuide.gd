class_name AimGuide
extends Node2D
## Flat aim target that lies on the top pog of the stack. Replaces the old gold torus.
## It is only a visual guide. It must NOT change the slam result.
##
## Add it as the LAST child of the SubViewport that renders the 3D stack. That way it draws
## on top of the 3D view. It is drawn at a third of the size and scaled up, so it keeps chunky pixels.
## Needs Godot 4.3 or newer (Image.create_empty).

enum State { SWEEP, ZONE, LOCKED }

@export var camera: Camera3D
## World radius of one pog (the CylinderMesh top_radius).
@export var pog_radius: float = 1.0
## Ring size as a fraction of the pog radius (the slammer's footprint).
@export var footprint: float = 0.62
## Dash revolutions per second while sweeping.
@export var dash_speed: float = 0.35

## World position of the centre of the top pog's top face. Update it when the stack changes.
var top_center: Vector3 = Vector3.ZERO
## Aim offset on the top face, in world units. x = left/right as the camera sees it,
## y = away from the camera. Feed it the SAME offset the slam logic uses.
var offset: Vector2 = Vector2.ZERO
var state: State = State.SWEEP

const PAD := 6
const PIXEL := 3  # screen pixels per ring pixel
const INK := Color(0.169, 0.114, 0.078)  # #2b1d14

var _cols := {
	State.SWEEP: [Color("#ffffff"), Color("#ffffff"), Color("#e9dcc0")],
	State.ZONE: [Color("#5fae5a"), Color("#8fd18a"), Color("#3f7f3b")],
	State.LOCKED: [Color("#f6c445"), Color("#ffe592"), Color("#c48d1c")],
}
var _cache := {}
var _size_key := Vector2i(-1, -1)
var _tex: ImageTexture
var _half := Vector2i.ZERO
var _pos := Vector2i.ZERO
var _phase := 0.0


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


## Call at the start of each aim phase.
func reset() -> void:
	state = State.SWEEP
	modulate = Color.WHITE
	show()


## Call when the aim is locked: turns the ring gold, snaps the ticks in and flashes once.
func lock() -> void:
	state = State.LOCKED
	if PanelAnim.reduced_motion():
		return
	modulate = Color(1.8, 1.8, 1.8)
	create_tween().tween_property(self, "modulate", Color.WHITE, 0.18)


func _process(delta: float) -> void:
	if camera == null or not visible:
		return
	if state == State.SWEEP and not PanelAnim.reduced_motion():
		_phase = fmod(_phase + delta * dash_speed * 12.0, 1.0)

	# Project the ring onto the screen to get its centre and its squashed size.
	var right := camera.global_transform.basis.x
	right.y = 0.0
	right = right.normalized()
	var away := Vector3.UP.cross(right)
	var c := top_center + right * offset.x + away * offset.y
	var r := pog_radius * footprint
	var p := camera.unproject_position(c)
	var w_px := camera.unproject_position(c + right * r).distance_to(camera.unproject_position(c - right * r))
	var h_px := absf(camera.unproject_position(c + away * r).y - camera.unproject_position(c - away * r).y)
	var rx := maxi(6, roundi(w_px * 0.5 / PIXEL))
	var ry := maxi(3, roundi(h_px * 0.5 / PIXEL))

	if Vector2i(rx, ry) != _size_key:
		_size_key = Vector2i(rx, ry)
		_cache.clear()
	var q := 0.0
	if state == State.SWEEP:
		q = fmod(snappedf(_phase, 0.25), 1.0)
	var key := "%d_%.2f" % [state, q]
	if not _cache.has(key):
		_cache[key] = _raster(rx, ry, state, q)
	_tex = _cache[key]
	_half = Vector2i(rx + PAD, ry + PAD)
	_pos = Vector2i(roundi(p.x), roundi(p.y))
	queue_redraw()


func _draw() -> void:
	if _tex:
		draw_texture_rect(_tex, Rect2(Vector2(_pos - _half * PIXEL), _tex.get_size() * PIXEL), false)


func _raster(rx: int, ry: int, st: State, phase: float) -> ImageTexture:
	var w := 2 * (rx + PAD) + 1
	var h := 2 * (ry + PAD) + 1
	var cx := rx + PAD
	var cy := ry + PAD
	var frx := float(rx)
	var fry := float(ry)
	var irx := float(rx - maxi(3, roundi(frx * 0.11)))
	var iry := float(ry - maxi(2, roundi(fry * 0.15)))
	var ax := maxi(3, roundi(frx * 0.2))
	var ay := maxi(2, roundi(fry * 0.3))
	var td := 1 if st == State.LOCKED else 3
	var col: Array = _cols[st]

	var shape := PackedColorArray()
	shape.resize(w * h)
	shape.fill(Color(0, 0, 0, 0))
	var inner := PackedByteArray()
	inner.resize(w * h)
	inner.fill(0)

	for y in h:
		for x in w:
			var i := x - cx
			var j := y - cy
			var fi := float(i)
			var fj := float(j)
			var eo := fi * fi / (frx * frx) + fj * fj / (fry * fry) <= 1.0
			var ei := fi * fi / (irx * irx) + fj * fj / (iry * iry) <= 1.0
			if ei:
				inner[y * w + x] = 1
			var on := eo and not ei
			if on and st == State.SWEEP:
				var t := atan2(fj / fry, fi / frx) / TAU * 12.0 + phase
				if t - floorf(t) > 0.7:
					on = false
			var ai := absi(i)
			var aj := absi(j)
			# Centre cross, with a gap so the pog's own centre dot stays visible.
			if j == 0 and ai >= 2 and ai < 2 + ax:
				on = true
			if i == 0 and aj >= 2 and aj < 2 + ay:
				on = true
			# Ticks just outside the ring.
			if j == 0 and ai >= rx + td and ai < rx + td + 3:
				on = true
			if i == 0 and aj >= ry + td and aj < ry + td + 2:
				on = true
			if on:
				var cc: Color = col[0]
				if j < 0 and fi < -frx * 0.2:
					cc = col[1]
				elif j > 0 and fi > frx * 0.2:
					cc = col[2]
				shape[y * w + x] = cc

	var img := Image.create_empty(w, h, false, Image.FORMAT_RGBA8)
	var sh := Color(INK, 0.26 if st == State.LOCKED else 0.14)
	for y in h:
		for x in w:
			var k := y * w + x
			if shape[k].a > 0.0:
				img.set_pixel(x, y, shape[k])
			elif _on(shape, w, h, x + 1, y) or _on(shape, w, h, x - 1, y) or _on(shape, w, h, x, y + 1) or _on(shape, w, h, x, y - 1):
				img.set_pixel(x, y, INK)
			elif inner[k] == 1:
				img.set_pixel(x, y, sh)
	return ImageTexture.create_from_image(img)


func _on(s: PackedColorArray, w: int, h: int, x: int, y: int) -> bool:
	return x >= 0 and y >= 0 and x < w and y < h and s[y * w + x].a > 0.0
