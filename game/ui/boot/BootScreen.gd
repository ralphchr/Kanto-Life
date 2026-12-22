extends Control
## Boot intro and loading screen. Shown once when the game opens, before the title screen:
##   1. "Developed by RCB Collectibles" -> fade
##   2. "CMSC 123 Final Project. Educational Purposes only." -> fade
##   3. Loading screen with BGM -> fade to title.
## Positions are native 1920x1080.

@export_file("*.tscn") var next_scene: String = "res://scenes/flow/title_flow.tscn"
@export var min_time: float = 2.4        # seconds the loading screen stays up at least
@export var flip_every: float = 1.0      # seconds between pog flips
@export var version_text: String = "v0.1"

const ASSETS := "res://ui/boot/assets/"
const FONTS := "res://fonts/pixelify_kanto/"

const BG_DARK := Color("#0f1623")        # 50% darker midnight blue
const CREAM := Color("#fbefd5")
const GOLD := Color("#f6c445")
const MUTED := Color("#9fb0c8")
const DIM := Color("#8a9dba")

const SPLASH_FADE_IN: float = 0.55
const SPLASH_HOLD_STUDIO: float = 1.65
const SPLASH_HOLD_COURSE: float = 1.90
const SPLASH_FADE_OUT: float = 0.55
const SPLASH_GAP: float = 0.25
const LOAD_FADE_IN: float = 0.45

const SEG_COUNT := 20
const SEG_X0 := 543
const SEG_Y := 747
const SEG_PITCH := 42

var _faces: Array[Texture2D] = []
var _face_i: int = 2
var _segs: Array[TextureRect] = []
var _lit: int = 0
var _loading_layer: Control
var _splash_layer: Control
var _pog_top: TextureRect
var _pct: Label
var _elapsed: float = 0.0
var _flip_t: float = 0.0
var _shown: float = 0.0
var _in_loading: bool = false
var _done: bool = false
var _skip_card: bool = false


func _ready() -> void:
	UiSettings.load_and_apply(false, get_tree())
	set_anchors_preset(Control.PRESET_FULL_RECT)
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	mouse_filter = Control.MOUSE_FILTER_IGNORE  # otherwise clicks never reach _unhandled_input to skip a card

	var backdrop := ColorRect.new()
	backdrop.color = BG_DARK
	backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
	backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(backdrop)

	_build_loading_layer()
	_build_splash_layer()

	ResourceLoader.load_threaded_request(next_scene)
	_run_intro_sequence()


func _unhandled_input(event: InputEvent) -> void:
	if _in_loading:
		return
	var pressed: bool = false
	if event is InputEventKey:
		var kev: InputEventKey = event as InputEventKey
		if kev.pressed and not kev.echo and kev.keycode in [KEY_SPACE, KEY_ENTER, KEY_KP_ENTER, KEY_ESCAPE]:
			pressed = true
	elif event is InputEventMouseButton:
		var mev: InputEventMouseButton = event as InputEventMouseButton
		if mev.pressed and mev.button_index == MOUSE_BUTTON_LEFT:
			pressed = true
	if pressed:
		_skip_card = true
		get_viewport().set_input_as_handled()


