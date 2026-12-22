class_name CastFrames
extends RefCounted
## Builds the street animations of one cast member from an 8-column sheet in res://characters/anim/.
## Names: idle_<dir>, walk_<dir> (in the member's own style), jump_<dir> and hop_<dir>. CG's sheet
## has only idle and lakad.

const FW: int = 24
const FH: int = 52
## Column of idle, and row offset of each move's four direction rows.
const DIRS: Array[String] = ["down", "left", "right", "up"]
## Animation speed is counted in 40 ms ticks. Each number is how many ticks a frame stays up.
const TICKS_PER_SECOND: float = 25.0
const WALK_TICKS: Dictionary = {"lakad": 3, "masaya": 2, "tambay": 4}
const WALK_COUNT: int = 8
const JUMP_TICKS: Array[int] = [3, 2, 3, 2, 3, 3]
## Walking speed in SPRITE pixels per second at which the feet do not slide.
const WALK_SPEED: Dictionary = {"lakad": 16.7, "masaya": 31.25, "tambay": 9.4}
## First sheet row of each move. Row 0 is idle, then four rows (down, left, right, up) per move.
const FIRST_ROW: Dictionary = {"lakad": 1, "masaya": 5, "tambay": 9, "jump": 13, "hop": 17}

static var _cache: Dictionary = {}


## The frames carry meta walk_speed: the ground speed in world units/s that walk_<dir> matches.
static func build(sheet: Texture2D, style: String, pixel_size: float) -> SpriteFrames:
	var key: Array = [sheet, style]
	if _cache.has(key):
		return _cache[key] as SpriteFrames
	var frames: SpriteFrames = SpriteFrames.new()
	frames.remove_animation(&"default")
	var rows: int = sheet.get_height() / FH
	var walk_ticks: Array[int] = []
	walk_ticks.resize(WALK_COUNT)
	walk_ticks.fill(int(WALK_TICKS[style]))
	for d: int in range(DIRS.size()):
		var idle: StringName = StringName("idle_" + DIRS[d])
		frames.add_animation(idle)
		frames.set_animation_loop(idle, false)
		frames.add_frame(idle, _cell(sheet, d, 0))
		_add(frames, sheet, "walk_" + DIRS[d], int(FIRST_ROW[style]) + d, walk_ticks, true)
		for move: String in ["jump", "hop"]:
			if int(FIRST_ROW[move]) + DIRS.size() <= rows:
				_add(frames, sheet, move + "_" + DIRS[d], int(FIRST_ROW[move]) + d, JUMP_TICKS, false)
	frames.set_meta(&"walk_speed", float(WALK_SPEED[style]) * pixel_size)
	_cache[key] = frames
	return frames


static func _add(frames: SpriteFrames, sheet: Texture2D, anim: StringName, row: int, ticks: Array[int], loop: bool) -> void:
	frames.add_animation(anim)
	frames.set_animation_speed(anim, TICKS_PER_SECOND)
	frames.set_animation_loop(anim, loop)
	for column: int in range(ticks.size()):
		frames.add_frame(anim, _cell(sheet, column, row), ticks[column])


static func _cell(sheet: Texture2D, column: int, row: int) -> AtlasTexture:
	var atlas: AtlasTexture = AtlasTexture.new()
	atlas.atlas = sheet
	atlas.region = Rect2(column * FW, row * FH, FW, FH)
	return atlas
