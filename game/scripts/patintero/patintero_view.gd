extends Control
## Patintero screen, VISUAL ONLY. No rules, no state beyond what is drawn.
## The backend calls the display methods below and listens to the three signals.
## API and sound ids: docs/assets/patintero.md.

signal role_chosen(is_attacker: bool)
signal leave_pressed
signal again_pressed

const Art := preload("res://scripts/art/patintero_art.gd")
const TILE: int = 32
const MOVE_TIME: float = 0.14  # one backend tick is 150 ms
const FRAME_PAD: int = 6

var _cols: int = 7
var _rows: int = 13
var _scale: float = 1.0
var _is_attacker: bool = true

var _holder: Control
var _frame: ColorRect
var _court_root: Control
var _court_tex: TextureRect
var _players: Node2D
var _fx: Node2D
var _cursor: Sprite2D
var _arrow: Sprite2D
var _sprites: Dictionary = {}  # id -> AnimatedSprite2D
var _states: Dictionary = {}  # id -> StringName
var _tweens: Dictionary = {}  # id -> Tween

var _hud: PanelContainer
var _badge: TextureRect
var _role_label: Label
var _role_hint: Label
var _timer_label: Label
var _clock: TextureRect
var _reward_amount: Label
var _reward_left: Label
var _reward_note: Label
var _team_pips: TextureRect
var _team_label: Label
var _line_pips: TextureRect
var _line_label: Label
var _role_overlay: Control
var _first_card: TextureButton
var _result_overlay: Control
var _banner: TextureRect
var _result_text: Label
var _again_button: Button


func _ready() -> void:
	KantoTheme.apply(self)
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_build_background()
	_build_layout()
	_build_role_overlay()
	_build_result_overlay()
	set_timer(90)
	set_reward(20, 3)
	_set_role(true)
	build_court(7, 13, [3, 6, 9], 3)
	set_pips(3, 0, 0, 3)
	if get_tree().current_scene == self:
		show_role_select()


# ================================================================== public display API

## Draws the court tiles. Row 0 is the far end (finish), the last row is the start zone.
func build_court(cols: int, rows: int, line_rows: Array, center_col: int) -> void:
	_cols = cols
	_rows = rows
	for id: Variant in _sprites.keys():
		remove_player(int(id))
	_scale = minf(1.5, floorf((get_viewport_rect().size.y - 48.0) / (rows * TILE + FRAME_PAD * 2) * 4.0) / 4.0)
	_scale = maxf(_scale, 1.0)
	var px: Vector2 = Vector2(cols * TILE, rows * TILE)
	_court_tex.texture = Art.court_texture(cols, rows, line_rows, center_col)
	_court_root.custom_minimum_size = px
	_court_root.size = px
	_court_root.scale = Vector2(_scale, _scale)
	_court_root.position = Vector2(FRAME_PAD, FRAME_PAD)
	_holder.custom_minimum_size = px * _scale + Vector2(FRAME_PAD, FRAME_PAD) * 2.0
	_holder.size = _holder.custom_minimum_size


## Puts (or moves) one player on a tile. team: &"attacker" / &"defender".
## facing: &"up" / &"down" / &"left" / &"right". state: &"idle" / &"walk" / &"tagged" / &"crossing" / &"cheer".
func place_player(id: int, team: StringName, col: int, row: int, facing: StringName, state: StringName) -> void:
	var spr: AnimatedSprite2D = _sprites.get(id)
	var target: Vector2 = _cell_pos(col, row)
	if spr == null:
		spr = AnimatedSprite2D.new()
		var variation: int = id % Art.variation_count(team)
		spr.sprite_frames = Art.character_frames(team, variation)
		spr.set_meta(&"team", team)
		spr.position = target
		_players.add_child(spr)
		_sprites[id] = spr
	elif spr.position != target:
		if _tweens.has(id) and (_tweens[id] as Tween).is_valid():
			(_tweens[id] as Tween).kill()
		var tween: Tween = create_tween()
		tween.tween_property(spr, "position", target, MOVE_TIME)
		tween.finished.connect(_settle.bind(id))
		_tweens[id] = tween
	spr.z_index = row * 2 + (0 if state == &"tagged" else 1)
	_states[id] = state
	_play(id, facing, state)


