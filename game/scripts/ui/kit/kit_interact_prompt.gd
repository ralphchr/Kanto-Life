class_name KitInteractPrompt
extends PanelContainer
## "[E] Kausapin" pill with a key cap that bobs gently. set_prompt("E", "Kausapin si Aling Nena"); an empty key
## shows the text alone. show_prompt() pops it in (scale + fade), hide_prompt() pops it out.
## Position it yourself (e.g. bottom center of the HUD); KitPromptProxy does that for the hub's prompt label.

var _row: HBoxContainer
var _label: Label
var _cap: Control
var _holder: Control
var _t: float = 0.0
var _shown: bool = false
var _tw: Tween


func _init() -> void:
	theme_type_variation = &"Toast"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_row = HBoxContainer.new()
	_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_row.add_theme_constant_override("separation", 10)
	add_child(_row)
	_label = Label.new()
	_label.theme_type_variation = &"OnDark"
	_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_row.add_child(_label)


func _ready() -> void:
	KitTheme.apply(self)


func set_prompt(key: String, text: String) -> void:
	if _holder != null:
		_holder.queue_free()
		_holder = null
		_cap = null
	if key != "":
		_holder = Control.new()  # the cap bobs inside a holder because a container owns its children's positions
		_holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_holder.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		_row.add_child(_holder)
		_row.move_child(_holder, 0)
		_cap = PixelIcons.key_cap(key)
		_holder.add_child(_cap)
		var cap_sz: Vector2 = _cap.get_combined_minimum_size()
		_cap.size = cap_sz
		_holder.custom_minimum_size = Vector2(cap_sz.x, cap_sz.y + 6.0)
	_label.text = text
	reset_size()
	pivot_offset = size * 0.5


func show_prompt() -> void:
	if _shown:
		return
	_shown = true
	if _tw != null:
		_tw.kill()
	show()
	pivot_offset = get_combined_minimum_size() * 0.5
	scale = Vector2(0.7, 0.7)
	modulate.a = 0.0
	_tw = create_tween().set_parallel(true)
	_tw.tween_property(self, "scale", Vector2.ONE, 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_tw.tween_property(self, "modulate:a", 1.0, 0.1)


func hide_prompt() -> void:
	if not _shown:
		return
	_shown = false
	if _tw != null:
		_tw.kill()
	_tw = create_tween().set_parallel(true)
	_tw.tween_property(self, "scale", Vector2(0.8, 0.8), 0.12).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	_tw.tween_property(self, "modulate:a", 0.0, 0.12)
	_tw.chain().tween_callback(hide)


func _process(delta: float) -> void:
	_t += delta
	if _cap != null and _holder != null and visible:
		var cap_sz: Vector2 = _cap.get_combined_minimum_size()
		if _cap.size != cap_sz:
			_cap.size = cap_sz
		var need: Vector2 = Vector2(cap_sz.x, cap_sz.y + 6.0)
		if _holder.custom_minimum_size != need:
			_holder.custom_minimum_size = need
			reset_size()
		_cap.position = Vector2(0.0, 3.0 + roundf(sin(_t * 4.0) * 1.5))