func _build_loading_layer() -> void:
	_loading_layer = Control.new()
	_loading_layer.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST  # it leaves this node in _finish
	_loading_layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	_loading_layer.visible = false
	_loading_layer.modulate.a = 0.0
	add_child(_loading_layer)

	for i: int in range(1, 7):
		_faces.append(load(ASSETS + "pog_face_%d.png" % i) as Texture2D)

	_tex(load(ASSETS + "bg_boot.png") as Texture2D, Vector2(0, 0), _loading_layer)
	_tex(load(ASSETS + "floor_shadow.png") as Texture2D, Vector2(876, 585), _loading_layer)
	_tex(load(ASSETS + "pog_base.png") as Texture2D, Vector2(858, 339), _loading_layer)
	_pog_top = _tex(_faces[_face_i], Vector2(858, 315), _loading_layer)
	_pog_top.pivot_offset = Vector2(102, 99)
	_tex(load(ASSETS + "bar_track.png") as Texture2D, Vector2(525, 729), _loading_layer)

	var seg_tex: Texture2D = load(ASSETS + "seg_on.png") as Texture2D
	for i: int in SEG_COUNT:
		var s: TextureRect = _tex(seg_tex, Vector2(SEG_X0 + SEG_PITCH * i, SEG_Y), _loading_layer)
		s.pivot_offset = Vector2(18, 18)
		s.visible = false
		_segs.append(s)

	# "Loading 60%": two labels in a centred row so the number can be gold.
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 15)
	row.position = Vector2(18, 650)
	row.size = Vector2(1920, 51)
	_loading_layer.add_child(row)
	row.add_child(_label("Loading", "Bold", 42, CREAM))
	_pct = _label("0%", "Bold", 42, GOLD)
	_pct.custom_minimum_size = Vector2(123, 0)  # fits "100%", so "Loading" doesn't shift
	row.add_child(_pct)

	var by: Label = _label("A game by", "Medium", 30, MUTED)
	by.position = Vector2(0, 929)
	by.size = Vector2(1920, 40)
	by.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_loading_layer.add_child(by)

	var studio: Label = _label("RCB Collectibles", "Bold", 36, CREAM)
	studio.position = Vector2(0, 971)
	studio.size = Vector2(1920, 44)
	studio.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_loading_layer.add_child(studio)

	var ver: Label = _label(version_text, "Medium", 27, DIM)
	ver.position = Vector2(1478, 1011)
	ver.size = Vector2(400, 33)
	ver.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_loading_layer.add_child(ver)


func _build_splash_layer() -> void:
	_splash_layer = Control.new()
	_splash_layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	_splash_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_splash_layer)


func _run_intro_sequence() -> void:
	# 1. Developed by RCB Collectibles -> fade
	var card1: Control = _make_card([
		{"text": "Developed by RCB Collectibles", "weight": "Bold", "size": 52, "color": CREAM},
	])
	await _play_card(card1, SPLASH_HOLD_STUDIO)
	if not is_inside_tree():
		return

	# 2. CMSC 123 Final Project. Educational Purposes only. -> fade
	var card2: Control = _make_card([
		{"text": "CMSC 123 Final Project.", "weight": "Bold", "size": 48, "color": CREAM},
		{"text": "Educational Purposes only.", "weight": "Medium", "size": 36, "color": MUTED},
	])
	await _play_card(card2, SPLASH_HOLD_COURSE)
	if not is_inside_tree():
		return

	# 3. Loading screen with BGM
	_enter_loading_screen()


func _make_card(lines: Array[Dictionary]) -> Control:
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	center.modulate.a = 0.0

	var vb := VBoxContainer.new()
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_theme_constant_override("separation", 18)
	vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	center.add_child(vb)

	for entry: Dictionary in lines:
		var lbl: Label = _label(
			String(entry["text"]),
			String(entry["weight"]),
			int(entry["size"]),
			entry["color"] as Color
		)
		lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		vb.add_child(lbl)

	return center


func _play_card(card: Control, hold_seconds: float) -> void:
	_skip_card = false
	_splash_layer.add_child(card)
	var tw_in: Tween = create_tween()
	tw_in.tween_property(card, "modulate:a", 1.0, SPLASH_FADE_IN).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	await _await_tween_or_skip(tw_in)
	if not is_inside_tree():
		return
	card.modulate.a = 1.0

	var held: float = 0.0
	while held < hold_seconds and not _skip_card:
		await get_tree().process_frame
		if not is_inside_tree():
			return
		held += get_process_delta_time()

	var fade_out_dur: float = 0.22 if _skip_card else SPLASH_FADE_OUT
	var tw_out: Tween = create_tween()
	tw_out.tween_property(card, "modulate:a", 0.0, fade_out_dur).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	await tw_out.finished
	if not is_inside_tree():
		return
	card.queue_free()

	if not _skip_card:
		await get_tree().create_timer(SPLASH_GAP).timeout


func _await_tween_or_skip(tw: Tween) -> void:
	while tw.is_valid() and tw.is_running():
		if _skip_card:
			tw.kill()
			return
		await get_tree().process_frame
		if not is_inside_tree():
			return


