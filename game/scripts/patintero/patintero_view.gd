extends Control
## Patintero screen, VISUAL ONLY. No rules, no state beyond what is drawn.
## The backend calls the display methods below and listens to the three signals.
## API and sound ids: docs/assets/patintero.md.

signal role_chosen(is_attacker: bool)
signal leave_pressed
signal again_pressed

const Art := preload("res://scripts/art/patintero_art.gd")
const TILE: int = 32
const MOVE_TIME: float = 0.32  # glides smoothly across the 450 ms player step cadence (150 ms * 3 ticks)
const PREVIEW_TIME: float = 0.08  # was 0.06
const BANNER_IN_TIME: float = 0.34  # was 0.25
const DIR_RIGHT: int = 1  # same numbers as patintero_screen.gd (screen directions)
const DIR_LEFT: int = 2
const DIR_UP: int = 3
const DIR_DOWN: int = 4
const ROLE_TEXT_SIZE: int = 28
const LABEL_SIZE: int = 26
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

var _court_slot: Control
var _info_row: HBoxContainer
var _marks: Control
var _start_label: Label
var _finish_label: Label
var _keys_hint: Label
var _role_card: PanelContainer
var _my_id: int = -1
var _my_patotot: bool = false
var _hud_leave: Button
var _badge: TextureRect
var _role_label: Label
var _role_hint: Label
var _timer_label: Label
var _clock: TextureRect
var _reward_amount: Label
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
	_draw_marks(line_rows, center_col, center_min, center_max)
	_fit_court()


func show_defender_name(title: String) -> void:
	_my_patotot = title == "Patotot"
	_role_label.text = "YOU GUARD: %s" % title.to_upper()
	_role_hint.text = "Slide left and right along the center line. Touch a runner to tag them." if _my_patotot else "Slide up and down along your line. Touch a runner to tag them."
	_keys_hint.text = "Slide along your line to block the runners." 


func _fit_court() -> void:
	var px := Vector2(_rows * TILE, _cols * TILE)
	var caption_h: float = 44.0
	var room := Vector2(_court_slot.size.x - 24.0, _court_slot.size.y - caption_h - 8.0) - Vector2(FRAME_PAD, FRAME_PAD) * 2.0
	_scale = maxf(0.1, minf(room.x / px.x, room.y / px.y))
	_court_root.custom_minimum_size = px
	_court_root.size = px
	_court_root.scale = Vector2(_scale, _scale)
	_court_root.position = Vector2(FRAME_PAD, FRAME_PAD)
	_holder.custom_minimum_size = px * _scale + Vector2(FRAME_PAD, FRAME_PAD) * 2.0
	_holder.size = _holder.custom_minimum_size
	_holder.position = Vector2((_court_slot.size.x - _holder.size.x) * 0.5, caption_h + (_court_slot.size.y - caption_h - _holder.size.y) * 0.5)
	_start_label.position = _holder.position + Vector2(0, -caption_h)
	_start_label.size = Vector2(_holder.size.x * 0.5, caption_h)
	_finish_label.position = _holder.position + Vector2(_holder.size.x * 0.5, -caption_h)
	_finish_label.size = Vector2(_holder.size.x * 0.5, caption_h)


## Chalk lines drawn over the floor: ink edge + white chalk, so every line to cross is easy to see.
func _draw_marks(line_rows: Array, center_col: int, center_min: int, center_max: int) -> void:
	for c: Node in _marks.get_children():
		c.queue_free()
	var tint := ColorRect.new()
	tint.color = Color(KantoTheme.INK, 0.22)
	tint.size = Vector2(_rows * TILE, _cols * TILE)
	tint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_marks.add_child(tint)
	for r: Variant in line_rows:
		var x: float = (_rows - 1 - int(r)) * TILE + 16
		_mark_bar(Rect2(x - 4, 0, 8, _cols * TILE), KantoTheme.INK)
		_mark_bar(Rect2(x - 2, 0, 4, _cols * TILE), Art.CHALK)
	_mark_bar(Rect2((_rows - 1 - center_max) * TILE - 2, center_col * TILE + 12, (center_max - center_min + 1) * TILE + 4, 8), KantoTheme.INK)


