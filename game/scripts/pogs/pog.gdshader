// Pog 3D material: the design on the +Y cap (seen until the pog flips), the plain back on the -Y cap
// (seen once flipped), and a cream side with one coloured stripe. Rare and legendary faces get a foil sweep.
shader_type spatial;

uniform sampler2D face_texture : source_color, filter_nearest, repeat_disable;
uniform sampler2D back_texture : source_color, filter_nearest, repeat_disable;
uniform vec4 band_color : source_color = vec4(0.9, 0.5, 0.3, 1.0);
uniform vec4 card_color : source_color = vec4(0.925, 0.863, 0.722, 1.0);
uniform vec4 ink_color : source_color = vec4(0.169, 0.114, 0.078, 1.0);
uniform float radius = 0.2;
uniform float height = 0.036;
uniform float foil = 0.0;

varying float up;
varying float level;
varying vec2 cap;

void vertex() {
	up = NORMAL.y;
	level = VERTEX.y / height;
	cap = VERTEX.xz / radius;
}

void fragment() {
	vec3 col;
	vec3 glow = vec3(0.0);
	if (up > 0.5) {
		vec2 uv = cap * 0.5 + 0.5;
		vec4 art = texture(face_texture, uv);
		col = mix(ink_color.rgb, art.rgb, art.a);
		float sweep = 1.0 - smoothstep(0.04, 0.14, abs(fract((uv.x + uv.y) * 0.5 - TIME * 0.35) - 0.5));
		glow = vec3(1.0, 0.95, 0.75) * sweep * foil;
	} else if (up < -0.5) {
		vec4 art = texture(back_texture, vec2(cap.x, -cap.y) * 0.5 + 0.5);
		col = mix(length(cap) > 0.9 ? ink_color.rgb : card_color.rgb, art.rgb, art.a);
	} else {
		col = level < -0.25 ? band_color.rgb : card_color.rgb;
		col *= level > 0.3 ? 1.08 : (level < -0.4 ? 0.7 : 1.0);
	}
	ALBEDO = col;
	EMISSION = glow;
	ROUGHNESS = 0.85;
	RIM = 0.25;
	RIM_TINT = 0.6;
}
