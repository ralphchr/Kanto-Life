extends Control
## Patintero screen, VISUAL ONLY. No rules, no state beyond what is drawn.
## Chalk-on-asphalt 1920x1080 UI: Intro card, Pick your side, in-game HUD, and Match over.

signal role_chosen(is_attacker: bool)
signal leave_pressed
signal again_pressed
signal how_to_play_pressed
signal intro_finished

const Art := preload("res://scripts/art/patintero_art.gd")
const UI_DIR := "res://ui/patintero/"
const FONT_DIR := "res://fonts/pixelify_kanto/"

const TILE: int = 32
const MOVE_TIME: float = 0.45  # the player steps every 3 ticks of 150 ms, so a held key glides without stopping
const SETTLE_TIME: float = 0.2  # keeps a computer runner running until its next step, up to 4 ticks later
const PREVIEW_TIME: float = 0.08
const BANNER_IN_TIME: float = 0.34
const DIR_RIGHT: int = 1  # same numbers as patintero_screen.gd (screen directions)
const DIR_LEFT: int = 2
const DIR_UP: int = 3
const DIR_DOWN: int = 4
const DIR_UP_RIGHT: int = 5
const DIR_UP_LEFT: int = 6
const DIR_DOWN_LEFT: int = 7
const DIR_DOWN_RIGHT: int = 8
const FRAME_PAD: int = 6

const CAST_DIR := "res://characters/patintero/"
## Which kid's sheet each player wears. Picture only; no kid is on both teams.
const CAST_NUMBERS: Dictionary = {&"attacker": ["05", "06", "12"], &"defender": ["07", "13", "01", "08"]}
const YOU_NUMBER: String = "10"
const FEET_Y: float = 11.0  # feet below the sprite node, court units (one court unit is one sprite pixel)
const TAG_REACH: float = 20.0  # court units, about 60 screen px
const TAG_WAIT: float = 0.8  # one lunge per guard at most this often

const COL_CHALK: Color = Color("#f3efe4")
const COL_SUB: Color = Color("#c9c3b3")
const COL_MUTED: Color = Color("#a9b0bb")
const COL_INK: Color = Color("#2b1d14")
const COL_DIM: Color = Color("#121418")

const INTRO_DIM_TIME: float = 0.20
const INTRO_FRAME_TIME: float = 0.40
const INTRO_TITLE_TIME: float = 0.15
const INTRO_SUB_TIME: float = 0.18
const INTRO_CHIP_TIME: float = 0.20
const INTRO_CHIP_STAGGER: float = 0.08
const INTRO_HOLD_TIME: float = 1.20
const INTRO_OUT_TIME: float = 0.25

const CARD_BASE_Y: float = 177.0
const CARD_SELECTED_Y: float = 162.0
const CARD_LIFT_TIME: float = 0.08
const YOU_START_SHOW_TIME: float = 5.0
const YOU_RESPAWN_SHOW_TIME: float = 2.0

var _font_bold: Font
var _font_semibold: Font
var _font_medium: Font

var _cols: int = 7
var _rows: int = 13
var _scale: float = 3.0
var _is_attacker: bool = true
var _runner_count: int = 3
var _guard_count: int = 4
var _reward_pesos: int = 20
var _wins_left: int = 3

var _holder: Control
var _banderitas: TextureRect
var _frame: ColorRect
var _court_root: Control
var _court_tex: TextureRect
var _marks: Control
var _players: Node2D
var _fx: Node2D
var _cursor: Sprite2D
var _sprites: Dictionary = {}  # id -> AnimatedSprite2D
var _states: Dictionary = {}  # id -> StringName
var _tweens: Dictionary = {}  # id -> Tween

var _my_id: int = -1
var _my_patotot: bool = false
var _you_tag: NinePatchRect
var _you_lbl: Label
var _you_timer: float = 0.0

# In-game HUD (hidden during Intro and Pick your side)
var _hud_root: Control
var _start_label: Label
var _finish_label: Label
var _goal_plate: NinePatchRect
var _goal_tag: NinePatchRect
var _goal_tag_lbl: Label
var _goal_text_lbl: Label
var _timer_rect: TextureRect
var _timer_lbl: Label
var _timer_urgent: bool = false
var _score_plate: NinePatchRect
var _runner_score_group: Control
var _guard_score_group: Control
var _line_boxes: Array[TextureRect] = []
var _runner_pips: Array[TextureRect] = []
var _guard_pips: Array[TextureRect] = []
var _last_lines_crossed: int = 0
var _how_btn: Button
var _leave_btn: Button

# Textures cached
var _tex_plate: Texture2D
var _tex_tag_blue: Texture2D
var _tex_tag_red: Texture2D
var _tex_key: Texture2D
var _tex_timer_yellow: Texture2D
var _tex_timer_red: Texture2D
var _tex_box_empty: Texture2D
var _tex_box_gold: Texture2D
var _tex_pip_blue: Texture2D
var _tex_pip_red: Texture2D
var _tex_pip_grey: Texture2D
var _tex_coin: Texture2D

# Intro card overlay
var _intro_overlay: Control
var _intro_dim: ColorRect
var _intro_frame_clip: Control
var _intro_title: Label
var _intro_sub: Label
var _intro_runner_chip: NinePatchRect
var _intro_runner_lbl: Label
var _intro_vs: Label
var _intro_guard_chip: NinePatchRect
var _intro_guard_lbl: Label
var _intro_tween: Tween = null
var _intro_active: bool = false
var _intro_in_hold: bool = false
var _intro_skip_requested: bool = false

# Pick your side overlay
var _role_overlay: Control
var _card_buttons: Array[Button] = []
var _card_team_labels: Array[Label] = []
var _select_frame: TextureRect
var _selected_side: int = 0  # 0 = Runner, 1 = Guard
var _card_tweens: Array[Tween] = [null, null]
var _prize_row: HBoxContainer
var _prize_coin: TextureRect
var _prize_win_lbl: Label
var _prize_left_lbl: Label
var _prize_empty_lbl: Label

# Match over overlay
var _result_overlay: Control
var _banner: TextureRect
var _result_text: Label
var _again_button: Button


func _ready() -> void:
	KantoTheme.apply(self)
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_load_assets()
	_build_background()
	_build_court_nodes()
	_build_hud()
	_build_intro_overlay()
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


func _load_assets() -> void:
	_font_bold = load(FONT_DIR + "PixelifyKanto-Bold.ttf") as Font
	_font_semibold = load(FONT_DIR + "PixelifyKanto-SemiBold.ttf") as Font
	_font_medium = load(FONT_DIR + "PixelifyKanto-Medium.ttf") as Font
	_tex_plate = load(UI_DIR + "shared/plate_asphalt_9slice.png") as Texture2D
	_tex_tag_blue = load(UI_DIR + "shared/tag_blue_9slice.png") as Texture2D
	_tex_tag_red = load(UI_DIR + "shared/tag_red_9slice.png") as Texture2D
	_tex_key = load(UI_DIR + "shared/key_9slice.png") as Texture2D
	_tex_timer_yellow = load(UI_DIR + "hud/timer_yellow.png") as Texture2D
	_tex_timer_red = load(UI_DIR + "hud/timer_red.png") as Texture2D
	_tex_box_empty = load(UI_DIR + "hud/box_empty.png") as Texture2D
	_tex_box_gold = load(UI_DIR + "hud/box_gold.png") as Texture2D
	_tex_pip_blue = load(UI_DIR + "hud/pip_blue.png") as Texture2D
	_tex_pip_red = load(UI_DIR + "hud/pip_red.png") as Texture2D
	_tex_pip_grey = load(UI_DIR + "hud/pip_grey.png") as Texture2D
	_tex_coin = load(UI_DIR + "shared/icon_coin_44.png") as Texture2D


func _process(delta: float) -> void:
	_animate_players(delta)
	if _you_tag != null and _you_tag.visible:
		_update_you_tag_pos()
		if _you_timer > 0.0:
			_you_timer -= delta
			if _you_timer <= 0.0:
				_you_tag.visible = false


