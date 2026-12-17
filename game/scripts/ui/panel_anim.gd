class_name PanelAnim
extends RefCounted
## Open and close animation for the full-screen panels (Album, Bag, Map): the page grows in from 92% with a
## small overshoot while it fades in, and shrinks back a little faster when it closes.
## The tweens ignore pause and time scale, so they play the same over a paused street.

const IN_TIME: float = 0.26
const OUT_TIME: float = 0.14
const FROM_SCALE: float = 0.92
const OUT_SCALE: float = 0.95


## Call from the panel's _ready(), after its dim ColorRect exists.
static func pop_in(root: Control) -> void:
	_widen_dim(root)
	root.pivot_offset = root.get_viewport_rect().size * 0.5
	root.scale = Vector2(FROM_SCALE, FROM_SCALE)
	root.modulate.a = 0.0
	# The panel's _ready() is heavy, so its first frames are long and would eat the whole tween:
	# wait (at most 10 frames) for two frames in a row shorter than 40 ms: the first draw of a big panel can
	# cost a long frame of its own. The tween is stepped with the delta of the frame it starts in.
	var calm: int = 0
	for i: int in 10:
		await root.get_tree().process_frame
		if not is_instance_valid(root):
			return
		calm = calm + 1 if root.get_process_delta_time() < 0.04 else 0
		if calm >= 2:
			break
	var tw: Tween = _tween(root)
	tw.tween_property(root, "scale", Vector2.ONE, IN_TIME).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(root, "modulate:a", 1.0, IN_TIME * 0.6)


## Awaitable. Returns false at once if this panel is already closing, so a double Esc closes it only once.
static func pop_out(root: Control) -> bool:
	if root.has_meta(&"closing"):
		return false
	root.set_meta(&"closing", true)
	var tw: Tween = _tween(root)
	tw.tween_property(root, "scale", Vector2(OUT_SCALE, OUT_SCALE), OUT_TIME).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_property(root, "modulate:a", 0.0, OUT_TIME)
	await tw.finished
	return true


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