func remove_player(id: int) -> void:
	if _tweens.has(id) and (_tweens[id] as Tween).is_valid():
		(_tweens[id] as Tween).kill()
	_tweens.erase(id)
	_states.erase(id)
	var spr: AnimatedSprite2D = _sprites.get(id)
	if spr != null:
		if _arrow.get_parent() == spr:
			spr.remove_child(_arrow)
			_arrow.visible = false
		spr.queue_free()
	_sprites.erase(id)


## Seconds left as M:SS. Red and bouncing in the last 10 seconds.
func set_timer(seconds: int) -> void:
	_timer_label.text = "%d:%02d" % [seconds / 60, seconds % 60]
	var urgent: bool = seconds <= 10
	_timer_label.add_theme_color_override("font_color", KantoTheme.BAD if urgent else KantoTheme.INK)
	if urgent:
		_timer_label.pivot_offset = _timer_label.size / 2.0
		var tween: Tween = create_tween()
		tween.tween_property(_timer_label, "scale", Vector2(1.18, 1.18), 0.08)
		tween.tween_property(_timer_label, "scale", Vector2.ONE, 0.12)


## Pesos per win and how many paid wins are left today.
func set_reward(pesos: int, wins_left: int) -> void:
	_reward_amount.text = str(pesos)
	_reward_left.text = "x %d" % wins_left
	_reward_left.add_theme_color_override("font_color", KantoTheme.INK if wins_left > 0 else KantoTheme.BAD)
	_reward_note.text = "panalo pa ngayong araw" if wins_left > 0 else "wala nang bayad ngayon"


## Attacker team pips (alive / tagged) and lines-crossed pips.
func set_pips(alive: int, tagged: int, lines_crossed: int, lines_total: int) -> void:
	_team_pips.texture = Art.team_pips(alive, tagged, &"attacker")
	_team_label.text = "Buhay %d   Taya %d" % [alive, tagged]
	_line_pips.texture = Art.line_pips(lines_crossed, lines_total)
	_line_label.text = "Linya %d / %d" % [lines_crossed, lines_total]


func show_tag_fx(col: int, row: int) -> void:
	_play_once(Art.tag_slap_frames(), _cell_pos(col, row) + Vector2(0, 4), 200)


func show_role_select() -> void:
	_result_overlay.visible = false
	_role_overlay.visible = true
	_first_card.grab_focus()


