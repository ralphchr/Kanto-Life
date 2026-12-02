class_name KantoTheme
extends RefCounted
## Shared look for every 2D UI in the game: flat pixel panels with hard borders, warm kanto colors.
## Usage: KantoTheme.apply(some_control)  -> the control and all its children use this theme.

const INK := Color("2b1d14")
const PAPER := Color("f6e7c8")
const PAPER_DARK := Color("e2c994")
const ORANGE := Color("f08a4b")
const TEAL := Color("3aa6a0")
const GOLD := Color("f2c14e")
const GOOD := Color("4caf6a")
const BAD := Color("d9534f")

## Rarity colors, indexed 0..3 = common, uncommon, rare, legendary.
const RARITY_COLORS: Array[Color] = [
	Color("9aa0a6"), Color("4caf6a"), Color("4f8fe0"), Color("f2c14e"),
]

static var _cached: Theme = null


static func apply(root: Control) -> void:
	root.theme = build()


static func build() -> Theme:
	if _cached != null:
		return _cached
	var t := Theme.new()
	t.default_font_size = 20

	t.set_stylebox("panel", "PanelContainer", _box(PAPER, INK, 4, 10))
	t.set_stylebox("panel", "Panel", _box(PAPER, INK, 4, 10))

	t.set_stylebox("normal", "Button", _box(ORANGE, INK, 3, 8))
	t.set_stylebox("hover", "Button", _box(ORANGE.lightened(0.2), INK, 3, 8))
	t.set_stylebox("pressed", "Button", _box(ORANGE.darkened(0.2), INK, 3, 8))
	t.set_stylebox("disabled", "Button", _box(PAPER_DARK, INK.lightened(0.5), 3, 8))
	t.set_stylebox("focus", "Button", _box(Color(0, 0, 0, 0), GOLD, 3, 8))
	for state: String in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		t.set_color(state, "Button", INK)
	t.set_color("font_disabled_color", "Button", INK.lightened(0.5))

	t.set_color("font_color", "Label", INK)
	t.set_color("font_color", "CheckBox", INK)
	t.set_stylebox("normal", "OptionButton", _box(PAPER_DARK, INK, 3, 6))
	t.set_stylebox("hover", "OptionButton", _box(PAPER_DARK.lightened(0.2), INK, 3, 6))
	t.set_stylebox("pressed", "OptionButton", _box(PAPER_DARK, INK, 3, 6))
	t.set_color("font_color", "OptionButton", INK)
	t.set_stylebox("normal", "LineEdit", _box(PAPER_DARK, INK, 3, 6))
	t.set_color("font_color", "LineEdit", INK)

	_cached = t
	return t


## Flat box with a hard border and no rounded corners (pixel look).
static func _box(fill: Color, border: Color, border_px: int, pad: int) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = fill
	s.border_color = border
	s.set_border_width_all(border_px)
	s.set_corner_radius_all(0)
	s.set_content_margin_all(pad)
	return s
