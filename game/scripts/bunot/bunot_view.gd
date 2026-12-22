extends Control
## Bunot-Bunot screen, VISUAL ONLY. No rules, no state: the backend pushes plain values in
## (set_pesos, set_prize_list, set_slots, play_reveal, ...) and listens to its signals.
## Layout is a fixed 1280x720 stage scaled to fit the window (board art at 2x) with an unscaled 1080p top bar.

signal slot_pressed(index: int)
signal leave_pressed
signal again_pressed
signal help_pressed

const ART := preload("res://scripts/art/bunot_art.gd")
const STAGE_SIZE: Vector2 = Vector2(1280, 720)
const ZOOM: int = 2
const SLOT_COUNT: int = 30
const SLOT_PX: Vector2 = Vector2(64, 64)
const CARD_POS: Vector2 = Vector2(100, 184)
const CARD_SIZE: Vector2 = Vector2(600, 520)

const TEX_PANEL_CREAM: Texture2D = preload("res://ui/kanto_pvb_flow/draw_top_bar/panel_cream_9slice.png")
const TEX_TICKET_GOLD: Texture2D = preload("res://ui/kanto_pvb_flow/draw_top_bar/ticket_gold_9slice.png")
const TEX_TICKET_DIVIDER: Texture2D = preload("res://ui/kanto_pvb_flow/draw_top_bar/ticket_divider.png")
const TEX_ICON_COIN: Texture2D = preload("res://ui/kanto_pvb_flow/shared/icon_coin_44.png")
const TEX_KEY_HELP: Texture2D = preload("res://ui/kanto_pvb_flow/shared/key_help.png")
const TEX_KEY_ESC: Texture2D = preload("res://ui/kanto_pvb_flow/shared/key_esc.png")
const TEX_BTN_CREAM_NORMAL: Texture2D = preload("res://ui/kanto_pvb_flow/shared/btn_cream_9slice_normal.png")
const TEX_BTN_CREAM_HOVER: Texture2D = preload("res://ui/kanto_pvb_flow/shared/btn_cream_9slice_hover.png")
const TEX_BTN_CREAM_PRESSED: Texture2D = preload("res://ui/kanto_pvb_flow/shared/btn_cream_9slice_pressed.png")
const TEX_BTN_RED_NORMAL: Texture2D = preload("res://ui/kanto_pvb_flow/shared/btn_red_9slice_normal.png")
const TEX_BTN_RED_HOVER: Texture2D = preload("res://ui/kanto_pvb_flow/shared/btn_red_9slice_hover.png")
const TEX_BTN_RED_PRESSED: Texture2D = preload("res://ui/kanto_pvb_flow/shared/btn_red_9slice_pressed.png")

const SLICE_GROW_L: int = 11
const SLICE_GROW_T: int = 11
const SLICE_GROW_R: int = 11
const SLICE_GROW_B: int = 19
const SLICE_PATCH_L: int = 18
const SLICE_PATCH_T: int = 24
const SLICE_PATCH_R: int = 18
const SLICE_PATCH_B: int = 36

const COINS_BOX_X: int = 48
const COINS_BOX_Y: int = 42
const COINS_MIN_W: int = 201
const COINS_BOX_H: int = 96
const COINS_PRICE_GAP: int = 33
const PRICE_BOX_W: int = 379
const PRICE_BOX_H: int = 96
const TOP_INK: Color = Color("2b1d14")
const TOP_SUB_INK: Color = Color("5a3d22")

## Optional hook for sound: set to a Callable taking a sound id (StringName), e.g. &"bunot_unfold".
var sound_cue: Callable = Callable()

var _stage: Control
var _top_bar: Control
var _overlay_stage: Control
var _coins_bg: NinePatchRect
var _price_root: Control
var _help_btn: BaseButton
var _top_leave_btn: BaseButton
var _slots: Array[TextureButton] = []
var _slot_removed: Array[bool] = []
var _pesos_label: Label
var _prize_box: VBoxContainer
var _left_label: Label
var _hand: TextureRect
var _hand_tween: Tween
var _toast: PanelContainer
var _toast_label: Label
var _toast_tween: Tween
var _dim: ColorRect
var _flash: ColorRect
var _card: Panel
var _band: Panel
var _band_label: Label
var _name_label: Label
var _sub_label: Label
var _again_btn: Button
var _leave_btn: Button
var _slip: TextureRect
var _prize_rect: TextureRect
var _fx: Control
var _ribbon: TextureRect
var _busy: bool = false
var _cursor: int = -1  # slip picked with the keyboard, -1 until a direction is pressed
var _rays: TextureRect
var _shown_pesos: int = -1


