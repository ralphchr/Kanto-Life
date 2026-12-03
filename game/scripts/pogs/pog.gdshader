// Pog 3D material: face texture on +Y cap, cardboard grey back on -Y, two-tone rim.
// Ported from Laro, Pogs! (scripts/stack/pog.gdshader).
shader_type spatial;

uniform sampler2D face_texture : source_color, hint_default_transparent, filter_nearest, repeat_disable;
uniform vec4 face_color : source_color = vec4(1.0);
uniform vec4 outline_color : source_color = vec4(0.102, 0.063, 0.125, 1.0);
uniform float radius = 0.2;
uniform vec4 back_color : source_color = vec4(0.68, 0.65, 0.60, 1.0);
uniform vec4 rim_color : source_color = vec4(0.42, 0.38, 0.34, 1.0);

varying float up;
varying float height;
varying vec2 cap;

void vertex() {
	up = NORMAL.y;
	height = VERTEX.y;
	cap = VERTEX.xz / radius;
}

void fragment() {
	vec3 rim = height > 0.0 ? rim_color.rgb : rim_color.rgb * 0.45;
	vec4 art = texture(face_texture, cap * 0.5 + 0.5);
	vec3 under = length(cap) > 0.9 ? outline_color.rgb : face_color.rgb;
	vec3 face = mix(under, art.rgb, art.a);
	ALBEDO = up > 0.5 ? face : (up < -0.5 ? back_color.rgb : rim);
}
