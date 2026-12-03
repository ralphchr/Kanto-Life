class_name UiSettings
extends RefCounted
## Player settings (volumes, "show controls") kept in user://settings.cfg. This is settings only, never game state.
## load_and_apply() is safe to call many times; it reads the file once. The volumes go through AudioBuses.

const SECTION: String = "settings"
## The sliders and the buses they drive. The SFX slider also drives the UI bus (clicks are effects too).
const KEYS: Array[StringName] = [&"master", &"music", &"sfx", &"ambient"]

static var path: String = "user://settings.cfg"
static var volumes: Dictionary = {&"master": 1.0, &"music": 0.8, &"sfx": 1.0, &"ambient": 0.8}
static var show_controls: bool = true
static var _loaded: bool = false


## Reads the file (if any) once, then pushes the volumes to the audio buses.
static func load_and_apply(force: bool = false) -> void:
	if not _loaded or force:
		_loaded = true
		var cfg: ConfigFile = ConfigFile.new()
		if cfg.load(path) == OK:
			for k: StringName in KEYS:
				volumes[k] = clampf(float(cfg.get_value(SECTION, String(k), volumes[k])), 0.0, 1.0)
			show_controls = bool(cfg.get_value(SECTION, "show_controls", show_controls))
	for k: StringName in KEYS:
		apply_volume(k)


static func get_volume(key: StringName) -> float:
	return float(volumes.get(key, 1.0))


## Stores one slider value (0..1) and applies it now. Call save() when the player lets go.
static func set_volume(key: StringName, v: float) -> void:
	volumes[key] = clampf(v, 0.0, 1.0)
	apply_volume(key)


static func apply_volume(key: StringName) -> void:
	AudioBuses.ensure()
	var v: float = float(volumes.get(key, 1.0))
	match key:
		&"master":
			AudioBuses.set_volume_linear(&"Master", v)
		&"music":
			AudioBuses.set_volume_linear(AudioBuses.MUSIC, v)
		&"sfx":
			AudioBuses.set_volume_linear(AudioBuses.SFX, v)
			AudioBuses.set_volume_linear(AudioBuses.UI, v)
		&"ambient":
			AudioBuses.set_volume_linear(AudioBuses.AMBIENT, v)


static func save() -> void:
	var cfg: ConfigFile = ConfigFile.new()
	for k: StringName in KEYS:
		cfg.set_value(SECTION, String(k), volumes[k])
	cfg.set_value(SECTION, "show_controls", show_controls)
	cfg.save(path)
