class_name CastSheets
extends RefCounted
## Central registry and SpriteFrames builder for the cast sprite sheets
## (res://characters/sprites/kid_01.png .. kid_14.png, cg_santa.png, and adult_*.png).
## Every sheet is 72x164 px: 4 columns x 4 rows of 18x41 px frames.
## Row order: down (0), left (1), right (2), up (3). Column 1 is the standing idle pose.

const SPRITE_DIR := "res://characters/sprites/"
const FW: int = 18
const FH: int = 41
const WALK_FRAMES: int = 4
const WALK_FPS: float = 8.0
const DIRS: Array[String] = ["down", "left", "right", "up"]

const KID_SHEETS: Array[String] = [
	SPRITE_DIR + "kid_01.png",
	SPRITE_DIR + "kid_02.png",
	SPRITE_DIR + "kid_03.png",
	SPRITE_DIR + "kid_04.png",
	SPRITE_DIR + "kid_05.png",
	SPRITE_DIR + "kid_06.png",
	SPRITE_DIR + "kid_07.png",
	SPRITE_DIR + "kid_08.png",
	SPRITE_DIR + "kid_09.png",
	SPRITE_DIR + "kid_10.png",
	SPRITE_DIR + "kid_11.png",
	SPRITE_DIR + "kid_12.png",
	SPRITE_DIR + "kid_13.png",
	SPRITE_DIR + "kid_14.png",
]
const CG_SHEET: String = SPRITE_DIR + "cg_santa.png"

const ANIM_DIR: String = "res://characters/anim/"
## Who does not walk the plain way ("lakad").
const WALK_STYLES: Dictionary = {
	"kid_01.png": "masaya", "kid_12.png": "masaya",
	"kid_03.png": "tambay", "kid_07.png": "tambay", "kid_13.png": "tambay",
}

## Single mapping from character display name to sprite sheet path.
## CG is the only character with a Santa hat.
const NAME_SHEETS: Dictionary = {
	"CG": CG_SHEET,
	"Alyanna": SPRITE_DIR + "kid_10.png",
	"Zach": SPRITE_DIR + "kid_05.png",
	"Axel": SPRITE_DIR + "kid_01.png",
	"Azi": SPRITE_DIR + "kid_11.png",
	"Bj": SPRITE_DIR + "kid_02.png",
	"Carina": SPRITE_DIR + "kid_13.png",
	"Dave": SPRITE_DIR + "kid_04.png",
	"Evah": SPRITE_DIR + "kid_14.png",
	"Fred": SPRITE_DIR + "kid_06.png",
	"Drei": SPRITE_DIR + "kid_07.png",
	"Josh": SPRITE_DIR + "kid_03.png",
	"Justin": SPRITE_DIR + "kid_08.png",
	"Kevin": SPRITE_DIR + "kid_09.png",
	"Lester": SPRITE_DIR + "kid_12.png",
	"Myca": SPRITE_DIR + "kid_10.png",
	"Neiljan": SPRITE_DIR + "kid_04.png",
	"Ralph": SPRITE_DIR + "kid_01.png",
	"Rover": SPRITE_DIR + "kid_02.png",
	"Ruben": SPRITE_DIR + "kid_07.png",
	"Sefie": SPRITE_DIR + "kid_11.png",
	"Shakira": SPRITE_DIR + "kid_14.png",
	"Shawn": SPRITE_DIR + "kid_05.png",
	"Soami": SPRITE_DIR + "kid_13.png",
	"Vince": SPRITE_DIR + "kid_06.png",
	"Windell": SPRITE_DIR + "kid_09.png",
	"Yesha": SPRITE_DIR + "kid_10.png",
	"Zhea": SPRITE_DIR + "kid_13.png",
}

