class_name PogReveal
extends Control
## Trading-card reveal overlay for won pogs. Reusable scene/script; emits `finished` when dismissed.

signal finished

const CARD_SIZE: Vector2 = Vector2(360, 500)

const HOLO_SHADER: String = """
shader_type canvas_item;
uniform float time_sec = 0.0;
uniform float strength = 0.0;
uniform vec2 tilt = vec2(0.0, 0.0);

void fragment() {
	float sweep = UV.x * 0.75 + UV.y * 0.45 - time_sec * 0.55 + tilt.x * 0.25;
	float band = smoothstep(0.18, 0.0, abs(fract(sweep) - 0.5));
	vec3 rainbow = 0.5 + 0.5 * cos(TAU * (vec3(0.0, 0.33, 0.67) + sweep * 1.4));
	float glint = step(0.96, fract(sin(dot(floor(UV * 18.0), vec2(12.9898, 78.233)) + floor(time_sec * 4.0)) * 43758.5453));
	float a = clamp((band * 0.38 + glint * 0.60) * strength, 0.0, 0.75);
	vec3 col = mix(rainbow, vec3(1.0, 0.98, 0.85), glint * 0.7);
	COLOR = vec4(col, a);
}
"""

var _dim: ColorRect
var _burst: _LightBurst
var _card_holder: Control
var _card_back: PanelContainer
var _card_front: PanelContainer
var _holo_overlay: ColorRect
var _holo_mat: ShaderMaterial
var _art: TextureRect
var _num_lbl: Label
var _name_lbl: Label
var _rarity_lbl: Label
var _badge_panel: PanelContainer
var _badge_lbl: Label
var _hint_lbl: Label

var _pog_id: int = 1
var _design_name: String = "Tsinelas"
var _rarity_label: String = "Common"
var _rarity_index: int = 0
var _is_new: bool = true
var _dup_count: int = 1

var _revealed: bool = false
var _dismissed: bool = false
var _time: float = 0.0
var _shake_amp: float = 0.0
var _tw: Tween = null
var _card_base_pos: Vector2 = Vector2.ZERO


class _LightBurst extends Control:
	var burst_color: Color = Color("f2c14e")
	var intensity: float = 0.0
	var rot: float = 0.0

	func _init() -> void:
		set_anchors_preset(Control.PRESET_FULL_RECT)
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		visible = false

	func _process(delta: float) -> void:
		if not visible:
			return
		if not PanelAnim.reduced_motion():
			rot += delta * 0.55
		queue_redraw()

	func _draw() -> void:
		if intensity <= 0.01:
			return
		var c: Vector2 = size * 0.5
		var rays: int = 12
		var radius: float = maxf(size.x, size.y) * 0.48
		for i: int in range(rays):
			var a0: float = rot + float(i) * TAU / float(rays)
			var a1: float = a0 + TAU / float(rays * 2)
			var pts: PackedVector2Array = PackedVector2Array([
				c,
				c + Vector2(cos(a0), sin(a0)) * radius,
				c + Vector2(cos(a1), sin(a1)) * radius,
			])
			var col: Color = burst_color
			col.a = 0.22 * intensity
			draw_colored_polygon(pts, col)


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	KantoTheme.apply(self)
	_build_ui()


func _build_ui() -> void:
	_dim = ColorRect.new()
	_dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	_dim.color = Color(0.06, 0.04, 0.08, 0.80)
	_dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_dim)

	_burst = _LightBurst.new()
	add_child(_burst)

	var center: CenterContainer = CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(center)

	var col: VBoxContainer = VBoxContainer.new()
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_theme_constant_override("separation", 18)
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	center.add_child(col)

	# The column sorts this slot, not the card: a sort would reset the card's scale and tilt,
	# and would stretch it to the width of the hint text.
	var slot: Control = Control.new()
	slot.custom_minimum_size = CARD_SIZE
	slot.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	slot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(slot)

	_card_holder = Control.new()
	_card_holder.size = CARD_SIZE
	_card_holder.pivot_offset = CARD_SIZE * 0.5
	_card_holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	slot.add_child(_card_holder)

	_card_back = _build_card_back()
	_card_holder.add_child(_card_back)

	_card_front = _build_card_front()
	_card_front.visible = false
	_card_holder.add_child(_card_front)

	_hint_lbl = Label.new()
	_hint_lbl.text = "Click or press any key to continue"
	_hint_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hint_lbl.add_theme_font_override("font", KantoTheme.font_ui_semibold())
	_hint_lbl.add_theme_font_size_override("font_size", 30)
	_hint_lbl.add_theme_color_override("font_color", KantoTheme.CREAM)
	_hint_lbl.add_theme_color_override("font_outline_color", KantoTheme.INK)
	_hint_lbl.add_theme_constant_override("outline_size", 3)
	_hint_lbl.modulate.a = 0.0  # hidden but keeps its space, so the card does not jump
	col.add_child(_hint_lbl)


