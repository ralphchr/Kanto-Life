extends Node
## Controls 24-hour sky, sun/moon arc, shadows, and ambient lighting in the hub.
## Call apply_time_of_day(t) with t in [0.0, 1.0] (0.0 = 00:00, 0.375 = 9:00, 0.5 = 12:00).

@export var sun_light: DirectionalLight3D
@export var world_env: WorldEnvironment
@export var street_dressing: Node

## Timeline keyframes in hours [0..24], wrapping seamlessly across midnight (0.0 == 24.0):
##   5:00 -  6:30  dawn: soft pink/orange, sun rising, light increasing
##   6:30 -  8:00  morning: warm and bright, long shadows shortening
##   8:00 - 16:00  full day: sun high, neutral bright light, short shadows
##  16:00 - 17:30  late afternoon: light begins to warm gently, shadows lengthen
##  17:30 - 18:30  golden hour and sunset: orange/pink, long shadows, sun at horizon
##  18:30 - 20:00  dusk: blue hour, street lamps and windows turn on gradually
##  20:00 -  5:00  night: dark blue, moon-like light, lamps and fireflies on
const TIMELINE: Array[Dictionary] = [
	{"hour": 0.0,  "light": Color(0.28, 0.36, 0.65), "energy": 0.28, "sky": Color(0.06, 0.08, 0.20), "ambient": 0.42, "shadow": 0.0},
	{"hour": 5.0,  "light": Color(0.28, 0.36, 0.65), "energy": 0.28, "sky": Color(0.06, 0.08, 0.20), "ambient": 0.42, "shadow": 0.0},
	{"hour": 6.5,  "light": Color(1.00, 0.72, 0.60), "energy": 0.80, "sky": Color(0.86, 0.64, 0.62), "ambient": 0.52, "shadow": 0.78},
	{"hour": 8.0,  "light": Color(1.00, 0.94, 0.84), "energy": 1.12, "sky": Color(0.58, 0.78, 0.94), "ambient": 0.60, "shadow": 0.82},
	{"hour": 12.0, "light": Color(1.00, 0.98, 0.94), "energy": 1.18, "sky": Color(0.54, 0.78, 0.96), "ambient": 0.62, "shadow": 0.82},
	{"hour": 16.0, "light": Color(1.00, 0.97, 0.91), "energy": 1.14, "sky": Color(0.58, 0.78, 0.94), "ambient": 0.60, "shadow": 0.84},
	{"hour": 17.5, "light": Color(1.00, 0.82, 0.58), "energy": 0.96, "sky": Color(0.82, 0.70, 0.64), "ambient": 0.54, "shadow": 0.88},
	{"hour": 18.5, "light": Color(1.00, 0.56, 0.34), "energy": 0.68, "sky": Color(0.95, 0.58, 0.40), "ambient": 0.48, "shadow": 0.75},
	{"hour": 20.0, "light": Color(0.28, 0.36, 0.65), "energy": 0.28, "sky": Color(0.06, 0.08, 0.20), "ambient": 0.42, "shadow": 0.0},
	{"hour": 24.0, "light": Color(0.28, 0.36, 0.65), "energy": 0.28, "sky": Color(0.06, 0.08, 0.20), "ambient": 0.42, "shadow": 0.0},
]

const RAIN_TINT: Color = Color(0.45, 0.54, 0.68)
const RAIN_SKY: Color = Color(0.32, 0.39, 0.48)
## Shadows pick up this blue-violet from the ambient light instead of going black.
const SHADOW_TINT: Color = Color(0.5, 0.52, 0.9)

var _lamps: Array[OmniLight3D] = []
var _lamps_ready: bool = false
var _lamps_on: bool = false
var _weather_tint: float = 0.0
var _last_t: float = 0.375
var _player: Node3D = null


func set_weather_tint(amount: float) -> void:
	var clamped_w: float = clampf(amount, 0.0, 1.0)
	if is_equal_approx(clamped_w, _weather_tint):
		return
	_weather_tint = clamped_w
	apply_time_of_day(_last_t)


