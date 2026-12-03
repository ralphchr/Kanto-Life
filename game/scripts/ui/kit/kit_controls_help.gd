class_name KitControlsHelp
extends PanelContainer
## Controls cheat-sheet panel with key caps: WASD move, E interact, Esc pause/back, Space confirm, 1 2 3 choose.
## Add it anywhere (pause menu, how-to-play). Rows are built in _ready.

const ROWS: Array = [
	[["W", "A", "S", "D"], "Lakad (move)"],
	[["E"], "Kausapin / pasok"],
	[["J"], "Buksan ang Album"],
	[["I"], "Buksan ang Bag"],
	[["M"], "Buksan ang Map"],
	[["Esc"], "Pause / balik"],
	[["Space"], "Confirm / pindot"],
	[["1", "2", "3"], "Pumili ng pog o option"],
]


func _ready() -> void:
	KitTheme.apply(self)
	var box: VBoxContainer = VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	add_child(box)
	var head: Label = Label.new()
	head.text = "Controls"
	head.theme_type_variation = &"Heading"
	box.add_child(head)
	for row: Array in ROWS:
		var line: HBoxContainer = HBoxContainer.new()
		line.add_theme_constant_override("separation", 10)
		var keys: HBoxContainer = HBoxContainer.new()
		keys.add_theme_constant_override("separation", 4)
		keys.custom_minimum_size = Vector2(190, 0)
		for k: String in row[0]:
			var cap: PanelContainer = PixelIcons.key_cap(k)
			cap.custom_minimum_size = Vector2(36 if k.length() == 1 else 64, 36)
			keys.add_child(cap)
		line.add_child(keys)
		var l: Label = Label.new()
		l.text = String(row[1])
		line.add_child(l)
		box.add_child(line)
