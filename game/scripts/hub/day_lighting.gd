extends Node
## Controls afternoon -> sunset -> night lighting in the hub (BRIEF §4).
## Call apply_time_of_day(t) with t in [0.0, 1.0].
## The sun's shadows lengthen toward sunset and fade out by night, and tint cool from the ambient light;
## after dark the poste lamps cast the shadows instead.

@export var sun_light: DirectionalLight3D
@export var world_env: WorldEnvironment
@export var street_dressing: Node

const AFTERNOON_COLOR: Color = Color(1.0, 0.96, 0.88)
const SUNSET_COLOR: Color = Color(1.0, 0.58, 0.32)
const NIGHT_COLOR: Color = Color(0.24, 0.30, 0.55)
const SKY_AFTERNOON: Color = Color(0.62, 0.78, 0.92)
const SKY_SUNSET: Color = Color(0.96, 0.6, 0.4)
const SKY_NIGHT: Color = Color(0.07, 0.09, 0.2)
## Shadows pick up this blue-violet from the ambient light instead of going black.
const SHADOW_TINT: Color = Color(0.5, 0.52, 0.9)
const SUNSET_AT: float = 0.55
## Steepness of the sun above the horizon (degrees): shadows are long when it is low.
const PITCH_AFTERNOON: float = -40.0
const PITCH_SUNSET: float = -13.0
const PITCH_MOON: float = -35.0

var _lamps: Array[OmniLight3D] = []
var _lamps_ready: bool = false


func _ready() -> void:
	if sun_light != null:
		sun_light.shadow_bias = 0.04
		sun_light.shadow_normal_bias = 1.2
		sun_light.shadow_blur = 0.8
		sun_light.directional_shadow_max_distance = 45.0
		sun_light.directional_shadow_blend_splits = true


func apply_time_of_day(t: float) -> void:
	var clamped: float = clampf(t, 0.0, 1.0)
	var light_col: Color
	var energy: float
	var sky: Color
	var pitch: float
	var shadow_amount: float

	if clamped < SUNSET_AT:
		# Afternoon -> sunset
		var k: float = clamped / SUNSET_AT
		light_col = AFTERNOON_COLOR.lerp(SUNSET_COLOR, k)
		energy = lerpf(1.1, 0.75, k)
		sky = SKY_AFTERNOON.lerp(SKY_SUNSET, k)
		pitch = lerpf(PITCH_AFTERNOON, PITCH_SUNSET, k)
		shadow_amount = lerpf(0.85, 0.9, k)
	else:
		# Sunset -> night: the sun is gone, a dim moon without shadows is left
		var k: float = (clamped - SUNSET_AT) / (1.0 - SUNSET_AT)
		light_col = SUNSET_COLOR.lerp(NIGHT_COLOR, k)
		energy = lerpf(0.75, 0.18, smoothstep(0.0, 0.7, k))
		sky = SKY_SUNSET.lerp(SKY_NIGHT, k)
		pitch = lerpf(PITCH_SUNSET, PITCH_MOON, k)
		shadow_amount = 0.9 * (1.0 - smoothstep(0.1, 0.55, k))

	if sun_light != null:
		sun_light.light_color = light_col
		sun_light.light_energy = energy
		sun_light.rotation_degrees.x = pitch
		sun_light.rotation_degrees.y = lerpf(-30.0, -62.0, clamped)
		sun_light.shadow_opacity = shadow_amount
		sun_light.shadow_enabled = shadow_amount > 0.01

	if world_env != null and world_env.environment != null:
		var ambient: Color = light_col.lerp(SHADOW_TINT, 0.4 * (1.0 - smoothstep(SUNSET_AT, 1.0, clamped)))
		world_env.environment.ambient_light_color = ambient
		world_env.environment.ambient_light_energy = lerpf(0.6, 0.32, clamped)
		world_env.environment.background_color = sky

	BlockKit.set_blob_strength(lerpf(0.7, 0.4, smoothstep(SUNSET_AT, 1.0, clamped)))
	get_tree().call_group(&"sky_backdrop", "set_time_of_day", clamped)
	get_tree().call_group(&"ambient_life", "set_time_of_day", clamped)
	_light_lamp_shadows(clamped >= SUNSET_AT)

	if street_dressing != null and street_dressing.has_method("set_sunset_or_night"):
		street_dressing.call("set_sunset_or_night", clamped >= SUNSET_AT)


## The three poste lamps throw soft shadows of people and props once they are lit.
func _light_lamp_shadows(on: bool) -> void:
	if not _lamps_ready and street_dressing != null:
		for child: Node in street_dressing.get_children():
			var lamp: OmniLight3D = child as OmniLight3D
			if lamp != null and lamp.omni_range >= 8.0:
				lamp.omni_shadow_mode = OmniLight3D.SHADOW_DUAL_PARABOLOID
				lamp.shadow_bias = 0.05
				lamp.shadow_blur = 1.5
				_lamps.append(lamp)
		_lamps_ready = street_dressing.get_child_count() > 0
	for lamp: OmniLight3D in _lamps:
		lamp.shadow_enabled = on
