shader_type spatial;
render_mode unshaded, cull_disabled;
// The wire and the bulbs of the string lights. Off (day): dull colored glass. On: hot, glowing bulbs.

#include "res://scripts/hub/xmas_sway.gdshaderinc"

uniform bool is_wire = false;
uniform vec4 wire_color : source_color = vec4(0.05, 0.09, 0.07, 1.0);

void vertex() {
	VERTEX = xmas_sway(VERTEX, COLOR.a, UV2.y);
	v_color = pow(COLOR.rgb, vec3(2.2)); // the mesh colors are sRGB
	v_pattern = floor(UV2.x / 100.0);
	v_index = UV2.x - v_pattern * 100.0;
	v_phase = UV2.y;
}

void fragment() {
	vec2 q = UV * 2.0 - 1.0;
	float d = length(q);
	if (is_wire) {
		ALBEDO = wire_color.rgb;
	} else {
		if (d > 1.0) {
			discard;
		}
		float on = xmas_switch() * xmas_twinkle();
		vec3 glass = v_color * 0.6;
		vec3 lit = v_color * 1.8 + vec3(0.8) * (1.0 - smoothstep(0.0, 0.42, d));
		vec3 c = mix(glass, lit, on);
		// A thin darker rim keeps the bulbs readable against bright walls.
		ALBEDO = mix(c, v_color * 0.25, smoothstep(0.7, 0.86, d) * 0.7);
	}
}
