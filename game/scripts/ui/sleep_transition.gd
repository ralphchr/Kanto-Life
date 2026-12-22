class_name SleepTransition
extends Control
## Screen shown after the player sleeps (1920x1080): night turns to morning and
## yesterday's page comes off the wall calendar.
##
##   var s := SleepTransition.open(host)     # on its own layer, above the HUD
##   await s.covered                         # screen is black: change the day, clock and world here
##   s.show_day(game_state)                  # before the next await: the pages are built from it
##   await s.finished                        # screen is black again: give control back
##
## The first key or click jumps to the new page. The next one closes the screen.

signal covered            ## The screen is fully black, before the bedroom shows.
signal night_started      ## Sound: crickets.
signal rooster_crowed     ## Sound: rooster.
signal page_torn          ## Sound: paper rip.
signal finished           ## The screen is black again, just before it fades out and removes itself.

@export var day := 2
@export_multiline var message := ""
## Line on the page that gets torn off. Usually empty.
@export_multiline var old_message := ""
## Seconds the new page stays up before the screen closes by itself.
@export var hold_time := 1.2
@export var asset_dir := "res://ui/sleep_transition/assets/"
## Pixelify Kanto Bold with a clearer "2". The normal one looks like an 8 on a calendar.
@export var font_path := "res://ui/sleep_transition/assets/calendar_Bold.ttf"

const FPS := 25.0
const PX := 5                                  # one art pixel = 5 screen pixels
const ROOM_SIZE := Vector2(384, 216)
const ROOM_COLS := 8
## Which cell of room.png shows on each frame. The last one stays.
const ROOM := [0, 0, 0, 0, 1, 2, 3, 3, 4, 5, 6, 6, 7, 8, 8, 9, 10, 10, 11, 12, 13, 13, 14, 15, 16, 17, 17, 18,
	19, 20, 20, 21, 21, 21, 22, 23, 24, 25, 26, 27, 28, 27, 29, 29, 29, 29, 29, 29, 29, 29, 29, 29, 30]
## Room light on each frame, 0 = night, 14 = day. The last one stays.
const LIGHT := [0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1, 1, 1, 2, 2, 3, 4, 5, 5, 6, 7, 8, 9, 9, 10, 11, 12, 12, 13, 13, 13, 14]
const CROW_FRAME := 38
const TEAR_FRAME := 40
const ROLL_FRAMES := 7
const FALL_FRAMES := 13
const SHOWN_FRAME := 60                        # the torn page has landed
const FADE := 0.2

const PAGE_POS := Vector2(1155, 235)
const PAGE_SIZE := Vector2(480, 530)
const STORE_POS := Vector2(1230, 70)
const FALL_POS := Vector2(1115, 220)
const FALL_CELL := Vector2(112, 138)

var _font: FontFile
var _room := AtlasTexture.new()
var _fall := AtlasTexture.new()
var _content: Control
var _calendar: Control
var _old_clip: Control
var _roll: Control
var _fall_rect: TextureRect
var _black: ColorRect
var _time := 0.0
var _frame := -1
var _playing := false
var _closing := false


static func open(host: Node) -> SleepTransition:
	var layer := CanvasLayer.new()
	layer.layer = 110  # over the HUD and the fade transitions
	host.add_child(layer)
	var screen := SleepTransition.new()
	screen.tree_exited.connect(layer.queue_free)
	screen.night_started.connect(screen._play_crickets)
	screen.page_torn.connect(func() -> void: SoundBank.play_sfx(&"ui_page", screen))
	layer.add_child(screen)
	return screen


## The page shows the new day; the line under it counts down to Pasko.
func show_day(game_state: Object) -> void:
	day = int(game_state.call("get_day"))
	var left: int = int(game_state.call("get_days_to_pasko"))
	if left >= 4:
		message = "Pasko is almost here!"
	elif left >= 2:
		message = "%d days to go!" % left
	else:
		message = "Pasko is tomorrow!" if left == 1 else "Maligayang Pasko!"


