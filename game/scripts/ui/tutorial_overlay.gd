class_name TutorialOverlay
extends Control
## A "How to play" card for one minigame: paper-sticker page, 3-5 steps, dots, Back / Next / Skip.
## The wording lives in TutorialTexts. While it is open the game tree is paused and it eats all keys,
## so nothing behind it reacts. It frees itself when closed.
##
## Hook for a screen (one line in its _ready):   TutorialOverlay.attach(self, &"pogs")
## That adds a "How to play" button and opens the card by itself the first time (saved in UiSettings).
## Keys: Enter / Space = next, Left / Right = back / next, Esc = close.

const GROUP: StringName = &"tutorial_overlay"
const TEXT_SIZE: int = 34
const INK: Color = Color("2b1d14")
const ORANGE: Color = Color("e8873a")

var _id: StringName = &""
var _steps: Array = []
var _index: int = 0
var _was_paused: bool = false
var _closed: bool = false
var _page: PaperPage
var _step_title: Label
var _body: Label
var _dots: Dots
var _skip: Button
var _back: Button
var _next: Button


## Opens the card on top of `host` (any Control that fills the screen).
static func open_for(host: Control, id: StringName) -> TutorialOverlay:
	var t: TutorialOverlay = TutorialOverlay.new()
	t._id = id
	host.add_child(t)
	return t


## Adds the "How to play" button to `host` (top right, `right_margin` px in from the edge) and opens the card
## the first time this game is opened. Does nothing for a game with no text.
static func attach(host: Control, id: StringName, right_margin: float = 24.0, top_margin: float = 20.0, width: float = 310.0) -> void:
	if not TutorialTexts.has_game(id):
		return
	var b: Button = Button.new()
	b.text = TutorialTexts.button_text(id)
	b.theme_type_variation = &"BigTeal"
	b.add_theme_font_size_override("font_size", TEXT_SIZE)
	b.custom_minimum_size = Vector2(width, 68)
	b.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	b.offset_left = -right_margin - width
	b.offset_right = -right_margin
	b.offset_top = top_margin
	b.offset_bottom = top_margin + 68.0
	b.z_index = 50
	KitTheme.apply(b)
	b.pressed.connect(func() -> void: open_for(host, id))
	host.add_child(b)
	if not UiSettings.tutorial_seen(id):
		open_for(host, id)


func _ready() -> void:
	_steps = TutorialTexts.steps(_id)
	KitTheme.apply(self)
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	z_index = 4000
	mouse_filter = Control.MOUSE_FILTER_STOP
	add_to_group(GROUP)
	_was_paused = get_tree().paused
	get_tree().paused = true
	UiSettings.mark_tutorial_seen(_id)
	_build()
	_show_step()
	PanelAnim.pop_in(self)
	SoundBank.play_sfx(&"ui_open", self)


func _build() -> void:
	var dim: ColorRect = ColorRect.new()
	dim.color = Color(0.05, 0.03, 0.02, 0.72)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	var center: CenterContainer = CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	_page = PaperPage.new()
	_page.title = TutorialTexts.game_name(_id)
	_page.custom_minimum_size = Vector2(1260, 0)
	center.add_child(_page)
	var box: VBoxContainer = VBoxContainer.new()
	box.add_theme_constant_override("separation", 18)
	_page.add_child(box)
	_step_title = _label(46)
	_step_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(_step_title)
	_body = _label(TEXT_SIZE)
	_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_body.custom_minimum_size = Vector2(1120, 250)  # room for 5 lines of text, so the card does not jump between steps
	box.add_child(_body)
	_dots = Dots.new()
	_dots.count = _steps.size()
	_dots.custom_minimum_size = Vector2(0, 28)
	box.add_child(_dots)
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 20)
	box.add_child(row)
	_skip = _button("Skip", &"BigDark", func() -> void: _close(), 190)
	row.add_child(_skip)
	var gap: Control = Control.new()
	gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(gap)
	_back = _button("Back", &"BigDark", func() -> void: _go(-1), 210)
	row.add_child(_back)
	_next = _button("Next", &"BigTeal", func() -> void: _go(1), 290)
	row.add_child(_next)


func _label(size: int) -> Label:
	var l: Label = Label.new()
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", INK)
	return l


func _button(text: String, variation: StringName, on_press: Callable, width: float) -> Button:
	var b: Button = Button.new()
	b.text = text
	b.theme_type_variation = variation
	b.add_theme_font_size_override("font_size", TEXT_SIZE)
	b.custom_minimum_size = Vector2(width, 80)
	b.focus_mode = Control.FOCUS_NONE
	b.pressed.connect(on_press)
	return b


func _show_step() -> void:
	var step: Array = _steps[_index]
	_step_title.text = String(step[0])
	_body.text = String(step[1])
	_dots.current = _index
	_dots.queue_redraw()
	_back.modulate.a = 1.0 if _index > 0 else 0.0
	_back.disabled = _index == 0
	_next.text = "Let's play!" if _index == _steps.size() - 1 else "Next"


func _go(delta: int) -> void:
	if _closed:
		return
	var to: int = _index + delta
	if to >= _steps.size():
		_close()
		return
	if to < 0:
		return
	_index = to
	SoundBank.play_sfx(&"ui_page", self)
	_show_step()


func _close() -> void:
	if _closed:
		return
	_closed = true
	var tree: SceneTree = get_tree()
	SoundBank.play_sfx(&"ui_close", self)
	remove_from_group(GROUP)  # right away, so a check in the same frame sees it gone
	await PanelAnim.pop_out(self)
	if tree != null:
		tree.paused = _was_paused
	if is_instance_valid(self):
		queue_free()


func _input(event: InputEvent) -> void:
	if _closed or not (event is InputEventKey):
		return
	var k: InputEventKey = event as InputEventKey
	get_viewport().set_input_as_handled()  # no key reaches the game behind the card
	if not k.pressed or k.echo:
		return
	match k.keycode:
		KEY_ENTER, KEY_KP_ENTER, KEY_SPACE, KEY_RIGHT:
			_go(1)
		KEY_LEFT:
			_go(-1)
		KEY_ESCAPE:
			_close()


func _exit_tree() -> void:
	if not _closed:  # the host was freed while the card was open
		_closed = true
		get_tree().paused = _was_paused


## The row of step dots; the current one is orange.
class Dots extends Control:
	var count: int = 0
	var current: int = 0

	func _draw() -> void:
		var gap: float = 36.0
		var x0: float = (size.x - gap * float(count - 1)) * 0.5
		var y: float = size.y * 0.5
		for i: int in range(count):
			var c: Vector2 = Vector2(x0 + gap * float(i), y)
			draw_circle(c, 12.0, INK)
			draw_circle(c, 9.0, ORANGE if i == current else Color("fbf1c4"))