func show_result(won: bool, reward_text: String) -> void:
	_banner.texture = Art.result_banner(won)
	_result_text.text = reward_text
	_result_overlay.visible = true
	_again_button.grab_focus()
	var winner: StringName = &"attacker" if (won == _is_attacker) else &"defender"
	for id: Variant in _sprites.keys():
		var spr: AnimatedSprite2D = _sprites[id]
		if spr.get_meta(&"team") == winner and _states.get(id) != &"tagged":
			spr.play(&"cheer")
	_banner.pivot_offset = _banner.size / 2.0
	_banner.scale = Vector2(0.4, 0.4)
	create_tween().tween_property(_banner, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


# Optional extras for the backend (assets exist, so they get a one-line hook each).

## Gold arrow above the player's own character.
func set_my_player(id: int) -> void:
	var spr: AnimatedSprite2D = _sprites.get(id)
	if spr == null:
		return
	if _arrow.get_parent() != null:
		_arrow.get_parent().remove_child(_arrow)
	spr.add_child(_arrow)
	_arrow.position = Vector2(0, -19)
	_arrow.visible = true


func show_dust(col: int, row: int) -> void:
	_play_once(Art.dust_puff_frames(), _cell_pos(col, row) + Vector2(0, 8), 50)


func show_finish_flash(row: int) -> void:
	_play_once(Art.finish_flash_frames(_cols * TILE), Vector2(_cols * TILE / 2.0, row * TILE + 16), 150)


## Tile cursor for valid / blocked moves. Call hide_cursor() to remove.
func show_cursor(col: int, row: int, valid: bool) -> void:
	_cursor.texture = Art.cursor_texture(valid)
	_cursor.position = Vector2(col * TILE + 16, row * TILE + 16)
	_cursor.visible = true


func hide_cursor() -> void:
	_cursor.visible = false


## Self-test: builds a court, moves some players, tags one, shows the result.
func demo() -> void:
	build_court(7, 13, [3, 6, 9], 3)
	_set_role(true)
	set_timer(74)
	set_reward(20, 3)
	set_pips(3, 0, 0, 3)
	for i: int in range(3):
		place_player(1 + i, &"attacker", 1 + i * 2, 12, &"up", &"idle")
	var defenders: Array[Vector2i] = [Vector2i(1, 3), Vector2i(5, 6), Vector2i(3, 9), Vector2i(3, 6)]
	for i: int in range(defenders.size()):
		place_player(11 + i, &"defender", defenders[i].x, defenders[i].y, &"down", &"idle")
	set_my_player(2)
	await get_tree().create_timer(0.4).timeout
	for step: int in range(1, 4):
		for i: int in range(3):
			place_player(1 + i, &"attacker", 1 + i * 2, 12 - step, &"up", &"walk")
		await get_tree().create_timer(0.16).timeout
	place_player(1, &"attacker", 1, 8, &"up", &"crossing")
	show_dust(1, 9)
	set_pips(3, 0, 1, 3)
	await get_tree().create_timer(0.4).timeout
	place_player(3, &"attacker", 5, 8, &"up", &"tagged")
	place_player(14, &"defender", 5, 8, &"down", &"idle")
	show_tag_fx(5, 8)
	set_pips(2, 1, 1, 3)
	set_timer(9)
	await get_tree().create_timer(0.8).timeout
	show_result(false, "Talo! Subukan ulit.")


# ================================================================== internals

func _cell_pos(col: int, row: int) -> Vector2:
	return Vector2(col * TILE + 16, row * TILE + 11)


func _play(id: int, facing: StringName, state: StringName) -> void:
	var spr: AnimatedSprite2D = _sprites[id]
	var dir: StringName = facing if Art.DIRS.has(facing) else &"down"
	var anim: StringName = &"idle_down"
	match state:
		&"tagged", &"cheer":
			anim = state
		&"walk", &"crossing", &"idle":
			anim = StringName("%s_%s" % [state, dir])
		_:
			anim = StringName("idle_%s" % dir)
	spr.set_meta(&"facing", dir)
	if spr.animation != anim or not spr.is_playing():
		spr.play(anim)


func _settle(id: int) -> void:
	var spr: AnimatedSprite2D = _sprites.get(id)
	if spr == null:
		return
	if _states.get(id) == &"walk":
		_states[id] = &"idle"
		_play(id, spr.get_meta(&"facing", &"down"), &"idle")


func _play_once(frames: SpriteFrames, pos: Vector2, z: int) -> void:
	var fx: AnimatedSprite2D = AnimatedSprite2D.new()
	fx.sprite_frames = frames
	fx.position = pos
	fx.z_index = z
	_fx.add_child(fx)
	fx.animation_finished.connect(fx.queue_free)
	fx.play(&"default")


func _label(text: String, variation: StringName = &"") -> Label:
	var l: Label = Label.new()
	l.text = text
	if variation != &"":
		l.theme_type_variation = variation
	return l


func _panel(variation: StringName = &"") -> PanelContainer:
	var p: PanelContainer = PanelContainer.new()
	if variation != &"":
		p.theme_type_variation = variation
	return p


func _tex_rect(tex: Texture2D, min_size: Vector2 = Vector2.ZERO) -> TextureRect:
	var r: TextureRect = TextureRect.new()
	r.texture = tex
	r.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED if min_size == Vector2.ZERO else TextureRect.STRETCH_SCALE
	if min_size != Vector2.ZERO:
		r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		r.custom_minimum_size = min_size
	r.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return r


func _set_role(attacker: bool) -> void:
	_is_attacker = attacker
	_badge.texture = Art.role_badge(attacker)
	_role_label.text = "ATTACKER" if attacker else "DEFENDER"
	_role_hint.text = "Tumawid sa 3 linya, tapos balik!" if attacker else "Bantayan ang linya, taya sila!"


func _build_background() -> void:
	var bg: TextureRect = TextureRect.new()
	bg.texture = Art.backdrop_tile()
	bg.stretch_mode = TextureRect.STRETCH_TILE
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)
	var shade: ColorRect = ColorRect.new()
	shade.color = Color(KantoTheme.INK, 0.28)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(shade)


