class_name HudButtons
extends HBoxContainer
## Bottom-left row of four square pixel icon buttons: Album (J), Settings, Bag (I), Map (M).

signal album_pressed
signal settings_pressed
signal bag_pressed
signal map_pressed

const BTN_SIZE: int = 52
const GAP: int = 8

const GEAR_BMP: Array[String] = [
	"...kkkk...",
	".k.kcck.k.",
	"kcckcckcck",
	".kcccccck.",
	"kkcckkcckk",
	"kkcckkcckk",
	".kcccccck.",
	"kcckcckcck",
	".k.kcck.k.",
	"...kkkk...",
]

const MAP_BMP: Array[String] = [
	".kkkkkkkk.",
	"kcccssssek",
	"kccseeeeek",
	"kccsegggek",
	"kcceegrgek",
	"kceeegeeek",
	"keesssssek",
	"kessssseek",
	"keeeeeeee.",
	".kkkkkkkk.",
]

var _buttons: Dictionary = {}
var _album_dot: Control = null
var _tooltip: KitTooltip = null


class _HudIconBtn extends Button:
	var badge_text: String = ""
	var dot_visible: bool = false
	var _face_tex: Texture2D
	var _hovered: bool = false
	var _pressed_state: bool = false
	var _dot: Control = null
	var _badge: Label = null

	func _init(tex: Texture2D, p_badge: String) -> void:
		_face_tex = tex
		badge_text = p_badge
		custom_minimum_size = Vector2(BTN_SIZE, BTN_SIZE)
		focus_mode = Control.FOCUS_ALL
		mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		flat = true
		var empty: StyleBoxEmpty = StyleBoxEmpty.new()
		add_theme_stylebox_override("normal", empty)
		add_theme_stylebox_override("hover", empty)
		add_theme_stylebox_override("pressed", empty)
		add_theme_stylebox_override("focus", empty)
		add_theme_stylebox_override("disabled", empty)

	func _ready() -> void:
		mouse_entered.connect(func() -> void:
			_hovered = true
			queue_redraw())
		mouse_exited.connect(func() -> void:
			_hovered = false
			_pressed_state = false
			queue_redraw())
		button_down.connect(func() -> void:
			_pressed_state = true
			queue_redraw())
		button_up.connect(func() -> void:
			_pressed_state = false
			queue_redraw())
		focus_entered.connect(queue_redraw)
		focus_exited.connect(queue_redraw)

		if badge_text != "":
			_badge = Label.new()
			_badge.text = badge_text
			_badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
			_badge.add_theme_font_override("font", KantoTheme.font_read_bold())
			_badge.add_theme_font_size_override("font_size", 18)
			_badge.add_theme_color_override("font_color", KantoTheme.CREAM)
			_badge.add_theme_color_override("font_outline_color", KantoTheme.INK)
			_badge.add_theme_constant_override("outline_size", 2)
			_badge.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
			_badge.offset_left = -14
			_badge.offset_top = -18
			_badge.offset_right = -4
			_badge.offset_bottom = -2
			_badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
			add_child(_badge)

	func set_dot(on: bool) -> void:
		dot_visible = on
		queue_redraw()

	func _draw() -> void:
		var y_off: float = 2.0 if _pressed_state else (-2.0 if _hovered else 0.0)
		var r: Rect2 = Rect2(Vector2(0.0, y_off), size)
		# Drop shadow under button
		draw_rect(Rect2(Vector2(2.0, 4.0 + maxf(y_off, 0.0)), size - Vector2(2.0, 2.0)), Color(0.08, 0.04, 0.02, 0.65))
		# Outer ink border
		draw_rect(r, KantoTheme.INK)
		# Button face (orange-brown pixel style)
		var face: Rect2 = r.grow(-2.0)
		var fill: Color = Color("f0a058") if _hovered else Color("df8542")
		if _pressed_state:
			fill = Color("c56e30")
		draw_rect(face, fill)
		# Top bevel & bottom shade
		draw_rect(Rect2(face.position, Vector2(face.size.x, 3.0)), fill.lightened(0.28))
		draw_rect(Rect2(face.position.x, face.end.y - 3.0, face.size.x, 3.0), Color("8a4d24"))
		# Gold focus ring
		if has_focus():
			draw_rect(r.grow(1.0), KantoTheme.GOLD, false, 2.0)
		# Centered pixel icon
		if _face_tex != null:
			var isz: Vector2 = _face_tex.get_size()
			var ipos: Vector2 = ((size - isz) * 0.5).round() + Vector2(0.0, y_off - 1.0)
			draw_texture(_face_tex, ipos)
		# New-pog red notification dot
		if dot_visible:
			var dc: Vector2 = Vector2(size.x - 8.0, 8.0 + y_off)
			draw_rect(Rect2(dc - Vector2(5.0, 5.0), Vector2(10.0, 10.0)), KantoTheme.INK)
			draw_rect(Rect2(dc - Vector2(3.0, 3.0), Vector2(6.0, 6.0)), KantoTheme.BAD)


