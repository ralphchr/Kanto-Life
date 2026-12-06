extends Control
## Pog Album screen: 6 designs per page, locked designs shown as "?", counter x/30.
## Pure view: every value comes from C++ PogsAlbumView (backed by AVL<int>).

signal closed

const PAGE_SIZE: int = 6
const TOTAL_PAGES: int = 5  # 30 / 6
const FADE_SECONDS: float = 0.12

var _album: Object = null
var _game_state: Object = null
var _page_index: int = 0
var _highlight_id: int = 0
var _tween: Tween = null

@onready var _counter_label: Label = %CounterLabel
@onready var _progress: ProgressBar = %Progress
@onready var _banner: Control = %BannerBox
@onready var _page_label: Label = %PageLabel
@onready var _grid: GridContainer = %CardGrid
@onready var _prev_btn: Button = %PrevBtn
@onready var _next_btn: Button = %NextBtn


func _ready() -> void:
	KantoTheme.apply(self)
	(%TitleIcon as TextureRect).texture = PixelIcons.icon("album", 2)
	_banner.add_theme_stylebox_override("panel", KantoTheme.box(KantoTheme.GOLD, 3, 6))
	_prev_btn.icon = PixelIcons.icon("prev", 1)
	_next_btn.icon = PixelIcons.icon("next", 1)
	_next_btn.icon_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	var bg: ColorRect = $Bg
	var checker: Panel = Panel.new()
	checker.add_theme_stylebox_override("panel", KantoTheme.checker_bg())
	checker.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.add_child(checker)
	if not ClassDB.class_exists(&"PogsAlbumView"):
		_counter_label.text = "PogsAlbumView C++ class not registered. Build GDExtension first."
		_prev_btn.disabled = true
		_next_btn.disabled = true
		return

	_album = ClassDB.instantiate(&"PogsAlbumView")
	if _game_state != null:
		_album.call("bind_game_state", _game_state)
	else:
		_album.call("seed_demo_unlocked")
	_render_page()


func set_game_state(gs: Object) -> void:
	_game_state = gs
	if _album != null:
		_album.call("bind_game_state", _game_state)
		_render_page()


func highlight_design(design_id: int) -> void:
	if design_id <= 0:
		return
	_highlight_id = design_id
	_page_index = clampi((design_id - 1) / PAGE_SIZE, 0, TOTAL_PAGES - 1)
	if _album != null:
		_render_page()


func _input(event: InputEvent) -> void:
	if not visible or not (event is InputEventKey):
		return
	var key_event: InputEventKey = event as InputEventKey
	if not key_event.pressed or key_event.echo:
		return
	if key_event.keycode == KEY_LEFT or key_event.keycode == KEY_A:
		_change_page(-1)
		get_viewport().set_input_as_handled()
	elif key_event.keycode == KEY_RIGHT or key_event.keycode == KEY_D:
		_change_page(1)
		get_viewport().set_input_as_handled()


func _change_page(delta: int) -> void:
	var target: int = clampi(_page_index + delta, 0, TOTAL_PAGES - 1)
	if target == _page_index or _album == null:
		return
	SoundBank.play_sfx(&"ui_page", self)
	_page_index = target
	_render_page()
	if _tween != null:
		_tween.kill()
	_grid.modulate.a = 0.0
	_tween = create_tween()
	_tween.tween_property(_grid, "modulate:a", 1.0, FADE_SECONDS)


func _render_page() -> void:
	if _album == null:
		return
	var unlocked_count: int = int(_album.call("get_count"))
	var total_count: int = int(_album.call("get_total"))
	_counter_label.text = "%d/%d" % [unlocked_count, total_count]
	_progress.max_value = total_count
	_progress.value = unlocked_count
	_banner.visible = unlocked_count >= total_count
	_page_label.text = "Page %d / %d" % [_page_index + 1, TOTAL_PAGES]
	_prev_btn.disabled = _page_index == 0
	_next_btn.disabled = _page_index == TOTAL_PAGES - 1

	for child: Node in _grid.get_children():
		_grid.remove_child(child)
		child.queue_free()

	var entries: Array = _album.call("get_page", _page_index, PAGE_SIZE)
	for raw_entry: Variant in entries:
		_grid.add_child(_make_card(raw_entry as Dictionary))


