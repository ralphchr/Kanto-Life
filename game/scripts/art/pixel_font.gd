class_name PixelFont
extends RefCounted
## A 5-pixel-tall font for hand-painted signs and chalk numbers.

const GLYPH_HEIGHT := 5

## Five rows of bits, read from the top. Most glyphs are 3 wide; M and W are 5.
const GLYPHS: Dictionary[String, String] = {
	"A": "010101111101101", "B": "110101110101110", "C": "011100100100011",
	"D": "110101101101110", "E": "111100110100111", "F": "111100110100100",
	"G": "011100101101011", "H": "101101111101101", "I": "111010010010111",
	"J": "001001001101010", "K": "101101110101101", "L": "100100100100111",
	"M": "1000111011101011000110001", "N": "110101101101101", "O": "010101101101010",
	"P": "110101110100100", "Q": "010101101110011", "R": "110101110101101",
	"S": "011100010001110", "T": "111010010010010", "U": "101101101101111",
	"V": "101101101101010", "W": "1000110001101011101110001", "X": "101101010101101",
	"Y": "101101111010010", "Z": "111001010100111",
	"0": "111101101101111", "1": "010110010010111", "2": "110001010100111",
	"3": "110001010001110", "4": "101101111001001", "5": "111100110001110",
	"6": "011100111101111", "7": "111001010010010", "8": "111101111101111",
	"9": "111101111001110", "-": "000000111000000", "!": "010010010000010",
	".": "000000000000010",
}


## Width in pixels of a line of text.
static func width(text: String) -> int:
	var total := 0
	for character: String in text:
		total += _glyph_width(character) + 1
	return maxi(total - 1, 0)


## Paints text with its top-left corner at origin. Unknown characters are blank.
static func draw(image: Image, text: String, origin: Vector2i, color: Color) -> void:
	var left := 0
	for character: String in text:
		var bits: String = GLYPHS.get(character, "")
		var wide := _glyph_width(character)
		for bit: int in bits.length():
			if bits[bit] == "1":
				@warning_ignore("integer_division")
				image.set_pixelv(origin + Vector2i(left + bit % wide, bit / wide), color)
		left += wide + 1


## Same as draw, with every font pixel painted as a scale x scale square (bigger sign lettering).
static func draw_scaled(image: Image, text: String, origin: Vector2i, color: Color, scale: int) -> void:
	var left: int = 0
	for character: String in text:
		var bits: String = GLYPHS.get(character, "")
		var wide: int = _glyph_width(character)
		for bit: int in bits.length():
			if bits[bit] == "1":
				@warning_ignore("integer_division")
				var at: Vector2i = origin + Vector2i((left + bit % wide) * scale, (bit / wide) * scale)
				image.fill_rect(Rect2i(at, Vector2i(scale, scale)), color)
		left += wide + 1


## Paints a line centred across the image, with its top row at y.
static func draw_centered(image: Image, text: String, y: int, color: Color) -> void:
	@warning_ignore("integer_division")
	draw(image, text, Vector2i((image.get_width() - width(text)) / 2, y), color)


## Unknown characters, like the space, are 3 wide.
static func _glyph_width(character: String) -> int:
	var bits: String = GLYPHS.get(character, "")
	@warning_ignore("integer_division")
	return 3 if bits.is_empty() else bits.length() / GLYPH_HEIGHT