## Preset IDs in PixelSprites / Hub / Title / Story mapped to cast sheets.
const PRESET_SHEETS: Dictionary = {
	&"cg": CG_SHEET,
	&"player": SPRITE_DIR + "kid_01.png",
	&"buboy": SPRITE_DIR + "kid_05.png",
	&"tisoy": SPRITE_DIR + "kid_04.png",
	&"ineng": SPRITE_DIR + "kid_10.png",
	&"kite_kid": SPRITE_DIR + "kid_07.png",
	&"jogger": SPRITE_DIR + "kid_12.png",
	&"customer_0": SPRITE_DIR + "kid_13.png",
	&"customer_1": SPRITE_DIR + "kid_11.png",
	&"customer_2": SPRITE_DIR + "kid_09.png",
	&"customer_3": SPRITE_DIR + "kid_02.png",
	&"aling_nena": SPRITE_DIR + "adult_aling_nena.png",
	&"mom": SPRITE_DIR + "adult_mom.png",
	&"lola": SPRITE_DIR + "adult_lola.png",
	&"mang_tonyo": SPRITE_DIR + "adult_mang_tonyo.png",
	&"vendor": SPRITE_DIR + "adult_vendor.png",
	&"tambay": SPRITE_DIR + "adult_tambay.png",
	&"tito": SPRITE_DIR + "adult_tito.png",
	&"crowd_0": SPRITE_DIR + "adult_crowd_0.png",
	&"crowd_1": SPRITE_DIR + "adult_crowd_1.png",
	&"crowd_2": SPRITE_DIR + "adult_crowd_2.png",
	&"crowd_3": SPRITE_DIR + "adult_crowd_3.png",
}

static var _image_cache: Dictionary = {}


static func path_for_id(id: StringName) -> String:
	return String(PRESET_SHEETS.get(id, ""))


static func path_for_name(char_name: String) -> String:
	if NAME_SHEETS.has(char_name):
		return String(NAME_SHEETS[char_name])
	var idx: int = posmod(hash(char_name), KID_SHEETS.size())
	return KID_SHEETS[idx]


static func kid_path(index: int) -> String:
	return KID_SHEETS[posmod(index, KID_SHEETS.size())]


## The animation sheet that goes with a 4x4 cast sheet, or "" for the adults, who have none.
static func anim_path(path: String) -> String:
	return ANIM_DIR + path.get_file() if KID_SHEETS.has(path) or path == CG_SHEET else ""


static func walk_style(path: String) -> String:
	return String(WALK_STYLES.get(path.get_file(), "lakad"))


static func sheet_for_name(char_name: String) -> Texture2D:
	return load(path_for_name(char_name)) as Texture2D


static func sheet_for_path(path: String) -> Texture2D:
	return load(path) as Texture2D


static func frames_for_name(char_name: String) -> SpriteFrames:
	return frames_for_path(path_for_name(char_name))


static func frames_for_path(path: String) -> SpriteFrames:
	var tex: Texture2D = load(path) as Texture2D
	return frames_for_sheet(tex)


static func frames_for_sheet(sheet: Texture2D) -> SpriteFrames:
	var frames := SpriteFrames.new()
	if frames.has_animation(&"default"):
		frames.remove_animation(&"default")
	for row: int in range(DIRS.size()):
		var d: String = DIRS[row]
		var walk_name := StringName("walk_" + d)
		frames.add_animation(walk_name)
		frames.set_animation_speed(walk_name, WALK_FPS)
		frames.set_animation_loop(walk_name, true)
		for col: int in range(WALK_FRAMES):
			var at := AtlasTexture.new()
			at.atlas = sheet
			at.region = Rect2(col * FW, row * FH, FW, FH)
			frames.add_frame(walk_name, at)
		var idle_name := StringName("idle_" + d)
		frames.add_animation(idle_name)
		frames.set_animation_loop(idle_name, false)
		var idle := AtlasTexture.new()
		idle.atlas = sheet
		idle.region = Rect2(1 * FW, row * FH, FW, FH)
		frames.add_frame(idle_name, idle)
	return frames


static func frame_image(path: String, direction: String, walking: bool, step: int) -> Image:
	var src: Image = _sheet_image(path)
	if src == null:
		return Image.create(FW, FH, false, Image.FORMAT_RGBA8)
	var row: int = DIRS.find(direction)
	if row < 0:
		row = 0
	var col: int = posmod(step, WALK_FRAMES) if walking else 1
	return src.get_region(Rect2i(col * FW, row * FH, FW, FH))


static func _sheet_image(path: String) -> Image:
	if _image_cache.has(path):
		return _image_cache[path] as Image
	var tex: Texture2D = load(path) as Texture2D
	if tex == null:
		return null
	var img: Image = tex.get_image()
	if img != null:
		img.clear_mipmaps()
		img.convert(Image.FORMAT_RGBA8)
		_image_cache[path] = img
	return img