func _ready() -> void:
	if sun_light != null:
		sun_light.shadow_bias = 0.04
		sun_light.shadow_normal_bias = 1.2
		sun_light.shadow_blur = 0.8
		sun_light.directional_shadow_max_distance = 45.0
		sun_light.directional_shadow_blend_splits = true
		sun_light.light_angular_distance = 1.2  # a wider sun: shadow edges soften away from the object
	_grade(world_env.environment if world_env != null else null)


## One-time look of the whole street: film-like tone curve, a little contrast and color, and
## ambient occlusion that darkens the corners where walls, props and ground meet.
func _grade(env: Environment) -> void:
	if env == null:
		return
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_white = 4.0
	env.adjustment_enabled = true
	env.adjustment_contrast = 1.0
	env.adjustment_saturation = 0.95
	env.ssao_radius = 1.1
	env.ssao_intensity = 2.0
	env.ssao_power = 1.6
	env.ssao_detail = 0.6
	env.ssao_light_affect = 0.25


func _sample_timeline(hour: float) -> Dictionary:
	for i: int in range(TIMELINE.size() - 1):
		var a: Dictionary = TIMELINE[i]
		var b: Dictionary = TIMELINE[i + 1]
		var h0: float = float(a["hour"])
		var h1: float = float(b["hour"])
		if hour <= h1 or i == TIMELINE.size() - 2:
			var k: float = smoothstep(h0, h1, hour)
			return {
				"light": (a["light"] as Color).lerp(b["light"] as Color, k),
				"energy": lerpf(float(a["energy"]), float(b["energy"]), k),
				"sky": (a["sky"] as Color).lerp(b["sky"] as Color, k),
				"ambient": lerpf(float(a["ambient"]), float(b["ambient"]), k),
				"shadow": lerpf(float(a["shadow"]), float(b["shadow"]), k),
			}
	return TIMELINE[0]


func apply_time_of_day(t: float) -> void:
	var clamped: float = clampf(t, 0.0, 1.0)
	_last_t = clamped
	var hour: float = clamped * 24.0
	var sample: Dictionary = _sample_timeline(hour)

	var light_col: Color = sample["light"]
	var energy: float = float(sample["energy"])
	var sky: Color = sample["sky"]
	var ambient_energy: float = float(sample["ambient"])
	var shadow_amount: float = float(sample["shadow"])

	# Smooth sun arc (5:00 east -> 11:45 overhead -> 18:30 west) and moon arc (18:30 -> 5:00).
	var pitch: float
	var yaw: float
	if hour >= 5.0 and hour <= 18.5:
		var sun_u: float = (hour - 5.0) / 13.5
		pitch = -10.0 - 46.0 * sin(PI * sun_u)  # lower at noon than before, so shadows stay readable
		yaw = lerpf(60.0, -60.0, sun_u)
	else:
		var moon_u: float = fposmod(hour - 18.5, 24.0) / 10.5
		pitch = -22.0 - 26.0 * sin(PI * moon_u)
		yaw = lerpf(42.0, -42.0, moon_u)

	if _weather_tint > 0.001:
		light_col = light_col.lerp(RAIN_TINT, _weather_tint * 0.65)
		energy *= lerpf(1.0, 0.58, _weather_tint)
		sky = sky.lerp(RAIN_SKY, _weather_tint * 0.75)
		shadow_amount *= lerpf(1.0, 0.35, _weather_tint)
		ambient_energy *= lerpf(1.0, 0.78, _weather_tint)

	if sun_light != null:
		sun_light.light_color = light_col
		sun_light.light_energy = energy
		sun_light.rotation_degrees.x = pitch
		sun_light.rotation_degrees.y = yaw
		sun_light.shadow_opacity = shadow_amount
		sun_light.shadow_enabled = UiSettings.shadows and shadow_amount > 0.01

	if world_env != null and world_env.environment != null:
		var day_factor: float = 1.0 - smoothstep(17.5, 20.0, hour) if hour >= 12.0 else smoothstep(5.0, 6.5, hour)
		var ambient: Color = light_col.lerp(SHADOW_TINT, 0.35 * day_factor)
		world_env.environment.ambient_light_color = ambient
		world_env.environment.ambient_light_energy = ambient_energy
		world_env.environment.background_color = sky

	var blob_day: float = smoothstep(5.0, 6.5, hour) * (1.0 - smoothstep(18.5, 20.0, hour))
	BlockKit.set_blob_strength(lerpf(0.4, 0.7, blob_day))
	get_tree().call_group(&"sky_backdrop", "set_time_of_day", clamped)
	get_tree().call_group(&"ambient_life", "set_time_of_day", clamped)
	get_tree().call_group(&"xmas_street", "set_hour", hour)

	var lamp_strength: float = 0.0
	if hour >= 20.0 or hour < 5.0:
		lamp_strength = 1.0
	elif hour >= 18.5:
		lamp_strength = smoothstep(18.5, 20.0, hour)
	elif hour >= 5.0 and hour < 5.75:
		lamp_strength = 1.0 - smoothstep(5.0, 5.75, hour)
	var lamps_on: bool = lamp_strength > 0.02
	_light_lamp_shadows(lamps_on)

	if street_dressing != null:
		if street_dressing.has_method("set_lamp_strength"):
			street_dressing.call("set_lamp_strength", lamp_strength)
		elif street_dressing.has_method("set_sunset_or_night"):
			street_dressing.call("set_sunset_or_night", lamps_on)


