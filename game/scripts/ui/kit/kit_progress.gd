class_name KitProgress
extends Control
## Progress bar. kind: teal / gold / red / green / striped (animated) / segments. `value` is 0..1.
## set_value_animated(v) eases the fill. `text` is centered on the bar (e.g. "12/30").

@export_enum("teal", "gold", "red", "green", "striped", "segments") var kind: String = "teal":
	set(v):
		kind = v
		queue_redraw()
@export_range(0.0, 1.0, 0.001) var value: float = 0.5:
	set(v):
		value = clampf(v, 0.0, 1.0)
		queue_redraw()
@export var segments: int = 10
@export var text: String = "":
	set(v):
		text = v
		queue_redraw()

var _phase: float = 0.0


func _init() -> void:
	custom_minimum_size = Vector2(260, 28)


func set_value_animated(v: float, time: float = 0.4) -> void:
	create_tween().tween_property(self, "value", clampf(v, 0.0, 1.0), time).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


func _process(delta: float) -> void:
	if kind == "striped" and is_visible_in_tree():
		_phase = fmod(_phase + delta * 24.0, 16.0)
		queue_redraw()


func _fill_color() -> Color:
	match kind:
		"gold":
			return KantoTheme.GOLD
		"red":
			return KantoTheme.BAD
		"green":
			return KantoTheme.GOOD
		"striped":
			return KantoTheme.ORANGE
	return KantoTheme.TEAL


func _draw() -> void:
	var ink: Color = KantoTheme.INK
	var full: Rect2 = Rect2(Vector2.ZERO, size)
	draw_style_box(KitArt.box(KantoTheme.PAPER_DARK, 0, true), full)
	var inner: Rect2 = full.grow(-4)
	var c: Color = _fill_color()
	if kind == "segments":
		var n: int = maxi(segments, 1)
		var gap: float = 3.0
		var w: float = (inner.size.x - gap * (n - 1)) / n
		var lit: int = roundi(value * n)
		for i: int in range(n):
			var r: Rect2 = Rect2(inner.position.x + i * (w + gap), inner.position.y, floorf(w), inner.size.y)
			if i < lit:
				draw_rect(r, ink)
				draw_rect(r.grow(-2), c)
				draw_rect(Rect2(r.position + Vector2(2, 2), Vector2(r.size.x - 4, 2)), c.lightened(0.4))
			else:
				draw_rect(r, Color(ink, 0.18))
	else:
		var w: float = roundf(inner.size.x * value)
		if w > 0.0:
			var r: Rect2 = Rect2(inner.position, Vector2(maxf(w, 6.0), inner.size.y))
			draw_rect(r, ink)
			var f: Rect2 = r.grow(-2)
			draw_rect(f, c)
			draw_rect(Rect2(f.position, Vector2(f.size.x, 3)), c.lightened(0.4))
			draw_rect(Rect2(f.position.x, f.end.y - 3, f.size.x, 3), c.darkened(0.2))
			if kind == "striped":
				var x: float = f.position.x - 16.0 + _phase
				while x < f.end.x:
					var x0: float = maxf(x, f.position.x)
					var x1: float = minf(x + 8.0, f.end.x)
					if x1 > x0:
						draw_rect(Rect2(x0, f.position.y + 3, x1 - x0, f.size.y - 6), c.lightened(0.25))
					x += 16.0
	if text != "":
		var f2: Font = KantoTheme.font_read_bold()
		var sz: int = KantoTheme.FS_HINT
		var ts: Vector2 = f2.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, sz)
		var p: Vector2 = Vector2((size.x - ts.x) * 0.5, (size.y + ts.y) * 0.5 - 6.0)
		draw_string_outline(f2, p, text, HORIZONTAL_ALIGNMENT_LEFT, -1, sz, 5, ink)
		draw_string(f2, p, text, HORIZONTAL_ALIGNMENT_LEFT, -1, sz, KantoTheme.CREAM)