func _unhandled_input(event: InputEvent) -> void:
	if get_tree().paused:
		return
	for t: Node in get_tree().get_nodes_in_group(&"tutorial_overlay"):
		if t is CanvasItem and (t as CanvasItem).is_visible_in_tree():
			return
	if _intro_active:
		var skip_key: bool = event.is_action_pressed("ui_accept") \
			or (event is InputEventKey and (event as InputEventKey).pressed and not (event as InputEventKey).echo \
				and ((event as InputEventKey).keycode == KEY_SPACE or (event as InputEventKey).keycode == KEY_ENTER or (event as InputEventKey).keycode == KEY_KP_ENTER)) \
			or (event is InputEventMouseButton and (event as InputEventMouseButton).pressed and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT)
		if skip_key:
			_intro_skip_requested = true
			get_viewport().set_input_as_handled()
		return
	if _role_overlay != null and _role_overlay.visible:
		if event.is_action_pressed("ui_cancel"):
			leave_pressed.emit()
			get_viewport().set_input_as_handled()
			return
		if event.is_action_pressed("move_left") or event.is_action_pressed("ui_left"):
			_select_side(0, true)
			get_viewport().set_input_as_handled()
			return
		if event.is_action_pressed("move_right") or event.is_action_pressed("ui_right"):
			_select_side(1, true)
			get_viewport().set_input_as_handled()
			return
		var confirm: bool = event.is_action_pressed("ui_accept") \
			or (event is InputEventKey and (event as InputEventKey).pressed and not (event as InputEventKey).echo \
				and ((event as InputEventKey).keycode == KEY_SPACE or (event as InputEventKey).keycode == KEY_ENTER or (event as InputEventKey).keycode == KEY_KP_ENTER))
		if confirm:
			_choose(_selected_side == 0)
			get_viewport().set_input_as_handled()
			return


# ================================================================== public display API

## Draws the court tiles. Row 0 is the far end (finish), the last row is the start zone.
func build_court(cols: int, rows: int, line_rows: Array, center_col: int, center_min: int = 1, center_max: int = 11) -> void:
	_cols = cols
	_rows = rows
	for id: Variant in _sprites.keys():
		remove_player(int(id))
	_court_tex.texture = Art.court_texture(cols, rows, line_rows, center_col, center_min, center_max)
	# Rotate the painted floor clockwise. Players and HUD remain upright.
	_court_tex.rotation = PI / 2.0
	_court_tex.position = Vector2(rows * TILE, 0)
	_draw_light()
	_fit_court()


func set_team_counts(runners: int, guards: int) -> void:
	_runner_count = maxi(1, runners)
	_guard_count = maxi(1, guards)
	if _intro_runner_lbl != null:
		_intro_runner_lbl.text = "%d runners" % _runner_count
		_layout_intro_chip(_intro_runner_chip, _intro_runner_lbl)
	if _intro_guard_lbl != null:
		_intro_guard_lbl.text = "%d guards" % _guard_count
		_layout_intro_chip(_intro_guard_chip, _intro_guard_lbl)
	if _card_team_labels.size() >= 2:
		_card_team_labels[0].text = "You + %d runners" % maxi(0, _runner_count - 1)
		_card_team_labels[1].text = "You + %d guards" % maxi(0, _guard_count - 1)


func show_defender_name(_title: String) -> void:
	_my_patotot = _title == "Patotot"
	_set_role(false)


func show_intro(runners: int = 3, guards: int = 4) -> void:
	set_team_counts(runners, guards)
	_hud_root.visible = false
	_players.visible = false
	_you_tag.visible = false
	_role_overlay.visible = false
	_result_overlay.visible = false
	_intro_overlay.visible = true
	_intro_active = true
	_intro_in_hold = false
	_intro_skip_requested = false
	_run_intro_sequence()


func is_intro_visible() -> bool:
	return _intro_active and _intro_overlay != null and _intro_overlay.visible


func is_role_select_visible() -> bool:
	return _role_overlay != null and _role_overlay.visible


func show_role_select() -> void:
	_stop_intro()
	_hud_root.visible = false
	_players.visible = false
	_you_tag.visible = false
	_result_overlay.visible = false
	_role_overlay.visible = true
	_select_side(0, false)
	_update_prize_row()


func show_gameplay_hud() -> void:
	_stop_intro()
	_role_overlay.visible = false
	_result_overlay.visible = false
	_hud_root.visible = true
	_players.visible = true
	_last_lines_crossed = 0
	_show_you_marker(YOU_START_SHOW_TIME)


func show_result(won: bool, reward_text: String) -> void:
	_banner.texture = Art.result_banner(won)
	_result_text.text = reward_text
	_result_overlay.visible = true
	_you_tag.visible = false
	PanelAnim.pop_in(_result_overlay)
	_again_button.grab_focus()
	var winner: StringName = &"attacker" if (won == _is_attacker) else &"defender"
	for id: Variant in _sprites.keys():
		var spr: AnimatedSprite2D = _sprites[id]
		if spr.get_meta(&"team") == winner and _states.get(id) != &"tagged":
			if PanelAnim.reduced_motion():
				spr.animation = &"cheer"
				spr.stop()
			else:
				spr.play(&"cheer")
	if not PanelAnim.reduced_motion():
		_banner.pivot_offset = _banner.size / 2.0
		_banner.scale = Vector2(0.45, 0.45)
		var btw: Tween = create_tween()
		btw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
		btw.tween_property(_banner, "scale", Vector2.ONE, BANNER_IN_TIME).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func is_result_visible() -> bool:
	return _result_overlay != null and _result_overlay.visible


func restore_overlay_focus() -> void:
	if _role_overlay != null and _role_overlay.visible and not _card_buttons.is_empty():
		_card_buttons[_selected_side].grab_focus()
	elif _result_overlay != null and _result_overlay.visible and _again_button != null:
		_again_button.grab_focus()


## Instant feedback for a key press: nudges the player's own sprite one tile toward `dir`.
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
		return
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


## `offset` is how far the player stands from the (col, row) tile, in tiles. With `direct`, the sprite is
## drawn exactly there (the player's own character); the others glide from tile to tile.
func place_player(id: int, team: StringName, col: int, row: int, _facing: StringName, state: StringName,
		offset: Vector2 = Vector2.ZERO, direct: bool = false) -> void:
	var spr: AnimatedSprite2D = _sprites.get(id)
	var target: Vector2 = _cell_pos(col, row) + Vector2(-offset.y, offset.x) * TILE  # rows run right to left
	if spr == null:
		spr = AnimatedSprite2D.new()
		spr.set_meta(&"team", team)
		spr.position = target
		spr.centered = false
		spr.offset = Vector2(-21.0, FEET_Y - PatinteroFrames.FH)
		_players.add_child(spr)
		_sprites[id] = spr
	elif direct:
		if _tweens.has(id) and (_tweens[id] as Tween).is_valid():
			(_tweens[id] as Tween).kill()
		_tweens.erase(id)
		spr.position = target
	elif spr.get_meta(&"tile_target", target) != target:
		if _tweens.has(id) and (_tweens[id] as Tween).is_valid():
			(_tweens[id] as Tween).kill()
		var tween: Tween = create_tween()
		tween.tween_property(spr, "position", target, MOVE_TIME)
		tween.tween_interval(SETTLE_TIME)
		_tweens[id] = tween
	spr.set_meta(&"tile_target", target)
	spr.set_meta(&"direct", direct)
	spr.z_index = col * 2 + (0 if state == &"tagged" else 1)
	_states[id] = state
	if id == _my_id:
		_update_you_tag_pos()


func remove_player(id: int) -> void:
	if _tweens.has(id) and (_tweens[id] as Tween).is_valid():
		(_tweens[id] as Tween).kill()
	_tweens.erase(id)
	_states.erase(id)
	var spr: AnimatedSprite2D = _sprites.get(id)
	if spr != null:
		spr.queue_free()
	_sprites.erase(id)


## Seconds left as M:SS. At <= 10s swaps to red timer + white label and pulses 1.08 -> 1 over 0.15s.
func set_timer(seconds: int) -> void:
	@warning_ignore("integer_division")
	_timer_lbl.text = "%d:%02d" % [seconds / 60, seconds % 60]
	var urgent: bool = seconds <= 10
	if urgent != _timer_urgent:
		_timer_urgent = urgent
		_timer_rect.texture = _tex_timer_red if urgent else _tex_timer_yellow
		if urgent:
			_timer_lbl.label_settings = _ls_white(60)
		else:
			_timer_lbl.label_settings = _ls_key(60)
	if urgent and _hud_root.visible and not PanelAnim.reduced_motion():
		_timer_rect.pivot_offset = _timer_rect.size * 0.5
		_timer_rect.scale = Vector2(1.08, 1.08)
		create_tween().tween_property(_timer_rect, "scale", Vector2.ONE, 0.15).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