func _ready() -> void:
	KantoTheme.apply(self)
	var letterbox: ColorRect = ColorRect.new()
	letterbox.color = Color("1a1020")
	letterbox.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(letterbox)
	_stage = Control.new()
	_stage.size = STAGE_SIZE
	add_child(_stage)
	_stage.add_child(_tex_rect(ART.board_background(), STAGE_SIZE))
	_build_slots()
	_build_side_panel()
	_build_hint()
	_build_hand()
	_build_top_bar()
	_overlay_stage = Control.new()
	_overlay_stage.size = STAGE_SIZE
	_overlay_stage.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_overlay_stage)
	_build_toast()
	_build_reveal()
	_build_ribbon()
	resized.connect(_fit_stage)
	_fit_stage()
	set_slots([])
	PanelAnim.pop_in(self)


# ---------------------------------------------------------------- public display API

func set_pesos(n: int) -> void:
	var amount_text: String = "%d" % n
	if _shown_pesos >= 0 and n != _shown_pesos:
		PanelAnim.count_up(_pesos_label, _shown_pesos, n)
	else:
		_pesos_label.text = amount_text
	_shown_pesos = n
	_layout_coins_panel(amount_text)


## entries: Array of {prize_id: StringName, name: String, remaining: int}
func set_prize_list(entries: Array) -> void:
	for child: Node in _prize_box.get_children():
		_prize_box.remove_child(child)
		child.queue_free()
	for entry: Variant in entries:
		var e: Dictionary = entry
		_prize_box.add_child(_prize_row(StringName(e.get("prize_id", &"nothing")), str(e.get("name", "")), int(e.get("remaining", 0))))


## removed: Array of slot indexes (0..29) that are gone from the board.
func set_slots(removed: Array) -> void:
	var gone: Dictionary = {}
	for i: Variant in removed:
		gone[int(i)] = true
	for i: int in range(SLOT_COUNT):
		_set_slot_removed(i, gone.has(i))
	if _cursor >= 0:
		_select_slot(_cursor)
	_left_label.text = "%d slips left on the board" % (SLOT_COUNT - gone.size())