func _build_layout() -> void:
	var center: CenterContainer = CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 28)
	center.add_child(row)

	_holder = Control.new()
	row.add_child(_holder)
	var shadow: ColorRect = ColorRect.new()
	shadow.color = Color(KantoTheme.INK, 0.45)
	shadow.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shadow.offset_left = 5
	shadow.offset_top = 5
	shadow.offset_right = 5
	shadow.offset_bottom = 5
	_holder.add_child(shadow)
	_frame = ColorRect.new()
	_frame.color = KantoTheme.INK
	_frame.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_holder.add_child(_frame)
	_court_root = Control.new()
	_court_root.clip_contents = true
	_holder.add_child(_court_root)
	_court_tex = TextureRect.new()
	_court_tex.stretch_mode = TextureRect.STRETCH_KEEP
	_court_tex.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_court_root.add_child(_court_tex)
	_players = Node2D.new()
	_players.y_sort_enabled = false
	_court_root.add_child(_players)
	_fx = Node2D.new()
	_court_root.add_child(_fx)
	_cursor = Sprite2D.new()
	_cursor.visible = false
	_cursor.z_index = 90
	_court_root.add_child(_cursor)
	_arrow = Sprite2D.new()
	_arrow.texture = Art.player_arrow()
	_arrow.visible = false
	_arrow.z_index = 120
	var bob: Tween = create_tween().set_loops()
	bob.tween_property(_arrow, "offset", Vector2(0, -3), 0.35)
	bob.tween_property(_arrow, "offset", Vector2(0, 0), 0.35)

	_hud = _panel()
	_hud.custom_minimum_size = Vector2(290, 0)
	row.add_child(_hud)
	var col: VBoxContainer = VBoxContainer.new()
	col.add_theme_constant_override("separation", 10)
	_hud.add_child(col)

	var title: PanelContainer = _panel(&"Banner")
	title.add_child(_label("PATINTERO", &"OnBar"))
	(title.get_child(0) as Label).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(title)

	var role_panel: PanelContainer = _panel(&"Dark")
	var role_row: HBoxContainer = HBoxContainer.new()
	role_row.add_theme_constant_override("separation", 10)
	role_panel.add_child(role_row)
	_badge = _tex_rect(Art.role_badge(true))
	role_row.add_child(_badge)
	var role_text: VBoxContainer = VBoxContainer.new()
	role_text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	role_text.alignment = BoxContainer.ALIGNMENT_CENTER
	role_row.add_child(role_text)
	_role_label = _label("ATTACKER", &"Heading")
	_role_label.add_theme_color_override("font_color", KantoTheme.CREAM)
	role_text.add_child(_role_label)
	_role_hint = _label("", &"OnDark")
	_role_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_role_hint.custom_minimum_size = Vector2(170, 0)
	role_text.add_child(_role_hint)
	col.add_child(role_panel)

	var timer_panel: PanelContainer = _panel(&"Inset")
	var timer_row: HBoxContainer = HBoxContainer.new()
	timer_row.alignment = BoxContainer.ALIGNMENT_CENTER
	timer_row.add_theme_constant_override("separation", 12)
	timer_panel.add_child(timer_row)
	_clock = _tex_rect(Art.clock_icon(3))
	timer_row.add_child(_clock)
	_timer_label = _label("1:30", &"Title")
	_timer_label.add_theme_font_size_override("font_size", 56)
	timer_row.add_child(_timer_label)
	col.add_child(timer_panel)

	var reward_panel: PanelContainer = _panel(&"Inset")
	var reward_col: VBoxContainer = VBoxContainer.new()
	reward_panel.add_child(reward_col)
	var reward_row: HBoxContainer = HBoxContainer.new()
	reward_row.alignment = BoxContainer.ALIGNMENT_CENTER
	reward_row.add_theme_constant_override("separation", 8)
	reward_col.add_child(reward_row)
	reward_row.add_child(PixelIcons.rect("coin", 4))
	_reward_amount = _label("20", &"Title")
	reward_row.add_child(_reward_amount)
	_reward_left = _label("x 3", &"Heading")
	reward_row.add_child(_reward_left)
	_reward_note = _label("", &"Hint")
	_reward_note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	reward_col.add_child(_reward_note)
	col.add_child(reward_panel)

	var pips_panel: PanelContainer = _panel(&"Inset")
	var pips_col: VBoxContainer = VBoxContainer.new()
	pips_col.add_theme_constant_override("separation", 4)
	pips_panel.add_child(pips_col)
	_team_label = _label("", &"Hint")
	pips_col.add_child(_team_label)
	_team_pips = _tex_rect(Art.team_pips(3, 0, &"attacker"))
	_team_pips.stretch_mode = TextureRect.STRETCH_KEEP
	pips_col.add_child(_team_pips)
	_line_label = _label("", &"Hint")
	pips_col.add_child(_line_label)
	_line_pips = _tex_rect(Art.line_pips(0, 3))
	_line_pips.stretch_mode = TextureRect.STRETCH_KEEP
	pips_col.add_child(_line_pips)
	col.add_child(pips_panel)

	var spacer: Control = Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_child(spacer)
	var leave: Button = Button.new()
	leave.theme_type_variation = &"TealButton"
	leave.text = "Umalis"
	leave.icon = Art.whistle_icon(2)
	leave.pressed.connect(func() -> void: leave_pressed.emit())
	col.add_child(leave)