func set_reward(pesos: int, wins_left: int) -> void:
	_reward_pesos = pesos
	_wins_left = wins_left
	_update_prize_row()


func set_pips(alive: int, tagged: int, lines_crossed: int, lines_total: int) -> void:
	var crossed: int = clampi(lines_crossed, 0, _line_boxes.size())
	for i: int in range(_line_boxes.size()):
		var box: TextureRect = _line_boxes[i]
		var now_lit: bool = i < crossed
		var was_lit: bool = i < _last_lines_crossed
		box.texture = _tex_box_gold if now_lit else _tex_box_empty
		if now_lit and not was_lit and _hud_root.visible and not PanelAnim.reduced_motion():
			box.pivot_offset = box.size * 0.5
			box.scale = Vector2(1.2, 1.2)
			create_tween().tween_property(box, "scale", Vector2.ONE, 0.10).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_last_lines_crossed = crossed

	var total_runners: int = maxi(alive + tagged, _runner_pips.size())
	for i: int in range(_runner_pips.size()):
		_runner_pips[i].texture = _tex_pip_blue if i < alive else _tex_pip_grey
	for i: int in range(_guard_pips.size()):
		_guard_pips[i].texture = _tex_pip_red if i < tagged else _tex_pip_grey
	set_team_counts(total_runners, _guard_count)


func set_my_player(id: int) -> void:
	var changed: bool = (_my_id != -1 and id != _my_id)
	_my_id = id
	_dress_players()
	if changed and _hud_root.visible:
		_show_you_marker(YOU_RESPAWN_SHOW_TIME)
	_update_you_tag_pos()


## Gives each new player a kid's sheet and an animator. A player keeps both until the court is rebuilt.
func _dress_players() -> void:
	var taken: Dictionary = {&"attacker": 0, &"defender": 0}
	var ids: Array = _sprites.keys()
	ids.sort()
	for id: int in ids:
		var spr: AnimatedSprite2D = _sprites[id]
		if spr.has_node(^"Animator"):
			continue
		var team: StringName = spr.get_meta(&"team")
		var runner: bool = team == &"attacker"
		var number: String = YOU_NUMBER
		if id != _my_id:
			var numbers: Array = CAST_NUMBERS[team]
			number = numbers[int(taken[team]) % numbers.size()]
			taken[team] += 1
		var colour: String = "blue" if runner else "red"
		var ring := Sprite2D.new()
		ring.texture = load(CAST_DIR + "ring_%s.png" % colour)
		ring.position = Vector2(0.0, FEET_Y - 1.0)
		ring.show_behind_parent = true
		spr.add_child(ring)
		var animator := PatinteroAnimator.new()
		animator.name = "Animator"
		animator.sprite = spr
		animator.role = "runner" if runner else "guard"
		animator.sheet = load(CAST_DIR + "%s_%s.png" % [colour, number])
		animator.dust_sheet = load(CAST_DIR + "dust.png") if runner else null
		animator.feet_y = FEET_Y
		spr.add_child(animator)


## Feeds each animator what its sprite is doing on screen. Tags are decided by the rules, never here.
func _animate_players(delta: float) -> void:
	for id: int in _sprites:
		var spr: AnimatedSprite2D = _sprites[id]
		var animator: PatinteroAnimator = spr.get_node_or_null(^"Animator")
		if animator == null:
			continue
		var velocity: Vector2 = (spr.position - spr.get_meta(&"last_position", spr.position)) / maxf(delta, 0.001)
		spr.set_meta(&"last_position", spr.position)
		var movement: Tween = _tweens.get(id)
		if not spr.get_meta(&"direct", false):  # the player's own sprite moves only when a key is held
			if movement == null or not movement.is_running():
				velocity = Vector2.ZERO
			elif velocity.is_zero_approx():  # the short rest between two steps
				velocity = spr.get_meta(&"last_velocity", Vector2.ZERO)
		spr.set_meta(&"last_velocity", velocity)
		var wait: float = maxf(0.0, float(spr.get_meta(&"tag_wait", 0.0)) - delta)
		spr.set_meta(&"tag_wait", wait)
		if is_result_visible():  # leave the cheer, and let the last lunge finish
			var anim: String = spr.animation
			if anim != "cheer" and not (anim.begins_with("tag") and spr.is_playing()):
				animator.stand()
		elif _states.get(id) == &"tagged":
			animator.stand()
		elif animator.role == "runner":
			animator.move(velocity)
		else:
			var look: Vector2 = _to_nearest_runner(spr.position)
			animator.move(velocity, Vector2.ZERO if look == Vector2.INF else look)
			if wait <= 0.0 and look.length() <= TAG_REACH:
				animator.tag(look)
				spr.set_meta(&"tag_wait", TAG_WAIT)


## Vector to the closest runner still in play, or Vector2.INF when there is none.
func _to_nearest_runner(from: Vector2) -> Vector2:
	var best: Vector2 = Vector2.INF
	for id: int in _sprites:
		var spr: AnimatedSprite2D = _sprites[id]
		if spr.get_meta(&"team") == &"attacker" and _states.get(id) != &"tagged" and (spr.position - from).length() < best.length():
			best = spr.position - from
	return best


func show_tag_fx(col: int, row: int) -> void:
	_play_once(Art.tag_slap_frames(), _cell_pos(col, row) + Vector2(0, 4), 130)
	# A real tag is instant, so the guard beside it may not have lunged on distance alone.
	for spr: AnimatedSprite2D in _sprites.values():
		var animator: PatinteroAnimator = spr.get_node_or_null(^"Animator")
		var to_tag: Vector2 = _cell_pos(col, row) - spr.position
		if animator != null and animator.role == "guard" and to_tag.length() <= TILE:
			animator.tag(to_tag)
			spr.set_meta(&"tag_wait", TAG_WAIT)


func show_dust(col: int, row: int) -> void:
	_play_once(Art.dust_puff_frames(), _cell_pos(col, row) + Vector2(0, 8), 50)


func show_finish_flash(row: int) -> void:
	var center := Vector2(_cell_pos(0, row).x, _cols * TILE / 2.0)
	_play_once(Art.finish_flash_frames(_cols * TILE), center, 110, PI / 2.0)


func show_cursor(col: int, row: int, valid: bool) -> void:
	_cursor.texture = Art.cursor_texture(valid)
	_cursor.position = _cell_pos(col, row) + Vector2(0, 2)
	_cursor.visible = true


func hide_cursor() -> void:
	_cursor.visible = false


# ================================================================== styling helpers

func _ls_chalk(sz: int = 30) -> LabelSettings:
	var ls := LabelSettings.new()
	ls.font = _font_semibold
	ls.font_size = sz
	ls.font_color = COL_CHALK
	return ls


func _ls_muted(sz: int = 27) -> LabelSettings:
	var ls := LabelSettings.new()
	ls.font = _font_medium
	ls.font_size = sz
	ls.font_color = COL_MUTED
	return ls


func _ls_white(sz: int = 36) -> LabelSettings:
	var ls := LabelSettings.new()
	ls.font = _font_bold
	ls.font_size = sz
	ls.font_color = Color.WHITE
	ls.outline_size = 6
	ls.outline_color = COL_INK
	ls.shadow_color = COL_INK
	ls.shadow_offset = Vector2(0, 6)
	ls.shadow_size = 6
	return ls


func _ls_key(sz: int = 27) -> LabelSettings:
	var ls := LabelSettings.new()
	ls.font = _font_bold
	ls.font_size = sz
	ls.font_color = COL_INK
	return ls


func _make_plate(pos: Vector2, sz: Vector2) -> NinePatchRect:
	var p := NinePatchRect.new()
	p.texture = _tex_plate
	p.patch_margin_left = 30
	p.patch_margin_top = 30
	p.patch_margin_right = 30
	p.patch_margin_bottom = 39
	p.axis_stretch_horizontal = NinePatchRect.AXIS_STRETCH_MODE_TILE_FIT
	p.axis_stretch_vertical = NinePatchRect.AXIS_STRETCH_MODE_TILE_FIT
	p.position = pos
	p.size = sz
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return p


