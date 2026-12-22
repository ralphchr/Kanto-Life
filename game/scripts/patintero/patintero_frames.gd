class_name PatinteroFrames
extends RefCounted
## Builds the Patintero animations from a team sheet in res://characters/patintero/.
## Names: <move>_<direction>. Runners (blue): idle, sprint, skid, ready. Guards (red): idle, guard,
## shuffle, tag. Also "cheer", which the result screen plays; it holds the idle pose.

const FW: int = 40
const FH: int = 52
const DIRS: Array[String] = ["down", "left", "right", "up"]
const TICKS_PER_SECOND: float = 20.0
## How long each frame stays up, in 50 ms ticks. Row 0 is idle, then four rows per move, in this order.
const MOVES: Dictionary = {
	"runner": {"sprint": [1, 1, 1, 1, 1, 1, 1, 1], "skid": [1, 2], "ready": [2, 2, 2, 2]},
	"guard": {"guard": [2, 2, 2, 2], "shuffle": [1, 1, 1, 1, 1, 1], "tag": [1, 1, 4, 3]},
}
const PLAY_ONCE: Array[String] = ["skid", "tag"]


static func build(sheet: Texture2D, role: String) -> SpriteFrames:
	var frames: SpriteFrames = SpriteFrames.new()
	frames.remove_animation(&"default")
	for d: int in range(DIRS.size()):
		var idle: StringName = StringName("idle_" + DIRS[d])
		frames.add_animation(idle)
		frames.set_animation_loop(idle, false)
		frames.add_frame(idle, _cell(sheet, d, 0, FW, FH))
	var image: Image = sheet.get_image()
	var row: int = 1
	for move: String in MOVES[role]:
		var ticks: Array = MOVES[role][move]
		for d: int in range(DIRS.size()):
			var anim: StringName = StringName(move + "_" + DIRS[d])
			frames.add_animation(anim)
			frames.set_animation_speed(anim, TICKS_PER_SECOND)
			frames.set_animation_loop(anim, not PLAY_ONCE.has(move))
			var head: int = _mean_head_row(sheet, image, row, ticks.size())
			for column: int in range(ticks.size()):
				var cell: AtlasTexture = _cell(sheet, column, row, FW, FH)
				if not PLAY_ONCE.has(move):
					_level_head(cell, image, head)
				frames.add_frame(anim, cell, ticks[column])
			row += 1
	frames.add_animation(&"cheer")
	frames.set_animation_loop(&"cheer", false)
	frames.add_frame(&"cheer", _cell(sheet, 0, 0, FW, FH))
	return frames


static func dust(sheet: Texture2D) -> SpriteFrames:
	var frames: SpriteFrames = SpriteFrames.new()
	frames.set_animation_speed(&"default", 10.0)
	frames.set_animation_loop(&"default", false)
	for column: int in range(4):
		frames.add_frame(&"default", _cell(sheet, column, 0, 16, 8))
	return frames


## Draws a frame of a looping move with the head on the given row. The art hops and squats 6 to 7 px
## twice a stride, which makes players dizzy.
static func _level_head(cell: AtlasTexture, image: Image, head: int) -> void:
	var used: Rect2i = image.get_region(Rect2i(cell.region)).get_used_rect()
	var shift: int = mini(head - used.position.y, FH - used.end.y)  # down, but never through the floor
	cell.region.position.y += maxi(0, -shift)  # only empty rows are cut, at the top or the bottom
	cell.region.size.y -= absi(shift)
	cell.margin = Rect2(0, maxi(0, shift), 0, absi(shift))  # moves the picture; the frame stays 40x52


static func _mean_head_row(sheet: Texture2D, image: Image, row: int, count: int) -> int:
	var sum: int = 0
	for column: int in range(count):
		sum += image.get_region(Rect2i(_cell(sheet, column, row, FW, FH).region)).get_used_rect().position.y
	return roundi(float(sum) / count)


static func _cell(sheet: Texture2D, column: int, row: int, w: int, h: int) -> AtlasTexture:
	var atlas: AtlasTexture = AtlasTexture.new()
	atlas.atlas = sheet
	atlas.region = Rect2(column * w, row * h, w, h)
	return atlas