func _init() -> void:
	add_theme_constant_override("separation", GAP)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _ready() -> void:
	_tooltip = KitTooltip.new()
	get_parent().add_child.call_deferred(_tooltip)

	_add_btn(&"album", PixelIcons.icon("album", 2), "J", "Album [J]", "View collected pogs", func() -> void:
		set_album_badge(false)
		album_pressed.emit())
	_add_btn(&"settings", PixelIcons.icon("settings", 2), "", "Settings", "Audio and controls", func() -> void:
		settings_pressed.emit())
	_add_btn(&"bag", PixelIcons.icon("bag", 2), "I", "Bag [I]", "Pesos and pogs on hand", func() -> void:
		bag_pressed.emit())
	_add_btn(&"map", PixelIcons.icon("map", 2), "M", "Map [M]", "Neighborhood street map", func() -> void:
		map_pressed.emit())


func set_album_badge(on: bool) -> void:
	var btn: _HudIconBtn = _buttons.get(&"album") as _HudIconBtn
	if btn != null:
		btn.set_dot(on)


func get_button(id: StringName) -> Button:
	return _buttons.get(id) as Button


func _add_btn(id: StringName, tex: Texture2D, badge: String, tip_title: String, tip_body: String, on_press: Callable) -> void:
	var btn: _HudIconBtn = _HudIconBtn.new(tex, badge)
	btn.name = String(id).capitalize() + "Btn"
	btn.mouse_entered.connect(func() -> void:
		SoundBank.play_sfx(&"ui_hover", self))
	btn.pressed.connect(func() -> void:
		SoundBank.play_sfx(&"ui_click", self)
		on_press.call())
	_attach_above_tooltip(btn, tip_title, tip_body)
	add_child(btn)
	_buttons[id] = btn


func _attach_above_tooltip(target: Control, title: String, body: String) -> void:
	var token: Array[int] = [0]
	var place: Callable = func() -> void:
		token[0] += 1
		var mine: int = token[0]
		await target.get_tree().create_timer(KitTooltip.DELAY, true).timeout
		if mine == token[0] and is_instance_valid(target) and _tooltip != null and (target.is_hovered() or target.has_focus()):
			var pos: Vector2 = target.get_global_rect().position + Vector2(0.0, -64.0)
			_tooltip.show_tip(title, body, pos)
	var away: Callable = func() -> void:
		token[0] += 1
		if _tooltip != null:
			_tooltip.hide_tip()
	target.mouse_entered.connect(place)
	target.focus_entered.connect(place)
	target.mouse_exited.connect(away)
	target.focus_exited.connect(away)


static func _bitmap_tex(rows: Array[String], scale_px: int) -> Texture2D:
	var h: int = rows.size()
	var w: int = rows[0].length() if h > 0 else 0
	var img: Image = Image.create_empty(w * scale_px, h * scale_px, false, Image.FORMAT_RGBA8)
	for y: int in range(h):
		var row: String = rows[y]
		for x: int in range(w):
			var ch: String = row[x]
			if PixelIcons.PALETTE.has(ch):
				var c: Color = PixelIcons.PALETTE[ch]
				for dy: int in range(scale_px):
					for dx: int in range(scale_px):
						img.set_pixel(x * scale_px + dx, y * scale_px + dy, c)
	return ImageTexture.create_from_image(img)
