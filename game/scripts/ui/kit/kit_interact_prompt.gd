class_name KitInteractPrompt
extends PanelContainer
## "[E] Kausapin" pill with a key cap that bobs gently. set_prompt("E", "Kausapin si Aling Nena").
## show_prompt() / hide_prompt() fade it. Position it yourself (e.g. bottom center of the HUD).

var _row: HBoxContainer
var _label: Label
var _cap: Control
var _t: float = 0.0


func _init() -> void:
	theme_type_variation = &"Toast"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_row = HBoxContainer.new()
	_row.add_theme_constant_override("separation", 10)
	add_child(_row)
	_label = Label.new()
	_label.theme_type_variation = &"OnDark"
	_row.add_child(_label)


func _ready() -> void:
	KitTheme.apply(self)


func set_prompt(key: String, text: String) -> void:
	if _cap != null:
		_cap.queue_free()
	_cap = PixelIcons.key_cap(key)
	_row.add_child(_cap)
	_row.move_child(_cap, 0)
	_label.text = text


func show_prompt() -> void:
	if visible and modulate.a >= 1.0:
		return
	show()
	modulate.a = 0.0
	create_tween().tween_property(self, "modulate:a", 1.0, 0.15)


func hide_prompt() -> void:
	if not visible:
		return
	var tw: Tween = create_tween()
	tw.tween_property(self, "modulate:a", 0.0, 0.12)
	tw.tween_callback(hide)


func _process(delta: float) -> void:
	_t += delta
	if _cap != null and visible:
		_cap.pivot_offset = _cap.size * 0.5
		var big: bool = fmod(_t, 1.0) < 0.5
		_cap.scale = Vector2.ONE * (1.12 if big else 1.0)
