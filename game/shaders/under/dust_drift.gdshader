shader_type spatial;
render_mode diffuse_burley, specular_disabled;
// Deep dust that remembers. src/under/sneeze/drift.gd writes one height for each cell, everything finer is made here: flock, long hairs, crumbs in the walls of a trench, and the soft light edge that all felt has.
#include "res://shaders/under/cave.gdshaderinc"
uniform sampler2D high : filter_linear, repeat_disable;
uniform sampler2D untouched : filter_linear, repeat_disable;
uniform sampler2D felt_col : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D felt_relief : filter_linear_mipmap_anisotropic, repeat_enable;
uniform float cell = 0.03;
uniform float cells = 88.0;
varying vec3 place;
varying float lies;

float at(vec2 uv) { return textureLod(high, uv, 0.0).r; }

void vertex() {
	lies = at(UV);
	VERTEX.y = lies - 0.004;
	place = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	if (length(UV - 0.5) > 0.497) discard;
	float e = 1.0 / cells;
	vec2 slope = vec2(at(UV + vec2(e, 0.0)) - at(UV - vec2(e, 0.0)), at(UV + vec2(0.0, e)) - at(UV - vec2(0.0, e))) / (2.0 * cell);
	float dug = clamp((textureLod(untouched, UV, 0.0).r - lies) / 0.16, 0.0, 1.0);
	vec3 n = normalize(vec3(-slope.x, 1.0, -slope.y));
	// the pattern lies on it from above and from two sides, or it would be drawn out on the walls
	vec3 w = pow(abs(n), vec3(3.0));
	w /= w.x + w.y + w.z;
	vec3 q = place / 1.1;
	vec4 felt = texture(felt_col, q.xz) * w.y + texture(felt_col, q.zy) * w.x + texture(felt_col, q.xy) * w.z;
	vec4 fine = texture(felt_col, q.xz * 3.1 + 0.3) * w.y + texture(felt_col, q.zy * 3.1) * w.x + texture(felt_col, q.xy * 3.1) * w.z;
	vec2 r = (texture(felt_relief, q.xz).xy - 0.5) * 0.7 + (texture(felt_relief, q.xz * 3.1 + 0.3).xy - 0.5) * 0.6;
	n = normalize(n + vec3(r.x, 0.0, r.y) * mix(1.0, 1.4, dug));
	vec3 a = mix(felt.rgb, vec3(dot(felt.rgb, vec3(0.3, 0.5, 0.2))) * vec3(1.03, 1.0, 0.96), 0.45) * mix(0.88, 1.36, fine.a) * mix(1.06, 0.88, dug);
	float hollow = clamp(1.0 - dug * 0.42 * (1.0 - smoothstep(0.0, 0.9, length(slope)) * 0.5), 0.0, 1.0);
	vec3 up = normalize(mat3(INV_VIEW_MATRIX) * NORMAL);
	NORMAL = normalize(mat3(VIEW_MATRIX) * n);
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.5);
	ALBEDO = a * (1.0 + 0.55 * rim) * hollow;
	ROUGHNESS = 1.0;
	BACKLIGHT = vec3(0.10, 0.085, 0.07);
	IRRADIANCE = vec4(cave_light(place, n) * hollow * mix(0.80, 1.05, felt.a), 1.0);
}
