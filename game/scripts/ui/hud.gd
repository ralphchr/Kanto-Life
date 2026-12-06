extends Control
## Die-cut sticker HUD overlay at 1280x720: top-left counters, top-right clock,
## bottom-left hotbar, and shared LabelSettings.

signal album_pressed
signal settings_pressed
signal bag_pressed
signal map_pressed

const ASSET_DIR := "res://assets/ui/hud/"
const SUNSET_AT: float = 0.55
const NIGHT_AT: float = 0.85

const INK := Color("2b1d14")
const ALBUM_TOTAL_COL := Color("7a5634")
const DAY_COL := Color("c25e2a")

var _coin_label: Label = null
var _pog_label: Label = null
var _album_label: Label = null
var _clock_label: Label = null
var _day_label: Label = null
var _hour_hand: TextureRect = null
var _minute_hand: TextureRect = null
var _buttons: HudButtons = null
var _interact_prompt: HBoxContainer = null
var _interact_label: Label = null
var _toast: KitToast = null

var _base_ls: LabelSettings = null
var _fade_tween: Tween = null
var _hud_wanted: bool = true
var _last_album_count: int = -1


static func build_base_label_settings() -> LabelSettings:
	var px_base: FontFile = load("res://assets/fonts/PixelifySans.ttf") as FontFile
	var wght_tag: int = TextServerManager.get_primary_interface().name_to_tag("wght")
	var px_bold: FontVariation = FontVariation.new()
	px_bold.base_font = px_base
	px_bold.variation_opentype = {wght_tag: 700}

	var ls: LabelSettings = LabelSettings.new()
	ls.font = px_bold
	ls.font_size = 36
	ls.font_color = INK
	ls.outline_size = 8
	ls.outline_color = Color.WHITE
	ls.shadow_size = 1
	ls.shadow_color = Color(INK.r, INK.g, INK.b, 0.45)
	ls.shadow_offset = Vector2(0.0, 4.0)
	return ls


func get_label_settings(font_size: int, color: Color = INK) -> LabelSettings:
	if _base_ls == null:
		_base_ls = build_base_label_settings()
	var ls: LabelSettings = _base_ls.duplicate() as LabelSettings
	ls.font_size = font_size
	ls.font_color = color
	return ls


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	KantoTheme.apply(self)
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_base_ls = build_base_label_settings()

	_build_top_left()
	_build_top_right()
	_build_hotbar()
	_build_interact_prompt()

	_toast = KitToast.new()
	_toast.sfx.connect(func(id: StringName) -> void: SoundBank.play_sfx(id, self))
	get_parent().add_child.call_deferred(_toast)
	_toast.set_deferred("offset_top", 84.0)

	UiSettings.load_and_apply()


func _build_top_left() -> void:
	var coin_row: HBoxContainer = _make_counter_row(Vector2(20.0, 18.0), -4.0, "hud_icon_coin.png")
	_coin_label = _make_sticker_label("50", 36, INK)
	coin_row.add_child(_coin_label)

	var pog_row: HBoxContainer = _make_counter_row(Vector2(150.0, 18.0), 3.0, "hud_icon_pogs.png")
	_pog_label = _make_sticker_label("10", 36, INK)
	pog_row.add_child(_pog_label)

	var album_row: HBoxContainer = _make_counter_row(Vector2(278.0, 20.0), -2.0, "hud_icon_album.png")
	var num_box: HBoxContainer = HBoxContainer.new()
	num_box.add_theme_constant_override("separation", 1)
	num_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	num_box.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_album_label = _make_sticker_label("0", 36, INK)
	var total_lbl: Label = _make_sticker_label("/30", 22, ALBUM_TOTAL_COL)
	total_lbl.size_flags_vertical = Control.SIZE_SHRINK_END
	num_box.add_child(_album_label)
	num_box.add_child(total_lbl)
	album_row.add_child(num_box)


func _make_counter_row(pos: Vector2, tilt_deg: float, icon_name: String) -> HBoxContainer:
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	row.position = pos
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	row.rotation_degrees = tilt_deg
	row.resized.connect(func() -> void:
		row.pivot_offset = row.size * 0.5)

	var icon: TextureRect = TextureRect.new()
	icon.texture = load(ASSET_DIR + icon_name) as Texture2D
	icon.stretch_mode = TextureRect.STRETCH_KEEP
	icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(icon)
	add_child(row)
	row.set_deferred("pivot_offset", row.size * 0.5)
	return row


