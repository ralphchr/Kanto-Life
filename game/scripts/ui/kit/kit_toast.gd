class_name KitToast
extends Control
## Toast host: full-rect, mouse-transparent. push("Nakuha mo: Rare pog!", "pog") queues a toast; they show one at a
## time (never overlapping), each sliding in from the right and out again. While more are waiting, the hold is cut
## short so the queue drains. Tones: &"normal", &"good", &"bad".

signal sfx(id: StringName)

const MARGIN: float = 20.0
const QUEUED_HOLD: float = 1.4

var _queue: Array[Dictionary] = []
var _busy: bool = false


func _ready() -> void:
	KitTheme.apply(self)
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	process_mode = Node.PROCESS_MODE_ALWAYS


## Queue a toast. If it is the same text as the last one waiting, it is dropped (no spam).
func push(text: String, icon_name: String = "", seconds: float = 2.6, tone: StringName = &"normal") -> void:
	if not _queue.is_empty() and _queue.back()["text"] == text:
		return
	_queue.append({"text": text, "icon": icon_name, "seconds": seconds, "tone": tone})
	if not _busy:
		_show_next()


func _show_next() -> void:
	if _queue.is_empty():
		_busy = false
		return
	_busy = true
	var d: Dictionary = _queue.pop_front()
	var tone: StringName = d["tone"]
	var t: PanelContainer = PanelContainer.new()
	t.theme_type_variation = &"Toast"
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	if String(d["icon"]) != "":
		var r: TextureRect = TextureRect.new()
		r.texture = PixelIcons.icon_24(String(d["icon"]))
		r.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		r.stretch_mode = TextureRect.STRETCH_KEEP
		r.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		r.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(r)
	var l: Label = Label.new()
	l.text = String(d["text"])
	l.theme_type_variation = &"OnDark"
	if tone == &"good":
		l.add_theme_color_override("font_color", Color("9be3a9"))
	elif tone == &"bad":
		l.add_theme_color_override("font_color", Color("ff9f8f"))
	row.add_child(l)
	t.add_child(row)
	t.modulate.a = 0.0
	add_child(t)
	sfx.emit(&"ui_error" if tone == &"bad" else &"ui_toast")
	await get_tree().process_frame  # one frame so the toast knows its size
	var rest: Vector2 = Vector2(size.x - t.size.x - MARGIN, MARGIN)
	var still: bool = PanelAnim.reduced_motion()  # fade in place instead of sliding
	t.position = rest if still else Vector2(size.x + 10.0, MARGIN)
	t.modulate.a = 0.0 if still else 1.0
	var tw: Tween = create_tween()
	if still:
		tw.tween_property(t, "modulate:a", 1.0, 0.2)
	else:
		tw.tween_property(t, "position", rest, 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_callback(func() -> void:
		var hold: float = QUEUED_HOLD if not _queue.is_empty() else float(d["seconds"])
		var out: Tween = create_tween()
		out.tween_interval(hold)
		if still:
			out.tween_property(t, "modulate:a", 0.0, 0.18)
		else:
			out.tween_property(t, "position:x", size.x + 20.0, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
		out.tween_callback(func() -> void:
			t.queue_free()
			_show_next()))
