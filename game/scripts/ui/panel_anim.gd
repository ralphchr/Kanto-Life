class_name PanelAnim
extends RefCounted
## Shared UI motion helpers: open/close transitions, stagger reveals, number count-ups, and button feedback.
## All tweens use TWEEN_PAUSE_PROCESS and ignore time_scale so paused overlays animate smoothly.
## When UiSettings.screen_shake is false (reduced motion), scale bounces/overshoots collapse to crisp fades.

const IN_TIME: float = 0.24
const OUT_TIME: float = 0.16
const REDUCED_TIME: float = 0.10
const FROM_SCALE: float = 0.92
const OUT_SCALE: float = 0.95

const STAGGER_STEP: float = 0.045
const STAGGER_TIME: float = 0.24
const STAGGER_OFFSET_Y: float = 14.0

const COUNT_TIME: float = 0.42
const HOVER_SCALE: float = 1.04
const PRESS_SCALE: float = 0.96
const FEEDBACK_TIME: float = 0.09


static func reduced_motion() -> bool:
	return not UiSettings.screen_shake


## Call from a panel's _ready(), after its dim ColorRect exists.
static func pop_in(root: Control) -> void:
	if not is_instance_valid(root):
		return
	root.remove_meta(&"closing")
	_widen_dim(root)
	var reduced: bool = reduced_motion()
	root.pivot_offset = root.get_viewport_rect().size * 0.5
	root.scale = Vector2.ONE if reduced else Vector2(FROM_SCALE, FROM_SCALE)
	root.modulate.a = 0.0
	var calm: int = 0
	for i: int in 10:
		if not is_instance_valid(root) or not root.is_inside_tree():
			return
		await root.get_tree().process_frame
		if not is_instance_valid(root):
			return
		calm = calm + 1 if root.get_process_delta_time() < 0.04 else 0
		if calm >= 2:
			break
	if not is_instance_valid(root) or root.has_meta(&"closing"):
		return  # closed during the wait: fading it back in would fight pop_out
	var dur: float = REDUCED_TIME if reduced else IN_TIME
	var tw: Tween = _tween(root)
	if not reduced:
		tw.tween_property(root, "scale", Vector2.ONE, dur).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(root, "modulate:a", 1.0, dur * 0.65)


## Awaitable. Returns false at once if this panel is already closing, so a double Esc closes it only once.
static func pop_out(root: Control) -> bool:
	if not is_instance_valid(root) or root.has_meta(&"closing"):
		return false
	root.set_meta(&"closing", true)
	var reduced: bool = reduced_motion()
	var dur: float = REDUCED_TIME if reduced else OUT_TIME
	var tw: Tween = _tween(root)
	if not reduced:
		tw.tween_property(root, "scale", Vector2(OUT_SCALE, OUT_SCALE), dur).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_property(root, "modulate:a", 0.0, dur)
	await tw.finished
	return true


## Gently fades and lifts a list of Control nodes one after another.
static func stagger_in(nodes: Array, step: float = STAGGER_STEP, dur: float = STAGGER_TIME, offset_y: float = STAGGER_OFFSET_Y) -> void:
	var reduced: bool = reduced_motion()
	for i: int in range(nodes.size()):
		var c: Control = nodes[i] as Control
		if not is_instance_valid(c):
			continue
		c.modulate.a = 0.0
		var home_y: float = c.position.y
		if not reduced:
			c.position.y = home_y + offset_y
		var tw: Tween = _tween(c)
		var delay: float = 0.0 if reduced else step * float(i)
		var d: float = REDUCED_TIME if reduced else dur
		tw.tween_property(c, "modulate:a", 1.0, d).set_delay(delay)
		if not reduced:
			tw.tween_property(c, "position:y", home_y, d).set_delay(delay).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


## Smoothly counts an integer Label from `from_val` to `to_val`. Cancels any previous count tween on that label.
static func count_up(label: Label, from_val: int, to_val: int, dur: float = COUNT_TIME, prefix: String = "", suffix: String = "") -> void:
	if not is_instance_valid(label):
		return
	if label.has_meta(&"_count_tw"):
		var prev: Tween = label.get_meta(&"_count_tw") as Tween
		if prev != null and prev.is_valid():
			prev.kill()
	if from_val == to_val or reduced_motion() or not label.is_inside_tree():
		label.text = "%s%d%s" % [prefix, to_val, suffix]
		return
	var tw: Tween = label.create_tween()
	tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tw.set_ignore_time_scale(true)
	label.set_meta(&"_count_tw", tw)
	tw.tween_method(func(v: float) -> void:
		if is_instance_valid(label):
			label.text = "%s%d%s" % [prefix, int(round(v)), suffix],
		float(from_val), float(to_val), dur).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


## Attaches subtle hover/press scale feedback to a button (safe to call once per button).
static func bind_press_feedback(btn: BaseButton) -> void:
	if not is_instance_valid(btn) or btn.has_meta(&"_anim_bound"):
		return
	btn.set_meta(&"_anim_bound", true)
	btn.resized.connect(func() -> void:
		btn.pivot_offset = btn.size * 0.5)
	btn.pivot_offset = btn.size * 0.5
	var set_scale_to := func(target: float) -> void:
		if not is_instance_valid(btn) or btn.disabled or reduced_motion():
			if is_instance_valid(btn):
				btn.scale = Vector2.ONE
			return
		if btn.has_meta(&"_fb_tw"):
			var prev: Tween = btn.get_meta(&"_fb_tw") as Tween
			if prev != null and prev.is_valid():
				prev.kill()
		btn.pivot_offset = btn.size * 0.5
		var tw: Tween = btn.create_tween()
		tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
		tw.set_ignore_time_scale(true)
		btn.set_meta(&"_fb_tw", tw)
		tw.tween_property(btn, "scale", Vector2(target, target), FEEDBACK_TIME).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	btn.mouse_entered.connect(func() -> void: set_scale_to.call(HOVER_SCALE))
	btn.mouse_exited.connect(func() -> void: set_scale_to.call(1.0))
	btn.button_down.connect(func() -> void: set_scale_to.call(PRESS_SCALE))
	btn.button_up.connect(func() -> void: set_scale_to.call(HOVER_SCALE if btn.is_hovered() else 1.0))


static func _tween(root: Control) -> Tween:
	var tw: Tween = root.create_tween().set_parallel(true)
	tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tw.set_ignore_time_scale(true)
	return tw


## The dim backdrop is bigger than the screen so scaling the panel down never shows its edge.
static func _widen_dim(root: Control) -> void:
	for c: Node in root.get_children():
		if c is ColorRect:
			var dim: ColorRect = c as ColorRect
			dim.offset_left = -240.0
			dim.offset_top = -240.0
			dim.offset_right = 240.0
			dim.offset_bottom = 240.0
			return
