class_name UiSettings
extends RefCounted
## Player settings (volumes, display, graphics, "show controls") kept in user://settings.cfg.
## This is settings only, never game state. load_and_apply() is safe to call many times.

const SECTION: String = "settings"
## The sliders and the buses they drive. The SFX slider also drives the UI bus (clicks are effects too).
const KEYS: Array[StringName] = [&"master", &"music", &"sfx", &"ambient"]
const QUALITY_NAMES: Array[String] = ["Low", "Medium", "High"]

static var path: String = "user://settings.cfg"
static var volumes: Dictionary = {&"master": 1.0, &"music": 0.8, &"sfx": 1.0, &"ambient": 0.8}
static var show_controls: bool = true
static var screen_shake: bool = true
static var fullscreen: bool = false
static var vsync: bool = true
static var shadows: bool = true
static var graphics_quality: int = 2  # 0=Low, 1=Medium, 2=High
static var _loaded: bool = false


## Reads the file (if any) once, then pushes volumes and graphics settings.
static func load_and_apply(force: bool = false, tree: SceneTree = null) -> void:
	if not _loaded or force:
		_loaded = true
		var cfg: ConfigFile = ConfigFile.new()
		if cfg.load(path) == OK:
			for k: StringName in KEYS:
				volumes[k] = clampf(float(cfg.get_value(SECTION, String(k), volumes[k])), 0.0, 1.0)
			show_controls = bool(cfg.get_value(SECTION, "show_controls", show_controls))
			screen_shake = bool(cfg.get_value(SECTION, "screen_shake", screen_shake))
			fullscreen = bool(cfg.get_value(SECTION, "fullscreen", fullscreen))
			vsync = bool(cfg.get_value(SECTION, "vsync", vsync))
			shadows = bool(cfg.get_value(SECTION, "shadows", shadows))
			graphics_quality = clampi(int(cfg.get_value(SECTION, "graphics_quality", graphics_quality)), 0, 2)
	for k: StringName in KEYS:
		apply_volume(k)
	apply_graphics(tree)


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


static func apply_graphics(tree: SceneTree = null) -> void:
	if DisplayServer.get_name() != "headless":
		var mode: DisplayServer.WindowMode = DisplayServer.WINDOW_MODE_FULLSCREEN if fullscreen else DisplayServer.WINDOW_MODE_WINDOWED
		if DisplayServer.window_get_mode() != mode:
			DisplayServer.window_set_mode(mode)
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if vsync else DisplayServer.VSYNC_DISABLED)
	var st: SceneTree = tree if tree != null else (Engine.get_main_loop() as SceneTree)
	if st == null or st.root == null:
		return
	var vp: Viewport = st.root
	match graphics_quality:
		0:  # Low
			vp.msaa_3d = Viewport.MSAA_DISABLED
			vp.screen_space_aa = Viewport.SCREEN_SPACE_AA_DISABLED
			vp.scaling_3d_scale = 0.75
			RenderingServer.directional_soft_shadow_filter_set_quality(RenderingServer.SHADOW_QUALITY_HARD)
		1:  # Medium
			vp.msaa_3d = Viewport.MSAA_2X
			vp.screen_space_aa = Viewport.SCREEN_SPACE_AA_DISABLED
			vp.scaling_3d_scale = 1.0
			RenderingServer.directional_soft_shadow_filter_set_quality(RenderingServer.SHADOW_QUALITY_SOFT_MEDIUM)
		_:  # High
			vp.msaa_3d = Viewport.MSAA_4X
			vp.screen_space_aa = Viewport.SCREEN_SPACE_AA_DISABLED
			vp.scaling_3d_scale = 1.0
			RenderingServer.directional_shadow_atlas_set_size(4096, true)
			RenderingServer.directional_soft_shadow_filter_set_quality(RenderingServer.SHADOW_QUALITY_SOFT_HIGH)
	var cur: Node = st.current_scene
	if cur != null:
		var sun: DirectionalLight3D = cur.get_node_or_null("Sun") as DirectionalLight3D
		if sun != null:
			sun.shadow_enabled = shadows
		var we: WorldEnvironment = cur.get_node_or_null("WorldEnvironment") as WorldEnvironment
		if we != null and we.environment != null:
			we.environment.ssao_enabled = (graphics_quality >= 2)


static func reset_defaults(tree: SceneTree = null) -> void:
	volumes = {&"master": 1.0, &"music": 0.8, &"sfx": 1.0, &"ambient": 0.8}
	show_controls = true
	screen_shake = true
	fullscreen = false
	vsync = true
	shadows = true
	graphics_quality = 2
	for k: StringName in KEYS:
		apply_volume(k)
	apply_graphics(tree)
	save()


static func save() -> void:
	var cfg: ConfigFile = ConfigFile.new()
	for k: StringName in KEYS:
		cfg.set_value(SECTION, String(k), volumes[k])
	cfg.set_value(SECTION, "show_controls", show_controls)
	cfg.set_value(SECTION, "screen_shake", screen_shake)
	cfg.set_value(SECTION, "fullscreen", fullscreen)
	cfg.set_value(SECTION, "vsync", vsync)
	cfg.set_value(SECTION, "shadows", shadows)
	cfg.set_value(SECTION, "graphics_quality", graphics_quality)
	cfg.save(path)
