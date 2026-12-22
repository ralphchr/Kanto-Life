extends Control
## Die-cut sticker HUD overlay at 1920x1080: top-left counters, top-right clock,
## bottom-left hotbar, and shared LabelSettings.

signal album_pressed
signal settings_pressed
signal bag_pressed
signal map_pressed

const ASSET_DIR := "res://ui/kanto_ui_1080p/hud/"
const SUNSET_AT: float = 0.55
const NIGHT_AT: float = 0.85

const INK := Color("2b1d14")
const ALBUM_TOTAL_COL := Color("7a5634")
const DAY_COL := Color("2b1d14")
const OUTLINE_PX: int = 12

var _coin_label: Label = null
var _pog_label: Label = null
var _album_label: Label = null
var _clock_label: Label = null
var _day_label: Label = null
var _hour_hand: TextureRect = null
var _hour_angle: float = -1.0  # where the hands are heading, in degrees (-1 until the first summary)
var _minute_angle: float = -1.0
var _minute_hand: TextureRect = null
var _buttons: HudButtons = null
var _interact_prompt: HBoxContainer = null
var _interact_label: Label = null
var _toast: KitToast = null
var _xmas: XmasFrame = null

var _base_ls: LabelSettings = null
var _fade_tween: Tween = null
var _hud_wanted: bool = true
var _last_album_count: int = -1
var _last_pesos: int = -1
var _last_pogs: int = -1


static func build_base_label_settings() -> LabelSettings:
	var ls: LabelSettings = LabelSettings.new()
	ls.font = KantoTheme.font_ui()
	ls.font_size = 54
	ls.font_color = INK
	ls.outline_size = OUTLINE_PX
	ls.outline_color = Color.WHITE
	ls.shadow_size = OUTLINE_PX
	ls.shadow_color = Color(0.169, 0.114, 0.078, 0.45)
	ls.shadow_offset = Vector2(0.0, 6.0)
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
	_base_ls = build_base_label_settings()

	_build_top_left()
	_build_top_right()
	_build_hotbar()
	_build_interact_prompt()
	_xmas = XmasFrame.attach_hud(self, Vector2(1465.0, 72.0))

	_toast = KitToast.new()
	_toast.sfx.connect(func(id: StringName) -> void: SoundBank.play_sfx(id, self))
	get_parent().add_child.call_deferred(_toast)
	_toast.set_deferred("offset_top", 170.0)  # below the clock face and date, which end at 183

	UiSettings.load_and_apply()


## One row, so a long peso count pushes the next counter along instead of running under its icon.
func _build_top_left() -> void:
	var counters := HBoxContainer.new()
	counters.position = Vector2(30.0, 27.0)
	counters.add_theme_constant_override("separation", 24)
	counters.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(counters)
	var coin_row: HBoxContainer = _make_counter_row(counters, 171.0, "hud_icon_coin.png")
	_coin_label = _make_sticker_label("50", 54, INK)
	coin_row.add_child(_coin_label)

	var pog_row: HBoxContainer = _make_counter_row(counters, 168.0, "hud_icon_pogs.png")
	_pog_label = _make_sticker_label("10", 54, INK)
	pog_row.add_child(_pog_label)

	var album_row: HBoxContainer = _make_counter_row(counters, 0.0, "hud_icon_album.png")
	var num_box: HBoxContainer = HBoxContainer.new()
	num_box.add_theme_constant_override("separation", 0)
	num_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	num_box.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_album_label = _make_sticker_label("0", 54, INK)
	var total_lbl: Label = _make_sticker_label("/30", 33, ALBUM_TOTAL_COL)
	total_lbl.size_flags_vertical = Control.SIZE_SHRINK_END
	num_box.add_child(_album_label)
	num_box.add_child(total_lbl)
	album_row.add_child(num_box)


func _make_counter_row(parent: Control, min_width: float, icon_name: String) -> HBoxContainer:
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 9)
	row.custom_minimum_size.x = min_width
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE

	var icon: TextureRect = TextureRect.new()
	icon.texture = load(ASSET_DIR + icon_name) as Texture2D
	icon.stretch_mode = TextureRect.STRETCH_KEEP
	icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(icon)
	parent.add_child(row)
	return row


