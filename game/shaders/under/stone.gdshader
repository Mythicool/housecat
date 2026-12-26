shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
// Burnt clay and old mortar seen from very near: sand, pits, dark burnt places, white salt that has come out, water marks, and dust on every ledge. COLOR: the tint of one brick.
#include "res://shaders/under/cave.gdshaderinc"
uniform sampler2D close_map : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D close_relief : filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec4 tint : source_color = vec4(0.5, 0.33, 0.25, 1.0);
uniform float pits = 1.0;
uniform float salt = 0.5;
varying vec3 place;
varying vec3 up;

void vertex() {
	place = VERTEX;
	up = NORMAL;
}

void fragment() {
	vec2 p = abs(up.x) > abs(up.z) ? place.zy : place.xy;          // the walls stand along x or z
	vec4 sand = texture(close_map, p / 0.23 + UV * 0.11), mid = texture(close_map, p / 0.95), wide = texture(close_map, p / 4.7 + 0.3), far = texture(close_map, vec2(p.x / 9.0, p.y / 31.0));
	vec2 s = texture(close_relief, p / 0.23 + UV * 0.11).xy - 0.5, s2 = texture(close_relief, p / 0.95).xy - 0.5;
	float pit = smoothstep(0.60, 0.72, mid.r) * smoothstep(0.35, 0.6, sand.g) * pits;
	vec3 a = tint.rgb * COLOR.rgb;
	a *= mix(0.70, 1.22, sand.r) * mix(0.72, 1.18, mid.g) * mix(0.84, 1.14, sand.a);
	a = mix(a, a * vec3(0.34, 0.32, 0.36), smoothstep(0.56, 0.78, wide.g) * 0.75);          // burnt black
	a = mix(a, vec3(dot(a, vec3(0.333))) * vec3(1.05, 1.0, 0.94), 0.22);
	a *= 1.0 - 0.62 * pit;
	float white = salt * smoothstep(0.52, 0.72, far.g * 0.7 + mid.g * 0.35) * smoothstep(0.30, 0.65, sand.r);
	a = mix(a, vec3(0.42, 0.40, 0.37), white * 0.6);
	a *= mix(0.62, 1.05, smoothstep(0.25, 0.60, far.g));          // where water has run down
	float lies = smoothstep(0.30, 0.85, normalize(up).y + (sand.r - 0.5) * 0.6);
	a = mix(a, vec3(0.165, 0.142, 0.118) * mix(0.7, 1.3, sand.r), lies * 0.9);
	vec3 side = abs(up.x) > abs(up.z) ? vec3(0.0, 0.0, 1.0) : vec3(1.0, 0.0, 0.0);
	vec2 b = s * 1.3 + s2 * 1.0 * pits;
	vec3 n = normalize(NORMAL - mat3(VIEW_MATRIX) * (side * b.x + vec3(0.0, 1.0, 0.0) * b.y));
	ALBEDO = a;
	NORMAL = n;
	ROUGHNESS = 0.92;
	SPECULAR = 0.25;
	vec3 w = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz, wn = normalize(mat3(INV_VIEW_MATRIX) * n);
	vec3 l = cave_light(w, wn);
	IRRADIANCE = vec4(l * (1.0 - 0.5 * pit), 1.0);
	RADIANCE = vec4(l, 1.0);
}
