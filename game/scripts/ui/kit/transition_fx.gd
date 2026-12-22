class_name TransitionFx
extends CanvasLayer
## Screen transitions with a splash banner. Add one to the scene tree (it covers the whole screen on layer 100).
##
##   await fx.play_in(&"flash", "Hinamon ka ni Buboy!")   # screen gets covered; `midpoint` fires when fully covered
##   ...switch scenes here (or in the midpoint handler)...
##   await fx.play_out(&"flash")                          # uncover
##   fx.play_full(&"iris", "Gabi na!")                    # in + out in one go (demos)
##
## Kinds: flash (white/dark double flash, then stripes), iris (pixel circle), stripes (bars), fade.
## `finished` fires when play_in has fully covered the screen (after the splash) and when play_out has uncovered it.
## `sfx(id)` carries transition_flash / transition_whoosh.

signal midpoint
signal finished
signal sfx(id: StringName)

const KINDS: Array[StringName] = [&"flash", &"iris", &"stripes", &"fade"]
const INK: Color = Color("2b1d14")
const BLOCK: int = 8
const BARS: int = 12

## Seconds the splash banner stays up after the screen is covered.
@export var splash_hold: float = 0.9
## Where the iris closes to, in screen pixels. (-1, -1) means the center.
@export var iris_center: Vector2 = Vector2(-1.0, -1.0)

var covered: bool = false
var _painter: _Painter
var _banner: VBoxContainer
var _splash: Label
var _busy: bool = false


class _Painter extends Control:
	var kind: StringName = &"fade"
	var p: float = 0.0          # 0 clear .. 1 covered
	var flash_step: int = -1    # -1 none, 0..3 alternating white/dark flashes
	var center: Vector2 = Vector2(-1.0, -1.0)

	func _draw() -> void:
		var s: Vector2 = size
		if kind == &"flash" and flash_step >= 0:
			draw_rect(Rect2(Vector2.ZERO, s), Color.WHITE if flash_step % 2 == 0 else Color("120a06"))
			return
		if p <= 0.0:
			return
		match kind:
			&"iris":
				_iris(s)
			&"stripes", &"flash":
				_stripes(s)
			_:
				draw_rect(Rect2(Vector2.ZERO, s), Color(INK, p))

	func _stripes(s: Vector2) -> void:
		var h: float = ceilf(s.y / BARS)
		for i: int in range(BARS):
			# stagger: each bar starts a little later; odd bars come from the right
			var local: float = clampf((p * 1.6 - float(i) / BARS * 0.6), 0.0, 1.0)
			local = snappedf(local, 1.0 / 16.0)
			var w: float = s.x * local
			var x: float = 0.0 if i % 2 == 0 else s.x - w
			draw_rect(Rect2(x, i * h, w, h + 1.0), INK)
			if local > 0.0 and local < 1.0:
				var edge: float = x + w if i % 2 == 0 else x - 6.0
				draw_rect(Rect2(edge, i * h, 6.0, h + 1.0), Color("f08a4b"))

	func _iris(s: Vector2) -> void:
		var c: Vector2 = center if center.x >= 0.0 else s * 0.5
		var max_r: float = maxf(maxf(c.x, s.x - c.x), maxf(c.y, s.y - c.y)) * 1.5
		var r: float = max_r * (1.0 - p)
		var step: float = float(BLOCK)
		var y: float = 0.0
		while y < s.y:
			var dy: float = (y + step * 0.5) - c.y
			if absf(dy) >= r:
				draw_rect(Rect2(0.0, y, s.x, step), INK)
			else:
				var half: float = sqrt(r * r - dy * dy)
				var x0: float = snappedf(c.x - half, step)
				var x1: float = snappedf(c.x + half, step)
				if x0 > 0.0:
					draw_rect(Rect2(0.0, y, x0, step), INK)
				if x1 < s.x:
					draw_rect(Rect2(x1, y, s.x - x1, step), INK)
			y += step


func _ready() -> void:
	layer = 100
	SfxSynth.make(&"transition_whoosh")  # build the sample now so the first whoosh does not stall on synthesis
	process_mode = Node.PROCESS_MODE_ALWAYS
	var root: Control = Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	KitTheme.apply(root)
	add_child(root)
	_painter = _Painter.new()
	_painter.set_anchors_preset(Control.PRESET_FULL_RECT)
	_painter.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(_painter)
	var center: CenterContainer = CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(center)
	# a full-width ribbon: gold rule, orange band with the text, gold rule
	_banner = VBoxContainer.new()
	_banner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_banner.add_theme_constant_override("separation", 6)
	_banner.add_child(_rule())
	var band: PanelContainer = PanelContainer.new()
	band.add_theme_stylebox_override("panel", KantoTheme.box(KantoTheme.ORANGE, 0, 26))
	band.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_splash = Label.new()
	_splash.theme_type_variation = &"Splash"
	_splash.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	band.add_child(_splash)
	_banner.add_child(band)
	_banner.add_child(_rule())
	center.add_child(_banner)
	_banner.hide()