func _build_top_right() -> void:
	var time_box: VBoxContainer = VBoxContainer.new()
	time_box.add_theme_constant_override("separation", -2)
	time_box.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	time_box.anchor_left = 1.0
	time_box.anchor_right = 1.0
	time_box.offset_left = -360.0
	time_box.offset_top = 30.0
	time_box.offset_right = -142.0
	time_box.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	time_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	time_box.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	time_box.rotation_degrees = 3.0
	time_box.resized.connect(func() -> void:
		time_box.pivot_offset = time_box.size * 0.5)

	_clock_label = _make_sticker_label("3:00 PM", 34, INK)
	_clock_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	time_box.add_child(_clock_label)

	_day_label = _make_sticker_label("DAY 1 · Afternoon", 17, DAY_COL)
	_day_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	time_box.add_child(_day_label)
	add_child(time_box)
	time_box.set_deferred("pivot_offset", time_box.size * 0.5)

	var face_tex: Texture2D = load(ASSET_DIR + "clock_face.png") as Texture2D
	var face: TextureRect = TextureRect.new()
	face.texture = face_tex
	face.stretch_mode = TextureRect.STRETCH_KEEP
	face.anchor_left = 1.0
	face.anchor_right = 1.0
	face.offset_left = -22.0 - 104.0
	face.offset_top = 14.0
	face.offset_right = -22.0
	face.offset_bottom = 14.0 + 108.0
	face.size = Vector2(104.0, 108.0)
	face.pivot_offset = Vector2(52.0, 54.0)
	face.rotation_degrees = -4.0
	face.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	face.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(face)

	var dial_center := Vector2(52.0, 52.0)

	var hour_tex: Texture2D = load(ASSET_DIR + "clock_hand_hour.png") as Texture2D
	_hour_hand = TextureRect.new()
	_hour_hand.texture = hour_tex
	_hour_hand.stretch_mode = TextureRect.STRETCH_KEEP
	var hsz: Vector2 = hour_tex.get_size() if hour_tex != null else Vector2(6.0, 48.0)
	_hour_hand.size = hsz
	_hour_hand.position = dial_center - hsz * 0.5
	_hour_hand.pivot_offset = hsz * 0.5
	_hour_hand.mouse_filter = Control.MOUSE_FILTER_IGNORE
	face.add_child(_hour_hand)

	var min_tex: Texture2D = load(ASSET_DIR + "clock_hand_minute.png") as Texture2D
	_minute_hand = TextureRect.new()
	_minute_hand.texture = min_tex
	_minute_hand.stretch_mode = TextureRect.STRETCH_KEEP
	var msz: Vector2 = min_tex.get_size() if min_tex != null else Vector2(4.0, 68.0)
	_minute_hand.size = msz
	_minute_hand.position = dial_center - msz * 0.5
	_minute_hand.pivot_offset = msz * 0.5
	_minute_hand.mouse_filter = Control.MOUSE_FILTER_IGNORE
	face.add_child(_minute_hand)

	var cap_tex: Texture2D = load(ASSET_DIR + "clock_center.png") as Texture2D
	var cap: TextureRect = TextureRect.new()
	cap.texture = cap_tex
	cap.stretch_mode = TextureRect.STRETCH_KEEP
	var csz: Vector2 = cap_tex.get_size() if cap_tex != null else Vector2(12.0, 12.0)
	cap.size = csz
	cap.position = dial_center - csz * 0.5
	cap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	face.add_child(cap)


func _build_hotbar() -> void:
	_buttons = HudButtons.new()
	_buttons.anchor_top = 1.0
	_buttons.anchor_bottom = 1.0
	_buttons.offset_left = 20.0
	_buttons.offset_bottom = -20.0
	_buttons.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_buttons.album_pressed.connect(func() -> void: album_pressed.emit())
	_buttons.settings_pressed.connect(func() -> void: settings_pressed.emit())
	_buttons.bag_pressed.connect(func() -> void: bag_pressed.emit())
	_buttons.map_pressed.connect(func() -> void: map_pressed.emit())
	add_child(_buttons)


