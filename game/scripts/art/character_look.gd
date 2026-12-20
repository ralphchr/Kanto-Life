class_name CharacterLook
extends Resource
## Appearance descriptor for PixelSprites. Keeps CharacterLook.make(6 args) backward-compatible
## while supporting build, posture, face details, 15 hair styles, outfits, and accessories.

@export var skin: Color = Color("c68a5a")
@export var hair: Color = Color("1e1612")
@export var shirt: Color = Color("e04848")
@export var shorts: Color = Color("2f4a7a")
@export_range(0, 14) var hair_style: int = 0
@export var is_adult: bool = false

# Phase 2 extensions (all have sensible defaults)
@export_range(0, 3) var build: int = 0          # 0 average, 1 lean, 2 stocky, 3 heavy-set
@export_range(-3, 3) var height_offset: int = 0
@export_range(0, 2) var posture: int = 0        # 0 upright, 1 slouched, 2 hunched
@export_range(0, 7) var face_style: int = 0     # 0 smile, 1 smirk, 2 tooth_grin, 3 calm, 4 glasses, 5 stubble, 6 mustache, 7 scar_smirk
@export_range(0, 9) var outfit_style: int = 0   # 0 open_polo, 1 jersey, 2 polo, 3 sleeveless, 4 sando, 5 daster, 6 barong, 7 hoodie, 8 uniform, 9 apron
@export_range(0, 3) var bottom_style: int = 0   # 0 shorts, 1 pants, 2 skirt, 3 rolled_shorts
@export_range(0, 3) var shoe_style: int = 0     # 0 sneakers, 1 tsinelas, 2 untied, 3 bare
@export var accessory: StringName = &""
## Christmas dressing on top of the accessory: &"reindeer", &"scarf", &"sampaguita", &"tinsel", &"apron".
@export var festive: StringName = &""
@export_range(0, 4) var idle_quirk: int = 0     # 0 breathe, 1 bounce, 2 arms_crossed, 3 lean_back, 4 kick
## Optional 4x4 cast sprite sheet path (res://characters/sprites/*.png). When set, PixelSprites slices it via CastSheets.
@export var sheet_path: String = ""


static func make(p_skin: Color, p_hair: Color, p_shirt: Color, p_shorts: Color, p_style: int, p_adult: bool = false) -> CharacterLook:
	var look: CharacterLook = CharacterLook.new()
	look.skin = p_skin
	look.hair = p_hair
	look.shirt = p_shirt
	look.shorts = p_shorts
	look.hair_style = p_style
	look.is_adult = p_adult
	return look