func _make_card(entry: Dictionary) -> PanelContainer:
	var is_unlocked: bool = bool(entry.get("unlocked", false))
	var id_num: int = int(entry.get("id", 0))
	var rarity_idx: int = _rarity_to_index(String(entry.get("rarity", "")))
	var accent: Color = KantoTheme.RARITY_COLORS[rarity_idx] if is_unlocked else KantoTheme.BROWN.lightened(0.3)

	var card: PanelContainer = PanelContainer.new()
	card.custom_minimum_size = Vector2(150, 128)
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var is_hi: bool = is_unlocked and id_num == _highlight_id
	card.add_theme_stylebox_override("panel", KantoTheme.box(Color("fff3cc") if is_hi else (KantoTheme.PAPER if is_unlocked else KantoTheme.PAPER_DARK), 4 if is_hi else 3, 8, not is_unlocked))
	if is_hi:
		card.modulate = Color(1.15, 1.1, 0.95)
		var tw: Tween = create_tween()
		tw.tween_property(card, "modulate", Color.WHITE, 1.2)

	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	card.add_child(row)

	var frame: PanelContainer = PanelContainer.new()
	frame.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	frame.add_theme_stylebox_override("panel", KantoTheme.flat(accent.lightened(0.55) if is_unlocked else KantoTheme.PAPER_DARK.darkened(0.15), accent, 4, 4))
	row.add_child(frame)
	var tex_rect: TextureRect = TextureRect.new()
	tex_rect.custom_minimum_size = Vector2(128, 128)  # 4x the 32px pog art
	tex_rect.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	tex_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tex_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	tex_rect.texture = PogFaces.texture_for(id_num, rarity_idx) if is_unlocked else PogFaces.locked_texture()
	frame.add_child(tex_rect)

	var info: VBoxContainer = VBoxContainer.new()
	info.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	info.alignment = BoxContainer.ALIGNMENT_CENTER
	info.add_theme_constant_override("separation", 6)
	row.add_child(info)
	var num: Label = _label("#%02d" % id_num, KantoTheme.BROWN)
	num.theme_type_variation = &"Heading"
	num.add_theme_color_override("font_color", KantoTheme.BROWN)
	info.add_child(num)
	if is_unlocked:
		var nm: Label = _label(String(entry.get("name", "")), KantoTheme.INK)
		nm.add_theme_font_override("font", KantoTheme.font_bold())
		info.add_child(nm)
		var tag: PanelContainer = PanelContainer.new()
		tag.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		tag.add_theme_stylebox_override("panel", KantoTheme.box(accent, 0, 3))
		tag.add_child(_label(String(entry.get("rarity", "")), KantoTheme.INK if rarity_idx != 2 else KantoTheme.CREAM))
		info.add_child(tag)
	else:
		info.add_child(_label("???", KantoTheme.BROWN))
		info.add_child(PixelIcons.rect("lock", 1))
	return card


func _label(text: String, color: Color) -> Label:
	var lbl: Label = Label.new()
	lbl.text = text
	lbl.add_theme_color_override("font_color", color)
	return lbl


func _rarity_to_index(rarity: String) -> int:
	match rarity:
		"Uncommon":
			return 1
		"Rare":
			return 2
		"Legendary":
			return 3
		_:
			return 0


func _on_prev_pressed() -> void:
	_change_page(-1)


func _on_next_pressed() -> void:
	_change_page(1)


func _on_close_pressed() -> void:
	close()


func close() -> void:
	SoundBank.play_sfx(&"ui_close", get_tree().root)  # outlives this screen
	closed.emit()
