class_name UiSettings
extends RefCounted
## Player settings (volumes, display, graphics, "show controls") kept in user://settings.cfg.
## This is settings only, never game state. load_and_apply() is safe to call many times.

const SECTION: String = "settings"
## The sliders and the buses they drive. The SFX slider also drives the UI bus (clicks are effects too).
const KEYS: Array[StringName] = [&"master", &"music", &"sfx", &"ambient"]
const QUALITY_NAMES: Array[String] = ["Low", "Medium", "High"]
const RESOLUTION_OPTIONS: Array[Vector2i] = [
	Vector2i(1280, 720),
	Vector2i(1600, 900),
	Vector2i(1920, 1080),
	Vector2i(2560, 1440),
	Vector2i(3840, 2160),
]

static var path: String = "user://settings.cfg"
static var volumes: Dictionary = {&"master": 1.0, &"music": 0.8, &"sfx": 1.0, &"ambient": 0.8}
static var show_controls: bool = true
static var screen_shake: bool = true
static var fullscreen: bool = false
static var vsync: bool = true
static var shadows: bool = true
static var graphics_quality: int = 1  # 0=Low, 1=Medium, 2=High (default_quality() picks on first launch)
static var resolution: Vector2i = Vector2i(1920, 1080)
static var _loaded: bool = false
## The window settings last applied, so a scene change or another setting never undoes a resize by the player.
static var _window_applied: Array = []
## Which minigame tutorials the player has already seen (game id -> true), saved in the "tutorials_seen" section.
const TUTORIALS_SECTION: String = "tutorials_seen"
static var tutorials_seen: Dictionary = {}


static func tutorial_seen(id: StringName) -> bool:
	load_and_apply()
	return bool(tutorials_seen.get(String(id), false))


static func mark_tutorial_seen(id: StringName) -> void:
	load_and_apply()
	tutorials_seen[String(id)] = true
	save()


static func available_resolutions() -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	if DisplayServer.get_name() == "headless":
		return RESOLUTION_OPTIONS.duplicate()
	var scr: Vector2i = DisplayServer.screen_get_size()
	for opt: Vector2i in RESOLUTION_OPTIONS:
		if opt.x <= scr.x and opt.y <= scr.y:
			out.append(opt)
	if out.is_empty():
		out.append(Vector2i(1280, 720))
	return out


static func default_resolution() -> Vector2i:
	var avail: Array[Vector2i] = available_resolutions()
	if avail.has(Vector2i(1920, 1080)):
		return Vector2i(1920, 1080)
	return avail[avail.size() - 1]


## An exported game starts in fullscreen on a 1920x1080 screen, where a window of that size would not fit.
static func default_fullscreen() -> bool:
	return not OS.has_feature("editor") and DisplayServer.get_name() != "headless" \
			and DisplayServer.screen_get_size() == Vector2i(1920, 1080)


## Picks Medium on integrated/unknown GPUs and High on discrete GPUs.
static func default_quality() -> int:
	if DisplayServer.get_name() == "headless":
		return 1
	var adapter_type: int = RenderingServer.get_video_adapter_type()
	var adapter_name: String = RenderingServer.get_video_adapter_name().to_lower()
	if adapter_type == RenderingDevice.DEVICE_TYPE_DISCRETE_GPU and not adapter_name.is_empty():
		return 2
	return 1


