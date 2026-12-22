class_name SkyBackdrop
extends MeshInstance3D
## The hub sky: one big quad far behind everything, riding on the camera. A shader paints the gradient
## (afternoon blue, sunset orange and pink, night blue-purple), twinkling stars and a moon, and scrolls
## three cloud layers made by CloudKit at different speeds. The street hides it except where it ends.

const DISTANCE: float = 110.0
const QUAD_SIZE: Vector2 = Vector2(180.0, 76.0)
const LAYER_SIZE: Vector2i = Vector2i(512, 96)

const ZENITH: Array[Color] = [
	Color("080c24"),  # 0:00 night
	Color("080c24"),  # 5:00 night -> dawn
	Color("5a5896"),  # 6:30 dawn -> morning
	Color("4f8fd8"),  # 8:00 full day
	Color("4f8fd8"),  # 16:00 full day
	Color("6a6cb2"),  # 17:30 late afternoon
	Color("6a5aa8"),  # 18:30 golden hour / sunset
	Color("080c24"),  # 20:00 night
	Color("080c24"),  # 24:00 night
]
const HORIZON: Array[Color] = [
	Color("1c2250"),  # 0:00 night
	Color("1c2250"),  # 5:00 night -> dawn
	Color("f29c78"),  # 6:30 dawn
	Color("c4e0f4"),  # 8:00 full day
	Color("c4e0f4"),  # 16:00 full day
	Color("f0c090"),  # 17:30 late afternoon
	Color("ffa860"),  # 18:30 golden hour / sunset
	Color("1c2250"),  # 20:00 night
	Color("1c2250"),  # 24:00 night
]
const CLOUD_TINT: Array[Color] = [
	Color(0.22, 0.26, 0.45),  # 0:00 night
	Color(0.22, 0.26, 0.45),  # 5:00 night
	Color(1.00, 0.78, 0.68),  # 6:30 dawn
	Color(1.00, 1.00, 1.00),  # 8:00 full day
	Color(1.00, 1.00, 1.00),  # 16:00 full day
	Color(1.00, 0.88, 0.76),  # 17:30 late afternoon
	Color(1.00, 0.72, 0.62),  # 18:30 sunset
	Color(0.22, 0.26, 0.45),  # 20:00 night
	Color(0.22, 0.26, 0.45),  # 24:00 night
]
const SKY_HOURS: Array[float] = [0.0, 5.0, 6.5, 8.0, 16.0, 17.5, 18.5, 20.0, 24.0]

const SHADER: String = """
shader_type spatial;
render_mode unshaded, depth_draw_never, cull_disabled, fog_disabled, shadows_disabled;
uniform vec3 zenith;
uniform vec3 horizon;
uniform vec3 cloud_tint;
uniform float night;
uniform float cam_x;
uniform float lift;
uniform sampler2D far_tex : filter_nearest, repeat_enable;
uniform sampler2D mid_tex : filter_nearest, repeat_enable;
uniform sampler2D near_tex : filter_nearest, repeat_enable;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

vec4 band(sampler2D tex, vec2 uv, float scale, float speed, float parallax, float y0, float y1) {
	float y = (uv.y - y0) / (y1 - y0);
	if (y < 0.0 || y > 1.0) {
		return vec4(0.0);
	}
	return texture(tex, vec2(uv.x * scale + cam_x * parallax - TIME * speed, y));
}

void fragment() {
	vec2 uv = UV;
	float g = smoothstep(0.0, mix(0.62, 0.34, lift), uv.y);
	vec3 col = mix(zenith, horizon, g);
	float h = hash(floor(uv * vec2(420.0, 180.0)));
	float twinkle = 0.55 + 0.45 * sin(TIME * 1.3 + h * 80.0);
	col += vec3(step(0.996, h) * twinkle * night * (1.0 - g));
	vec2 md = (uv - mix(vec2(0.8, 0.2), vec2(0.64, 0.12), lift)) * vec2(2.37, 1.0);
	float moon = length(md);
	col += vec3(0.4, 0.45, 0.75) * 0.3 * smoothstep(0.22, 0.0, moon) * night;
	col = mix(col, vec3(0.96, 0.95, 0.84), smoothstep(0.05, 0.045, moon) * night);
	vec2 high = uv + vec2(0.0, lift * 0.14);  // the clouds climb with the lookout
	vec4 c = band(far_tex, high, 2.2, 0.0012, 0.0008, 0.16, 0.36);
	col = mix(col, c.rgb * cloud_tint, c.a * 0.8);
	c = band(mid_tex, high, 2.0, 0.0025, 0.0016, 0.3, 0.52);
	col = mix(col, c.rgb * cloud_tint, c.a * 0.9);
	c = band(near_tex, high, 1.5, 0.004, 0.003, 0.4, 0.7);
	col = mix(col, c.rgb * cloud_tint, c.a);
	ALBEDO = col;
}
"""