func _mark_bar(rect: Rect2, color: Color) -> void:
	var bar := ColorRect.new()
	bar.color = color
	bar.position = rect.position
	bar.size = rect.size
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_marks.add_child(bar)


## Instant feedback for a key press: nudges the player's own sprite one tile toward `dir` (a screen direction)
## before the next rule tick. The rules still decide; the next snapshot moves the sprite to the real tile.
func preview_move(dir: int) -> void:
	var spr: AnimatedSprite2D = _sprites.get(_my_id)
	if spr == null or _states.get(_my_id) == &"tagged":
		return
	var step := Vector2.ZERO
	var facing: StringName = &"down"
	match dir:
		DIR_RIGHT:
			step = Vector2(TILE, 0)
			facing = &"right"
		DIR_LEFT:
			step = Vector2(-TILE, 0)
			facing = &"left"
		DIR_UP:
			step = Vector2(0, -TILE)
			facing = &"up"
		DIR_DOWN:
			step = Vector2(0, TILE)
			facing = &"down"
		_:
			return
	if not _is_attacker and (step.x != 0.0) != _my_patotot:
		return  # defenders only slide along their own line
	var truth: Vector2 = spr.get_meta(&"tile_target", spr.position)
	var target: Vector2 = truth + step
	if target.x < 16 or target.x > _rows * TILE - 16 or target.y < 14 or target.y > _cols * TILE - 18:
		return
	if _tweens.has(_my_id) and (_tweens[_my_id] as Tween).is_valid():
		(_tweens[_my_id] as Tween).kill()
	var tween: Tween = create_tween()
	tween.tween_property(spr, "position", target, PREVIEW_TIME)
	_tweens[_my_id] = tween
	_play(_my_id, facing, &"walk")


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
	@warning_ignore("integer_division")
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
	_reward_amount.text = "Win = %d pesos" % pesos
	_reward_note.text = "%d paid wins left today" % wins_left if wins_left > 0 else "No more pay today"
	_reward_note.add_theme_color_override("font_color", KantoTheme.INK if wins_left > 0 else KantoTheme.BAD)


## Attacker team pips (alive / tagged) and lines-crossed pips.
func set_pips(alive: int, tagged: int, lines_crossed: int, lines_total: int) -> void:
	_team_pips.texture = Art.team_pips(alive, tagged, &"attacker")
	_team_label.text = "Runners safe %d, tagged %d" % [alive, tagged]
	_line_pips.texture = Art.line_pips(lines_crossed, lines_total)
	_line_label.text = "Lines crossed %d of %d" % [lines_crossed, lines_total]
	_team_pips.custom_minimum_size = _team_pips.texture.get_size() * 2.0
	_line_pips.custom_minimum_size = _line_pips.texture.get_size() * 2.0


func show_tag_fx(col: int, row: int) -> void:
	_play_once(Art.tag_slap_frames(), _cell_pos(col, row) + Vector2(0, 4), 130)


func show_role_select() -> void:
	_result_overlay.visible = false
	_hud_leave.show()
	_role_overlay.visible = true
	PanelAnim.pop_in(_role_overlay)
	_first_card.grab_focus()


func restore_overlay_focus() -> void:
	if _role_overlay != null and _role_overlay.visible and _first_card != null and _first_card.is_visible_in_tree():
		_first_card.grab_focus()
	elif _result_overlay != null and _result_overlay.visible and _again_button != null and _again_button.is_visible_in_tree():
		_again_button.grab_focus()


func show_result(won: bool, reward_text: String) -> void:
	_hud_leave.hide()
	_banner.texture = Art.result_banner(won)
	_result_text.text = reward_text
	_result_overlay.visible = true
	PanelAnim.pop_in(_result_overlay)
	_again_button.grab_focus()
	var winner: StringName = &"attacker" if (won == _is_attacker) else &"defender"
	for id: Variant in _sprites.keys():
		var spr: AnimatedSprite2D = _sprites[id]
		if spr.get_meta(&"team") == winner and _states.get(id) != &"tagged":
			spr.play(&"cheer")
	if not PanelAnim.reduced_motion():
		_banner.pivot_offset = _banner.size / 2.0
		_banner.scale = Vector2(0.45, 0.45)
		var btw: Tween = create_tween()
		btw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
		btw.tween_property(_banner, "scale", Vector2.ONE, BANNER_IN_TIME).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


