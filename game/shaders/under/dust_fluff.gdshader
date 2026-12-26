shader_type spatial;
render_mode diffuse_burley, specular_disabled, cull_disabled;
// The fluff on a drift: the same height as dust_drift.gdshader, drawn in layers. In each layer only the flock stays that is that high, so the edge of the heap is soft and one sees into it.
#include "res://shaders/under/cave.gdshaderinc"
uniform sampler2D high : filter_linear, repeat_disable;
uniform sampler2D untouched : filter_linear, repeat_disable;
uniform sampler2D felt_col : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float cell = 0.03;
uniform float cells = 88.0;
uniform float wide = 1.4;
uniform float tall = 0.040;                 // metres of the highest flock
const float LAYERS = 9.0;
varying vec3 place;
varying vec3 up;
varying float layer;
varying float dug;

float at(vec2 uv) { return textureLod(high, uv, 0.0).r; }
float number(vec2 c) { return fract(sin(dot(c, vec2(127.1, 311.7))) * 43758.5453); }
float soft(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(number(i), number(i + vec2(1, 0)), f.x), mix(number(i + vec2(0, 1)), number(i + vec2(1, 1)), f.x), f.y);
}

void vertex() {
	layer = (float(INSTANCE_ID) + 1.0) / LAYERS;
	float e = 1.0 / cells, h = at(UV);
	vec2 slope = vec2(at(UV + vec2(e, 0.0)) - at(UV - vec2(e, 0.0)), at(UV + vec2(0.0, e)) - at(UV - vec2(0.0, e))) / (2.0 * cell);
	up = normalize(vec3(-slope.x, 1.0, -slope.y));
	dug = clamp((textureLod(untouched, UV, 0.0).r - h) / 0.05, 0.0, 1.0);
	float edge = 1.0 - smoothstep(0.80, 1.0, length(UV - 0.5) * 2.0);
	float rise = tall * layer * mix(0.35, 1.0, edge) * (1.0 - 0.62 * dug);          // where somebody went it is pressed flat
	VERTEX.y = h - 0.004;
	VERTEX += up * rise * vec3(1.0 / wide, 1.0, 1.0 / wide);
	place = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	NORMAL = up;
}

void fragment() {
	float r = length(UV - 0.5) * 2.0;
	vec2 q = place.xz + vec2(0.35, 0.21) * place.y;
	// long hairs lean and wander: every layer is pushed a little further than the one below it
	vec2 lean = (vec2(soft(q * 9.0), soft(q * 9.0 + 31.0)) - 0.5) * 0.045 * layer;
	vec4 felt = texture(felt_col, (q + lean) / 1.1);
	vec4 fine = texture(felt_col, (q + lean * 1.6) / 0.31 + 0.3);
	float clump = soft((q + lean) * 7.0) * 0.45 + soft((q + lean) * 19.0) * 0.30 + soft((q + lean) * 70.0) * 0.25;          // wide and flat like something that was blown together, not tufts
	float stands = fine.a * 0.40 + clump * 0.55 + felt.a * 0.25 - 0.10;
	stands *= 1.0 - 0.75 * smoothstep(0.86, 1.0, r);
	if (r > 0.995 || stands < layer * 0.86 + 0.02) discard;
	vec3 a = mix(felt.rgb, vec3(dot(felt.rgb, vec3(0.3, 0.5, 0.2))) * vec3(1.03, 1.0, 0.96), 0.45) * mix(0.95, 1.45, fine.a);          // as gray as the floor around it, and lighter, because light goes through it
	float open_ = mix(0.80, 1.10, layer);          // deep between the flock it is dark
	vec3 n = normalize(up + vec3(fine.a - 0.5, 0.0, felt.a - 0.5) * 0.45);
	NORMAL = normalize(mat3(VIEW_MATRIX) * n);
	float rim = pow(1.0 - clamp(dot(normalize(mat3(VIEW_MATRIX) * up), VIEW), 0.0, 1.0), 2.0);
	ALBEDO = a * (1.05 + 0.6 * rim * layer) * mix(1.0, 0.86, dug);
	ROUGHNESS = 1.0;
	BACKLIGHT = vec3(0.24, 0.20, 0.16) * layer;
	IRRADIANCE = vec4(cave_light(place, n) * open_, 1.0);
}
