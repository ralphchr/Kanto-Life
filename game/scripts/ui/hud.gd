extends PanelContainer
## Top-left HUD. Pure display: hub.gd pushes the C++ summary in via update_summary().

signal album_pressed

@onready var _pesos: Label = %PesosLabel
@onready var _pogs: Label = %PogsLabel
@onready var _album: Label = %AlbumLabel
@onready var _day: Label = %DayLabel


func _ready() -> void:
	KantoTheme.apply(self)
	(%AlbumBtn as Button).pressed.connect(func() -> void: album_pressed.emit())


func update_summary(s: Dictionary) -> void:
	var t: float = float(s.get("time_of_day", 0.0))
	var phase: String = "Night" if bool(s.get("is_night", false)) else ("Sunset" if t >= 0.55 else "Afternoon")
	var minutes: int = 15 * 60 + int(clampf(t, 0.0, 1.0) * 360.0)  # 0..1 -> 3:00 PM..9:00 PM
	var h24: int = minutes / 60
	var h12: int = (h24 - 1) % 12 + 1
	var clock: String = "%d:%02d %s" % [h12, minutes % 60, "PM" if h24 >= 12 else "AM"]
	_day.text = "Day %d  %s  (%s)" % [int(s.get("day", 1)), clock, phase]
	_pesos.text = "₱ %d" % int(s.get("pesos", 0))
	_pogs.text = "Pogs: %d" % int(s.get("bag_count", 0))
	_album.text = "Album: %d/30" % int(s.get("album_count", 0))