# Optional extras for the backend (assets exist, so they get a one-line hook each).

## Gold arrow above the player's own character.
func set_my_player(id: int) -> void:
	_my_id = id
	var spr: AnimatedSprite2D = _sprites.get(id)
	if spr == null:
		return
	var tile_target: Vector2 = spr.get_meta(&"tile_target")
	_arrow.scale = Vector2(1.3, 1.3)
	_arrow.position = Vector2(0, 22 if tile_target.y < TILE else -23)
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
	_play_once(Art.finish_flash_frames(_cols * TILE), center, 110, PI / 2.0)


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
	if variation == &"Title" or variation == &"Heading":
		l.add_theme_font_override("font", KantoTheme.font_ui())
	else:
		l.add_theme_font_override("font", KantoTheme.font_ui_semibold())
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
	_role_label.text = "YOU ARE A RUNNER" if attacker else "YOU ARE A GUARD"
	_role_hint.text = "Run right to the finish, then come back. Do not get tagged!" if attacker else "Stay on your line and tag the runners."
	_keys_hint.text = "Right = toward the finish. Left = back." if attacker else "Slide along your line to block the runners."
	_role_card.add_theme_stylebox_override("panel", KantoTheme.box(Art.ATTACK if attacker else Art.DEFEND, 4, 14))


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
	var margin: MarginContainer = MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side: String in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 24)
	add_child(margin)
	var page: VBoxContainer = VBoxContainer.new()
	page.add_theme_constant_override("separation", 14)
	margin.add_child(page)

	_build_info_bar(page)

	_court_slot = Control.new()
	_court_slot.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_court_slot.resized.connect(_fit_court)
	page.add_child(_court_slot)
	_start_label = _caption("START", HORIZONTAL_ALIGNMENT_LEFT)
	_finish_label = _caption("FINISH (checkered line)", HORIZONTAL_ALIGNMENT_RIGHT)
	_build_court_nodes()

	_build_key_bar(page)


## White text with an ink outline, readable on the dark backdrop.
func _caption(text: String, align: HorizontalAlignment) -> Label:
	var l: Label = _label(text, &"Heading")
	l.horizontal_alignment = align
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", 30)
	l.add_theme_color_override("font_color", Color.WHITE)
	l.add_theme_color_override("font_outline_color", KantoTheme.INK)
	l.add_theme_constant_override("outline_size", 8)
	_court_slot.add_child(l)
	return l


func _build_court_nodes() -> void:
	_holder = Control.new()
	_court_slot.add_child(_holder)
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
	_marks = Control.new()
	_marks.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_court_root.add_child(_marks)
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
	_cursor.z_index = 70
	_court_root.add_child(_cursor)
	_arrow = Sprite2D.new()
	_arrow.texture = Art.player_arrow()
	_arrow.visible = false
	_arrow.z_index = 90
	_court_root.add_child(_arrow)
	var bob: Tween = create_tween().set_loops()
	bob.tween_property(_arrow, "offset", Vector2(0, -3), 0.35)
	bob.tween_property(_arrow, "offset", Vector2(0, 0), 0.35)


## A paper sticker card with a small heading line and a body.
func _card(fill: Color, heading: String) -> VBoxContainer:
	var p: PanelContainer = PanelContainer.new()
	p.add_theme_stylebox_override("panel", KantoTheme.box(fill, 4, 14))
	_info_row.add_child(p)
	var col: VBoxContainer = VBoxContainer.new()
	col.add_theme_constant_override("separation", 4)
	p.add_child(col)
	if heading != "":
		var h: Label = _label(heading, &"Heading")
		h.add_theme_font_size_override("font_size", LABEL_SIZE)
		col.add_child(h)
	return col