func _build_top_right() -> void:
	var time_box: VBoxContainer = VBoxContainer.new()
	time_box.add_theme_constant_override("separation", -2)
	time_box.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	time_box.anchor_left = 1.0
	time_box.anchor_right = 1.0
	time_box.offset_left = -560.0
	time_box.offset_top = 45.0
	time_box.offset_right = -213.0
	time_box.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	time_box.mouse_filter = Control.MOUSE_FILTER_IGNORE

	_clock_label = _make_sticker_label("3:00 PM", 51, INK)
	_clock_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	time_box.add_child(_clock_label)

	_day_label = _make_sticker_label("DAY 1 · Afternoon", 30, DAY_COL)
	_day_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	time_box.add_child(_day_label)
	add_child(time_box)

	var face_tex: Texture2D = load(ASSET_DIR + "clock_face.png") as Texture2D
	var face: TextureRect = TextureRect.new()
	face.texture = face_tex
	face.stretch_mode = TextureRect.STRETCH_KEEP
	face.anchor_left = 1.0
	face.anchor_right = 1.0
	face.offset_left = -33.0 - 156.0
	face.offset_top = 21.0
	face.offset_right = -33.0
	face.offset_bottom = 21.0 + 162.0
	face.size = Vector2(156.0, 162.0)
	face.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(face)

	var dial_center := Vector2(78.0, 78.0)

	var hour_tex: Texture2D = load(ASSET_DIR + "clock_hand_hour.png") as Texture2D
	_hour_hand = TextureRect.new()
	_hour_hand.texture = hour_tex
	_hour_hand.stretch_mode = TextureRect.STRETCH_KEEP
	var hsz: Vector2 = hour_tex.get_size() if hour_tex != null else Vector2(9.0, 72.0)
	_hour_hand.size = hsz
	_hour_hand.position = dial_center - hsz * 0.5
	_hour_hand.pivot_offset = hsz * 0.5
	_hour_hand.mouse_filter = Control.MOUSE_FILTER_IGNORE
	face.add_child(_hour_hand)

	var min_tex: Texture2D = load(ASSET_DIR + "clock_hand_minute.png") as Texture2D
	_minute_hand = TextureRect.new()
	_minute_hand.texture = min_tex
	_minute_hand.stretch_mode = TextureRect.STRETCH_KEEP
	var msz: Vector2 = min_tex.get_size() if min_tex != null else Vector2(6.0, 102.0)
	_minute_hand.size = msz
	_minute_hand.position = dial_center - msz * 0.5
	_minute_hand.pivot_offset = msz * 0.5
	_minute_hand.mouse_filter = Control.MOUSE_FILTER_IGNORE
	face.add_child(_minute_hand)

	var cap_tex: Texture2D = load(ASSET_DIR + "clock_center.png") as Texture2D
	var cap: TextureRect = TextureRect.new()
	cap.texture = cap_tex
	cap.stretch_mode = TextureRect.STRETCH_KEEP
	var csz: Vector2 = cap_tex.get_size() if cap_tex != null else Vector2(18.0, 18.0)
	cap.size = csz
	cap.position = dial_center - csz * 0.5
	cap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	face.add_child(cap)


func _build_hotbar() -> void:
	_buttons = HudButtons.new()
	_buttons.anchor_top = 1.0
	_buttons.anchor_bottom = 1.0
	_buttons.offset_left = 30.0
	_buttons.offset_bottom = -30.0
	_buttons.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_buttons.album_pressed.connect(func() -> void: album_pressed.emit())
	_buttons.settings_pressed.connect(func() -> void: settings_pressed.emit())
	_buttons.bag_pressed.connect(func() -> void: bag_pressed.emit())
	_buttons.map_pressed.connect(func() -> void: map_pressed.emit())
	add_child(_buttons)


func _build_interact_prompt() -> void:
	_interact_prompt = HBoxContainer.new()
	_interact_prompt.add_theme_constant_override("separation", 9)
	_interact_prompt.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_interact_prompt.visible = false

	var key_icon: TextureRect = TextureRect.new()
	key_icon.texture = load(ASSET_DIR + "prompt_key_e.png") as Texture2D
	key_icon.stretch_mode = TextureRect.STRETCH_KEEP
	key_icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	key_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_interact_prompt.add_child(key_icon)

	_interact_label = _make_sticker_label("Talk", 30, INK)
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
	if _toast != null:  # it sits above every overlay, so queued toasts wait until the street is back
		_toast.visible = show_hud
		_toast.process_mode = Node.PROCESS_MODE_ALWAYS if show_hud else Node.PROCESS_MODE_DISABLED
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


