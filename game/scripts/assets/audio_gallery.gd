extends Control
## Click through every sound effect and music piece. Open scenes/assets/audio_gallery.tscn and press F6.

const GROUPS: Array = [
	["UI", ["ui_"]],
	["Transitions and time", ["transition_", "sleep_", "dawn_", "night_"]],
	["Sari-Sari Store and Line", ["store_", "pila_"]],
	["Bunot-bunot", ["bunot_"]],
	["Patintero", ["pat_"]],
	["Pogs", ["pogs_"]],
	["Album and story", ["album_", "story_"]],
	["Ambient loops (stop with Stop all)", ["amb_"]],
]

var _sfx: AudioStreamPlayer
var _status: Label


func _ready() -> void:
	KantoTheme.apply(self)
	_sfx = AudioStreamPlayer.new()
	add_child(_sfx)
	var bg: Panel = Panel.new()
	bg.add_theme_stylebox_override("panel", KantoTheme.checker_bg())
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var margin: MarginContainer = MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	for side: String in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 16)
	add_child(margin)
	var root: VBoxContainer = VBoxContainer.new()
	root.add_theme_constant_override("separation", 8)
	margin.add_child(root)

	var head: HBoxContainer = HBoxContainer.new()
	root.add_child(head)
	var title: Label = Label.new()
	title.text = "Audio gallery"
	title.theme_type_variation = &"OnDark"
	title.add_theme_font_size_override("font_size", KantoTheme.FS_TITLE)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(title)
	_status = Label.new()
	_status.text = "Click a sound to play it"
	_status.theme_type_variation = &"OnDark"
	head.add_child(_status)
	var stop: Button = Button.new()
	stop.text = "Stop all"
	stop.theme_type_variation = &"TealButton"
	stop.pressed.connect(_stop_all)
	head.add_child(stop)

	var scroll: ScrollContainer = ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	root.add_child(scroll)
	var list: VBoxContainer = VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 6)
	scroll.add_child(list)

	var ids: Array[StringName] = SfxSynth.ids()
	var used: Dictionary = {}
	for group: Array in GROUPS:
		var members: Array[StringName] = []
		for id: StringName in ids:
			for prefix: String in group[1]:
				if String(id).begins_with(prefix):
					members.append(id)
					used[id] = true
					break
		_add_group(list, group[0], members, false)
	var legacy: Array[StringName] = []
	for id: StringName in ids:
		if not used.has(id):
			legacy.append(id)
	_add_group(list, "Pogs originals", legacy, false)
	_add_group(list, "Music (baked WAVs; stingers play once)", MusicSynth.ids(), true)


func _add_group(list: VBoxContainer, heading: String, members: Array[StringName], music: bool) -> void:
	var label: Label = Label.new()
	label.text = "%s (%d)" % [heading, members.size()]
	label.theme_type_variation = &"OnDark"
	label.add_theme_font_size_override("font_size", KantoTheme.FS_BIG)
	label.add_theme_color_override("font_color", KantoTheme.GOLD)
	list.add_child(label)
	var flow: HFlowContainer = HFlowContainer.new()
	flow.add_theme_constant_override("h_separation", 6)
	flow.add_theme_constant_override("v_separation", 6)
	list.add_child(flow)
	for id: StringName in members:
		var button: Button = Button.new()
		button.text = "> " + String(id)
		button.pressed.connect(_play.bind(id, music))
		flow.add_child(button)


func _play(id: StringName, music: bool) -> void:
	var started: int = Time.get_ticks_msec()
	if music:
		_sfx.stop()
		MusicPlayer.play_track(id, self, MusicSynth.is_loop(id), 0.0)
	else:
		SoundBank.stop_music()
		_sfx.stream = SfxSynth.make(id)
		_sfx.play()
	_status.text = "%s (%d ms to start)" % [id, Time.get_ticks_msec() - started]


func _stop_all() -> void:
	_sfx.stop()
	SoundBank.stop_music()
	_status.text = "Stopped"