func _rule() -> PanelContainer:
	var r: PanelContainer = PanelContainer.new()
	r.add_theme_stylebox_override("panel", KantoTheme.flat(KantoTheme.GOLD, INK, 3, 0))
	r.custom_minimum_size = Vector2(0, 16)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return r


func _set_splash(text: String) -> void:
	_splash.text = text
	_banner.custom_minimum_size = Vector2(get_viewport().get_visible_rect().size.x, 0)
	_banner.show()


## True while a transition is running.
func is_busy() -> bool:
	return _busy


## Cover the screen. With splash_text, a banner pops in once covered and stays for `splash_hold` seconds.
func play_in(kind: StringName, splash_text: String = "") -> void:
	if PanelAnim.reduced_motion():
		kind = &"fade"  # no flashes or wipes
	_busy = true
	_painter.kind = kind
	_painter.center = iris_center
	_painter.p = 0.0
	_painter.flash_step = -1
	_painter.queue_redraw()
	if kind == &"flash":
		sfx.emit(&"transition_flash")
		for i: int in range(4):
			_painter.flash_step = i
			_painter.queue_redraw()
			await get_tree().create_timer(0.015).timeout
		_painter.flash_step = -1
	sfx.emit(&"transition_whoosh")
	await _run(0.0, 1.0, 0.15 if kind != &"fade" else 0.3)  # in-game about 0.35 s round trip, scene change 0.6 s
	covered = true
	midpoint.emit()
	if splash_text != "":
		await _show_splash(splash_text)
	_busy = false
	finished.emit()


## Uncover the screen again.
func play_out(kind: StringName) -> void:
	if PanelAnim.reduced_motion():
		kind = &"fade"
	_busy = true
	_painter.kind = kind
	_painter.center = iris_center
	_painter.flash_step = -1
	if _banner.visible:
		await _hide_splash()
	sfx.emit(&"transition_whoosh")
	_painter.p = 1.0
	await _run(1.0, 0.0, 0.14 if kind != &"fade" else 0.3)
	covered = false
	_busy = false
	finished.emit()


## In, midpoint, out. Handy for demos; real code awaits the two halves around a scene change.
func play_full(kind: StringName, splash_text: String = "") -> void:
	await play_in(kind, splash_text)
	await play_out(kind)


## Draw one frame at progress p (0 clear .. 1 covered) with no animation. Used by the screenshot tests.
func preview(kind: StringName, p: float, splash_text: String = "") -> void:
	_painter.kind = kind
	_painter.p = p
	_painter.flash_step = -1
	_painter.center = iris_center
	_painter.queue_redraw()
	if splash_text != "":
		_set_splash(splash_text)
	else:
		_banner.hide()


func _run(from_p: float, to_p: float, time: float) -> void:
	var tw: Tween = create_tween()
	tw.tween_method(func(v: float) -> void:
		_painter.p = v
		_painter.queue_redraw(), from_p, to_p, time).set_trans(Tween.TRANS_SINE if _painter.kind == &"fade" else Tween.TRANS_LINEAR)
	await tw.finished


## The ribbon leaves the way it came: it slides on to the right with an ease-in and fades, then resets.
func _hide_splash() -> void:
	var home: float = _banner.position.x
	var slide: float = 0.0 if PanelAnim.reduced_motion() else 360.0
	var tw: Tween = create_tween().set_parallel(true)
	tw.tween_property(_banner, "position:x", home + slide, 0.2).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	tw.tween_property(_banner, "modulate:a", 0.0, 0.2).set_delay(0.04)
	await tw.finished
	_banner.hide()
	_banner.position.x = home
	_banner.modulate.a = 1.0


func _show_splash(text: String) -> void:
	_set_splash(text)
	_banner.modulate.a = 0.0
	await get_tree().process_frame
	# the ribbon slides in from the left with an ease-out, then settles
	var home: float = _banner.position.x
	_banner.position.x = home - (0.0 if PanelAnim.reduced_motion() else 360.0)
	var tw: Tween = create_tween().set_parallel(true)
	tw.tween_property(_banner, "position:x", home, 0.26).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(_banner, "modulate:a", 1.0, 0.12)
	await tw.finished
	await get_tree().create_timer(splash_hold).timeout