func _play_crickets() -> void:
	var crickets: AudioStreamPlayer = SoundBank.play_sfx(&"amb_night", self)
	if crickets == null:
		return
	var fade := create_tween()
	fade.tween_property(crickets, "volume_db", -60.0, 1.4).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	fade.tween_callback(crickets.queue_free)


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS     # keeps running if the game is paused behind it
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_font = load(font_path).duplicate()
	_font.antialiasing = TextServer.FONT_ANTIALIASING_NONE
	_black = _block(self, Vector2.ZERO, Vector2(1920, 1080), Color.BLACK)
	_black.set_anchors_preset(Control.PRESET_FULL_RECT)
	_black.modulate.a = 0.0
	await _fade_black(1.0)
	covered.emit()  # the caller changes the day here
	_build()
	move_child(_black, -1)
	_playing = true
	if PanelAnim.reduced_motion():  # straight to the new page: no dawn, no falling page
		_time = SHOWN_FRAME / FPS
	_show_frame(int(_time * FPS))
	night_started.emit()
	_fade_black(0.0)


func _process(delta: float) -> void:
	if not _playing:
		return
	_time += delta
	_show_frame(int(_time * FPS))
	if _time >= SHOWN_FRAME / FPS + hold_time:
		_close()


func _input(event: InputEvent) -> void:
	if not (event is InputEventKey or event is InputEventMouseButton or event is InputEventJoypadButton):
		return
	get_viewport().set_input_as_handled()       # nothing behind this screen reacts
	if not _playing or _closing or not event.is_pressed() or event.is_echo():
		return
	if _frame < SHOWN_FRAME:
		_time = SHOWN_FRAME / FPS
	else:
		_close()


func _close() -> void:
	if _closing:
		return
	_closing = true
	_playing = false
	await _fade_black(1.0)
	_content.hide()
	finished.emit()
	await _fade_black(0.0)
	queue_free()


func _fade_black(alpha: float) -> void:
	var tw := create_tween()
	tw.tween_property(_black, "modulate:a", alpha, FADE)
	await tw.finished


func _show_frame(f: int) -> void:
	if f == _frame:
		return
	if _frame < CROW_FRAME and f >= CROW_FRAME and f < SHOWN_FRAME:
		rooster_crowed.emit()
	if _frame < TEAR_FRAME and f >= TEAR_FRAME and f < SHOWN_FRAME:
		page_torn.emit()
	_frame = f

	var cell: int = ROOM[mini(f, ROOM.size() - 1)]
	_room.region = Rect2(Vector2(cell % ROOM_COLS, cell / ROOM_COLS) * ROOM_SIZE, ROOM_SIZE)
	_calendar.modulate = _paper_light(LIGHT[mini(f, LIGHT.size() - 1)] / 14.0)

	var u := f - TEAR_FRAME
	_old_clip.visible = u < ROLL_FRAMES
	_roll.visible = u >= 0 and u < ROLL_FRAMES
	_fall_rect.visible = u >= ROLL_FRAMES
	if u < 0:
		_old_clip.size.y = PAGE_SIZE.y
	elif u < ROLL_FRAMES:                       # the old page rolls up from the bottom
		var h := roundf(PAGE_SIZE.y * (1.0 - pow((u + 1.0) / ROLL_FRAMES, 1.6)) / PX) * PX
		_old_clip.size.y = h
		_layout_roll(h, (3 + u) * PX)
	else:                                       # then drifts down onto the bed
		_fall.region = Rect2(Vector2(mini(u - ROLL_FRAMES, FALL_FRAMES) * FALL_CELL.x, 0), FALL_CELL)


## Colour of moonlight, dawn and daylight on the calendar. t: 0 night, 0.5 dawn, 1 day.
func _paper_light(t: float) -> Color:
	var night := Color(0.56, 0.64, 0.86)
	var dawn := Color(1.0, 0.86, 0.82)
	return night.lerp(dawn, t * 2.0) if t < 0.5 else dawn.lerp(Color.WHITE, t * 2.0 - 1.0)