func _enter_loading_screen() -> void:
	_splash_layer.visible = false
	_loading_layer.visible = true
	_loading_layer.modulate.a = 0.0
	_elapsed = 0.0
	_flip_t = 0.0
	_in_loading = true
	SoundBank.play_music(&"bgm_loading", self)
	var tw: Tween = create_tween()
	tw.tween_property(_loading_layer, "modulate:a", 1.0, LOAD_FADE_IN).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)


func _process(delta: float) -> void:
	if not _in_loading:
		return

	_elapsed += delta

	_flip_t += delta
	if _flip_t >= flip_every:
		_flip_t = 0.0
		_flip()

	if _done:
		return

	var progress: Array = []
	var status: ResourceLoader.ThreadLoadStatus = ResourceLoader.load_threaded_get_status(next_scene, progress)
	var real: float = 0.0
	match status:
		ResourceLoader.THREAD_LOAD_LOADED:
			real = 1.0
		ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			real = float(progress[0]) if progress.size() > 0 else 0.0
		_:
			push_error("Boot: could not load " + next_scene)
			set_process(false)
			return

	# The bar never runs ahead of real loading, and never fills faster than min_time.
	var target: float = minf(real, clampf(_elapsed / min_time, 0.0, 1.0))
	_shown = move_toward(_shown, target, delta * 1.5)
	_update_bar()

	if status == ResourceLoader.THREAD_LOAD_LOADED and _shown >= 1.0:
		_done = true
		_finish()


func _update_bar() -> void:
	var n: int = int(floor(_shown * SEG_COUNT + 0.0001))
	while _lit < n:
		var s: TextureRect = _segs[_lit]
		s.visible = true
		if not PanelAnim.reduced_motion():
			s.scale = Vector2(1.25, 1.25)
			create_tween().tween_property(s, "scale", Vector2.ONE, 0.12)
		_lit += 1
	_pct.text = "%d%%" % int(round(_shown * 100.0))


func _flip() -> void:
	if PanelAnim.reduced_motion():
		_next_face()
		return
	var t: Tween = create_tween()
	t.tween_property(_pog_top, "scale:x", 0.0, 0.12).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	t.tween_callback(_next_face)
	t.tween_property(_pog_top, "scale:x", 1.0, 0.12).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)


func _next_face() -> void:
	_face_i = (_face_i + 1) % _faces.size()
	_pog_top.texture = _faces[_face_i]


func _finish() -> void:
	set_process(false)  # no new pog flip: the current one ends within the wait below
	await get_tree().create_timer(0.3).timeout
	if not is_inside_tree():
		return
	var packed: PackedScene = ResourceLoader.load_threaded_get(next_scene) as PackedScene
	if packed == null:
		push_error("Boot: failed to unpack " + next_scene)
		return
	# Building the title freezes the game for a second or more, with no scene to draw. The loading
	# picture waits on the root until the title fades it out, or the window would turn grey.
	var cover := CanvasLayer.new()
	cover.layer = 100
	get_tree().root.add_child(cover)
	_loading_layer.reparent(cover)
	get_tree().root.set_meta(&"boot_cover", cover)
	get_tree().change_scene_to_packed(packed)


func _exit_tree() -> void:
	if not next_scene.is_empty():
		var st: ResourceLoader.ThreadLoadStatus = ResourceLoader.load_threaded_get_status(next_scene)
		if st == ResourceLoader.THREAD_LOAD_IN_PROGRESS or st == ResourceLoader.THREAD_LOAD_LOADED:
			ResourceLoader.load_threaded_get(next_scene)


func _tex(tex: Texture2D, pos: Vector2, parent: Node = self) -> TextureRect:
	var r := TextureRect.new()
	r.texture = tex
	r.stretch_mode = TextureRect.STRETCH_KEEP
	r.position = pos
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(r)
	return r


func _label(text: String, weight: String, px: int, color: Color) -> Label:
	var l := Label.new()
	l.text = text
	var ls := LabelSettings.new()
	ls.font = load(FONTS + "PixelifyKanto-%s.ttf" % weight) as Font
	ls.font_size = px
	ls.font_color = color
	l.label_settings = ls
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l
