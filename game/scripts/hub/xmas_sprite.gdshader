shader_type spatial;
render_mode unshaded, cull_disabled;
// A flat Christmas picture (wreath, garland, banner, tree in a window). Texture alpha cuts the shape.
// strength: 0 = day, 1 = night. The brightness slides from day_gain to night_gain.
// fade_in: the picture only appears as the lights come on (the tree in the window).

uniform sampler2D tex : source_color, filter_nearest, repeat_enable;
uniform vec2 repeat = vec2(1.0, 1.0);
uniform float strength : hint_range(0.0, 1.0) = 0.0;
uniform float day_gain = 1.0;
uniform float night_gain = 0.8;
uniform bool fade_in = false;
uniform float twinkle = 0.0;
uniform bool calm = false; // reduced motion: hold the pulse steady

void fragment() {
	vec4 c = texture(tex, UV * repeat);
	float lit = mix(day_gain, night_gain, strength);
	// Bright pixels (the lights) pulse a little when twinkle > 0.
	float bright = max(c.r, max(c.g, c.b));
	lit += twinkle * strength * bright * (calm ? 0.5 : 0.5 + 0.5 * sin(TIME * 3.0 + UV.x * 40.0 + UV.y * 23.0));
	ALBEDO = c.rgb * lit;
	ALPHA = c.a * (fade_in ? smoothstep(0.05, 0.5, strength) : 1.0);
	ALPHA_SCISSOR_THRESHOLD = 0.5;
}