func _build_card_back() -> PanelContainer:
	var p: PanelContainer = PanelContainer.new()
	p.set_anchors_preset(Control.PRESET_FULL_RECT)
	p.add_theme_stylebox_override("panel", KantoTheme.box(Color("342542"), 4, 18))
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE

	var inner: PanelContainer = PanelContainer.new()
	inner.add_theme_stylebox_override("panel", KantoTheme.flat(Color("4c3462"), KantoTheme.GOLD, 3, 14))
	inner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_child(inner)

	var vb: VBoxContainer = VBoxContainer.new()
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_theme_constant_override("separation", 10)
	inner.add_child(vb)

	var icon: TextureRect = PixelIcons.rect("pog", 4)
	icon.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	vb.add_child(icon)

	var lbl: Label = Label.new()
	lbl.text = "KANTO POGS"
	lbl.theme_type_variation = &"Heading"
	lbl.add_theme_font_size_override("font_size", 30)
	lbl.add_theme_color_override("font_color", KantoTheme.GOLD)
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(lbl)
	return p


func _build_card_front() -> PanelContainer:
	var p: PanelContainer = PanelContainer.new()
	p.set_anchors_preset(Control.PRESET_FULL_RECT)
	p.clip_contents = true
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE

	var vb: VBoxContainer = VBoxContainer.new()
	vb.add_theme_constant_override("separation", 8)
	vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_child(vb)

	var top_row: HBoxContainer = HBoxContainer.new()
	top_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.add_child(top_row)

	_num_lbl = Label.new()
	_num_lbl.add_theme_font_override("font", KantoTheme.font_ui_semibold())
	_num_lbl.add_theme_font_size_override("font_size", KantoTheme.FS_BODY)
	_num_lbl.add_theme_color_override("font_color", KantoTheme.INK)
	_num_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top_row.add_child(_num_lbl)

	_badge_panel = PanelContainer.new()
	_badge_panel.add_theme_stylebox_override("panel", KantoTheme.box(KantoTheme.GOLD, 2, 4))
	_badge_lbl = Label.new()
	_badge_lbl.add_theme_font_override("font", KantoTheme.font_ui())
	_badge_lbl.add_theme_font_size_override("font_size", KantoTheme.FS_BODY)
	_badge_lbl.add_theme_color_override("font_color", KantoTheme.INK)
	_badge_panel.add_child(_badge_lbl)
	top_row.add_child(_badge_panel)

	var art_frame: PanelContainer = PanelContainer.new()
	art_frame.size_flags_vertical = Control.SIZE_EXPAND_FILL
	art_frame.add_theme_stylebox_override("panel", KantoTheme.flat(Color(0.98, 0.94, 0.84), KantoTheme.INK, 2, 12))
	art_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.add_child(art_frame)

	_art = TextureRect.new()
	_art.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_art.custom_minimum_size = Vector2(256, 256)  # twice the 128 px pog picture
	_art.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_art.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	art_frame.add_child(_art)

	_name_lbl = Label.new()
	_name_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_name_lbl.add_theme_font_override("font", KantoTheme.font_ui())
	_name_lbl.add_theme_font_size_override("font_size", 30)
	_name_lbl.add_theme_color_override("font_color", KantoTheme.INK)
	vb.add_child(_name_lbl)

	_rarity_lbl = Label.new()
	_rarity_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_rarity_lbl.add_theme_font_override("font", KantoTheme.font_ui_semibold())
	_rarity_lbl.add_theme_font_size_override("font_size", KantoTheme.FS_BODY)
	vb.add_child(_rarity_lbl)

	_holo_overlay = ColorRect.new()
	_holo_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_holo_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_holo_overlay.color = Color(1.0, 1.0, 1.0, 0.0)
	var sh: Shader = Shader.new()
	sh.code = HOLO_SHADER
	_holo_mat = ShaderMaterial.new()
	_holo_mat.shader = sh
	_holo_mat.set_shader_parameter("strength", 0.0)
	_holo_overlay.material = _holo_mat
	_holo_overlay.visible = false
	p.add_child(_holo_overlay)

	return p


func show_card(pog_id: int, design_name: String, rarity_label: String,
		rarity_index: int, is_new: bool, dup_count: int = 1) -> void:
	_pog_id = pog_id
	_design_name = design_name
	_rarity_label = rarity_label
	_rarity_index = clampi(rarity_index, 0, 3)
	_is_new = is_new
	_dup_count = maxi(1, dup_count)
	_revealed = false
	_dismissed = false

	_apply_card_data()
	_start_sequence()
	modulate.a = 0.0
	create_tween().tween_property(self, "modulate:a", 1.0, 0.18).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