func _build_overlay() -> Control:
	var overlay: Control = Control.new()
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.visible = false
	overlay.z_index = 300  # above every court sprite (they use z_index)
	add_child(overlay)
	var dim: ColorRect = ColorRect.new()
	dim.color = Color(KantoTheme.INK, 0.72)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.add_child(dim)
	return overlay


func _build_role_overlay() -> void:
	_role_overlay = _build_overlay()
	var center: CenterContainer = CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_role_overlay.add_child(center)
	var panel: PanelContainer = _panel()
	center.add_child(panel)
	var col: VBoxContainer = VBoxContainer.new()
	col.add_theme_constant_override("separation", 12)
	panel.add_child(col)
	var head: Label = _label("Pumili ng Role!", &"Title")
	head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(head)
	var sub: Label = _label("Patintero: tumawid sa linya o bantayan ito", &"Hint")
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(sub)
	var cards: HBoxContainer = HBoxContainer.new()
	cards.add_theme_constant_override("separation", 28)
	col.add_child(cards)
	for attacker: bool in [true, false]:
		var card_col: VBoxContainer = VBoxContainer.new()
		card_col.add_theme_constant_override("separation", 8)
		cards.add_child(card_col)
		var card: TextureButton = TextureButton.new()
		card.texture_normal = Art.role_card(attacker)
		card.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		card.focus_mode = Control.FOCUS_ALL
		card.mouse_entered.connect(card.grab_focus)
		card.focus_entered.connect(_pop.bind(card, true))
		card.focus_exited.connect(_pop.bind(card, false))
		card.pressed.connect(_choose.bind(attacker))
		card.pivot_offset = card.texture_normal.get_size() / 2.0
		card_col.add_child(card)
		if attacker:
			_first_card = card
		var desc: Label = _label("Tumawid sa 3 linya,
tapos balik!" if attacker else "Bantayan ang linya,
tamaan sila!", &"Hint")
		desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		desc.custom_minimum_size = Vector2(208, 0)
		desc.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		card_col.add_child(desc)
		var button: Button = Button.new()
		button.text = "Maglaro bilang Attacker" if attacker else "Maglaro bilang Defender"
		button.pressed.connect(_choose.bind(attacker))
		card_col.add_child(button)
	var back: Button = Button.new()
	back.theme_type_variation = &"TealButton"
	back.text = "Umalis"
	back.pressed.connect(func() -> void: leave_pressed.emit())
	col.add_child(back)


func _pop(card: TextureButton, up: bool) -> void:
	card.modulate = Color(1.12, 1.12, 1.12) if up else Color.WHITE


func _choose(attacker: bool) -> void:
	_set_role(attacker)
	_role_overlay.visible = false
	role_chosen.emit(attacker)


func _build_result_overlay() -> void:
	_result_overlay = _build_overlay()
	var center: CenterContainer = CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_result_overlay.add_child(center)
	var col: VBoxContainer = VBoxContainer.new()
	col.add_theme_constant_override("separation", 16)
	center.add_child(col)
	_banner = _tex_rect(Art.result_banner(true), Vector2(480, 144))
	col.add_child(_banner)
	var panel: PanelContainer = _panel()
	col.add_child(panel)
	var inner: VBoxContainer = VBoxContainer.new()
	inner.add_theme_constant_override("separation", 12)
	panel.add_child(inner)
	_result_text = _label("", &"Heading")
	_result_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	inner.add_child(_result_text)
	var buttons: HBoxContainer = HBoxContainer.new()
	buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	buttons.add_theme_constant_override("separation", 16)
	inner.add_child(buttons)
	_again_button = Button.new()
	_again_button.text = "Ulit!"
	_again_button.custom_minimum_size = Vector2(150, 0)
	_again_button.pressed.connect(func() -> void:
		_result_overlay.visible = false
		again_pressed.emit())
	buttons.add_child(_again_button)
	var leave: Button = Button.new()
	leave.theme_type_variation = &"TealButton"
	leave.text = "Umalis"
	leave.custom_minimum_size = Vector2(150, 0)
	leave.pressed.connect(func() -> void: leave_pressed.emit())
	buttons.add_child(leave)
