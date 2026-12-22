class_name PogsIntro
extends Control
## Pogs transition screen (1920x1080).
## The four POGS letter pogs drop in one by one, the location tag slides up,
## the rule line fades in, the screen holds, then fades out and moves on.
## Any key or click skips it once the first pog has started falling.

signal pog_landed(index: int)  # hook a "tak" slap sound here
signal finished

@export var asset_dir := "res://ui/pogs_transition/assets/"
## Scene to open when done. Leave empty to only emit `finished`.
@export_file("*.tscn") var next_scene := ""
@export var hold_time := 1.2

const POGS := [
	{"file": "pog_P.png", "pos": Vector2(432, 369)},
	{"file": "pog_O.png", "pos": Vector2(708, 336)},
	{"file": "pog_G.png", "pos": Vector2(984, 360)},
	{"file": "pog_S.png", "pos": Vector2(1260, 330)},
]
const SHADOW_X := [456, 732, 1008, 1284]
const SHADOW_Y := 603
const TAG_POS := Vector2(628, 702)
const RULE_POS := Vector2(593, 858)
const DROP_HEIGHT := 720.0
const STAGGER := 0.1
const FALL_TIME := 0.22
const BOB_STEP := 6.0  # one sprite pixel at 6x, keeps the bob on the pixel grid

var _pogs: Array[TextureRect] = []
var _shadows: Array[TextureRect] = []
var _landed: Array[bool] = [false, false, false, false]
var _time := 0.0
var _done := false
var _can_skip := false


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_add_rect("bg.png", Vector2.ZERO)
	for i in POGS.size():
		var sh := _add_rect("pog_shadow.png", Vector2(SHADOW_X[i], SHADOW_Y))
		sh.pivot_offset = sh.size / 2.0
		sh.scale = Vector2.ZERO
		_shadows.append(sh)
	for p in POGS:
		var r := _add_rect(p["file"], p["pos"])
		r.pivot_offset = Vector2(r.size.x / 2.0, r.size.y)  # squash from the bottom
		r.position.y -= DROP_HEIGHT
		_pogs.append(r)
	var tag := _add_rect("location_tag.png", TAG_POS + Vector2(0, 42))
	tag.modulate.a = 0.0
	var rule := _add_rect("rule_line.png", RULE_POS)
	rule.modulate.a = 0.0
	_play(tag, rule)


func _add_rect(file: String, pos: Vector2) -> TextureRect:
	var r := TextureRect.new()
	r.texture = load(asset_dir + file)
	r.stretch_mode = TextureRect.STRETCH_KEEP
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	r.position = pos
	r.size = r.texture.get_size()
	add_child(r)
	return r


func _play(tag: TextureRect, rule: TextureRect) -> void:
	_can_skip = true
	if PanelAnim.reduced_motion():  # everything in place at once: no drop, no squash, no bob
		for i in _pogs.size():
			_pogs[i].position.y = POGS[i]["pos"].y
			_shadows[i].scale = Vector2.ONE
		tag.position.y = TAG_POS.y
		tag.modulate.a = 1.0
		rule.modulate.a = 1.0
		var still := create_tween()
		still.tween_interval(hold_time)
		still.tween_callback(_finish)
		return
	for i in _pogs.size():
		var pog := _pogs[i]
		var target_y: float = POGS[i]["pos"].y
		var tw := create_tween()
		tw.tween_interval(i * STAGGER)
		tw.tween_property(pog, "position:y", target_y, FALL_TIME).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tw.tween_callback(_on_land.bind(i))
		tw.tween_property(pog, "scale", Vector2(1.12, 0.88), 0.05)
		tw.tween_property(pog, "scale", Vector2.ONE, 0.14).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

	var main := create_tween()
	main.tween_interval(STAGGER * 3 + FALL_TIME + 0.2)
	main.tween_property(tag, "position:y", TAG_POS.y, 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	main.parallel().tween_property(tag, "modulate:a", 1.0, 0.15)
	main.tween_interval(0.08)
	main.tween_property(rule, "modulate:a", 1.0, 0.2)
	main.tween_interval(hold_time)
	main.tween_callback(_finish)


func _on_land(i: int) -> void:
	_landed[i] = true
	var tw := create_tween()
	tw.tween_property(_shadows[i], "scale", Vector2.ONE, 0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	pog_landed.emit(i)


func _process(delta: float) -> void:
	_time += delta
	# Gentle idle bob after landing, out of step per pog, snapped to whole sprite pixels.
	for i in _pogs.size():
		if not _landed[i] or _pogs[i].scale != Vector2.ONE:
			continue
		var offset := roundf(sin(_time * 3.0 + i * 1.3)) * BOB_STEP
		_pogs[i].position.y = POGS[i]["pos"].y + offset


## Keys and clicks are swallowed for as long as this screen is up, so none reach what is underneath.
## Joypad events pass on: a translator to keys needs to see the releases too.
func _input(event: InputEvent) -> void:
	if event is InputEventKey or event is InputEventMouseButton:
		get_viewport().set_input_as_handled()
	elif not event is InputEventJoypadButton:
		return
	if _can_skip and event.is_pressed() and not event.is_echo():
		_finish()


func _finish() -> void:
	if _done:
		return
	_done = true
	var tw := create_tween()
	tw.tween_property(self, "modulate", Color.BLACK, 0.15)
	await tw.finished
	finished.emit()
	if next_scene != "":
		get_tree().change_scene_to_file(next_scene)
