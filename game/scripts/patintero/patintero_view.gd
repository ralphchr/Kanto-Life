extends Control
## Patintero screen, VISUAL ONLY. No rules, no state beyond what is drawn.
## The backend calls the display methods below and listens to the three signals.
## API and sound ids: docs/assets/patintero.md.

signal role_chosen(is_attacker: bool)
signal leave_pressed
signal again_pressed

const Art := preload("res://scripts/art/patintero_art.gd")
const TILE: int = 32
const MOVE_TIME: float = 0.25
const FRAME_PAD: int = 6

var _cols: int = 7
var _rows: int = 13
var _scale: float = 1.0
var _is_attacker: bool = true

var _holder: Control
var _frame: ColorRect
var _court_root: Control
var _court_tex: TextureRect
var _center_lane: ColorRect
var _players: Node2D
var _fx: Node2D
var _cursor: Sprite2D
var _arrow: Sprite2D
var _sprites: Dictionary = {}  # id -> AnimatedSprite2D
var _states: Dictionary = {}  # id -> StringName
var _tweens: Dictionary = {}  # id -> Tween

var _hud: PanelContainer
var _hud_leave: Button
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
var _first_card: Button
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
	resized.connect(_fit_court)
	set_pips(3, 0, 0, 3)
	if get_tree().current_scene == self:
		show_role_select()


# ================================================================== public display API

## Draws the court tiles. Row 0 is the far end (finish), the last row is the start zone.
func build_court(cols: int, rows: int, line_rows: Array, center_col: int, center_min: int = 1, center_max: int = 11) -> void:
	_cols = cols
	_rows = rows
	for id: Variant in _sprites.keys():
		remove_player(int(id))
	_court_tex.texture = Art.court_texture(cols, rows, line_rows, center_col)
	# Rotate the painted floor clockwise. Players and HUD remain upright.
	_court_tex.rotation = PI / 2.0
	_court_tex.position = Vector2(rows * TILE, 0)
	# The center line covers the Patotot's legal tiles between the two safe zones.
	_center_lane.position = Vector2((rows - 1 - center_max) * TILE, center_col * TILE + 14)
	_center_lane.size = Vector2((center_max - center_min + 1) * TILE, 4)
	_fit_court()


func show_defender_name(title: String) -> void:
	_role_label.text = title.to_upper()
	_role_hint.text = "Guard the center line left and right." if title == "Patotot" else "Guard your line up and down."


func _fit_court() -> void:
	var px := Vector2(_rows * TILE, _cols * TILE)
	_hud.custom_minimum_size.x = maxf(290.0, size.x * 0.18)
	var room := size - Vector2(_hud.get_combined_minimum_size().x + 64, 44)
	_scale = maxf(0.1, minf(room.x / px.x, room.y / px.y))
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
		spr.scale = Vector2(1.12, 1.12)
		_players.add_child(spr)
		_sprites[id] = spr
	elif spr.get_meta(&"tile_target", target) != target:
		if _tweens.has(id) and (_tweens[id] as Tween).is_valid():
			(_tweens[id] as Tween).kill()
		var tween: Tween = create_tween()
		tween.tween_property(spr, "position", target, MOVE_TIME)
		tween.finished.connect(_settle.bind(id))
		_tweens[id] = tween
	spr.set_meta(&"tile_target", target)
	spr.z_index = col * 2 + (0 if state == &"tagged" else 1)
	_states[id] = state
	const SCREEN_FACING := {&"up": &"right", &"down": &"left", &"left": &"up", &"right": &"down"}
	var pose := state
	var movement: Tween = _tweens.get(id)
	if pose == &"idle" and movement != null and movement.is_running():
		pose = &"walk"
	_play(id, SCREEN_FACING.get(facing, &"down"), pose)


func remove_player(id: int) -> void:
	if _tweens.has(id) and (_tweens[id] as Tween).is_valid():
		(_tweens[id] as Tween).kill()
	_tweens.erase(id)
	_states.erase(id)
	var spr: AnimatedSprite2D = _sprites.get(id)
	if spr != null:
		if _arrow.get_parent() == spr:
			_arrow.reparent(_court_root, false)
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
	_reward_note.text = "wins left today" if wins_left > 0 else "no more payouts today"


## Attacker team pips (alive / tagged) and lines-crossed pips.
func set_pips(alive: int, tagged: int, lines_crossed: int, lines_total: int) -> void:
	_team_pips.texture = Art.team_pips(alive, tagged, &"attacker")
	_team_label.text = "Alive %d   Tagged %d" % [alive, tagged]
	_line_pips.texture = Art.line_pips(lines_crossed, lines_total)
	_line_label.text = "Linya %d / %d" % [lines_crossed, lines_total]


func show_tag_fx(col: int, row: int) -> void:
	_play_once(Art.tag_slap_frames(), _cell_pos(col, row) + Vector2(0, 4), 200)


func show_role_select() -> void:
	_result_overlay.visible = false
	_hud_leave.show()
	_role_overlay.visible = true
	_first_card.grab_focus()