func _make_tag(is_runner: bool, h: float) -> NinePatchRect:
	var t := NinePatchRect.new()
	t.texture = _tex_tag_blue if is_runner else _tex_tag_red
	t.patch_margin_left = 9
	t.patch_margin_top = 12
	t.patch_margin_right = 9
	t.patch_margin_bottom = 12
	t.size = Vector2(120, h)
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return t


func _make_keycap(text: String, width: float = 51.0) -> NinePatchRect:
	var cap := NinePatchRect.new()
	cap.texture = _tex_key
	cap.patch_margin_left = 6
	cap.patch_margin_top = 6
	cap.patch_margin_right = 6
	cap.patch_margin_bottom = 12
	cap.custom_minimum_size = Vector2(width, 51)
	cap.size = Vector2(width, 51)
	cap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var lbl := Label.new()
	lbl.text = text
	lbl.label_settings = _ls_key(27)
	lbl.position = Vector2(0, 2)
	lbl.size = Vector2(width, 41)
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cap.add_child(lbl)
	return cap


func _make_action_button(prefix: String, pos: Vector2, sz: Vector2, key_text: String, key_w: float,
		label_text: String, is_white_label: bool, on_press: Callable) -> Button:
	var tex_normal: Texture2D = load(UI_DIR + "shared/%s_normal.png" % prefix) as Texture2D
	var tex_hover: Texture2D = load(UI_DIR + "shared/%s_hover.png" % prefix) as Texture2D
	var tex_pressed: Texture2D = load(UI_DIR + "shared/%s_pressed.png" % prefix) as Texture2D

	var btn := Button.new()
	btn.position = pos
	btn.size = sz
	btn.custom_minimum_size = sz
	btn.focus_mode = Control.FOCUS_NONE
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	var empty := StyleBoxEmpty.new()
	for st: String in ["normal", "hover", "pressed", "focus", "disabled"]:
		btn.add_theme_stylebox_override(st, empty)

	var bg := NinePatchRect.new()
	bg.texture = tex_normal
	bg.patch_margin_left = 12
	bg.patch_margin_top = 15
	bg.patch_margin_right = 12
	bg.patch_margin_bottom = 21
	bg.size = sz
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	btn.add_child(bg)

	var content := HBoxContainer.new()
	content.position = Vector2(27, 12)
	content.size = Vector2(sz.x - 54.0, 51.0)
	content.alignment = BoxContainer.ALIGNMENT_CENTER
	content.add_theme_constant_override("separation", 15)
	content.mouse_filter = Control.MOUSE_FILTER_IGNORE
	btn.add_child(content)

	if not key_text.is_empty():
		var cap: NinePatchRect = _make_keycap(key_text, key_w)
		cap.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		content.add_child(cap)

	var lbl := Label.new()
	lbl.text = label_text
	lbl.label_settings = _ls_white(30) if is_white_label else _ls_chalk(30)
	lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	content.add_child(lbl)

	var ring := Panel.new()
	ring.add_theme_stylebox_override("panel", focus_ring())
	ring.size = sz
	ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ring.visible = false
	btn.add_child(ring)

	var refresh_state := func(pressed_now: bool) -> void:
		ring.visible = btn.has_focus()
		if pressed_now:
			bg.texture = tex_pressed
			content.position.y = 18.0
		elif btn.is_hovered() or btn.has_focus():
			bg.texture = tex_hover
			content.position.y = 12.0
		else:
			bg.texture = tex_normal
			content.position.y = 12.0

	btn.mouse_entered.connect(func() -> void: refresh_state.call(btn.button_pressed))
	btn.mouse_exited.connect(func() -> void: refresh_state.call(false))
	btn.button_down.connect(func() -> void: refresh_state.call(true))
	btn.button_up.connect(func() -> void: refresh_state.call(false))
	btn.focus_entered.connect(func() -> void: refresh_state.call(false))
	btn.focus_exited.connect(func() -> void: refresh_state.call(false))
	btn.pressed.connect(on_press)
	return btn


## Gold outline for the button the keys or the gamepad are on.
static func focus_ring() -> StyleBoxFlat:
	var ring := StyleBoxFlat.new()
	ring.draw_center = false
	ring.border_color = Color("#f2c14e")
	ring.set_border_width_all(5)
	ring.set_expand_margin_all(6.0)
	return ring


# ================================================================== layout & court

func _build_background() -> void:
	var bg := TextureRect.new()
	bg.texture = Art.backdrop_tile()
	bg.stretch_mode = TextureRect.STRETCH_TILE
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)
	var shade := ColorRect.new()
	shade.color = Color("#121418", 0.36)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(shade)


func _build_court_nodes() -> void:
	_banderitas = TextureRect.new()
	_banderitas.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_banderitas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_banderitas)

	_holder = Control.new()
	_holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_holder)

	var shadow := ColorRect.new()
	shadow.color = Color(COL_INK, 0.45)
	shadow.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shadow.offset_left = 5
	shadow.offset_top = 5
	shadow.offset_right = 5
	shadow.offset_bottom = 5
	shadow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_holder.add_child(shadow)

	_frame = ColorRect.new()
	_frame.color = COL_INK
	_frame.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_holder.add_child(_frame)

	_court_root = Control.new()
	_court_root.clip_contents = false
	_court_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_holder.add_child(_court_root)

	_court_tex = TextureRect.new()
	_court_tex.stretch_mode = TextureRect.STRETCH_KEEP
	_court_tex.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_court_tex.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_court_root.add_child(_court_tex)

	_marks = Control.new()
	_marks.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_court_root.add_child(_marks)

	_players = Node2D.new()
	_players.y_sort_enabled = false
	_court_root.add_child(_players)

	_fx = Node2D.new()
	_court_root.add_child(_fx)

	_cursor = Sprite2D.new()
	_cursor.visible = false
	_cursor.z_index = 70
	_court_root.add_child(_cursor)


func _fit_court() -> void:
	var px := Vector2(_rows * TILE, _cols * TILE)
	var view_sz: Vector2 = size if size.x > 0.0 and size.y > 0.0 else Vector2(1920.0, 1080.0)
	# Fit comfortably between top HUD (y=135) + 42px court labels and bottom row (y=981).
	var max_w: float = view_sz.x - 160.0
	var max_h: float = 981.0 - 210.0 - FRAME_PAD * 2.0
	var raw_scale: float = minf(max_w / px.x, max_h / px.y)
	_scale = maxf(1.0, floorf(raw_scale)) if raw_scale >= 2.0 else maxf(0.1, raw_scale)
	_court_root.custom_minimum_size = px
	_court_root.size = px
	_court_root.scale = Vector2(_scale, _scale)
	_court_root.position = Vector2(FRAME_PAD, FRAME_PAD)
	_holder.custom_minimum_size = px * _scale + Vector2(FRAME_PAD, FRAME_PAD) * 2.0
	_holder.size = _holder.custom_minimum_size
	var top_y: float = 216.0
	_holder.position = Vector2(roundf((view_sz.x - _holder.size.x) * 0.5), top_y)
	if _banderitas != null:
		var flags: int = int(_holder.size.x / 2.0)
		_banderitas.texture = Art.banderitas(flags)
		_banderitas.size = Vector2(flags, 16) * 2.0
		_banderitas.position = Vector2(_holder.position.x, 141.0)

	if _start_label != null and _finish_label != null:
		var col_w: float = TILE * _scale
		var label_y: float = _holder.position.y - 42.0
		_start_label.position = Vector2(roundf(_holder.position.x + FRAME_PAD + col_w * 0.5 - 80.0), label_y)
		_start_label.size = Vector2(160.0, 34.0)
		_finish_label.position = Vector2(roundf(_holder.position.x + _holder.size.x - FRAME_PAD - col_w * 0.5 - 80.0), label_y)
		_finish_label.size = Vector2(160.0, 34.0)
	_update_you_tag_pos()