func _build_info_bar(page: VBoxContainer) -> void:
	_info_row = HBoxContainer.new()
	_info_row.add_theme_constant_override("separation", 16)
	page.add_child(_info_row)

	# 1. who you are and what to do now (blue = runner, red = guard)
	_role_card = PanelContainer.new()
	_role_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_role_card.size_flags_stretch_ratio = 3.0
	_info_row.add_child(_role_card)
	var role_row: HBoxContainer = HBoxContainer.new()
	role_row.add_theme_constant_override("separation", 14)
	_role_card.add_child(role_row)
	_badge = _tex_rect(Art.role_badge(true))
	role_row.add_child(_badge)
	var role_text: VBoxContainer = VBoxContainer.new()
	role_text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	role_text.alignment = BoxContainer.ALIGNMENT_CENTER
	role_row.add_child(role_text)
	_role_label = _label("", &"Heading")
	_role_hint = _label("")
	for l: Label in [_role_label, _role_hint]:
		l.add_theme_color_override("font_color", Color.WHITE)
		l.add_theme_color_override("font_outline_color", KantoTheme.INK)
		l.add_theme_constant_override("outline_size", 8)
		role_text.add_child(l)
	_role_label.add_theme_font_size_override("font_size", 36)
	_role_hint.add_theme_font_size_override("font_size", ROLE_TEXT_SIZE)
	_role_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_role_hint.custom_minimum_size = Vector2(300, 0)
	_role_hint.size_flags_horizontal = Control.SIZE_EXPAND_FILL

	# 2. time left
	var time_col: VBoxContainer = _card(KantoTheme.PAPER, "TIME LEFT")
	_timer_label = _label("1:30", &"Title")
	_timer_label.add_theme_font_size_override("font_size", 64)
	_timer_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	time_col.add_child(_timer_label)

	# 3. pay
	var pay_col: VBoxContainer = _card(KantoTheme.GOLD, "PRIZE")
	var pay_row: HBoxContainer = HBoxContainer.new()
	pay_row.add_theme_constant_override("separation", 8)
	pay_col.add_child(pay_row)
	pay_row.add_child(PixelIcons.rect("peso", 3))
	_reward_amount = _label("", &"Heading")
	_reward_amount.add_theme_font_size_override("font_size", LABEL_SIZE)
	pay_row.add_child(_reward_amount)
	_reward_note = _label("")
	_reward_note.add_theme_font_size_override("font_size", LABEL_SIZE)
	pay_col.add_child(_reward_note)

	# 4. runners and lines
	var prog_col: VBoxContainer = _card(KantoTheme.PAPER, "")
	_team_label = _label("")
	_team_pips = _pips_row(prog_col, _team_label, Art.team_pips(3, 0, &"attacker"))
	_line_label = _label("")
	_line_pips = _pips_row(prog_col, _line_label, Art.line_pips(0, 3))


## One line: the pip picture on the left, the plain-English count next to it.
func _pips_row(parent: VBoxContainer, label: Label, tex: Texture2D) -> TextureRect:
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	parent.add_child(row)
	var pips: TextureRect = _tex_rect(tex)
	pips.stretch_mode = TextureRect.STRETCH_SCALE
	pips.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	row.add_child(pips)
	label.add_theme_font_size_override("font_size", LABEL_SIZE)
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(label)
	return pips


func _build_key_bar(page: VBoxContainer) -> void:
	var bar: PanelContainer = PanelContainer.new()
	bar.add_theme_stylebox_override("panel", KantoTheme.box(KantoTheme.PAPER, 4, 10))
	page.add_child(bar)
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	bar.add_child(row)
	var move: Label = _label("MOVE", &"Heading")
	move.add_theme_font_size_override("font_size", 30)
	row.add_child(move)
	for key: String in ["W", "A", "S", "D"]:
		row.add_child(_keycap(key))
	row.add_child(_plain("or"))
	row.add_child(_keycap("Arrow keys"))
	_keys_hint = _plain("")
	_keys_hint.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_keys_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	row.add_child(_keys_hint)
	# Reserve room for the floating TutorialOverlay "How to play" button in the bottom bar.
	var tutorial_spacer: Control = Control.new()
	tutorial_spacer.custom_minimum_size = Vector2(300, 0)
	tutorial_spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(tutorial_spacer)
	_hud_leave = Button.new()
	_hud_leave.theme_type_variation = &"TealButton"
	_hud_leave.text = "Leave court"
	_hud_leave.add_theme_font_override("font", KantoTheme.font_ui())
	_hud_leave.add_theme_font_size_override("font_size", LABEL_SIZE)
	_hud_leave.custom_minimum_size = Vector2(0, 56)
	_hud_leave.pressed.connect(func() -> void: leave_pressed.emit())
	row.add_child(_hud_leave)