func show_clock_toast(text: String) -> void:
	if _base_ls == null:
		return
	var lbl := Label.new()
	lbl.text = text
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	var ls: LabelSettings = _base_ls.duplicate() as LabelSettings
	ls.font_size = 30
	ls.font_color = DAY_COL
	lbl.label_settings = ls
	lbl.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	lbl.offset_left = -360.0
	lbl.offset_right = -213.0
	lbl.offset_top = 148.0
	lbl.offset_bottom = 188.0
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lbl.modulate.a = 0.0
	add_child(lbl)
	var tw: Tween = create_tween()
	tw.tween_property(lbl, "modulate:a", 1.0, 0.16)
	if PanelAnim.reduced_motion():
		lbl.offset_top = 136.0
	else:
		tw.parallel().tween_property(lbl, "offset_top", 136.0, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_interval(1.6)
	tw.tween_property(lbl, "modulate:a", 0.0, 0.25)
	tw.tween_callback(lbl.queue_free)


## The hands glide to the new time and only ever turn forward, so 12 o'clock and midnight do not jump.
func _process(delta: float) -> void:
	if _hour_angle < 0.0:
		return
	var step: float = 1.0 - exp(-14.0 * delta)
	_turn_hand(_hour_hand, _hour_angle, step)
	_turn_hand(_minute_hand, _minute_angle, step)


func _turn_hand(hand: TextureRect, target: float, step: float) -> void:
	var ahead: float = fposmod(target - hand.rotation_degrees, 360.0)
	if ahead > 0.0:
		hand.rotation_degrees = target if ahead < 0.2 or ahead > 359.0 else fposmod(hand.rotation_degrees + ahead * step, 360.0)


func update_summary(s: Dictionary) -> void:
	var night: bool = bool(s.get("is_night", false))
	var t: float = clampf(float(s.get("time_of_day", 0.0)), 0.0, 1.0)
	var minutes: int = int(s.get("minute_of_day", 540))
	@warning_ignore("integer_division")
	var h24: int = minutes / 60
	var minute: int = minutes % 60
	var h12: int = (h24 - 1) % 12 + 1
	var phase: String = "Night" if night else ("Sunset" if minutes >= 17 * 60 + 30 else ("Morning" if h24 < 12 else "Afternoon"))
	var first: bool = _hour_angle < 0.0
	_hour_angle = (h24 % 12 + minute / 60.0) * 30.0
	_minute_angle = minute * 6.0
	if first or PanelAnim.reduced_motion():
		_hour_hand.rotation_degrees = _hour_angle
		_minute_hand.rotation_degrees = _minute_angle
	if _clock_label != null:
		_clock_label.text = "%d:%02d %s" % [h12, minute, "PM" if h24 >= 12 else "AM"]
	if _day_label != null:
		_day_label.text = "DAY %d · %s · %s" % [int(s.get("day", 1)), str(s.get("date", "Dec 18")), phase]
	if _xmas != null:
		_xmas.night = 1.0 if night else (0.6 if minutes >= 17 * 60 + 30 else 0.0)

	var pesos_n: int = int(s.get("pesos", 0))
	if _coin_label != null:
		if _last_pesos < 0:
			_coin_label.text = str(pesos_n)
		elif pesos_n != _last_pesos:
			PanelAnim.count_up(_coin_label, _coin_label.text.to_int(), pesos_n)  # from what is on screen, even mid-count
	_last_pesos = pesos_n

	var pogs_n: int = int(s.get("bag_count", 0))
	if _pog_label != null:
		if _last_pogs < 0:
			_pog_label.text = str(pogs_n)
		elif pogs_n != _last_pogs:
			PanelAnim.count_up(_pog_label, _pog_label.text.to_int(), pogs_n)
	_last_pogs = pogs_n

	var album_n: int = int(s.get("album_count", 0))
	if _album_label != null:
		_album_label.text = str(album_n)
	if _last_album_count >= 0 and album_n > _last_album_count:
		show_toast("New pog in the album! %d/30" % album_n, "star", &"good")
		if _buttons != null:
			_buttons.set_album_badge(true)
	_last_album_count = album_n
