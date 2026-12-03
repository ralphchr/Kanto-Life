extends Control
## Review screen: every Bunot-Bunot asset and animation strip, with names. Scroll with the wheel.

const ART := preload("res://scripts/art/bunot_art.gd")
const BG_COLOR: Color = Color("3b2a3f")

var _scroll: ScrollContainer
var _page: VBoxContainer


func _ready() -> void:
	KantoTheme.apply(self)
	var bg: Panel = Panel.new()
	bg.add_theme_stylebox_override("panel", KantoTheme.checker_bg(BG_COLOR, BG_COLOR.lightened(0.05)))
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	_scroll = ScrollContainer.new()
	_scroll.set_anchors_preset(Control.PRESET_FULL_RECT)
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(_scroll)
	_page = VBoxContainer.new()
	_page.custom_minimum_size = Vector2(1180, 0)
	_page.add_theme_constant_override("separation", 14)
	_scroll.add_child(_page)
	_build()


## Scroll to a pixel offset (used by the screenshot script).
func scroll_to(y: int) -> void:
	_scroll.scroll_vertical = y


func _build() -> void:
	_heading("Board background 640x360")
	_row([_item(ART.board_background(), "board_background()", 1)])
	_heading("Papers 32x32 (x3): paper_folded(0..3), paper_selected(0..3), paper_removed()")
	var papers: Array[Control] = []
	for v: int in range(4):
		papers.append(_item(ART.paper_folded(v), "folded %d" % v, 3))
	for v: int in range(4):
		papers.append(_item(ART.paper_selected(v), "selected %d" % v, 3))
	papers.append(_item(ART.paper_removed(), "removed", 3))
	_row(papers)
	_heading("Open slips 48x48 (x3): paper_unfolded(n)")
	var slips: Array[Control] = []
	for n: int in [1, 5, 6, 9, 12, 15, 18, 25, 26, 30]:
		slips.append(_item(ART.paper_unfolded(n), "open %d" % n, 3))
	_row(slips)
	_heading("Unfold strips 48x48 (x2): unfold_frames(0..3)")
	for v: int in range(4):
		_row(_strip(ART.unfold_frames(v), "f", 2))
	_heading("Prize icons: prize_icon() 32x32 (x3) and prize_icon_large() 64x64 (x2)")
	var prizes: Array[Control] = []
	for id: StringName in ART.PRIZE_IDS:
		prizes.append(_item(ART.prize_icon(id), "%s 32" % id, 3))
	_row(prizes)
	var big: Array[Control] = []
	for id: StringName in ART.PRIZE_IDS:
		big.append(_item(ART.prize_icon_large(id), "%s 64" % id, 2))
	_row(big)
	_heading("Effects (dark backing): sparkle 6 x 64, confetti 8 x 96, puff 4 x 64, glow ring 4 x 96")
	_row(_strip(ART.sparkle_burst_frames(), "sparkle", 2, true))
	_row(_strip(ART.confetti_burst_frames(), "confetti", 1, true))
	_row(_strip(ART.sayang_puff_frames(), "puff", 2, true))
	_row(_strip(ART.glow_ring_frames(), "ring", 2, true))
	_heading("UI art: ticket_p5 64x32, new_board_ribbon 200x40, pointer_cursor 32x32, prize_row_bg(0..3) 48x24")
	var ui: Array[Control] = [
		_item(ART.ticket_p5(), "ticket_p5", 3), _item(ART.new_board_ribbon(), "new_board_ribbon", 2),
		_item(ART.pointer_cursor(), "pointer_cursor", 3)]
	for s: int in range(4):
		ui.append(_item(ART.prize_row_bg(s), "row_bg %d" % s, 3))
	_row(ui)
	var pad: Control = Control.new()
	pad.custom_minimum_size = Vector2(0, 40)
	_page.add_child(pad)


func _heading(text: String) -> void:
	var l: Label = Label.new()
	l.text = text
	l.theme_type_variation = &"OnBar"
	l.add_theme_font_size_override("font_size", 28)
	_page.add_child(l)


func _row(items: Array[Control]) -> void:
	var flow: HFlowContainer = HFlowContainer.new()
	flow.add_theme_constant_override("h_separation", 18)
	flow.add_theme_constant_override("v_separation", 10)
	for c: Control in items:
		flow.add_child(c)
	_page.add_child(flow)


func _strip(frames: Array[Texture2D], label: String, scale: int, dark: bool = false) -> Array[Control]:
	var out: Array[Control] = []
	for i: int in range(frames.size()):
		var item: Control = _item(frames[i], "%s %d" % [label, i], scale)
		if dark:
			(item.get_child(0) as TextureRect).self_modulate = Color.WHITE
			var panel: Panel = item.get_child(0).get_child(0) as Panel
			panel.visible = true
		out.append(item)
	return out


func _item(tex: Texture2D, label: String, scale: int) -> Control:
	var box: VBoxContainer = VBoxContainer.new()
	box.add_theme_constant_override("separation", 2)
	var rect: TextureRect = TextureRect.new()
	rect.texture = tex
	rect.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	rect.stretch_mode = TextureRect.STRETCH_SCALE
	rect.custom_minimum_size = tex.get_size() * float(scale)
	var backing: Panel = Panel.new()
	backing.set_anchors_preset(Control.PRESET_FULL_RECT)
	backing.show_behind_parent = true
	backing.visible = false
	backing.add_theme_stylebox_override("panel", KantoTheme.flat(Color("5a4a3a"), Color("2b1d14"), 1, 0))
	rect.add_child(backing)
	box.add_child(rect)
	var l: Label = Label.new()
	l.text = label
	l.theme_type_variation = &"OnDark"
	l.add_theme_font_size_override("font_size", 18)
	box.add_child(l)
	return box