func show_result(won: bool, reward_text: String) -> void:
	_hud_leave.hide()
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
	var tile_target: Vector2 = spr.get_meta(&"tile_target")
	_arrow.position = Vector2(0, 18 if tile_target.y < TILE else -19)
	_arrow.flip_v = tile_target.y < TILE
	if _arrow.get_parent() == spr:
		return
	if _arrow.get_parent() != null:
		_arrow.get_parent().remove_child(_arrow)
	spr.add_child(_arrow)
	_arrow.visible = true


func show_dust(col: int, row: int) -> void:
	_play_once(Art.dust_puff_frames(), _cell_pos(col, row) + Vector2(0, 8), 50)


func show_finish_flash(row: int) -> void:
	var center := Vector2(_cell_pos(0, row).x, _cols * TILE / 2.0)
	_play_once(Art.finish_flash_frames(_cols * TILE), center, 150, PI / 2.0)


## Tile cursor for valid / blocked moves. Call hide_cursor() to remove.
func show_cursor(col: int, row: int, valid: bool) -> void:
	_cursor.texture = Art.cursor_texture(valid)
	_cursor.position = _cell_pos(col, row) + Vector2(0, 2)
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
	show_result(false, "You lose! Try again.")


# ================================================================== internals

func _cell_pos(col: int, row: int) -> Vector2:
	return Vector2((_rows - 1 - row) * TILE + 16, col * TILE + 14)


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
	if _states.get(id) in [&"walk", &"idle"]:
		_states[id] = &"idle"
		_play(id, spr.get_meta(&"facing", &"down"), &"idle")


func _play_once(frames: SpriteFrames, pos: Vector2, z: int, angle: float = 0.0) -> void:
	var fx: AnimatedSprite2D = AnimatedSprite2D.new()
	fx.sprite_frames = frames
	fx.position = pos
	fx.rotation = angle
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
	_role_hint.text = "Reach the finish and return. The Patotot guards the center line." if attacker else "Stay on your line and tag the runners."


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
	_holder.size_flags_vertical = Control.SIZE_SHRINK_CENTER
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
	_center_lane = ColorRect.new()
	_center_lane.color = Art.CHALK
	_center_lane.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_court_root.add_child(_center_lane)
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
	_court_root.add_child(_arrow)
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
	reward_row.add_child(PixelIcons.rect("peso", 2))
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
	_hud_leave = Button.new()
	_hud_leave.theme_type_variation = &"TealButton"
	_hud_leave.text = "Leave court"
	_hud_leave.icon = Art.whistle_icon(2)
	_hud_leave.pressed.connect(func() -> void: leave_pressed.emit())
	col.add_child(_hud_leave)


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
	var head: Label = _label("Choose your role", &"Title")
	head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(head)
	var cards: HBoxContainer = HBoxContainer.new()
	cards.add_theme_constant_override("separation", 28)
	col.add_child(cards)
	for attacker: bool in [true, false]:
		var card := Button.new()
		card.custom_minimum_size = Vector2(280, 340)
		card.icon = Art.role_card(attacker)
		card.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
		card.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		card.text = "Run across and back" if attacker else "Guard a chalk line"
		card.accessibility_name = "Play as attacker" if attacker else "Play as defender"
		card.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		card.focus_mode = Control.FOCUS_ALL
		card.pressed.connect(_choose.bind(attacker))
		cards.add_child(card)
		if attacker:
			_first_card = card
	var back: Button = Button.new()
	back.theme_type_variation = &"TealButton"
	back.text = "Leave court"
	back.pressed.connect(func() -> void: leave_pressed.emit())
	col.add_child(back)


func _choose(attacker: bool) -> void:
	_set_role(attacker)
	_role_overlay.visible = false
	role_chosen.emit(attacker)


func _build_result_overlay() -> void:
	_result_overlay = _build_overlay()
	# A fixed-size card keeps both click targets in place as the banner and reward change.
	var card := Panel.new()
	_result_overlay.add_child(card)
	card.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	card.offset_left = -280
	card.offset_right = 280
	card.offset_top = -165
	card.offset_bottom = 165
	_banner = _tex_rect(Art.result_banner(true), Vector2(480, 144))
	_banner.position = Vector2(40, 14)
	card.add_child(_banner)
	_result_text = _label("", &"Heading")
	_result_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_result_text.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_result_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_result_text.position = Vector2(16, 162)
	_result_text.size = Vector2(528, 76)
	_result_text.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(_result_text)
	_again_button = Button.new()
	_again_button.text = "Play Again!"
	_again_button.position = Vector2(16, 244)
	_again_button.size = Vector2(256, 70)
	_again_button.pressed.connect(func() -> void:
		_result_overlay.visible = false
		again_pressed.emit())
	card.add_child(_again_button)
	var leave: Button = Button.new()
	leave.theme_type_variation = &"TealButton"
	leave.text = "Leave court"
	leave.position = Vector2(288, 244)
	leave.size = _again_button.size
	leave.pressed.connect(func() -> void: leave_pressed.emit())
	card.add_child(leave)
