class_name KitPromptProxy
extends Label
## Turns the hub's plain `$UI/Prompt` Label into a KitInteractPrompt without hub.gd changing: the label keeps
## being the state holder ("[E]  Place" text, show/hide) but draws nothing, and a pill next to it does the drawing:
## key cap + place name, pops in and out, and bobs gently. Attach with `label.set_script(KitPromptProxy)` then `setup()`.
## The pill sits bottom center, 36 px above the edge, so it never reaches the top-left HUD.

const BOTTOM_GAP: float = 36.0

var _pill: KitInteractPrompt
var _last_text: String = ""
var _last_shown: bool = false
var _t: float = 0.0


func setup() -> void:
	self_modulate = Color(1, 1, 1, 0)  # the label stays invisible; the pill is the visible one
	add_theme_stylebox_override("normal", StyleBoxEmpty.new())
	_pill = KitInteractPrompt.new()
	_pill.visible = false
	get_parent().add_child(_pill)
	KitTheme.apply(_pill)
	_last_text = text
	_last_shown = false
	set_process(true)  # set_script after _ready does not switch _process on by itself


func _exit_tree() -> void:
	if _pill != null and is_instance_valid(_pill):
		_pill.queue_free()


func _process(delta: float) -> void:
	if _pill == null:
		return
	_t += delta
	var shown: bool = is_visible_in_tree()
	if text != _last_text or (shown and not _last_shown):
		_last_text = text
		if text.begins_with("[E]"):
			_pill.set_prompt("E", text.substr(3).strip_edges())
		else:
			_pill.set_prompt("", text)
	if shown != _last_shown:
		_last_shown = shown
		if shown:
			_pill.show_prompt()
		else:
			_pill.hide_prompt()
	if _pill.visible:
		var vp: Vector2 = get_viewport_rect().size
		var s: Vector2 = _pill.get_combined_minimum_size()
		_pill.size = s
		_pill.position = Vector2(roundf((vp.x - s.x) * 0.5), roundf(vp.y - BOTTOM_GAP - s.y + sin(_t * 3.0) * 2.0))
