extends PanelContainer
## Top-left HUD. Pure display: hub.gd pushes the C++ summary in via update_summary().

signal album_pressed

@onready var _pesos: Label = %PesosLabel
@onready var _pogs: Label = %PogsLabel
@onready var _album: Label = %AlbumLabel
@onready var _day: Label = %DayLabel
@onready var _clock: Label = %ClockLabel
@onready var _time_icon: TextureRect = %TimeIcon


func _ready() -> void:
	KantoTheme.apply(self)
	(%PesoIcon as TextureRect).texture = PixelIcons.icon("coin", 3)
	(%PogIcon as TextureRect).texture = PixelIcons.icon("pog", 3)
	(%AlbumIcon as TextureRect).texture = PixelIcons.icon("star", 3)
	_time_icon.texture = PixelIcons.icon("sun", 3)
	var btn: Button = %AlbumBtn
	btn.icon = PixelIcons.icon("album", 2)
	btn.pressed.connect(func() -> void:
		SoundBank.play_sfx(&"ui_click", self)
		album_pressed.emit())
	var keys: HBoxContainer = %Keys
	for pair: Array in [["WASD", "move"], ["E", "talk"], ["Esc", "pause"]]:
		keys.add_child(PixelIcons.key_cap(String(pair[0])))
		var l: Label = Label.new()
		l.text = String(pair[1])
		l.theme_type_variation = &"Hint"
		keys.add_child(l)
		var gap: Control = Control.new()
		gap.custom_minimum_size = Vector2(6, 0)
		keys.add_child(gap)


func update_summary(s: Dictionary) -> void:
	var night: bool = bool(s.get("is_night", false))
	var t: float = float(s.get("time_of_day", 0.0))
	var phase: String = "Night" if night else ("Sunset" if t >= 0.55 else "Afternoon")
	var minutes: int = 15 * 60 + int(clampf(t, 0.0, 1.0) * 360.0)  # 0..1 -> 3:00 PM..9:00 PM
	var h24: int = minutes / 60
	var h12: int = (h24 - 1) % 12 + 1
	_time_icon.texture = PixelIcons.icon("moon" if night else "sun", 3)
	_day.text = "Day %d" % int(s.get("day", 1))
	_clock.text = "%d:%02d %s  %s" % [h12, minutes % 60, "PM" if h24 >= 12 else "AM", phase]
	_pesos.text = "%d" % int(s.get("pesos", 0))
	_pogs.text = "%d" % int(s.get("bag_count", 0))
	_album.text = "%d/30" % int(s.get("album_count", 0))