func _build() -> void:
	_content = _group(self, Vector2.ZERO, Vector2(1920, 1080))
	_room.atlas = load(asset_dir + "room.png")
	_picture(_content, _room, Vector2.ZERO, ROOM_SIZE * PX)

	_calendar = _group(_content, Vector2.ZERO, Vector2(1920, 1080))
	var store: Texture2D = load(asset_dir + "store_name.png")
	_picture(_calendar, store, STORE_POS, store.get_size())
	_page(_group(_calendar, PAGE_POS, PAGE_SIZE), day, message)
	_old_clip = _group(_calendar, PAGE_POS, PAGE_SIZE)
	_old_clip.clip_contents = true
	_page(_old_clip, day - 1, old_message)
	_roll = _group(_calendar, PAGE_POS, PAGE_SIZE)
	for c: String in ["#cfc3aa", "#fffaf0", "#e6dac0", "#c9a46a"]:
		_block(_roll, Vector2.ZERO, Vector2.ZERO, Color(c))

	_fall.atlas = load(asset_dir + "page_fall.png")
	_fall_rect = _picture(_content, _fall, FALL_POS, FALL_CELL * PX)


func _layout_roll(y: float, r: float) -> void:
	var shade := floorf(r * 2.0 / 3.0 / PX) * PX
	var rects := [
		Rect2(0, y + r, PAGE_SIZE.x, 2 * PX),
		Rect2(-PX, y, PAGE_SIZE.x + 2 * PX, r),
		Rect2(-PX, y + shade, PAGE_SIZE.x + 2 * PX, r - shade),
		Rect2(-PX, y + r - PX, PAGE_SIZE.x + 2 * PX, PX),
	]
	for i in 4:
		var c := _roll.get_child(i) as ColorRect
		c.position = rects[i].position
		c.size = rects[i].size


func _page(parent: Control, number: int, text: String) -> void:
	var w := PAGE_SIZE.x
	text = text.strip_edges()
	_block(parent, Vector2.ZERO, PAGE_SIZE, Color("#fffaf0"))
	_block(parent, Vector2.ZERO, Vector2(w, 80), Color("#d9473b"))
	_block(parent, Vector2(0, 75), Vector2(w, 5), Color("#9e2c24"))
	_text(parent, "Day", 54, Color.WHITE, 38)
	_text(parent, str(number), 400 if number < 100 else 220, Color("#2b1d14"), 226 if text != "" else 300)
	if text == "":
		return
	_block(parent, Vector2(40, 376), Vector2(w - 80, 5), Color("#e2c48e"))
	var fit := _fit_message(text, w - 40)
	var lines: PackedStringArray = fit[0]
	for i in lines.size():
		_text(parent, lines[i], fit[1], Color("#b5372c"), 448.0 + (i - (lines.size() - 1) / 2.0) * 56.0)


## Splits the message into one or two even lines and picks the biggest size that fits.
func _fit_message(text: String, width: float) -> Array:
	var lines := text.split("\n", false)
	if lines.size() == 1 and text.length() > 14:
		var best := INF
		var words := text.split(" ", false)
		for i in range(1, words.size()):
			var a := " ".join(words.slice(0, i))
			var b := " ".join(words.slice(i))
			var widest := maxf(_width(a, 50), _width(b, 50))
			if widest <= best:
				best = widest
				lines = PackedStringArray([a, b])
	var size := 50
	while size > 30:
		var ok := true
		for l in lines:
			ok = ok and _width(l, size) <= width
		if ok:
			break
		size -= 2
	return [lines, size]


func _width(text: String, size: int) -> float:
	return _font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x


func _text(parent: Control, text: String, size: int, color: Color, center_y: float) -> void:
	var l := Label.new()
	l.text = text
	l.add_theme_font_override("font", _font)
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(l)
	var h := _font.get_ascent(size) + _font.get_descent(size)
	l.size = Vector2(PAGE_SIZE.x, h)
	l.position = Vector2(0, roundf(center_y - h / 2.0))


func _group(parent: Control, pos: Vector2, group_size: Vector2) -> Control:
	var c := Control.new()
	c.position = pos
	c.size = group_size
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(c)
	return c


func _picture(parent: Control, tex: Texture2D, pos: Vector2, pic_size: Vector2) -> TextureRect:
	var r := TextureRect.new()
	r.texture = tex
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.stretch_mode = TextureRect.STRETCH_SCALE
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(r)
	r.position = pos
	r.size = pic_size
	return r


func _block(parent: Control, pos: Vector2, block_size: Vector2, color: Color) -> ColorRect:
	var r := ColorRect.new()
	r.color = color
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(r)
	r.position = pos
	r.size = block_size
	return r
