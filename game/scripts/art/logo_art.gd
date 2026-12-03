class_name LogoArt
extends SubViewport
## The "KANTO LIFE" painted signboard: awning, Bungee lettering with a block shadow, and a paint texture
## (dithered shading, brush strokes, chips). Renders once; show get_texture() at x2 with nearest filtering.

const SIZE: Vector2i = Vector2i(330, 176)
const INK: Color = Color("2b1d14")
const CREAM: Color = Color("fff6e0")
const RED: Color = Color("d9453a")
const CENTER: int = 165

const PAINT_SHADER: String = """
shader_type canvas_item;
uniform float y_top;
uniform float y_bottom;
varying vec2 p;

void vertex() {
	p = VERTEX;
}

float hash(vec2 v) {
	return fract(sin(dot(v, vec2(127.1, 311.7))) * 43758.5453);
}

void fragment() {
	vec2 px = floor(p);
	vec3 c = COLOR.rgb;
	float t = clamp((px.y - y_top) / (y_bottom - y_top), 0.0, 1.0);
	// three flat bands of paint, dithered only on the two seams
	float checker = mod(px.x + px.y, 2.0);
	if (t < 0.28 + 0.05 * checker) {
		c = mix(c, vec3(1.0, 0.96, 0.78), 0.3);
	} else if (t > 0.68 + 0.05 * checker) {
		c *= 0.85;
	}
	// long dry-brush streaks, slightly slanted
	float row = px.y + floor(px.x / 14.0);
	float stroke = hash(vec2(floor((px.x + hash(vec2(row, 3.0)) * 40.0) / 19.0), row));
	if (stroke > 0.88) {
		c = mix(c, vec3(1.0), 0.22);
	} else if (stroke < 0.1) {
		c *= 0.86;
	}
	// a few flakes of paint gone, each with a lit lower lip
	vec2 cell = floor(px / 2.0);
	if (hash(cell + 17.0) > 0.988) {
		c *= 0.62;
	} else if (hash(cell + vec2(17.0, 16.0)) > 0.988) {
		c = mix(c, vec3(1.0), 0.45);
	}
	COLOR.rgb = c;
}
"""


## A Control that paints itself with the given callable.
class Layer extends Control:
	var painter: Callable

	func _draw() -> void:
		painter.call(self)


var _font: Font


func _init() -> void:
	size = SIZE
	transparent_bg = true
	gui_disable_input = true
	render_target_update_mode = SubViewport.UPDATE_ONCE
	canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST
	_font = pixel_font("res://assets/fonts/Bungee.ttf")
	_layer(_paint_awning_edge)
	_layer(_paint_awning, 6.0, 28.0)
	_word("KANTO", 86, 68, Color("ffc93a"), Color("c4551f"), 36)
	_word("LIFE", 157, 80, RED, Color("8a241f"), 98)


## A font with hard pixel edges, for the pixel-art screen.
static func pixel_font(path: String) -> FontFile:
	var f: FontFile = load(path)
	f.antialiasing = TextServer.FONT_ANTIALIASING_NONE
	f.subpixel_positioning = TextServer.SUBPIXEL_POSITIONING_DISABLED
	return f


## Adds a drawing layer; with a y range it also gets the paint texture.
func _layer(painter: Callable, y_top: float = 0.0, y_bottom: float = 0.0) -> void:
	var l: Layer = Layer.new()
	l.painter = painter
	l.size = SIZE
	if y_bottom > y_top:
		var shader: Shader = Shader.new()
		shader.code = PAINT_SHADER
		var mat: ShaderMaterial = ShaderMaterial.new()
		mat.shader = shader
		mat.set_shader_parameter("y_top", y_top)
		mat.set_shader_parameter("y_bottom", y_bottom)
		l.material = mat
	add_child(l)


## One word: ink outline and block shadow, cream keyline, then the textured face.
func _word(text: String, baseline: int, font_size: int, face: Color, side: Color, top: int) -> void:
	var width: float = _font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	var at: Vector2 = Vector2(roundf(CENTER - width / 2.0), baseline)
	var left: HorizontalAlignment = HORIZONTAL_ALIGNMENT_LEFT
	_layer(func(c: Control) -> void:
		for d: int in range(6, -1, -1):
			c.draw_string_outline(_font, at + Vector2(d, d), text, left, -1, font_size, 8, INK))
	_layer(func(c: Control) -> void:
		for d: int in range(5, 0, -1):
			c.draw_string(_font, at + Vector2(d, d), text, left, -1, font_size, side), top, baseline + 5)
	_layer(func(c: Control) -> void:
		c.draw_string_outline(_font, at, text, left, -1, font_size, 4, CREAM))
	_layer(func(c: Control) -> void:
		c.draw_string(_font, at, text, left, -1, font_size, face), top, baseline)


func _paint_awning_edge(c: Control) -> void:
	for i: int in range(17):
		var x: int = CENTER - 153 + i * 18
		c.draw_rect(Rect2(x - 1, 5, 20, 15), INK)
		c.draw_circle(Vector2(x + 9, 19), 10, INK)


func _paint_awning(c: Control) -> void:
	for i: int in range(17):
		var x: int = CENTER - 153 + i * 18
		var cloth: Color = RED if i % 2 == 0 else CREAM
		c.draw_rect(Rect2(x, 6, 18, 13), cloth)
		c.draw_circle(Vector2(x + 9, 19), 8, cloth)
		c.draw_rect(Rect2(x + 14, 6, 4, 14), cloth.darkened(0.14))  # fold in the canvas
		for sx: int in range(x + 2, x + 16, 4):
			c.draw_rect(Rect2(sx, 19, 2, 1), cloth.darkened(0.4))  # stitching
