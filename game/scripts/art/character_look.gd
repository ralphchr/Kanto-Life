class_name CharacterLook
extends Resource
## Appearance descriptor for PixelSprites (adapted from Laro, Pogs!).

@export var skin: Color = Color("c68a5a")
@export var hair: Color = Color("1e1612")
@export var shirt: Color = Color("e04848")
@export var shorts: Color = Color("2f4a7a")
@export_range(0, 3) var hair_style: int = 0  # 0 short, 1 long, 2 cap, 3 bald
@export var is_adult: bool = false


static func make(p_skin: Color, p_hair: Color, p_shirt: Color, p_shorts: Color, p_style: int, p_adult: bool = false) -> CharacterLook:
	var look: CharacterLook = CharacterLook.new()
	look.skin = p_skin
	look.hair = p_hair
	look.shirt = p_shirt
	look.shorts = p_shorts
	look.hair_style = p_style
	look.is_adult = p_adult
	return look