func _apply_card_data() -> void:
	var border_col: Color = KantoTheme.RARITY_COLORS[_rarity_index]
	var bg_col: Color = KantoTheme.PAPER if _rarity_index == 0 else (
		Color("eef7ee") if _rarity_index == 1 else (Color("eaf2ff") if _rarity_index == 2 else Color("fff6db")))
	_card_front.add_theme_stylebox_override("panel", KantoTheme.flat(bg_col, border_col, 5 if _rarity_index >= 2 else 3, 16))
	_art.texture = PogFaces.texture_for(_pog_id, _rarity_index, PogStage.FACE_DETAIL)
	_num_lbl.text = "#%02d / 30" % _pog_id
	_name_lbl.text = _design_name
	_rarity_lbl.text = _rarity_label.to_upper()
	_rarity_lbl.add_theme_color_override("font_color", border_col.darkened(0.25) if _rarity_index > 0 else KantoTheme.BROWN)

	if _is_new:
		_badge_lbl.text = "NEW!"
		_badge_panel.add_theme_stylebox_override("panel", KantoTheme.box(KantoTheme.GOLD, 2, 4))
		_hint_lbl.text = "Click or press any key to continue"
	else:
		_badge_lbl.text = "x%d" % _dup_count
		_badge_panel.add_theme_stylebox_override("panel", KantoTheme.box(KantoTheme.PAPER_DARK, 2, 4))
		_hint_lbl.text = "Already in your album  -  Click or press any key"

	var is_rare: bool = _rarity_index >= 2
	_holo_overlay.visible = is_rare
	_holo_mat.set_shader_parameter("strength", 0.85 if _rarity_index == 3 else (0.65 if _rarity_index == 2 else 0.0))
	_burst.visible = (_rarity_index == 3 and _is_new)
	_burst.burst_color = KantoTheme.GOLD
	_burst.intensity = 0.0


