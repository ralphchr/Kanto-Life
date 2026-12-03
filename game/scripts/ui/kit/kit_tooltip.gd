class_name KitTooltip
extends PanelContainer
## Hover tooltip panel: gold title line + body. Add it once to a screen, then
## KitTooltip.attach(tip, some_control, "Common", "Madaling makuha.")  or call show_tip(title, body, screen_pos).

const DELAY: float = 0.4

var _title: Label
var _body: Label


func _init() -> void:
	theme_type_variation = &"Tooltip"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	z_index = 100
	var box: VBoxContainer = VBoxContainer.new()
	box.add_theme_constant_override("separation", 0)
	add_child(box)
	_title = Label.new()
	_title.theme_type_variation = &"OnDark"
	_title.add_theme_color_override("font_color", KantoTheme.GOLD)
	_body = Label.new()
	_body.theme_type_variation = &"OnDark"
	_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_body.custom_minimum_size = Vector2(180, 0)
	_body.add_theme_constant_override("line_spacing", -4)
	box.add_child(_title)
	box.add_child(_body)
	hide()


func _ready() -> void:
	KitTheme.apply(self)


func show_tip(title: String, body: String, at: Vector2) -> void:
	_title.text = title
	_title.visible = title != ""
	_body.text = body
	reset_size()
	var vp: Vector2 = get_viewport_rect().size
	global_position = Vector2(clampf(at.x, 4.0, vp.x - size.x - 4.0), clampf(at.y, 4.0, vp.y - size.y - 4.0))
	show()


func hide_tip() -> void:
	hide()


## Shows `tip` below `target` after the pointer (or focus) has rested on it for 0.4 s; leaving hides it at once.
static func attach(tip: KitTooltip, target: Control, title: String, body: String) -> void:
	var token: Array[int] = [0]  # bumped on every enter/leave, so a stale timer shows nothing
	var place: Callable = func() -> void:
		token[0] += 1
		var mine: int = token[0]
		await target.get_tree().create_timer(DELAY, true).timeout
		if mine == token[0] and is_instance_valid(target) and (target.is_hovered() or target.has_focus()):
			tip.show_tip(title, body, target.get_global_rect().position + Vector2(0.0, target.size.y + 8.0))
	var away: Callable = func() -> void:
		token[0] += 1
		tip.hide_tip()
	target.mouse_entered.connect(place)
	target.focus_entered.connect(place)
	target.mouse_exited.connect(away)
	target.focus_exited.connect(away)