## Warm light from the top left over the court, fading to a cool shade at the bottom right.
func _draw_light() -> void:
	for c: Node in _marks.get_children():
		c.queue_free()
	var ramp := Gradient.new()
	ramp.colors = PackedColorArray([Color(1.0, 0.82, 0.48, 0.20), Color(1.0, 0.82, 0.48, 0.0), Color(0.08, 0.06, 0.24, 0.30)])
	ramp.offsets = PackedFloat32Array([0.0, 0.45, 1.0])
	var tex := GradientTexture2D.new()
	tex.gradient = ramp
	tex.fill_to = Vector2(1.0, 1.0)
	tex.width = _rows * TILE
	tex.height = _cols * TILE
	var light := TextureRect.new()
	light.texture = tex
	light.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_marks.add_child(light)


# ================================================================== in-game HUD

func _build_hud() -> void:
	_hud_root = Control.new()
	_hud_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_hud_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hud_root.z_index = 140
	add_child(_hud_root)

	# Court labels ("Start" / "Finish") 42px above court top edge
	_start_label = Label.new()
	_start_label.text = "Start"
	_start_label.label_settings = _ls_muted(27)
	_start_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_start_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hud_root.add_child(_start_label)

	_finish_label = Label.new()
	_finish_label.text = "Finish"
	_finish_label.label_settings = _ls_muted(27)
	_finish_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_finish_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hud_root.add_child(_finish_label)

	# 1. Goal plate (top left at 24, 24, height 111)
	_goal_plate = _make_plate(Vector2(24, 24), Vector2(760, 111))
	_hud_root.add_child(_goal_plate)

	_goal_tag = _make_tag(true, 66.0)
	_goal_tag.position = Vector2(42, 18)  # screen (66, 42)
	_goal_plate.add_child(_goal_tag)

	_goal_tag_lbl = Label.new()
	_goal_tag_lbl.text = "Runner"
	_goal_tag_lbl.label_settings = _ls_white(36)
	_goal_tag_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_goal_tag_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_goal_tag_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_goal_tag.add_child(_goal_tag_lbl)

	_goal_text_lbl = Label.new()
	_goal_text_lbl.text = "Cross all 3 lines, then come back."
	_goal_text_lbl.label_settings = _ls_chalk(30)
	_goal_text_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_goal_text_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_goal_plate.add_child(_goal_text_lbl)

	# 2. Timer (top centre, 168x111 at 876, 24)
	_timer_rect = TextureRect.new()
	_timer_rect.texture = _tex_timer_yellow
	_timer_rect.stretch_mode = TextureRect.STRETCH_KEEP
	_timer_rect.position = Vector2(876, 24)
	_timer_rect.size = Vector2(168, 111)
	_timer_rect.pivot_offset = Vector2(84, 55.5)
	_timer_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hud_root.add_child(_timer_rect)

	_timer_lbl = Label.new()
	_timer_lbl.text = "1:30"
	_timer_lbl.label_settings = _ls_key(60)
	_timer_lbl.position = Vector2(0, 0)
	_timer_lbl.size = Vector2(168, 102)
	_timer_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_timer_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_timer_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_timer_rect.add_child(_timer_lbl)

	# 3. Score plate (top right, right edge x 1896, y 24, height 111)
	_score_plate = _make_plate(Vector2(1213, 24), Vector2(683, 111))
	_hud_root.add_child(_score_plate)

	# Runner score layout (plate at x=1213, y=24, w=683)
	_runner_score_group = Control.new()
	_runner_score_group.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_runner_score_group.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_score_plate.add_child(_runner_score_group)

	var lines_lbl := Label.new()
	lines_lbl.text = "Lines"
	lines_lbl.label_settings = _ls_muted(27)
	lines_lbl.position = Vector2(1258 - 1213, 59 - 24)
	lines_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_runner_score_group.add_child(lines_lbl)

	_line_boxes.clear()
	for bx: int in [1344, 1404, 1464]:
		var box := TextureRect.new()
		box.texture = _tex_box_empty
		box.stretch_mode = TextureRect.STRETCH_KEEP
		box.position = Vector2(bx - 1213, 54 - 24)
		box.size = Vector2(42, 42)
		box.pivot_offset = Vector2(21, 21)
		box.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_runner_score_group.add_child(box)
		_line_boxes.append(box)

	var runners_lbl := Label.new()
	runners_lbl.text = "Runners"
	runners_lbl.label_settings = _ls_muted(27)
	runners_lbl.position = Vector2(1569 - 1213, 59 - 24)
	runners_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_runner_score_group.add_child(runners_lbl)

	_runner_pips.clear()
	for px_x: int in [1698, 1755, 1812]:
		var pip := TextureRect.new()
		pip.texture = _tex_pip_blue
		pip.stretch_mode = TextureRect.STRETCH_KEEP
		pip.position = Vector2(px_x - 1213, 56 - 24)
		pip.size = Vector2(39, 39)
		pip.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_runner_score_group.add_child(pip)
		_runner_pips.append(pip)

	# Guard score layout (plate at x=1542, y=24, w=354)
	_guard_score_group = Control.new()
	_guard_score_group.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_guard_score_group.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_guard_score_group.visible = false
	_score_plate.add_child(_guard_score_group)

	var tagged_lbl := Label.new()
	tagged_lbl.text = "Tagged"
	tagged_lbl.label_settings = _ls_muted(27)
	tagged_lbl.position = Vector2(1587 - 1542, 59 - 24)
	tagged_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_guard_score_group.add_child(tagged_lbl)

	_guard_pips.clear()
	for gx: int in [1698, 1755, 1812]:
		var gpip := TextureRect.new()
		gpip.texture = _tex_pip_grey
		gpip.stretch_mode = TextureRect.STRETCH_KEEP
		gpip.position = Vector2(gx - 1542, 56 - 24)
		gpip.size = Vector2(39, 39)
		gpip.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_guard_score_group.add_child(gpip)
		_guard_pips.append(gpip)

	# 4. "You" floating marker (follows controlled player)
	_you_tag = _make_tag(true, 45.0)
	_you_tag.visible = false
	_you_lbl = Label.new()
	_you_lbl.text = "You"
	_you_lbl.label_settings = _ls_white(27)
	_you_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_you_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_you_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_you_tag.add_child(_you_lbl)
	var you_w: float = ceilf(_font_bold.get_string_size("You", HORIZONTAL_ALIGNMENT_LEFT, -1, 27).x) + 30.0
	_you_tag.size = Vector2(you_w, 45.0)
	_you_lbl.position = Vector2(0, 0)
	_you_lbl.size = Vector2(you_w, 41.0)
	_hud_root.add_child(_you_tag)

	# 5. Bottom row (y 993; no background bar)
	var wasd: Array = [["W", 24], ["A", 87], ["S", 150], ["D", 213]]
	for entry: Array in wasd:
		var cap: NinePatchRect = _make_keycap(String(entry[0]), 51.0)
		cap.position = Vector2(float(entry[1]), 993.0)
		_hud_root.add_child(cap)

	var or_lbl := Label.new()
	or_lbl.text = "or"
	or_lbl.label_settings = _ls_muted(27)
	or_lbl.position = Vector2(264, 993)
	or_lbl.size = Vector2(56, 46)
	or_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	or_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	or_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hud_root.add_child(or_lbl)

	var arrows_cap: NinePatchRect = _make_keycap("Arrows", 131.0)
	arrows_cap.position = Vector2(320, 993)
	_hud_root.add_child(arrows_cap)

	var move_lbl := Label.new()
	move_lbl.text = "Move"
	move_lbl.label_settings = _ls_chalk(27)
	move_lbl.position = Vector2(466, 993)
	move_lbl.size = Vector2(120, 46)
	move_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	move_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hud_root.add_child(move_lbl)

	_how_btn = _make_action_button(
		"btn_dark_9slice", Vector2(1327, 981), Vector2(301, 81),
		"?", 51.0, "How to play", false, func() -> void: how_to_play_pressed.emit()
	)
	_hud_root.add_child(_how_btn)

	_leave_btn = _make_action_button(
		"btn_red_9slice", Vector2(1649, 981), Vector2(247, 81),
		"", 0.0, "Leave", true, func() -> void: leave_pressed.emit()  # no key: Esc pauses mid-round
	)
	_hud_root.add_child(_leave_btn)