func refresh_quality() -> void:
	if sun_light != null:  # apply_graphics turns it on even at night, when there is nothing to draw
		sun_light.shadow_enabled = UiSettings.shadows and sun_light.shadow_opacity > 0.01
	_light_lamp_shadows(_lamps_on)


func update_nearest_lamp_shadow() -> void:
	if _lamps_on and UiSettings.shadows and UiSettings.graphics_quality == 1:
		_light_lamp_shadows(true)


## High: all 3 poste lamps cast shadows. Medium: only the nearest lamp. Low: none.
func _light_lamp_shadows(on: bool) -> void:
	_lamps_on = on
	if not _lamps_ready and street_dressing != null:
		for child: Node in street_dressing.get_children():
			var lamp: OmniLight3D = child as OmniLight3D
			if lamp != null and lamp.omni_range >= 8.0:
				lamp.omni_shadow_mode = OmniLight3D.SHADOW_DUAL_PARABOLOID
				lamp.shadow_bias = 0.05
				lamp.shadow_blur = 1.5
				lamp.distance_fade_enabled = true
				lamp.distance_fade_begin = 28.0
				lamp.distance_fade_shadow = 24.0
				lamp.distance_fade_length = 8.0
				_lamps.append(lamp)
		_lamps_ready = street_dressing.get_child_count() > 0
	if _player == null and get_parent() != null:
		_player = get_parent().get_node_or_null("Player") as Node3D
	if not on or not UiSettings.shadows or UiSettings.graphics_quality <= 0:
		for lamp: OmniLight3D in _lamps:
			lamp.shadow_enabled = false
		return
	if UiSettings.graphics_quality == 1:
		var px: float = _player.global_position.x if _player != null else 0.0
		var best: OmniLight3D = null
		var best_dist: float = INF
		for lamp: OmniLight3D in _lamps:
			var d: float = absf(lamp.global_position.x - px)
			if d < best_dist:
				best_dist = d
				best = lamp
		for lamp: OmniLight3D in _lamps:
			if lamp.shadow_enabled != (lamp == best):  # runs every frame on Medium, so only touch a lamp when it changes
				lamp.shadow_enabled = (lamp == best)
		return
	for lamp: OmniLight3D in _lamps:
		lamp.shadow_enabled = true
