class_name PaperPage
extends PanelContainer
## A yellow pad page taped to the screen, drawn in code so it fits any size (the paper-sticker style):
## ruled blue lines, a red margin line, a 4px ink border with a hard shadow, two strips of washi tape on the
## top corners and an optional orange title sticker half over the top edge. Put the content inside as children.
## Used by KitDialog and the hub's store choice. Decoration only: it never takes the mouse.

const INK: Color = Color("2b1d14")
const PAPER: Color = Color("fbf1c4")
const LINE: Color = Color("9fb8d6")
const MARGIN_RED: Color = Color("e0645a")
const TAPE_TEAL: Color = Color("7fd6cf")
const TAPE_PEACH: Color = Color("ffb27a")
const TITLE_SIZE: int = 38
const TITLE_HEIGHT: float = 62.0

@export var title: String = "":
	set(value):
		title = value
		_refresh()
@export var tape: bool = true
## x of the red margin line, from the left edge of the page.
@export var margin_x: float = 30.0


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_PASS
	_refresh()


func _refresh() -> void:
	var empty: StyleBoxEmpty = StyleBoxEmpty.new()
	var top: float = TITLE_HEIGHT * 0.5 + 26.0 if title != "" else 30.0
	empty.content_margin_left = 52.0
	empty.content_margin_right = 44.0
	empty.content_margin_top = top
	empty.content_margin_bottom = 38.0
	add_theme_stylebox_override("panel", empty)
	queue_redraw()


func _draw() -> void:
	var w: float = size.x
	var h: float = size.y
	draw_rect(Rect2(0.0, 10.0, w, h), Color(0.0, 0.0, 0.0, 0.35))  # hard shadow straight down
	draw_rect(Rect2(0.0, 0.0, w, h), INK)
	draw_rect(Rect2(4.0, 4.0, w - 8.0, h - 8.0), PAPER)
	var y: float = 22.0
	while y < h - 6.0:
		draw_rect(Rect2(4.0, y, w - 8.0, 2.0), LINE)
		y += 35.0
	draw_rect(Rect2(margin_x, 4.0, 3.0, h - 8.0), MARGIN_RED)
	if tape:
		_draw_tape(Vector2(8.0, 6.0), -32.0, TAPE_TEAL)
		_draw_tape(Vector2(w - 8.0, 6.0), 32.0, TAPE_PEACH)
	if title != "":
		_draw_title(w)


## A strip of washi tape centered on `at`, tilted by `degrees`, with soft light stripes.
func _draw_tape(at: Vector2, degrees: float, color: Color) -> void:
	draw_set_transform(at, deg_to_rad(degrees), Vector2.ONE)
	draw_rect(Rect2(-55.0, -15.0, 110.0, 30.0), Color(color, 0.9))
	var x: float = -55.0
	while x < 55.0:
		draw_rect(Rect2(x, -15.0, 8.0, 30.0), Color(1.0, 1.0, 1.0, 0.3))
		x += 16.0
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## The orange sticker: white die-cut edge, ink border, light top band, dark bottom band, outlined cream title.
func _draw_title(page_w: float) -> void:
	var font: Font = KantoTheme.font_ui()
	var text_w: float = font.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, TITLE_SIZE).x
	var sticker_w: float = minf(text_w + 64.0, page_w - 24.0)
	var x: float = floorf((page_w - sticker_w) * 0.5)
	var y: float = -floorf(TITLE_HEIGHT * 0.5)
	draw_rect(Rect2(x - 4.0, y - 4.0 + 5.0, sticker_w + 8.0, TITLE_HEIGHT + 8.0), Color(INK, 0.4))
	draw_rect(Rect2(x - 4.0, y - 4.0, sticker_w + 8.0, TITLE_HEIGHT + 8.0), Color.WHITE)
	draw_rect(Rect2(x, y, sticker_w, TITLE_HEIGHT), INK)
	draw_rect(Rect2(x + 4.0, y + 4.0, sticker_w - 8.0, TITLE_HEIGHT - 8.0), KantoTheme.ORANGE)
	draw_rect(Rect2(x + 4.0, y + 4.0, sticker_w - 8.0, 4.0), Color("ffb27a"))
	draw_rect(Rect2(x + 4.0, y + TITLE_HEIGHT - 10.0, sticker_w - 8.0, 6.0), Color("c25e2a"))
	var base: Vector2 = Vector2(x + (sticker_w - text_w) * 0.5, y + TITLE_HEIGHT * 0.5 + TITLE_SIZE * 0.3)
	draw_string_outline(font, base + Vector2(0.0, 4.0), title, HORIZONTAL_ALIGNMENT_LEFT, -1, TITLE_SIZE, 4, INK)
	draw_string_outline(font, base, title, HORIZONTAL_ALIGNMENT_LEFT, -1, TITLE_SIZE, 4, INK)
	draw_string(font, base, title, HORIZONTAL_ALIGNMENT_LEFT, -1, TITLE_SIZE, Color("fff6e6"))