func _set_role(attacker: bool) -> void:
	_is_attacker = attacker
	var tag_text: String = "Runner" if attacker else "Guard"
	var goal_text: String = "Cross all 3 lines, then come back." if attacker else "Stay on your line. Tag a runner."

	_goal_tag.texture = _tex_tag_blue if attacker else _tex_tag_red
	_goal_tag_lbl.text = tag_text
	var tag_text_w: float = ceilf(_font_bold.get_string_size(tag_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 36).x)
	var tag_w: float = tag_text_w + 48.0  # 24px side padding each side
	_goal_tag.size = Vector2(tag_w, 66.0)
	_goal_tag_lbl.position = Vector2(0, 0)
	_goal_tag_lbl.size = Vector2(tag_w, 62.0)

	_goal_text_lbl.text = goal_text
	var goal_w: float = ceilf(_font_semibold.get_string_size(goal_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 30).x)
	_goal_text_lbl.position = Vector2(42.0 + tag_w + 21.0, 33.0)  # screen y = 24 + 33 = 57
	_goal_text_lbl.size = Vector2(goal_w + 8.0, 40.0)
	_goal_plate.size = Vector2(42.0 + tag_w + 21.0 + goal_w + 45.0, 111.0)

	# Score plate swaps between Runner (w=683 at x=1213) and Guard (w=354 at x=1542)
	_runner_score_group.visible = attacker
	_guard_score_group.visible = not attacker
	if attacker:
		_score_plate.position = Vector2(1213, 24)
		_score_plate.size = Vector2(683, 111)
	else:
		_score_plate.position = Vector2(1542, 24)
		_score_plate.size = Vector2(354, 111)

	_you_tag.texture = _tex_tag_blue if attacker else _tex_tag_red


func _show_you_marker(duration: float) -> void:
	_you_timer = duration
	_you_tag.visible = true
	_update_you_tag_pos()


func _update_you_tag_pos() -> void:
	if _you_tag == null or not _you_tag.visible:
		return
	var spr: AnimatedSprite2D = _sprites.get(_my_id)
	if spr == null or not is_instance_valid(spr):
		return
	var screen_pos: Vector2 = _holder.position + Vector2(FRAME_PAD, FRAME_PAD) + spr.position * _scale
	# A fixed height above the feet (144 px at 3x), so the marker does not bob with the sprite's frames.
	var bottom: float = screen_pos.y + (FEET_Y - 48.0) * _scale
	_you_tag.position = Vector2(
		roundf(screen_pos.x - _you_tag.size.x * 0.5),
		roundf(bottom - _you_tag.size.y)
	)


# ================================================================== intro card

func _build_intro_overlay() -> void:
	_intro_overlay = Control.new()
	_intro_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_intro_overlay.visible = false
	_intro_overlay.z_index = 150
	_intro_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	_intro_overlay.gui_input.connect(func(event: InputEvent) -> void:
		var click: InputEventMouseButton = event as InputEventMouseButton
		if click != null and click.pressed and click.button_index == MOUSE_BUTTON_LEFT:
			_intro_skip_requested = true)
	add_child(_intro_overlay)

	_intro_dim = ColorRect.new()
	_intro_dim.color = Color(COL_DIM, 0.72)
	_intro_dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_intro_dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_intro_overlay.add_child(_intro_dim)

	_intro_frame_clip = Control.new()
	_intro_frame_clip.position = Vector2(495, 276)
	_intro_frame_clip.size = Vector2(930, 411)
	_intro_frame_clip.clip_contents = true
	_intro_frame_clip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_intro_overlay.add_child(_intro_frame_clip)

	var frame_tex := TextureRect.new()
	frame_tex.texture = load(UI_DIR + "intro/chalk_frame.png") as Texture2D
	frame_tex.stretch_mode = TextureRect.STRETCH_KEEP
	frame_tex.position = Vector2.ZERO
	frame_tex.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_intro_frame_clip.add_child(frame_tex)

	_intro_title = Label.new()
	_intro_title.text = "Patintero"
	var tls := LabelSettings.new()
	tls.font = _font_bold
	tls.font_size = 126
	tls.font_color = COL_CHALK
	tls.outline_size = 12
	tls.outline_color = COL_INK
	tls.shadow_color = COL_INK
	tls.shadow_offset = Vector2(0, 12)
	tls.shadow_size = 12
	_intro_title.label_settings = tls
	_intro_title.position = Vector2(0, 339)
	_intro_title.size = Vector2(1920, 156)
	_intro_title.pivot_offset = Vector2(960, 78)
	_intro_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_intro_title.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	_intro_title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_intro_overlay.add_child(_intro_title)

	_intro_sub = Label.new()
	_intro_sub.text = "at the court"
	var sls := LabelSettings.new()
	sls.font = _font_semibold
	sls.font_size = 48
	sls.font_color = COL_SUB
	_intro_sub.label_settings = sls
	_intro_sub.position = Vector2(0, 510)
	_intro_sub.size = Vector2(1920, 62)
	_intro_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_intro_sub.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	_intro_sub.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_intro_overlay.add_child(_intro_sub)

	var chip_row := HBoxContainer.new()
	chip_row.position = Vector2(0, 729)
	chip_row.size = Vector2(1920, 84)
	chip_row.alignment = BoxContainer.ALIGNMENT_CENTER
	chip_row.add_theme_constant_override("separation", 33)
	chip_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_intro_overlay.add_child(chip_row)

	var runner_pair: Array = _make_intro_chip(true, "%d runners" % _runner_count)
	_intro_runner_chip = runner_pair[0]
	_intro_runner_lbl = runner_pair[1]
	chip_row.add_child(_intro_runner_chip)

	_intro_vs = Label.new()
	_intro_vs.text = "vs"
	_intro_vs.label_settings = _ls_chalk(36)
	_intro_vs.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_intro_vs.mouse_filter = Control.MOUSE_FILTER_IGNORE
	chip_row.add_child(_intro_vs)

	var guard_pair: Array = _make_intro_chip(false, "%d guards" % _guard_count)
	_intro_guard_chip = guard_pair[0]
	_intro_guard_lbl = guard_pair[1]
	chip_row.add_child(_intro_guard_chip)


func _make_intro_chip(is_runner: bool, text: String) -> Array:
	var chip: NinePatchRect = _make_tag(is_runner, 84.0)
	chip.custom_minimum_size = Vector2(200, 84)
	var spr_tex: Texture2D = Art.character_frames(&"attacker" if is_runner else &"defender", 1 if is_runner else 0).get_frame_texture(&"idle_down", 0)
	var spr := TextureRect.new()
	spr.name = "Spr"
	spr.texture = spr_tex
	spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	spr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	spr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	spr.position = Vector2(15, 4)
	spr.size = Vector2(48, 76)
	spr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	chip.add_child(spr)

	var lbl := Label.new()
	lbl.text = text
	lbl.label_settings = _ls_white(36)
	lbl.position = Vector2(15 + 48 + 15, 0)
	lbl.size = Vector2(200, 80)
	lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	chip.add_child(lbl)
	_layout_intro_chip(chip, lbl)
	return [chip, lbl]


func _layout_intro_chip(chip: NinePatchRect, lbl: Label) -> void:
	var tw: float = ceilf(_font_bold.get_string_size(lbl.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 36).x)
	var w: float = 15.0 + 48.0 + 15.0 + tw + 27.0
	chip.custom_minimum_size = Vector2(w, 84.0)
	chip.size = Vector2(w, 84.0)
	lbl.size = Vector2(tw + 8.0, 80.0)


func _stop_intro() -> void:
	_intro_active = false
	_intro_in_hold = false
	_intro_skip_requested = false
	if _intro_tween != null and _intro_tween.is_valid():
		_intro_tween.kill()
	_intro_tween = null
	if _intro_overlay != null:
		_intro_overlay.visible = false
		_intro_overlay.modulate.a = 1.0


