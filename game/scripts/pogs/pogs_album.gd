extends Control
## Pog Album screen: 6 designs per page, locked designs shown as "?", counter x/30.
## Queries C++ PogsAlbumView (backed by AVL<int>).

signal closed

const PAGE_SIZE: int = 6
const TOTAL_PAGES: int = 5  # 30 / 6

var _album: Object = null
var _game_state: Object = null
var _page_index: int = 0
var _sfx_player: AudioStreamPlayer = null

@onready var _counter_label: Label = %CounterLabel
@onready var _page_label: Label = %PageLabel
@onready var _grid: GridContainer = %CardGrid
@onready var _prev_btn: Button = %PrevBtn
@onready var _next_btn: Button = %NextBtn


func _ready() -> void:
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


func _render_page() -> void:
	if _album == null:
		return
	var unlocked_count: int = int(_album.call("get_count"))
	var total_count: int = int(_album.call("get_total"))
	_counter_label.text = "Pog Album: %d/%d" % [unlocked_count, total_count]
	_page_label.text = "Page %d / %d" % [_page_index + 1, TOTAL_PAGES]

	for child: Node in _grid.get_children():
		child.queue_free()

	var entries: Array = _album.call("get_page", _page_index, PAGE_SIZE)
	for raw_entry: Variant in entries:
		var entry: Dictionary = raw_entry as Dictionary
		var is_unlocked: bool = bool(entry.get("unlocked", false))
		var id_num: int = int(entry.get("id", 0))
		var card: PanelContainer = PanelContainer.new()
		card.custom_minimum_size = Vector2(150, 100)

		var vbox: VBoxContainer = VBoxContainer.new()
		vbox.alignment = BoxContainer.ALIGNMENT_CENTER

		var rarity_str: String = String(entry.get("rarity", "Locked"))
		var rarity_idx: int = _rarity_to_index(rarity_str)

		var tex_rect: TextureRect = TextureRect.new()
		tex_rect.custom_minimum_size = Vector2(48, 48)
		tex_rect.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		tex_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		tex_rect.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		tex_rect.texture = PogFaces.texture_for(id_num, rarity_idx) if is_unlocked else PogFaces.locked_texture()

		var id_lbl: Label = Label.new()
		id_lbl.text = "#%02d" % id_num
		id_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

		var name_lbl: Label = Label.new()
		name_lbl.text = String(entry.get("name", "?")) if is_unlocked else "?"
		name_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

		var rarity_lbl: Label = Label.new()
		rarity_lbl.text = rarity_str
		rarity_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

		vbox.add_child(tex_rect)
		vbox.add_child(id_lbl)
		vbox.add_child(name_lbl)
		vbox.add_child(rarity_lbl)
		card.add_child(vbox)
		_grid.add_child(card)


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
	SfxSynth.play(_sfx_player, &"ui_move")
	_page_index = (_page_index - 1 + TOTAL_PAGES) % TOTAL_PAGES
	_render_page()


func _on_next_pressed() -> void:
	SfxSynth.play(_sfx_player, &"ui_move")
	_page_index = (_page_index + 1) % TOTAL_PAGES
	_render_page()


func _on_close_pressed() -> void:
	SfxSynth.play(_sfx_player, &"ui_back")
	closed.emit()
