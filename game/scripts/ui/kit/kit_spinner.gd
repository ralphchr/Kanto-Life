class_name KitSpinner
extends Control
## Loading spinner: a ring of eight pog-colored squares chasing each other at a chunky 10 fps.

const COLORS: Array[Color] = [
	Color("f08a4b"), Color("f2c14e"), Color("4caf6a"), Color("3aa6a0"),
	Color("4f8fe0"), Color("e8809a"), Color("d9534f"), Color("fff6e0"),
]

@export var radius: float = 20.0
var _t: float = 0.0


func _init() -> void:
	custom_minimum_size = Vector2(64, 64)


func _process(delta: float) -> void:
	_t += delta
	queue_redraw()


func _draw() -> void:
	var c: Vector2 = size * 0.5
	var head: int = int(_t * 10.0) % 8
	for i: int in range(8):
		var a: float = float(i) / 8.0 * TAU - PI / 2.0
		var p: Vector2 = c + Vector2(roundf(cos(a) * radius), roundf(sin(a) * radius))
		var age: int = (head - i + 8) % 8
		var s: float = 12.0 - age * 1.0
		var col: Color = COLORS[i]
		col = col.lerp(KantoTheme.PAPER_DARK, clampf(age / 9.0, 0.0, 0.8))
		var r: Rect2 = Rect2(p - Vector2(s, s) * 0.5, Vector2(s, s)).abs()
		r.position = r.position.round()
		r.size = r.size.round()
		draw_rect(r.grow(2), KantoTheme.INK)
		draw_rect(r, col)
