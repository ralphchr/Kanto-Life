class_name KitCursor
extends RefCounted
## Pixel mouse cursor. KitCursor.install() once at startup (arrow + pointing hand); KitCursor.uninstall() restores the OS cursor.


static func install() -> void:
	var arrow: Texture2D = KitArt.texture(KitArt.ARROW, 2)
	var hand: Texture2D = KitArt.texture(KitArt.HAND, 2)
	Input.set_custom_mouse_cursor(arrow, Input.CURSOR_ARROW, Vector2.ZERO)
	Input.set_custom_mouse_cursor(hand, Input.CURSOR_POINTING_HAND, Vector2(10, 0))


static func uninstall() -> void:
	Input.set_custom_mouse_cursor(null, Input.CURSOR_ARROW)
	Input.set_custom_mouse_cursor(null, Input.CURSOR_POINTING_HAND)