func _build_interact_prompt() -> void:
	_interact_prompt = HBoxContainer.new()
	_interact_prompt.add_theme_constant_override("separation", 6)
	_interact_prompt.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_interact_prompt.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_interact_prompt.rotation_degrees = -2.0
	_interact_prompt.visible = false
	_interact_prompt.resized.connect(func() -> void:
		_interact_prompt.pivot_offset = _interact_prompt.size * 0.5)

	var key_icon: TextureRect = TextureRect.new()
	key_icon.texture = load(ASSET_DIR + "prompt_key_e.png") as Texture2D
	key_icon.stretch_mode = TextureRect.STRETCH_KEEP
	key_icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	key_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_interact_prompt.add_child(key_icon)

	_interact_label = _make_sticker_label("Talk", 20, INK)
	_interact_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_interact_prompt.add_child(_interact_label)
	add_child(_interact_prompt)


func show_interact_prompt(screen_pos: Vector2, label_text: String = "Talk") -> void:
	if _interact_prompt == null:
		return
	if _interact_label != null and _interact_label.text != label_text:
		_interact_label.text = label_text
	_interact_prompt.reset_size()
	var sz: Vector2 = _interact_prompt.get_combined_minimum_size()
	_interact_prompt.size = sz
	_interact_prompt.pivot_offset = sz * 0.5
	_interact_prompt.position = screen_pos - Vector2(sz.x * 0.5, sz.y)
	_interact_prompt.visible = true


func hide_interact_prompt() -> void:
	if _interact_prompt != null:
		_interact_prompt.visible = false


func _make_sticker_label(text: String, font_size: int, color: Color) -> Label:
	var lbl: Label = Label.new()
	lbl.text = text
	lbl.label_settings = get_label_settings(font_size, color)
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return lbl


func set_hud_visible(show_hud: bool, immediate: bool = false) -> void:
	_hud_wanted = show_hud
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	if _buttons != null:
		for id: StringName in [&"album", &"settings", &"bag", &"map"]:
			var b: BaseButton = _buttons.get_button(id)
			if b != null:
				b.disabled = not show_hud
	if _fade_tween != null:
		_fade_tween.kill()
	var target: float = 1.0 if show_hud else 0.0
	if immediate:
		modulate.a = target
		visible = show_hud
		return
	if show_hud:
		visible = true
	_fade_tween = create_tween()
	_fade_tween.tween_property(self, "modulate:a", target, 0.2)
	if not show_hud:
		_fade_tween.tween_callback(func() -> void:
			if not _hud_wanted:
				visible = false)


func clear_album_badge() -> void:
	if _buttons != null:
		_buttons.set_album_badge(false)


func get_hud_buttons() -> HudButtons:
	return _buttons


func show_toast(text: String, icon_name: String = "", tone: StringName = &"normal") -> void:
	if _toast != null:
		_toast.push(text, icon_name, 2.4, tone)


func update_summary(s: Dictionary) -> void:
	var night: bool = bool(s.get("is_night", false))
	var t: float = clampf(float(s.get("time_of_day", 0.0)), 0.0, 1.0)
	var phase: String = "Night" if night else ("Sunset" if t >= SUNSET_AT else "Afternoon")
	var minutes: int = 15 * 60 + int(t * 360.0)
	var h24: int = minutes / 60
	var minute: int = minutes % 60
	var h12: int = (h24 - 1) % 12 + 1
	if _hour_hand != null:
		_hour_hand.rotation_degrees = (h24 % 12 + minute / 60.0) * 30.0
	if _minute_hand != null:
		_minute_hand.rotation_degrees = minute * 6.0
	if _clock_label != null:
		_clock_label.text = "%d:%02d %s" % [h12, minute, "PM" if h24 >= 12 else "AM"]
	if _day_label != null:
		_day_label.text = "DAY %d · %s" % [int(s.get("day", 1)), phase]

	if _coin_label != null:
		_coin_label.text = str(int(s.get("pesos", 0)))
	if _pog_label != null:
		_pog_label.text = str(int(s.get("bag_count", 0)))

	var album_n: int = int(s.get("album_count", 0))
	if _album_label != null:
		_album_label.text = str(album_n)
	if _last_album_count >= 0 and album_n > _last_album_count:
		show_toast("New pog in the album! %d/30" % album_n, "star", &"good")
		if _buttons != null:
			_buttons.set_album_badge(true)
	_last_album_count = album_n