## Reads the file (if any) once, then pushes volumes and graphics settings.
static func load_and_apply(force: bool = false, tree: SceneTree = null) -> void:
	if not _loaded or force:
		_loaded = true
		resolution = default_resolution()
		graphics_quality = default_quality()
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
			var rw: int = int(cfg.get_value(SECTION, "resolution_w", resolution.x))
			var rh: int = int(cfg.get_value(SECTION, "resolution_h", resolution.y))
			var candidate := Vector2i(rw, rh)
			if available_resolutions().has(candidate):
				resolution = candidate
			for id: String in cfg.get_section_keys(TUTORIALS_SECTION) if cfg.has_section(TUTORIALS_SECTION) else PackedStringArray():
				tutorials_seen[id] = bool(cfg.get_value(TUTORIALS_SECTION, id, false))
		else:
			fullscreen = default_fullscreen()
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
	var scr_size: Vector2i = Vector2i(1920, 1080)
	if DisplayServer.get_name() != "headless":
		scr_size = DisplayServer.screen_get_size()
		if _window_applied != [fullscreen, resolution]:
			_window_applied = [fullscreen, resolution]
			_apply_window(scr_size)
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if vsync else DisplayServer.VSYNC_DISABLED)
	var st: SceneTree = tree if tree != null else (Engine.get_main_loop() as SceneTree)
	if st == null or st.root == null:
		return
	var vp: Viewport = st.root
	match graphics_quality:
		0:  # Low
			vp.msaa_3d = Viewport.MSAA_DISABLED
			vp.screen_space_aa = Viewport.SCREEN_SPACE_AA_DISABLED
			vp.scaling_3d_mode = Viewport.SCALING_3D_MODE_BILINEAR  # FSR needs Forward+; this project is Mobile
			vp.scaling_3d_scale = 0.75
			RenderingServer.directional_shadow_atlas_set_size(2048, true)
			RenderingServer.directional_soft_shadow_filter_set_quality(RenderingServer.SHADOW_QUALITY_HARD)
		1:  # Medium
			vp.msaa_3d = Viewport.MSAA_2X
			vp.screen_space_aa = Viewport.SCREEN_SPACE_AA_DISABLED
			vp.scaling_3d_mode = Viewport.SCALING_3D_MODE_BILINEAR
			vp.scaling_3d_scale = 1.0
			RenderingServer.directional_shadow_atlas_set_size(2048, true)
			RenderingServer.directional_soft_shadow_filter_set_quality(RenderingServer.SHADOW_QUALITY_SOFT_LOW)
		_:  # High
			vp.msaa_3d = Viewport.MSAA_4X
			vp.screen_space_aa = Viewport.SCREEN_SPACE_AA_DISABLED
			vp.scaling_3d_mode = Viewport.SCALING_3D_MODE_BILINEAR
			vp.scaling_3d_scale = 1.0
			RenderingServer.directional_shadow_atlas_set_size(4096, true)
			RenderingServer.directional_soft_shadow_filter_set_quality(RenderingServer.SHADOW_QUALITY_SOFT_HIGH)
	if fullscreen and scr_size.y > 0:
		vp.scaling_3d_scale = minf(vp.scaling_3d_scale, clampf(float(resolution.y) / float(scr_size.y), 0.25, 1.0))
	var cur: Node = st.current_scene
	if cur != null:
		var sun: DirectionalLight3D = cur.get_node_or_null("Sun") as DirectionalLight3D
		if sun != null:
			sun.shadow_enabled = shadows
		var we: WorldEnvironment = cur.get_node_or_null("WorldEnvironment") as WorldEnvironment
		if we != null and we.environment != null:
			var supports_ssao: bool = RenderingServer.get_current_rendering_method() != "mobile"
			we.environment.ssao_enabled = supports_ssao and (graphics_quality >= 2)
			we.environment.glow_enabled = true
		var dl: Node = cur.get_node_or_null("DayLighting")
		if dl != null and dl.has_method("refresh_quality"):
			dl.call("refresh_quality")


static func _apply_window(scr_size: Vector2i) -> void:
	# A window as tall as the screen would hide its own title bar, so it is maximized instead.
	var mode: DisplayServer.WindowMode = DisplayServer.WINDOW_MODE_WINDOWED
	if fullscreen:
		mode = DisplayServer.WINDOW_MODE_FULLSCREEN
	elif resolution.y >= DisplayServer.screen_get_usable_rect().size.y:
		mode = DisplayServer.WINDOW_MODE_MAXIMIZED
	if DisplayServer.window_get_mode() != mode:
		DisplayServer.window_set_mode(mode)
	if mode == DisplayServer.WINDOW_MODE_WINDOWED:
		if DisplayServer.window_get_size() != resolution:
			DisplayServer.window_set_size(resolution)
		var scr_pos: Vector2i = DisplayServer.screen_get_position()
		@warning_ignore("integer_division")
		DisplayServer.window_set_position(scr_pos + (scr_size - resolution) / 2)


static func reset_defaults(tree: SceneTree = null) -> void:
	volumes = {&"master": 1.0, &"music": 0.8, &"sfx": 1.0, &"ambient": 0.8}
	show_controls = true
	screen_shake = true
	fullscreen = default_fullscreen()
	vsync = true
	shadows = true
	graphics_quality = default_quality()
	resolution = default_resolution()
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
	cfg.set_value(SECTION, "resolution_w", resolution.x)
	cfg.set_value(SECTION, "resolution_h", resolution.y)
	for id: String in tutorials_seen:
		cfg.set_value(TUTORIALS_SECTION, id, tutorials_seen[id])
	cfg.save(path)