var _material: ShaderMaterial = null


func _ready() -> void:
	add_to_group(&"sky_backdrop")
	var quad: QuadMesh = QuadMesh.new()
	quad.size = QUAD_SIZE
	mesh = quad
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	position = Vector3(0.0, 0.0, -DISTANCE)
	var shader: Shader = Shader.new()
	shader.code = SHADER
	_material = ShaderMaterial.new()
	_material.shader = shader
	_material.set_shader_parameter(&"far_tex", ImageTexture.create_from_image(
		CloudKit.layer(LAYER_SIZE, CloudKit.Kind.CUMULUS, 6, 3, CloudKit.Tone.DAY, 60, 90, 56)))
	_material.set_shader_parameter(&"mid_tex", ImageTexture.create_from_image(
		CloudKit.layer(LAYER_SIZE, CloudKit.Kind.STRATUS, 4, 5, CloudKit.Tone.DAY, 40, 90, 150)))
	_material.set_shader_parameter(&"near_tex", ImageTexture.create_from_image(
		CloudKit.layer(LAYER_SIZE, CloudKit.Kind.CUMULUS, 3, 9, CloudKit.Tone.DAY, 50, 94, 120)))
	material_override = _material
	set_time_of_day(0.375)


func _process(_delta: float) -> void:
	var cam: Node3D = get_parent() as Node3D
	if cam != null:
		_material.set_shader_parameter(&"cam_x", cam.global_position.x)
	if cam is StreetCamera:
		_material.set_shader_parameter(&"lift", (cam as StreetCamera).lookout_amount())


## The colour of one of the tables above at `hour` (the hills use them for their haze).
static func color_at(table: Array[Color], hour: float) -> Color:
	var idx: int = 0
	for i: int in range(SKY_HOURS.size() - 1):
		if hour <= SKY_HOURS[i + 1] or i == SKY_HOURS.size() - 2:
			idx = i
			break
	return table[idx].lerp(table[idx + 1], smoothstep(SKY_HOURS[idx], SKY_HOURS[idx + 1], hour))


## t in [0, 1] across 24 hours like DayLighting: 0.0 = 00:00, 0.375 = 9:00, 0.5 = 12:00.
func set_time_of_day(t: float) -> void:
	var clamped: float = clampf(t, 0.0, 1.0)
	var hour: float = clamped * 24.0
	_material.set_shader_parameter(&"zenith", color_at(ZENITH, hour))
	_material.set_shader_parameter(&"horizon", color_at(HORIZON, hour))
	_material.set_shader_parameter(&"cloud_tint", color_at(CLOUD_TINT, hour))
	var night_amt: float = 0.0
	if hour >= 20.0 or hour < 5.0:
		night_amt = 1.0
	elif hour >= 18.5:
		night_amt = smoothstep(18.5, 20.0, hour)
	elif hour >= 5.0 and hour < 6.5:
		night_amt = 1.0 - smoothstep(5.0, 6.5, hour)
	_material.set_shader_parameter(&"night", night_amt)
