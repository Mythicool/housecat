shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
// The edge of old pages, seen from very near: hundreds of leaves, no two alike, yellow where air and thumbs have reached them, dust on whatever looks up.
// UV in metres: x along the leaves, y through the book. COLOR: the tint of one book.
#include "res://shaders/under/cave.gdshaderinc"
uniform sampler2D close_map : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D close_relief : filter_linear_mipmap_anisotropic, repeat_enable;
varying vec3 up;

float chance(float n) { return fract(sin(n * 91.17) * 4375.85); }

// How far one leaf stands back behind its neighbours, 0 to 1.
float leaf(vec2 uv, float thick) {
	float row = uv.y / thick;
	float n = floor(row), f = fract(row);
	float own = chance(n) * 0.7 + 0.3 * texture(close_map, vec2(uv.x * 0.35, n * 0.137)).r;
	return own * smoothstep(0.0, 0.25, f) * smoothstep(1.0, 0.75, f);
}

void vertex() {
	up = NORMAL;
	COLOR.rgb = mix(COLOR.rgb / 12.92, pow((COLOR.rgb + 0.055) / 1.055, vec3(2.4)), step(vec3(0.04045), COLOR.rgb));
}

void fragment() {
	float px = max(fwidth(UV.y), 1e-5);
	float fine = leaf(UV, 0.0065) * smoothstep(0.0065, 0.0022, px);
	float coarse = leaf(UV + 3.1, 0.031) * smoothstep(0.031, 0.010, px);
	vec4 mid = texture(close_map, UV * vec2(0.5, 2.2)), wide = texture(close_map, UV * vec2(0.19, 0.42) + 0.4);
	vec3 a = vec3(0.60, 0.47, 0.29) * COLOR.rgb;
	a *= mix(0.80, 1.16, mid.g) * (1.0 - 0.36 * fine - 0.26 * coarse);
	a = mix(a, a * vec3(0.62, 0.50, 0.36), smoothstep(0.45, 0.80, wide.g) * 0.75);
	float lies = smoothstep(0.35, 0.95, normalize(up).y + (mid.r - 0.5) * 0.4);
	a = mix(a, vec3(0.19, 0.165, 0.14) * mix(0.7, 1.3, mid.r), lies * 0.7);
	ALBEDO = a;
	ROUGHNESS = 0.93;
	SPECULAR = 0.25;
	AO = 1.0 - 0.45 * coarse - 0.35 * fine;
	AO_LIGHT_AFFECT = 0.6;
	vec3 w = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz, wn = normalize(mat3(INV_VIEW_MATRIX) * NORMAL);
	vec3 l = cave_light(w, wn);
	IRRADIANCE = vec4(l, 1.0);
	RADIANCE = vec4(l, 1.0);
}