func _run_intro_sequence() -> void:
	if _intro_tween != null and _intro_tween.is_valid():
		_intro_tween.kill()
	_intro_overlay.modulate.a = 1.0
	var reduced: bool = PanelAnim.reduced_motion()
	if reduced:
		_intro_dim.modulate.a = 1.0
		_intro_frame_clip.size.x = 930.0
		_intro_title.scale = Vector2.ONE
		_intro_title.modulate.a = 1.0
		_intro_sub.modulate.a = 1.0
		_intro_runner_chip.modulate.a = 1.0
		_intro_vs.modulate.a = 1.0
		_intro_guard_chip.modulate.a = 1.0
	else:
		_intro_dim.modulate.a = 0.0
		_intro_frame_clip.size.x = 0.0
		_intro_title.scale = Vector2(1.15, 1.15)
		_intro_title.modulate.a = 0.0
		_intro_sub.modulate.a = 0.0
		_intro_runner_chip.modulate.a = 0.0
		_intro_vs.modulate.a = 0.0
		_intro_guard_chip.modulate.a = 0.0
		await get_tree().process_frame
		if not _intro_active or not is_inside_tree():
			return
		var r_rest_y: float = _intro_runner_chip.position.y
		var g_rest_y: float = _intro_guard_chip.position.y
		_intro_runner_chip.position.y = r_rest_y + 24.0
		_intro_guard_chip.position.y = g_rest_y + 24.0

		var tw: Tween = create_tween()
		_intro_tween = tw
		# 1. Dim fades in (0.2s)
		tw.tween_property(_intro_dim, "modulate:a", 1.0, INTRO_DIM_TIME)
		# 2. Chalk frame wipes left-to-right (0.4s)
		tw.tween_property(_intro_frame_clip, "size:x", 930.0, INTRO_FRAME_TIME).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		# 3. Title pops in 1.15 -> 1 + fade (0.15s)
		tw.tween_property(_intro_title, "scale", Vector2.ONE, INTRO_TITLE_TIME).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.parallel().tween_property(_intro_title, "modulate:a", 1.0, INTRO_TITLE_TIME)
		# 4. Subtitle fades in
		tw.tween_property(_intro_sub, "modulate:a", 1.0, INTRO_SUB_TIME)
		# 5. Chips slide up 24px and fade in (second 0.08s after first)
		tw.tween_property(_intro_runner_chip, "position:y", r_rest_y, INTRO_CHIP_TIME).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.parallel().tween_property(_intro_runner_chip, "modulate:a", 1.0, INTRO_CHIP_TIME)
		tw.parallel().tween_property(_intro_vs, "modulate:a", 1.0, INTRO_CHIP_TIME).set_delay(0.04)
		tw.parallel().tween_property(_intro_guard_chip, "position:y", g_rest_y, INTRO_CHIP_TIME).set_delay(INTRO_CHIP_STAGGER).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.parallel().tween_property(_intro_guard_chip, "modulate:a", 1.0, INTRO_CHIP_TIME).set_delay(INTRO_CHIP_STAGGER)
		await tw.finished
		if not _intro_active or not is_inside_tree():
			return

	# 6. Hold 1.2s (skippable with Enter, Space, or click)
	_intro_in_hold = true
	var held: float = 0.0
	while _intro_active and held < INTRO_HOLD_TIME and not _intro_skip_requested:
		await get_tree().process_frame
		if not is_inside_tree():
			return
		if not get_tree().paused:
			held += get_process_delta_time()
	_intro_in_hold = false
	if not _intro_active or not is_inside_tree():
		return

	# 7. Fade out (0.25s) and open Pick your side
	var out_tw: Tween = create_tween()
	_intro_tween = out_tw
	out_tw.tween_property(_intro_overlay, "modulate:a", 0.0, INTRO_OUT_TIME)
	await out_tw.finished
	if not _intro_active or not is_inside_tree():
		return
	_intro_active = false
	_intro_overlay.visible = false
	_intro_overlay.modulate.a = 1.0
	intro_finished.emit()
	show_role_select()


# ================================================================== pick your side

func _build_role_overlay() -> void:
	_role_overlay = Control.new()
	_role_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_role_overlay.visible = false
	_role_overlay.z_index = 150
	_role_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_role_overlay)

	var dim := ColorRect.new()
	dim.color = Color(COL_DIM, 0.74)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_role_overlay.add_child(dim)

	var title := Label.new()
	title.text = "Pick your side"
	title.label_settings = _ls_white(60)
	title.position = Vector2(0, 66)
	title.size = Vector2(1920, 74)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_role_overlay.add_child(title)

	var card_specs: Array = [
		[true, "Runner", "pick_side/card_runner.png", 420.0, "Cross all 3 lines,\nthen make it back.", "You + 2 runners"],
		[false, "Guard", "pick_side/card_guard.png", 990.0, "Stay on your line.\nTag a runner.", "You + 3 guards"],
	]
	_card_buttons.clear()
	_card_team_labels.clear()
	var empty := StyleBoxEmpty.new()

	for idx: int in range(card_specs.size()):
		var spec: Array = card_specs[idx]
		var is_runner: bool = bool(spec[0])
		var card := Button.new()
		card.position = Vector2(float(spec[3]), CARD_BASE_Y)
		card.size = Vector2(510, 678)
		card.custom_minimum_size = Vector2(510, 678)
		card.focus_mode = Control.FOCUS_ALL
		card.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		card.accessibility_name = "Play as runner" if is_runner else "Play as guard"
		for st: String in ["normal", "hover", "pressed", "focus", "disabled"]:
			card.add_theme_stylebox_override(st, empty)

		var bg := TextureRect.new()
		bg.texture = load(UI_DIR + String(spec[2])) as Texture2D
		bg.stretch_mode = TextureRect.STRETCH_KEEP
		bg.position = Vector2.ZERO
		bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
		card.add_child(bg)

		var hdr := Label.new()
		hdr.text = String(spec[1])
		hdr.label_settings = _ls_white(45)
		hdr.position = Vector2(0, 6)
		hdr.size = Vector2(510, 87)
		hdr.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		hdr.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		hdr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		card.add_child(hdr)

		# Art window (71, 126), size 368x338, clipped, integer 2x scale centred
		var art_win := Control.new()
		art_win.position = Vector2(71, 126)
		art_win.size = Vector2(368, 338)
		art_win.clip_contents = true
		art_win.mouse_filter = Control.MOUSE_FILTER_IGNORE
		card.add_child(art_win)

		var scene_tex: Texture2D = Art.role_scene(is_runner)
		var art := TextureRect.new()
		art.texture = scene_tex
		art.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		art.stretch_mode = TextureRect.STRETCH_SCALE
		var raw_sz: Vector2 = scene_tex.get_size() if scene_tex != null else Vector2(192, 176)
		var scaled_sz: Vector2 = raw_sz * 2.0  # whole-number 2x = 384x352
		art.size = scaled_sz
		art.position = ((art_win.size - scaled_sz) * 0.5).round()
		art.mouse_filter = Control.MOUSE_FILTER_IGNORE
		art_win.add_child(art)

		var goal := Label.new()
		goal.text = String(spec[4])
		var gls: LabelSettings = _ls_chalk(30)
		gls.line_spacing = 6.0
		goal.label_settings = gls
		goal.position = Vector2(20, 494)
		goal.size = Vector2(470, 90)
		goal.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		goal.vertical_alignment = VERTICAL_ALIGNMENT_TOP
		goal.mouse_filter = Control.MOUSE_FILTER_IGNORE
		card.add_child(goal)

		var team_lbl := Label.new()
		team_lbl.text = String(spec[5])
		team_lbl.label_settings = _ls_muted(27)
		team_lbl.position = Vector2(20, 587)
		team_lbl.size = Vector2(470, 40)
		team_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		team_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		team_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		card.add_child(team_lbl)

		card.mouse_entered.connect(_select_side.bind(idx, true))
		card.focus_entered.connect(_select_side.bind(idx, true))
		card.pressed.connect(_choose.bind(is_runner))
		_role_overlay.add_child(card)
		_card_buttons.append(card)
		_card_team_labels.append(team_lbl)

	# Selection frame sits 18px up and left of selected card
	_select_frame = TextureRect.new()
	_select_frame.texture = load(UI_DIR + "pick_side/card_select_frame.png") as Texture2D
	_select_frame.stretch_mode = TextureRect.STRETCH_KEEP
	_select_frame.position = Vector2(420 - 18, CARD_SELECTED_Y - 18)
	_select_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_role_overlay.add_child(_select_frame)

	# Prize row (centred, top y 894)
	_prize_row = HBoxContainer.new()
	_prize_row.position = Vector2(0, 894)
	_prize_row.size = Vector2(1920, 44)
	_prize_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_prize_row.add_theme_constant_override("separation", 0)
	_prize_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_role_overlay.add_child(_prize_row)

	_prize_coin = TextureRect.new()
	_prize_coin.texture = _tex_coin
	_prize_coin.stretch_mode = TextureRect.STRETCH_KEEP
	_prize_coin.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_prize_coin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_prize_row.add_child(_prize_coin)

	var gap15 := Control.new()
	gap15.name = "Gap15"
	gap15.custom_minimum_size = Vector2(15, 1)
	gap15.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_prize_row.add_child(gap15)

	_prize_win_lbl = Label.new()
	_prize_win_lbl.text = "Win 20 coins"
	_prize_win_lbl.label_settings = _ls_chalk(30)
	_prize_win_lbl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_prize_win_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_prize_row.add_child(_prize_win_lbl)

	var gap27 := Control.new()
	gap27.name = "Gap27"
	gap27.custom_minimum_size = Vector2(27, 1)
	gap27.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_prize_row.add_child(gap27)

	_prize_left_lbl = Label.new()
	_prize_left_lbl.text = "3 paid wins left today"
	_prize_left_lbl.label_settings = _ls_muted(30)
	_prize_left_lbl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_prize_left_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_prize_row.add_child(_prize_left_lbl)

	_prize_empty_lbl = Label.new()
	_prize_empty_lbl.text = "No paid wins left today. Play for fun!"
	_prize_empty_lbl.label_settings = _ls_muted(30)
	_prize_empty_lbl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_prize_empty_lbl.visible = false
	_prize_empty_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_prize_row.add_child(_prize_empty_lbl)

	# Footer hints (centred, top y 993, 51px gaps between groups)
	var footer := HBoxContainer.new()
	footer.position = Vector2(0, 975)
	footer.size = Vector2(1920, 81)
	footer.alignment = BoxContainer.ALIGNMENT_CENTER
	footer.add_theme_constant_override("separation", 51)
	footer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_role_overlay.add_child(footer)

	var g1 := HBoxContainer.new()
	g1.add_theme_constant_override("separation", 12)
	g1.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	g1.mouse_filter = Control.MOUSE_FILTER_IGNORE
	g1.add_child(_make_keycap("A", 51.0))
	g1.add_child(_make_keycap("D", 51.0))
	var pick_lbl := Label.new()
	pick_lbl.text = "Pick"
	pick_lbl.label_settings = _ls_chalk(27)
	pick_lbl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	g1.add_child(pick_lbl)
	footer.add_child(g1)

	var g2 := HBoxContainer.new()
	g2.add_theme_constant_override("separation", 12)
	g2.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	g2.mouse_filter = Control.MOUSE_FILTER_IGNORE
	g2.add_child(_make_keycap("Enter", 114.0))
	var choose_lbl := Label.new()
	choose_lbl.text = "Choose"
	choose_lbl.label_settings = _ls_chalk(27)
	choose_lbl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	g2.add_child(choose_lbl)
	footer.add_child(g2)

	footer.add_child(_make_action_button(
		"btn_red_9slice", Vector2.ZERO, Vector2(360, 81),
		"Esc", 78.0, "Leave court", true, func() -> void: leave_pressed.emit()
	))


