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
var _sfx_player: AudioStreamPlayer = null
var _tween: Tween = null

@onready var _counter_label: Label = %CounterLabel
@onready var _progress: ProgressBar = %Progress
@onready var _banner: Label = %Banner
@onready var _page_label: Label = %PageLabel
@onready var _grid: GridContainer = %CardGrid
@onready var _prev_btn: Button = %PrevBtn
@onready var _next_btn: Button = %NextBtn


func _ready() -> void:
	KantoTheme.apply(self)
	_banner.add_theme_color_override("font_color", KantoTheme.GOLD)
	_banner.add_theme_color_override("font_outline_color", KantoTheme.INK)
	_banner.add_theme_constant_override("outline_size", 8)
	_progress.add_theme_stylebox_override("background", _box(KantoTheme.PAPER_DARK, KantoTheme.INK, 3))
	_progress.add_theme_stylebox_override("fill", _box(KantoTheme.TEAL, KantoTheme.INK, 3))
	_sfx_player = AudioStreamPlayer.new()
	add_child(_sfx_player)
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
	SfxSynth.play(_sfx_player, &"ui_move")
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
	var border: Color = KantoTheme.RARITY_COLORS[rarity_idx] if is_unlocked else KantoTheme.INK.lightened(0.5)

	var card: PanelContainer = PanelContainer.new()
	card.custom_minimum_size = Vector2(150, 150)
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.size_flags_vertical = Control.SIZE_EXPAND_FILL
	card.add_theme_stylebox_override("panel", _box(KantoTheme.PAPER if is_unlocked else KantoTheme.PAPER_DARK, border, 5))
	if not is_unlocked:
		card.modulate = Color(1, 1, 1, 0.7)

	var vbox: VBoxContainer = VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 2)
	card.add_child(vbox)

	var tex_rect: TextureRect = TextureRect.new()
	tex_rect.custom_minimum_size = Vector2(64, 64)
	tex_rect.size_flags_vertical = Control.SIZE_EXPAND_FILL
	tex_rect.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	tex_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tex_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	tex_rect.texture = PogFaces.texture_for(id_num, rarity_idx) if is_unlocked else PogFaces.locked_texture()
	vbox.add_child(tex_rect)

	vbox.add_child(_label("#%02d" % id_num, KantoTheme.INK, 18))
	if is_unlocked:
		vbox.add_child(_label(String(entry.get("name", "")), KantoTheme.INK, 18))
		vbox.add_child(_label(String(entry.get("rarity", "")), border.darkened(0.25), 16))
	else:
		vbox.add_child(_label("?", KantoTheme.INK, 18))
	return card


func _label(text: String, color: Color, font_size: int) -> Label:
	var lbl: Label = Label.new()
	lbl.text = text
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.add_theme_color_override("font_color", color)
	lbl.add_theme_font_size_override("font_size", font_size)
	return lbl


func _box(fill: Color, border: Color, border_px: int) -> StyleBoxFlat:
	var s: StyleBoxFlat = StyleBoxFlat.new()
	s.bg_color = fill
	s.border_color = border
	s.set_border_width_all(border_px)
	s.set_content_margin_all(6)
	return s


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
	SfxSynth.play(_sfx_player, &"ui_back")
	closed.emit()