func _plain(text: String) -> Label:
	var l: Label = _label(text)
	l.add_theme_font_size_override("font_size", LABEL_SIZE)
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	return l


func _keycap(text: String) -> PanelContainer:
	var cap: PanelContainer = _panel(&"KeyCap")
	var l: Label = _label(text, &"Heading")
	l.add_theme_font_size_override("font_size", 30)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	cap.custom_minimum_size = Vector2(52, 52)
	cap.add_child(l)
	return cap


func _build_overlay() -> Control:
	var overlay: Control = Control.new()
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.visible = false
	overlay.z_index = 150  # above court sprites/FX (<= 130) and TutorialOverlay button (50), below PauseMenu (200)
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
	var panel: PaperPage = PaperPage.new()
	panel.title = "Choose your role"
	center.add_child(panel)
	var col: VBoxContainer = VBoxContainer.new()
	col.add_theme_constant_override("separation", 18)
	panel.add_child(col)
	var cards: HBoxContainer = HBoxContainer.new()
	cards.add_theme_constant_override("separation", 28)
	col.add_child(cards)
	for attacker: bool in [true, false]:
		var card := Button.new()
		card.custom_minimum_size = Vector2(380, 460)
		card.icon = Art.role_card(attacker)
		card.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
		card.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		card.text = "RUNNER
Run across and back.
Don't get tagged!" if attacker else "GUARD
Pick a chalk line.
Tag the runners!"
		card.add_theme_font_override("font", KantoTheme.font_ui())
		card.add_theme_font_size_override("font_size", 28)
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
	back.add_theme_font_override("font", KantoTheme.font_ui())
	back.add_theme_font_size_override("font_size", LABEL_SIZE)
	back.custom_minimum_size = Vector2(0, 64)
	back.pressed.connect(func() -> void: leave_pressed.emit())
	col.add_child(back)


func _choose(attacker: bool) -> void:
	_set_role(attacker)
	_role_overlay.visible = false
	role_chosen.emit(attacker)


func _build_result_overlay() -> void:
	_result_overlay = _build_overlay()
	var center: CenterContainer = CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_result_overlay.add_child(center)
	var panel: PaperPage = PaperPage.new()
	panel.title = "Match over"
	center.add_child(panel)
	var col: VBoxContainer = VBoxContainer.new()
	col.add_theme_constant_override("separation", 16)
	panel.add_child(col)
	_banner = _tex_rect(Art.result_banner(true), Vector2(480, 144))
	_banner.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	col.add_child(_banner)
	_result_text = _label("", &"Heading")
	_result_text.add_theme_font_size_override("font_size", 30)
	_result_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_result_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_result_text.custom_minimum_size = Vector2(560, 0)
	col.add_child(_result_text)
	var buttons: HBoxContainer = HBoxContainer.new()
	buttons.add_theme_constant_override("separation", 20)
	col.add_child(buttons)
	_again_button = Button.new()
	_again_button.text = "Play Again!"
	_again_button.custom_minimum_size = Vector2(270, 72)
	_again_button.add_theme_font_override("font", KantoTheme.font_ui())
	_again_button.add_theme_font_size_override("font_size", 30)
	_again_button.pressed.connect(func() -> void:
		_result_overlay.visible = false
		again_pressed.emit())
	buttons.add_child(_again_button)
	var leave: Button = Button.new()
	leave.theme_type_variation = &"TealButton"
	leave.text = "Leave court"
	leave.custom_minimum_size = Vector2(270, 72)
	leave.add_theme_font_override("font", KantoTheme.font_ui())
	leave.add_theme_font_size_override("font_size", 30)
	leave.pressed.connect(func() -> void: leave_pressed.emit())
	buttons.add_child(leave)
