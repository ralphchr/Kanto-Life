// Shared by the string-light shaders (xmas_lights.gdshader, xmas_halo.gdshader).
// Mesh data per vertex (written by XmasLights):
//   COLOR.rgb = bulb color, COLOR.a = position along the string (0..1, 0 = does not sway)
//   UV2.x = bulb number + 100 * pattern (0 steady, 1 alternate, 2 chase), UV2.y = string phase (0..1)

uniform float strength : hint_range(0.0, 1.0) = 0.0; // 0 = daytime (off), 1 = full night glow
uniform bool calm = false; // reduced motion: no blinking or chasing

varying vec3 v_color;
varying float v_index;
varying float v_pattern;
varying float v_phase;

// The wire and its bulbs share this, so they move together. Ends of a string stay fixed.
vec3 xmas_sway(vec3 p, float t, float phase) {
	float w = sin(3.14159 * t);
	p.y += sin(TIME * 0.9 + phase * 6.283 + p.x * 0.6) * 0.035 * w;
	p.z += cos(TIME * 0.7 + phase * 4.0 + p.x * 0.5) * 0.05 * w;
	return p;
}

// 0.3 .. 1.0, the twinkle pattern of this bulb right now.
float xmas_twinkle() {
	if (calm) {
		return 0.94;
	}
	if (v_pattern < 0.5) {
		return 0.94 + 0.06 * sin(TIME * 1.1 + v_phase * 6.283);
	}
	if (v_pattern < 1.5) {
		float flip = floor(TIME / 0.7 + v_phase * 4.0);
		return mod(v_index + flip, 2.0) < 1.0 ? 1.0 : 0.3;
	}
	float wave = fract(v_index * 0.2 - TIME * 1.0 + v_phase);
	return mix(1.0, 0.3, smoothstep(0.0, 0.5, wave));
}

// 0..1, how far this bulb has switched on. Bulbs come on a few at a time as strength rises.
float xmas_switch() {
	float h = fract(sin(v_index * 12.9898 + v_phase * 78.233) * 43758.5453) * 0.7;
	return smoothstep(h, h + 0.3, strength);
}