func _start_sequence() -> void:
	if _tw != null and _tw.is_valid():
		_tw.kill()
	_card_back.visible = true
	_card_front.visible = false
	_hint_lbl.modulate.a = 0.0
	_card_holder.scale = Vector2.ONE if _is_new else Vector2(0.85, 0.85)
	_card_holder.rotation = 0.0

	if PanelAnim.reduced_motion():  # no spin or shake: a short wait, then the face fades in
		_tw = create_tween()
		_tw.tween_interval(0.2)
		_tw.tween_callback(_flip_to_front)
		_tw.tween_property(_card_front, "modulate:a", 1.0, PanelAnim.REDUCED_TIME).from(0.0)
		return

	if not _is_new:
		_tw = create_tween()
		_tw.tween_interval(0.12)
		_tw.tween_property(_card_holder, "scale:x", 0.0, 0.12)
		_tw.tween_callback(_flip_to_front)
		_tw.tween_property(_card_holder, "scale:x", 0.85, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		return

	var tension_dur: float = 1.25 if _rarity_index == 3 else (0.95 if _rarity_index == 2 else 0.65)
	_play_tension_sfx(tension_dur)
	_tw = create_tween()
	_tw.tween_method(func(k: float) -> void:
		_shake_amp = (10.0 * k) if UiSettings.screen_shake else 0.0, 0.0, 1.0, tension_dur)
	_tw.tween_callback(func() -> void: _shake_amp = 0.0)
	_tw.tween_property(_card_holder, "scale:x", 0.0, 0.14).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	_tw.tween_callback(_flip_to_front)
	_tw.tween_property(_card_holder, "scale:x", 1.0, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _flip_to_front() -> void:
	_revealed = true
	_card_back.visible = false
	_card_front.visible = true
	_hint_lbl.modulate.a = 1.0
	_shake_amp = 0.0
	if _rarity_index == 3 and _is_new:
		_burst.intensity = 1.0
	_play_reveal_sfx(_rarity_index, _is_new)


func _process(delta: float) -> void:
	_time += delta
	if _card_base_pos == Vector2.ZERO and _card_holder != null:
		_card_base_pos = _card_holder.position
	if _shake_amp > 0.1:
		_card_holder.rotation = randf_range(-0.04, 0.04) * (_shake_amp * 0.1)
	elif _revealed and _rarity_index >= 2 and not PanelAnim.reduced_motion():
		var m: Vector2 = get_local_mouse_position()
		var center: Vector2 = size * 0.5
		var norm: Vector2 = Vector2(clampf((m.x - center.x) / 400.0, -1.0, 1.0), clampf((m.y - center.y) / 300.0, -1.0, 1.0))
		_card_holder.rotation = lerpf(_card_holder.rotation, norm.x * 0.07, delta * 8.0)
		_holo_mat.set_shader_parameter("time_sec", _time)
		_holo_mat.set_shader_parameter("tilt", norm)
	else:
		_card_holder.rotation = lerpf(_card_holder.rotation, 0.0, delta * 10.0)
		if _holo_overlay.visible and not PanelAnim.reduced_motion():
			_holo_mat.set_shader_parameter("time_sec", _time)


func _input(event: InputEvent) -> void:
	if _dismissed:
		if event is InputEventKey or event is InputEventMouseButton:
			get_viewport().set_input_as_handled()  # still fading out
		return
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_dismiss()
		return
	var is_press: bool = (event is InputEventMouseButton and (event as InputEventMouseButton).pressed) \
		or (event is InputEventKey and (event as InputEventKey).pressed and not (event as InputEventKey).echo)
	if is_press:
		get_viewport().set_input_as_handled()
		if not _revealed:
			if _tw != null and _tw.is_valid():
				_tw.kill()
			_shake_amp = 0.0
			_card_holder.scale = Vector2.ONE if _is_new else Vector2(0.85, 0.85)
			_flip_to_front()
		else:
			_dismiss()


func _dismiss() -> void:
	if _dismissed:
		return
	_dismissed = true
	if _tw != null and _tw.is_valid():
		_tw.kill()
	var out: Tween = create_tween()
	out.tween_property(self, "modulate:a", 0.0, 0.12).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	await out.finished
	finished.emit()


func _play_tension_sfx(dur: float) -> void:
	if not is_inside_tree():
		return
	var rate: int = 22050
	var count: int = int(rate * dur)
	var bytes: PackedByteArray = PackedByteArray()
	bytes.resize(count * 2)
	for i: int in range(count):
		var k: float = float(i) / float(maxi(1, count))
		var t: float = float(i) / float(rate)
		var f: float = lerpf(180.0, 520.0, k * k)
		var v: float = sin(t * TAU * f) * (0.15 + 0.35 * k)
		bytes.encode_s16(i * 2, clampi(int(v * 32767.0), -32767, 32767))
	var wav: AudioStreamWAV = AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = rate
	wav.data = bytes
	_play_wav(wav, -10.0)


func _play_reveal_sfx(rarity: int, is_new: bool) -> void:
	if not is_inside_tree():
		return
	var rate: int = 22050
	var notes: Array = [523.25, 659.25] if rarity < 2 else [523.25, 659.25, 783.99, 1046.5, 1318.5]
	var dur: float = 0.35 if not is_new else (0.85 if rarity >= 2 else 0.45)
	var count: int = int(rate * dur)
	var bytes: PackedByteArray = PackedByteArray()
	bytes.resize(count * 2)
	for i: int in range(count):
		var t: float = float(i) / float(rate)
		var k: float = float(i) / float(maxi(1, count))
		var idx: int = mini(int(k * float(notes.size())), notes.size() - 1)
		var env: float = sin(minf(k * 6.0, 1.0) * PI * 0.5) * (1.0 - k * 0.7)
		var f: float = notes[idx]
		var v: float = (sin(t * TAU * f) * 0.5 + sin(t * TAU * f * 2.0) * 0.2) * env * 0.45
		bytes.encode_s16(i * 2, clampi(int(v * 32767.0), -32767, 32767))
	var wav: AudioStreamWAV = AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = rate
	wav.data = bytes
	_play_wav(wav, -6.0)


func _play_wav(wav: AudioStreamWAV, db: float) -> void:
	var p: AudioStreamPlayer = AudioStreamPlayer.new()
	p.bus = AudioBuses.SFX
	p.stream = wav
	p.volume_db = db
	p.finished.connect(p.queue_free)
	add_child(p)
	p.play()


func demo() -> void:
	demo_state(&"rare")


func demo_state(mode: StringName) -> void:
	match mode:
		&"back":
			show_card(29, "Mayon Spark", "Legendary", 3, true, 1)
			if _tw != null and _tw.is_valid():
				_tw.kill()
			_revealed = false
			_card_back.visible = true
			_card_front.visible = false
			_hint_lbl.modulate.a = 0.0
		&"common":
			show_card(1, "Tsinelas", "Common", 0, true, 1)
			if _tw != null and _tw.is_valid():
				_tw.kill()
			_card_holder.scale = Vector2.ONE
			_flip_to_front()
		&"dup":
			show_card(1, "Tsinelas", "Common", 0, false, 2)
			if _tw != null and _tw.is_valid():
				_tw.kill()
			_card_holder.scale = Vector2(0.85, 0.85)
			_flip_to_front()
		_:
			show_card(29, "Mayon Spark", "Legendary", 3, true, 1)
			if _tw != null and _tw.is_valid():
				_tw.kill()
			_card_holder.scale = Vector2.ONE
			_flip_to_front()