func _select_side(idx: int, animate: bool = true) -> void:
	_selected_side = clampi(idx, 0, 1)
	var card_xs: Array[float] = [420.0, 990.0]
	_select_frame.position = Vector2(card_xs[_selected_side] - 18.0, CARD_SELECTED_Y - 18.0)
	var dur: float = 0.0 if (not animate or PanelAnim.reduced_motion()) else CARD_LIFT_TIME
	for i: int in range(2):
		var target_y: float = CARD_SELECTED_Y if i == _selected_side else CARD_BASE_Y
		if _card_tweens[i] != null and _card_tweens[i].is_valid():
			_card_tweens[i].kill()
		if dur <= 0.0:
			_card_buttons[i].position.y = target_y
		else:
			var tw: Tween = create_tween()
			_card_tweens[i] = tw
			tw.tween_property(_card_buttons[i], "position:y", target_y, dur).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


func _update_prize_row() -> void:
	if _prize_row == null:
		return
	var has_pay: bool = _wins_left > 0
	_prize_coin.visible = has_pay
	(_prize_row.get_node("Gap15") as Control).visible = has_pay
	_prize_win_lbl.visible = has_pay
	(_prize_row.get_node("Gap27") as Control).visible = has_pay
	_prize_left_lbl.visible = has_pay
	_prize_empty_lbl.visible = not has_pay
	if has_pay:
		_prize_win_lbl.text = "Win %d coins" % _reward_pesos
		_prize_left_lbl.text = "%d paid %s left today" % [_wins_left, "win" if _wins_left == 1 else "wins"]


func _choose(attacker: bool) -> void:
	_set_role(attacker)
	_role_overlay.visible = false
	role_chosen.emit(attacker)


# ================================================================== match over overlay

func _build_result_overlay() -> void:
	_result_overlay = Control.new()
	_result_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_result_overlay.visible = false
	_result_overlay.z_index = 150
	_result_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_result_overlay)

	var dim := ColorRect.new()
	dim.color = Color(COL_DIM, 0.74)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_result_overlay.add_child(dim)

	var plate: NinePatchRect = _make_plate(Vector2(600, 290), Vector2(720, 480))
	plate.mouse_filter = Control.MOUSE_FILTER_STOP
	_result_overlay.add_child(plate)

	var title := Label.new()
	title.text = "Match over"
	title.label_settings = _ls_white(45)
	title.position = Vector2(0, 36)
	title.size = Vector2(720, 54)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	plate.add_child(title)

	_banner = TextureRect.new()
	_banner.texture = Art.result_banner(true)
	_banner.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_banner.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_banner.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_banner.position = Vector2(120, 108)
	_banner.size = Vector2(480, 144)
	_banner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	plate.add_child(_banner)

	_result_text = Label.new()
	_result_text.text = ""
	_result_text.label_settings = _ls_chalk(30)
	_result_text.position = Vector2(48, 268)
	_result_text.size = Vector2(624, 68)
	_result_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_result_text.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_result_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	plate.add_child(_result_text)

	_again_button = _make_action_button(
		"btn_dark_9slice", Vector2(76, 356), Vector2(276, 81),
		"Enter", 100.0, "Again", false, func() -> void:
			_result_overlay.visible = false
			again_pressed.emit()
	)
	_again_button.focus_mode = Control.FOCUS_ALL
	plate.add_child(_again_button)

	var leave_btn: Button = _make_action_button(
		"btn_red_9slice", Vector2(376, 356), Vector2(268, 81),
		"Esc", 78.0, "Leave", true, func() -> void: leave_pressed.emit()
	)
	leave_btn.focus_mode = Control.FOCUS_ALL
	plate.add_child(leave_btn)


# ================================================================== helpers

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
	if PanelAnim.reduced_motion() and not String(anim).begins_with("walk") and not String(anim).begins_with("crossing"):
		spr.animation = anim  # a held pose; only the steps the player has to read keep moving
		spr.stop()
	elif spr.animation != anim or not spr.is_playing():
		spr.play(anim)


func _settle(id: int) -> void:
	var spr: AnimatedSprite2D = _sprites.get(id)
	if spr == null:
		return
	if _states.get(id) in [&"walk", &"idle"]:
		_states[id] = &"idle"
		_play(id, spr.get_meta(&"facing", &"down"), &"idle")


func _play_once(frames: SpriteFrames, pos: Vector2, z: int, angle: float = 0.0) -> void:
	var fx := AnimatedSprite2D.new()
	fx.sprite_frames = frames
	fx.position = pos
	fx.rotation = angle
	fx.z_index = z
	_fx.add_child(fx)
	if PanelAnim.reduced_motion():
		fx.animation = &"default"
		var fade: Tween = fx.create_tween()
		fade.tween_property(fx, "modulate:a", 0.0, 0.25)
		fade.tween_callback(fx.queue_free)
	else:
		fx.animation_finished.connect(fx.queue_free)
		fx.play(&"default")
