extends Node
## Controls afternoon -> sunset -> night lighting in the hub (BRIEF §4).
## Call apply_time_of_day(t) with t in [0.0, 1.0].

@export var sun_light: DirectionalLight3D
@export var world_env: WorldEnvironment
@export var street_dressing: Node

const AFTERNOON_COLOR: Color = Color(1.0, 0.96, 0.88)
const SUNSET_COLOR: Color = Color(1.0, 0.58, 0.32)
const NIGHT_COLOR: Color = Color(0.24, 0.30, 0.55)
const SKY_AFTERNOON: Color = Color(0.62, 0.78, 0.92)
const SKY_SUNSET: Color = Color(0.96, 0.6, 0.4)
const SKY_NIGHT: Color = Color(0.07, 0.09, 0.2)


func apply_time_of_day(t: float) -> void:
	var clamped: float = clampf(t, 0.0, 1.0)
	var light_col: Color
	var energy: float
	var sky: Color

	if clamped < 0.55:
		# Afternoon -> sunset
		var k: float = clamped / 0.55
		light_col = AFTERNOON_COLOR.lerp(SUNSET_COLOR, k)
		energy = lerpf(1.1, 0.75, k)
		sky = SKY_AFTERNOON.lerp(SKY_SUNSET, k)
	else:
		# Sunset -> night
		var k: float = (clamped - 0.55) / 0.45
		light_col = SUNSET_COLOR.lerp(NIGHT_COLOR, k)
		energy = lerpf(0.75, 0.25, k)
		sky = SKY_SUNSET.lerp(SKY_NIGHT, k)

	if sun_light != null:
		sun_light.light_color = light_col
		sun_light.light_energy = energy
		sun_light.rotation_degrees.x = lerpf(-50.0, -15.0, clamped)

	if world_env != null and world_env.environment != null:
		world_env.environment.ambient_light_color = light_col
		world_env.environment.ambient_light_energy = lerpf(0.6, 0.2, clamped)
		world_env.environment.background_color = sky

	if street_dressing != null and street_dressing.has_method("set_sunset_or_night"):
		street_dressing.call("set_sunset_or_night", clamped >= 0.55)