## Plays the whole reveal and returns when the result card is showing (awaitable, not required).
func play_reveal(index: int, number: int, prize_id: StringName, prize_name: String) -> void:
	_busy = true
	_hide_hand()
	var frames: Array[Texture2D] = ART.unfold_frames(_variant_for(index))
	var from: Vector2 = _slot_center(index)
	_set_slot_removed(index, true)
	_prepare_card(prize_id, prize_name, number)
	_dim.visible = true
	_dim.modulate.a = 0.0
	_card.visible = true
	var still: bool = PanelAnim.reduced_motion()
	_card.scale = Vector2.ONE if still else Vector2(0.9, 0.9)
	# Esc and Leave do nothing while the paper is being opened, so say so.
	_top_leave_btn.modulate.a = 0.45
	_card.modulate.a = 0.0
	var open: Tween = create_tween().set_parallel(true)
	open.tween_property(_dim, "modulate:a", 1.0, 0.25)
	open.tween_property(_card, "scale", Vector2.ONE, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	open.tween_property(_card, "modulate:a", 1.0, 0.2)
	_slip.visible = true
	_slip.modulate.a = 1.0
	if still:
		_slip.texture = ART.paper_unfolded(number)
		_slip.scale = Vector2(2, 2)
		_slip.position = _card_point(Vector2(160, 190)) - _slip.size / 2.0
		_slip.modulate.a = 0.0
		_sound(&"bunot_unfold")
		var appear: Tween = create_tween()
		appear.tween_property(_slip, "modulate:a", 1.0, 0.2)
		await appear.finished
	else:
		await _open_slip(frames, from, number)
	await _show_prize(prize_id)
	var shown: Array[CanvasItem] = [_band, _name_label, _sub_label, _again_btn, _leave_btn]
	var fade: Tween = create_tween().set_parallel(true)
	for node: CanvasItem in shown:
		node.modulate.a = 0.0
		node.visible = true
		fade.tween_property(node, "modulate:a", 1.0, 0.25)
	await fade.finished
	_top_leave_btn.modulate.a = 1.0
	_again_btn.grab_focus()


## The paper is pulled off its peg, unfolds beside the card and rattles.
func _open_slip(frames: Array[Texture2D], from: Vector2, number: int) -> void:
	_slip.texture = frames[0]
	_slip.scale = Vector2.ONE
	_slip.position = from - _slip.size / 2.0
	_sound(&"bunot_pick")
	var tug: Tween = create_tween()  # the pull: the paper gives a little, then comes free
	tug.tween_property(_slip, "position:y", _slip.position.y + 8.0, 0.08).set_ease(Tween.EASE_OUT)
	tug.tween_property(_slip, "position:y", _slip.position.y - 20.0, 0.08).set_ease(Tween.EASE_IN)
	await tug.finished
	var fly: Tween = create_tween().set_parallel(true)
	fly.tween_property(_slip, "position", _card_point(Vector2(300, 190)) - _slip.size / 2.0, 0.29).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	fly.tween_property(_slip, "scale", Vector2(2, 2), 0.29).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	await fly.finished
	_sound(&"bunot_unfold")
	for f: int in range(1, frames.size()):
		_slip.texture = frames[f]
		await get_tree().create_timer(0.1, false).timeout
	_slip.texture = ART.paper_unfolded(number)
	var pop: Tween = create_tween()
	pop.tween_property(_slip, "scale", Vector2(2.25, 2.25), 0.08)
	pop.tween_property(_slip, "scale", Vector2(2, 2), 0.1)
	await pop.finished
	_sound(&"bunot_drumroll")
	var base_x: float = _slip.position.x
	var shake: Tween = create_tween()
	for _i: int in range(7):
		shake.tween_property(_slip, "position:x", base_x + 5.0, 0.04)
		shake.tween_property(_slip, "position:x", base_x - 5.0, 0.04)
	shake.tween_property(_slip, "position:x", base_x, 0.04)
	await shake.finished
	await get_tree().create_timer(0.25, false).timeout
	var slide: Tween = create_tween()
	slide.tween_property(_slip, "position", _card_point(Vector2(160, 190)) - _slip.size / 2.0, 0.25).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	await slide.finished


func show_new_board() -> void:
	_end_reveal()
	_sound(&"bunot_shuffle")
	for i: int in range(SLOT_COUNT):
		var slot: TextureButton = _slots[i]
		slot.pivot_offset = SLOT_PX / 2.0
		if PanelAnim.reduced_motion():
			continue
		slot.scale = Vector2.ZERO
		var t: Tween = create_tween()
		@warning_ignore("integer_division")
		t.tween_property(slot, "scale", Vector2.ONE, 0.18).set_delay(0.03 * float(i % 10) + 0.03 * float(i / 6)).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_ribbon.visible = true
	_ribbon.modulate.a = 1.0
	if PanelAnim.reduced_motion():
		_ribbon.position = Vector2(100, 300)
		var fade: Tween = create_tween()
		fade.tween_interval(1.2)
		fade.tween_property(_ribbon, "modulate:a", 0.0, 0.2)
		await fade.finished
		_ribbon.visible = false
		return
	_ribbon.position = Vector2(-640, 300)
	var r: Tween = create_tween()
	r.tween_property(_ribbon, "position:x", 100.0, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	r.tween_interval(1.0)
	r.tween_property(_ribbon, "position:x", 1300.0, 0.3).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	await r.finished
	_ribbon.visible = false


func show_error(text: String) -> void:
	_toast_label.text = text
	_toast.visible = true
	_toast.modulate.a = 1.0
	_toast.position = Vector2((STAGE_SIZE.x - _toast.size.x) / 2.0, 78)
	if _toast_tween != null:
		_toast_tween.kill()
	_toast_tween = create_tween()
	_toast_tween.tween_interval(2.2)
	_toast_tween.tween_property(_toast, "modulate:a", 0.0, 0.3)
	_toast_tween.tween_callback(func() -> void: _toast.visible = false)


## Fake sequence for review: fills the screen, then reveals a loss, a coin, a rare and a legendary.
func demo() -> void:
	set_pesos(50)
	demo_fill()
	await show_new_board()
	var script: Array = [
		[3, 17, &"nothing", "Too bad!"], [12, 5, &"peso5", "₱5"],
		[20, 26, &"rare_pog", "Rare Pog"], [7, 30, &"legendary_pog", "Legendary Pog"]]
	var removed: Array = []
	var pesos: int = 50
	for step: Array in script:
		await get_tree().create_timer(0.6).timeout
		pesos -= 5
		set_pesos(pesos)
		await play_reveal(step[0], step[1], step[2], step[3])
		await get_tree().create_timer(1.6).timeout
		removed.append(step[0])
		_end_reveal()
		set_slots(removed)


## Plain demo data: the full 30-paper board and the prize counts from the brief.
func demo_fill() -> void:
	set_prize_list([
		{"prize_id": &"nothing", "name": "Too bad!", "remaining": 10},
		{"prize_id": &"candy", "name": "Candy", "remaining": 8},
		{"prize_id": &"peso5", "name": "5 Pesos", "remaining": 5},
		{"prize_id": &"blind_pack", "name": "Blind Pack", "remaining": 4},
		{"prize_id": &"rare_pog", "name": "Rare Pog", "remaining": 2},
		{"prize_id": &"legendary_pog", "name": "Legendary Pog", "remaining": 1}])
	set_slots([])


# ---------------------------------------------------------------- keyboard

func _unhandled_input(event: InputEvent) -> void:
	if not is_visible_in_tree():
		return
	if event.is_action_pressed("ui_cancel"):
		if not _busy or _again_btn.visible:
			get_viewport().set_input_as_handled()
			leave_pressed.emit()
		return
	if _busy:
		return
	var k: InputEventKey = event as InputEventKey
	if k != null and k.pressed and not k.echo and k.keycode in [KEY_QUESTION, KEY_SLASH, KEY_H]:
		get_viewport().set_input_as_handled()
		help_pressed.emit()
		return
	var step := Vector2i.ZERO
	var moves: Dictionary = {"left": Vector2i.LEFT, "right": Vector2i.RIGHT, "up": Vector2i.UP, "down": Vector2i.DOWN}
	for move: String in moves:
		if event.is_action_pressed("ui_" + move) or event.is_action_pressed("move_" + move):
			step = moves[move]
	if step != Vector2i.ZERO:
		_move_cursor(step)
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("ui_accept"):
		if _cursor < 0:
			_move_cursor(Vector2i.ZERO)  # the first press only shows where the cursor is
		else:
			_on_slot_pressed(_cursor)
		get_viewport().set_input_as_handled()


## Steps over the 6 x 5 grid, wrapping at the edges.
func _move_cursor(step: Vector2i) -> void:
	@warning_ignore("integer_division")
	var cell := Vector2i(_cursor % ART.GRID_COLS, _cursor / ART.GRID_COLS)
	cell = Vector2i.ZERO if _cursor < 0 else cell + step
	_select_slot(posmod(cell.y, ART.GRID_ROWS) * ART.GRID_COLS + posmod(cell.x, ART.GRID_COLS))


func _select_slot(index: int) -> void:
	if _cursor >= 0 and not _slot_removed[_cursor]:
		_slots[_cursor].texture_normal = ART.paper_folded(_variant_for(_cursor))
	_cursor = index
	if not _slot_removed[_cursor]:
		_slots[_cursor].texture_normal = ART.paper_selected(_variant_for(_cursor))
	_on_slot_hover(index, true)


# ---------------------------------------------------------------- building

func _build_slots() -> void:
	for i: int in range(SLOT_COUNT):
		var b: TextureButton = TextureButton.new()
		b.ignore_texture_size = true
		b.stretch_mode = TextureButton.STRETCH_SCALE
		b.size = SLOT_PX
		b.custom_minimum_size = SLOT_PX
		b.position = Vector2(ART.slot_origin(i) * ZOOM)
		b.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		b.focus_mode = Control.FOCUS_NONE
		b.pressed.connect(_on_slot_pressed.bind(i))
		b.mouse_entered.connect(_on_slot_hover.bind(i, true))
		b.mouse_exited.connect(_on_slot_hover.bind(i, false))
		_stage.add_child(b)
		_slots.append(b)
		_slot_removed.append(false)


func _build_top_bar() -> void:
	_top_bar = Control.new()
	_top_bar.set_anchors_preset(Control.PRESET_FULL_RECT)
	_top_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_top_bar.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(_top_bar)

	# 1) Coins panel
	_coins_bg = _make_nine_patch(TEX_PANEL_CREAM, Rect2i(COINS_BOX_X, COINS_BOX_Y, COINS_MIN_W, COINS_BOX_H))
	_top_bar.add_child(_coins_bg)
	_top_bar.add_child(_native_icon(TEX_ICON_COIN, Vector2(78, 68)))
	var coins_title: Label = Label.new()
	coins_title.text = "Coins"
	coins_title.position = Vector2(140, 49)
	coins_title.add_theme_font_override("font", KantoTheme.font_ui_semibold())
	coins_title.add_theme_font_size_override("font_size", 27)
	coins_title.add_theme_color_override("font_color", TOP_SUB_INK)
	coins_title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_top_bar.add_child(coins_title)
	_pesos_label = Label.new()
	_pesos_label.text = "0"
	_pesos_label.position = Vector2(140, 73)
	_pesos_label.add_theme_font_override("font", KantoTheme.font_ui())
	_pesos_label.add_theme_font_size_override("font_size", 51)
	_pesos_label.add_theme_color_override("font_color", TOP_INK)
	_pesos_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_top_bar.add_child(_pesos_label)

	# 2) Price ticket
	_price_root = Control.new()
	_price_root.position = Vector2(COINS_BOX_X + COINS_MIN_W + COINS_PRICE_GAP, COINS_BOX_Y)
	_price_root.size = Vector2(PRICE_BOX_W, PRICE_BOX_H)
	_price_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_top_bar.add_child(_price_root)
	_price_root.add_child(_make_nine_patch(TEX_TICKET_GOLD, Rect2i(0, 0, PRICE_BOX_W, PRICE_BOX_H)))
	_price_root.add_child(_native_icon(TEX_ICON_COIN, Vector2(45, 26)))
	var price_num: Label = Label.new()
	price_num.text = "5"
	price_num.position = Vector2(107, 21)
	price_num.add_theme_font_override("font", KantoTheme.font_ui())
	price_num.add_theme_font_size_override("font_size", 45)
	price_num.add_theme_color_override("font_color", TOP_INK)
	price_num.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_price_root.add_child(price_num)
	_price_root.add_child(_native_icon(TEX_TICKET_DIVIDER, Vector2(158, 18)))
	var per_draw: Label = Label.new()
	per_draw.text = "per draw"
	per_draw.position = Vector2(184, 18)
	per_draw.size = Vector2(PRICE_BOX_W - 184, 60)
	per_draw.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	per_draw.add_theme_font_override("font", KantoTheme.font_ui_semibold())
	per_draw.add_theme_font_size_override("font_size", 33)
	per_draw.add_theme_color_override("font_color", TOP_INK)
	per_draw.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_price_root.add_child(per_draw)

	# 3) "How to play" button
	_help_btn = _build_top_button(
		Rect2i(1215, 47, 352, 87),
		TEX_BTN_CREAM_NORMAL, TEX_BTN_CREAM_HOVER, TEX_BTN_CREAM_PRESSED,
		TEX_KEY_HELP, Vector2(45, 24), "How to play", false
	)
	_help_btn.pressed.connect(func() -> void: help_pressed.emit())
	_top_bar.add_child(_help_btn)

	# 4) "Leave" button
	_top_leave_btn = _build_top_button(
		Rect2i(1599, 47, 273, 87),
		TEX_BTN_RED_NORMAL, TEX_BTN_RED_HOVER, TEX_BTN_RED_PRESSED,
		TEX_KEY_ESC, Vector2(45, 24), "Leave", true
	)
	_top_leave_btn.pressed.connect(func() -> void: leave_pressed.emit())
	_top_bar.add_child(_top_leave_btn)


func _layout_coins_panel(amount_text: String) -> void:
	if _coins_bg == null or _price_root == null:
		return
	var amount_w: float = KantoTheme.font_ui().get_string_size(amount_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 51).x
	var box_w: int = maxi(COINS_MIN_W, int(round(amount_w + 131.0)))
	_coins_bg.size = Vector2(box_w + SLICE_GROW_L + SLICE_GROW_R, COINS_BOX_H + SLICE_GROW_T + SLICE_GROW_B)
	_price_root.position = Vector2(COINS_BOX_X + box_w + COINS_PRICE_GAP, COINS_BOX_Y)


func _make_nine_patch(tex: Texture2D, box: Rect2i) -> NinePatchRect:
	var np: NinePatchRect = NinePatchRect.new()
	np.texture = tex
	np.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	np.draw_center = true
	np.patch_margin_left = SLICE_PATCH_L
	np.patch_margin_top = SLICE_PATCH_T
	np.patch_margin_right = SLICE_PATCH_R
	np.patch_margin_bottom = SLICE_PATCH_B
	np.position = Vector2(box.position.x - SLICE_GROW_L, box.position.y - SLICE_GROW_T)
	np.size = Vector2(box.size.x + SLICE_GROW_L + SLICE_GROW_R, box.size.y + SLICE_GROW_T + SLICE_GROW_B)
	np.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return np


func _native_icon(tex: Texture2D, pos: Vector2) -> TextureRect:
	var r: TextureRect = TextureRect.new()
	r.texture = tex
	r.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	r.stretch_mode = TextureRect.STRETCH_KEEP
	r.position = pos
	r.size = tex.get_size()
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return r


func _build_top_button(
	box: Rect2i,
	tex_normal: Texture2D,
	tex_hover: Texture2D,
	tex_pressed: Texture2D,
	key_tex: Texture2D,
	key_local_pos: Vector2,
	label_text: String,
	white_outlined: bool
) -> BaseButton:
	var btn: BaseButton = BaseButton.new()
	btn.position = Vector2(box.position)
	btn.size = Vector2(box.size)
	btn.focus_mode = Control.FOCUS_NONE
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	btn.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var bg: NinePatchRect = _make_nine_patch(tex_normal, Rect2i(Vector2i.ZERO, box.size))
	btn.add_child(bg)
	var content: Control = Control.new()
	content.position = Vector2.ZERO
	content.size = Vector2(box.size)
	content.mouse_filter = Control.MOUSE_FILTER_IGNORE
	btn.add_child(content)
	content.add_child(_native_icon(key_tex, key_local_pos))
	var lbl: Label = Label.new()
	lbl.text = label_text
	var text_x: float = key_local_pos.x + key_tex.get_size().x + 18.0
	lbl.position = Vector2(text_x, 0.0)
	lbl.size = Vector2(float(box.size.x) - text_x, float(box.size.y))
	lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	lbl.add_theme_font_override("font", KantoTheme.font_ui())
	lbl.add_theme_font_size_override("font_size", 36)
	if white_outlined:
		lbl.add_theme_color_override("font_color", Color.WHITE)
		lbl.add_theme_color_override("font_outline_color", TOP_INK)
		lbl.add_theme_constant_override("outline_size", 6)
		lbl.add_theme_color_override("font_shadow_color", TOP_INK)
		lbl.add_theme_constant_override("shadow_offset_x", 0)
		lbl.add_theme_constant_override("shadow_offset_y", 6)
		lbl.add_theme_constant_override("shadow_outline_size", 6)
	else:
		lbl.add_theme_color_override("font_color", TOP_INK)
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	content.add_child(lbl)
	var sync_visual := func() -> void:
		var mode: BaseButton.DrawMode = btn.get_draw_mode()
		if mode == BaseButton.DRAW_PRESSED or mode == BaseButton.DRAW_HOVER_PRESSED:
			bg.texture = tex_pressed
			content.position.y = 4.0
		elif mode == BaseButton.DRAW_HOVER or btn.has_focus():
			bg.texture = tex_hover
			content.position.y = 0.0
		else:
			bg.texture = tex_normal
			content.position.y = 0.0
	btn.draw.connect(sync_visual)
	btn.mouse_entered.connect(sync_visual)
	btn.mouse_exited.connect(sync_visual)
	btn.focus_entered.connect(sync_visual)
	btn.focus_exited.connect(sync_visual)
	btn.button_down.connect(sync_visual)
	btn.button_up.connect(sync_visual)
	return btn


func _build_side_panel() -> void:
	var panel: PanelContainer = PanelContainer.new()
	panel.position = Vector2(796, 106)
	_stage.add_child(panel)
	var col: VBoxContainer = VBoxContainer.new()
	col.add_theme_constant_override("separation", 4)
	panel.add_child(col)
	var title: Label = Label.new()
	title.text = "PRIZES"
	title.theme_type_variation = &"Heading"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(title)
	_prize_box = VBoxContainer.new()
	_prize_box.add_theme_constant_override("separation", 3)
	_prize_box.custom_minimum_size = Vector2(440, 0)
	col.add_child(_prize_box)


func _build_hint() -> void:
	var panel: PanelContainer = PanelContainer.new()
	panel.theme_type_variation = &"Inset"
	panel.position = Vector2(796, 628)
	panel.custom_minimum_size = Vector2(468, 56)
	var col: VBoxContainer = VBoxContainer.new()
	col.add_theme_constant_override("separation", 0)
	var hint: Label = Label.new()
	hint.text = "Pick a slip and click to draw!"
	hint.theme_type_variation = &"Hint"
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(hint)
	_left_label = Label.new()
	_left_label.theme_type_variation = &"Hint"
	_left_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(_left_label)
	panel.add_child(col)
	_stage.add_child(panel)


func _build_hand() -> void:
	_hand = _tex_rect(ART.pointer_cursor(), Vector2(32, 32))
	_hand.visible = false
	_stage.add_child(_hand)


func _build_toast() -> void:
	_toast = PanelContainer.new()
	_toast.add_theme_stylebox_override("panel", KantoTheme.box(KantoTheme.BAD, 3, 8))
	_toast_label = Label.new()
	_toast_label.theme_type_variation = &"OnDark"
	_toast_label.add_theme_font_size_override("font_size", 32)
	_toast.add_child(_toast_label)
	_toast.visible = false
	_toast.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_overlay_stage.add_child(_toast)


func _build_reveal() -> void:
	_dim = ColorRect.new()
	_dim.color = Color(0.1, 0.05, 0.12, 0.6)
	_dim.size = STAGE_SIZE
	_dim.visible = false
	_overlay_stage.add_child(_dim)
	_card = Panel.new()
	_card.position = CARD_POS
	_card.size = CARD_SIZE
	_card.pivot_offset = CARD_SIZE / 2.0
	_card.visible = false
	_overlay_stage.add_child(_card)
	_band = Panel.new()
	_band.position = Vector2(24, 20)
	_band.size = Vector2(CARD_SIZE.x - 48, 60)
	_card.add_child(_band)
	_band_label = Label.new()
	_band_label.theme_type_variation = &"OnBar"
	_band_label.set_anchors_preset(Control.PRESET_FULL_RECT)
	_band_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_band_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_band.add_child(_band_label)
	_name_label = Label.new()
	_name_label.theme_type_variation = &"Title"
	_name_label.position = Vector2(0, 316)
	_name_label.size = Vector2(CARD_SIZE.x, 56)
	_name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_card.add_child(_name_label)
	_sub_label = Label.new()
	_sub_label.theme_type_variation = &"Hint"
	_sub_label.position = Vector2(0, 390)
	_sub_label.size = Vector2(CARD_SIZE.x, 30)
	_sub_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_card.add_child(_sub_label)
	_again_btn = Button.new()
	_again_btn.text = "Draw Again (₱5)"
	_again_btn.position = Vector2(34, 438)
	_again_btn.size = Vector2(258, 52)
	_again_btn.pressed.connect(_on_again)
	_card.add_child(_again_btn)
	_leave_btn = Button.new()
	_leave_btn.theme_type_variation = &"TealButton"
	_leave_btn.text = "Leave"
	_leave_btn.position = Vector2(308, 438)
	_leave_btn.size = Vector2(258, 52)
	_leave_btn.pressed.connect(func() -> void: leave_pressed.emit())
	_card.add_child(_leave_btn)
	_rays = _tex_rect(ART.prize_rays(), Vector2(220, 220))
	_rays.visible = false
	_overlay_stage.add_child(_rays)
	_slip = _tex_rect(ART.paper_unfolded(1), Vector2(96, 96))
	_slip.pivot_offset = Vector2(48, 48)
	_slip.visible = false
	_overlay_stage.add_child(_slip)
	_prize_rect = _tex_rect(ART.prize_icon_large(&"nothing"), Vector2(192, 192))
	_prize_rect.pivot_offset = Vector2(96, 96)
	_prize_rect.visible = false
	_overlay_stage.add_child(_prize_rect)
	_fx = Control.new()
	_fx.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_overlay_stage.add_child(_fx)
	_flash = ColorRect.new()
	_flash.color = Color(1, 0.95, 0.7, 1)
	_flash.size = STAGE_SIZE
	_flash.modulate.a = 0.0
	_flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_overlay_stage.add_child(_flash)


func _build_ribbon() -> void:
	_ribbon = _tex_rect(ART.new_board_ribbon(), Vector2(600, 120))
	_ribbon.visible = false
	_overlay_stage.add_child(_ribbon)


# ---------------------------------------------------------------- reveal helpers

func _prepare_card(prize_id: StringName, prize_name: String, number: int) -> void:
	var fill: Color = KantoTheme.BAD
	var text: String = "TOO BAD!"
	if prize_id == &"legendary_pog":
		fill = KantoTheme.GOLD.darkened(0.2)
		text = "LEGENDARY!!"
	elif prize_id == &"rare_pog":
		fill = KantoTheme.RARITY_COLORS[2]
		text = "RARE WIN!"
	elif prize_id != &"nothing":
		fill = KantoTheme.GOOD
		text = "YOU WIN!"
	_band.add_theme_stylebox_override("panel", KantoTheme.box(fill, 3, 4))
	_band_label.text = text
	_name_label.text = prize_name
	_sub_label.text = "You drew number %d" % number
	_prize_rect.texture = ART.prize_icon_large(prize_id)
	_prize_rect.visible = false
	var hidden: Array[CanvasItem] = [_band, _name_label, _sub_label, _again_btn, _leave_btn]
	for node: CanvasItem in hidden:
		node.visible = false


func _show_prize(prize_id: StringName) -> void:
	var at: Vector2 = _card_point(Vector2(440, 190))
	_prize_rect.position = at - Vector2(96, 96)
	var still: bool = PanelAnim.reduced_motion()
	_prize_rect.scale = Vector2.ONE if still else Vector2.ZERO
	_prize_rect.modulate.a = 0.0 if still else 1.0
	_prize_rect.rotation = 0.0
	_prize_rect.visible = true
	if prize_id != &"nothing":
		_rays.position = at - _rays.size / 2.0
		_rays.modulate.a = 0.0
		_rays.visible = true
		create_tween().tween_property(_rays, "modulate:a", 1.0, 0.2)
	var pop: Tween = create_tween()
	if still:
		pop.tween_property(_prize_rect, "modulate:a", 1.0, 0.2)
	else:
		pop.tween_property(_prize_rect, "scale", Vector2.ONE, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	match prize_id:
		&"nothing":
			_sound(&"bunot_sayang")
			_play_strip(ART.sayang_puff_frames(), at, 4, 7.0, 1)
			if not still:
				pop.tween_property(_prize_rect, "rotation", 0.12, 0.06)
				pop.tween_property(_prize_rect, "rotation", -0.12, 0.1)
				pop.tween_property(_prize_rect, "rotation", 0.0, 0.06)
		&"legendary_pog":
			_sound(&"bunot_win_legendary")
			_flash.modulate.a = 0.0 if still else 0.9
			create_tween().tween_property(_flash, "modulate:a", 0.0, 0.5)
			_play_strip(ART.glow_ring_frames(), at, 5, 8.0, 3)
			_play_strip(ART.confetti_burst_frames(), at, 5, 10.0, 1)
			_play_strip(ART.sparkle_burst_frames(), at, 4, 9.0, 2)
		&"rare_pog":
			_sound(&"bunot_win_big")
			_play_strip(ART.confetti_burst_frames(), at, 4, 10.0, 1)
			_play_strip(ART.sparkle_burst_frames(), at, 4, 10.0, 1)
		_:
			_sound(&"bunot_win_small")
			_play_strip(ART.sparkle_burst_frames(), at, 4, 10.0, 1)
	await pop.finished
	await get_tree().create_timer(0.5, false).timeout


## Plays frames centred on `at` at integer `zoom`, `loops` times, then frees itself. Not awaited.
func _play_strip(frames: Array[Texture2D], at: Vector2, zoom: int, fps: float, loops: int) -> void:
	if PanelAnim.reduced_motion():
		return  # confetti, sparkles, rings and puffs are decoration
	var rect: TextureRect = _tex_rect(frames[0], frames[0].get_size() * float(zoom))
	rect.position = at - rect.size / 2.0
	_fx.add_child(rect)
	var t: Tween = create_tween()
	for _l: int in range(loops):
		for f: int in range(frames.size()):
			t.tween_callback(rect.set_texture.bind(frames[f]))
			t.tween_interval(1.0 / fps)
	t.tween_callback(rect.queue_free)


func _end_reveal() -> void:
	_busy = false
	_dim.visible = false
	_card.visible = false
	_slip.visible = false
	_prize_rect.visible = false
	_rays.visible = false
	for child: Node in _fx.get_children():
		child.queue_free()
	if _cursor >= 0:
		_on_slot_hover(_cursor, true)


func _on_again() -> void:
	_end_reveal()
	again_pressed.emit()


func _sound(id: StringName) -> void:
	if sound_cue.is_valid():
		sound_cue.call(id)


# ---------------------------------------------------------------- slots and rows

func _variant_for(index: int) -> int:
	@warning_ignore("integer_division")
	return (index + index / 6) % 4


func _slot_center(index: int) -> Vector2:
	return Vector2(ART.slot_origin(index) * ZOOM) + SLOT_PX / 2.0


func _card_point(local: Vector2) -> Vector2:
	return CARD_POS + local


func _set_slot_removed(index: int, removed: bool) -> void:
	var b: TextureButton = _slots[index]
	_slot_removed[index] = removed
	b.scale = Vector2.ONE
	if removed:
		var peg: Texture2D = ART.paper_removed()
		b.texture_normal = peg
		b.texture_hover = peg
		b.texture_pressed = peg
		b.texture_disabled = peg
		b.disabled = true
		b.mouse_default_cursor_shape = Control.CURSOR_ARROW
	else:
		var v: int = _variant_for(index)
		b.texture_normal = ART.paper_folded(v)
		b.texture_hover = ART.paper_selected(v)
		b.texture_pressed = ART.paper_selected(v)
		b.texture_disabled = ART.paper_folded(v)
		b.disabled = false
		b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND


func _on_slot_pressed(index: int) -> void:
	if _busy or _slot_removed[index]:
		return
	slot_pressed.emit(index)


func _on_slot_hover(index: int, inside: bool) -> void:
	_hide_hand()
	# The keyboard keeps its hand over a drawn slip too, so the player can see where they are.
	if not inside or _busy or _hand == null or (_slot_removed[index] and index != _cursor):
		return
	_hand.visible = true
	var home: Vector2 = _slot_center(index) + Vector2(-16, 24)
	_hand.position = home
	if PanelAnim.reduced_motion():
		return
	_hand_tween = create_tween().set_loops()
	_hand_tween.tween_property(_hand, "position:y", home.y + 6.0, 0.25)
	_hand_tween.tween_property(_hand, "position:y", home.y, 0.25)


func _hide_hand() -> void:
	if _hand_tween != null:
		_hand_tween.kill()
	if _hand != null:
		_hand.visible = false


func _prize_row(prize_id: StringName, prize_name: String, remaining: int) -> Control:
	var state: int = 0
	if remaining <= 0:
		state = 3
	elif prize_id == &"legendary_pog":
		state = 2
	elif prize_id == &"rare_pog":
		state = 1
	var row: PanelContainer = PanelContainer.new()
	var box: StyleBoxTexture = StyleBoxTexture.new()
	box.texture = ART.prize_row_bg(state)
	box.set_texture_margin_all(8)
	box.content_margin_left = 12
	box.content_margin_right = 16
	box.content_margin_top = 3
	box.content_margin_bottom = 4
	row.add_theme_stylebox_override("panel", box)
	var h: HBoxContainer = HBoxContainer.new()
	h.add_theme_constant_override("separation", 12)
	var icon: TextureRect = _tex_rect(ART.prize_icon(prize_id), Vector2(64, 64))
	icon.modulate = Color(1, 1, 1, 0.5) if remaining <= 0 else Color.WHITE
	h.add_child(icon)
	var name_label: Label = Label.new()
	name_label.text = prize_name
	name_label.theme_type_variation = &"Heading"
	name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(name_label)
	var count: Label = Label.new()
	count.text = "x%d" % remaining
	count.theme_type_variation = &"Heading"  # same size as the name so the row stays short
	count.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(count)
	if remaining <= 0:
		for l: Label in [name_label, count]:
			l.add_theme_color_override("font_color", KantoTheme.BROWN.lightened(0.3))
	row.add_child(h)
	return row


func _tex_rect(tex: Texture2D, px_size: Vector2) -> TextureRect:
	var r: TextureRect = TextureRect.new()
	r.texture = tex
	r.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	r.stretch_mode = TextureRect.STRETCH_SCALE
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.custom_minimum_size = px_size
	r.size = px_size
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return r


func _fit_stage() -> void:
	var s: float = minf(size.x / STAGE_SIZE.x, size.y / STAGE_SIZE.y)
	var pos: Vector2 = (size - STAGE_SIZE * s) / 2.0
	_stage.scale = Vector2(s, s)
	_stage.position = pos
	if _overlay_stage != null:
		_overlay_stage.scale = Vector2(s, s)
		_overlay_stage.position = pos
