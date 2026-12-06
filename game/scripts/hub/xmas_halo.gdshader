shader_type spatial;
render_mode unshaded, cull_disabled, blend_add, depth_draw_never;
// The soft glow around every lit bulb. Invisible by day, added on top of the scene at night.

#include "res://scripts/hub/xmas_sway.gdshaderinc"

uniform float gain = 0.55;

void vertex() {
	VERTEX = xmas_sway(VERTEX, COLOR.a, UV2.y);
	v_color = pow(COLOR.rgb, vec3(2.2)); // the mesh colors are sRGB
	v_pattern = floor(UV2.x / 100.0);
	v_index = UV2.x - v_pattern * 100.0;
	v_phase = UV2.y;
}

void fragment() {
	float d = length(UV * 2.0 - 1.0);
	float a = pow(max(1.0 - d, 0.0), 2.2);
	float on = xmas_switch() * xmas_twinkle();
	ALBEDO = v_color * 1.4;
	ALPHA = a * on * gain;
}
