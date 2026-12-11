class_name PerfOverlay
extends CanvasLayer
## Dev-only frame-time overlay shown only when launched with `-- perf`.

const UPDATE_STEP: float = 0.25

var _label: Label = null
var _accum: float = 0.0
var _vp_rid: RID


static func is_enabled() -> bool:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	return args.has("perf") or args.has("--perf")


static func attach_if_requested(host: Node) -> PerfOverlay:
	if not is_enabled() or host == null:
		return null
	if host.get_node_or_null("PerfOverlay") != null:
		return null
	var ov := PerfOverlay.new()
	ov.name = "PerfOverlay"
	host.add_child(ov)
	return ov


func _ready() -> void:
	layer = 128
	process_mode = Node.PROCESS_MODE_ALWAYS
	_vp_rid = get_viewport().get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(_vp_rid, true)

	var panel := PanelContainer.new()
	panel.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	panel.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	panel.offset_right = -16
	panel.offset_bottom = -16
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.08, 0.06, 0.05, 0.82)
	sb.border_color = Color(0.95, 0.78, 0.35, 0.9)
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(6)
	sb.set_content_margin_all(10)
	panel.add_theme_stylebox_override("panel", sb)
	add_child(panel)

	_label = Label.new()
	_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_label.add_theme_font_override("font", KantoTheme.font_read_bold())
	_label.add_theme_font_size_override("font_size", 26)
	_label.add_theme_color_override("font_color", Color("fff6e0"))
	_label.text = "Perf: measuring..."
	panel.add_child(_label)


func _process(delta: float) -> void:
	_accum += delta
	if _accum < UPDATE_STEP:
		return
	_accum = 0.0
	var fps: int = int(Engine.get_frames_per_second())
	var gpu_ms: float = RenderingServer.viewport_get_measured_render_time_gpu(_vp_rid)
	var cpu_ms: float = RenderingServer.viewport_get_measured_render_time_cpu(_vp_rid)
	var dc: int = int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
	var objs: int = int(Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME))
	var qname: String = UiSettings.QUALITY_NAMES[clampi(UiSettings.graphics_quality, 0, 2)]
	_label.text = "FPS %d | GPU %.2fms | CPU %.2fms | DC %d | Obj %d | %s" % [
		fps, gpu_ms, cpu_ms, dc, objs, qname
	]
