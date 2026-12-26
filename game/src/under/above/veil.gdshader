shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled;
// Dust out of a joint in the sky. VERTEX.x: where along the joint, -1 .. 1. UV: the corner of a puff. COLOR: four random numbers. The way down is the same as Veil.way().
#include "res://shaders/under/cave.gdshaderinc"
global uniform float game_time;
uniform sampler2D depth_map : hint_depth_texture, filter_nearest, repeat_disable;
uniform float born = 0.0;
uniform float big = 1.0;
uniform float pace = 4.2;
uniform float ease_in = 0.55;
const vec3 DUST = vec3(0.47, 0.43, 0.37);
varying vec4 rnd;
varying float alive;
varying float size;
varying float long_;
varying vec3 lit;

float number(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float soft(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(number(i), number(i + vec2(1, 0)), f.x), mix(number(i + vec2(0, 1)), number(i + vec2(1, 1)), f.x), f.y);
}

void vertex() {
	rnd = COLOR;
	float age = game_time - born - rnd.x * rnd.x * 1.5;
	float heavy = mix(0.55, 1.0, rnd.y);          // the fine dust stays behind
	float t = max(age, 0.0);
	float way = pace * heavy * (t - ease_in * (1.0 - exp(-t / ease_in)));
	vec3 p = (MODEL_MATRIX * vec4(VERTEX.x * mix(1.3, 2.6, big), 0.0, 0.0, 1.0)).xyz;
	p.y -= way;
	p += vec3(sin(rnd.w * 30.0 + t * 0.9), 0.0, cos(rnd.z * 30.0 + t * 0.7)) * 0.07 * t;
	size = mix(0.05, mix(0.22, 0.62, rnd.z), 1.0 - exp(-t * 0.75)) * mix(0.6, 1.0, big);
	long_ = mix(3.4, 1.5, smoothstep(0.0, 4.0, t));          // drawn out while it is fast
	p.y = max(p.y, CAVE_FLOOR + size * 0.4);
	float life = mix(5.0, 9.0, rnd.w);
	alive = step(0.0, age) * smoothstep(0.0, 0.15, t) * (1.0 - smoothstep(life * 0.35, life, t)) * mix(0.30, 0.62, big);
	lit = cave_light(p, vec3(0.0, 1.0, 0.0)) * 0.6 + cave_light(p, vec3(0.0, -1.0, 0.0)) * 0.4;
	vec4 eye = VIEW_MATRIX * vec4(p, 1.0);
	alive *= smoothstep(0.25, 0.9, -eye.z);
	vec2 c = (UV - 0.5) * 2.0 * size;
	vec3 up = (VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz;
	vec2 along = normalize(up.xy + vec2(0.0, 1e-4)) * mix(1.0, long_, length(up.xy));
	eye.xy += vec2(normalize(along).y, -normalize(along).x) * c.x + along * c.y;
	VERTEX = (inverse(MODELVIEW_MATRIX) * eye).xyz;
	if (alive <= 0.0) VERTEX = vec3(0.0 / 0.0);
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float n = soft(p * vec2(2.6, 1.4) + rnd.xy * 40.0) * 0.55 + soft(p * vec2(6.5, 3.0) + rnd.yz * 60.0) * 0.45;
	float d = smoothstep(1.0, 0.0, length(p) + (n - 0.5) * 0.75);
	float z = texture(depth_map, SCREEN_UV).r;
	vec4 behind = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, z, 1.0);
	float gap = VERTEX.z - behind.z / behind.w;
	ALBEDO = DUST * (0.75 + 0.55 * n) * lit;
	ALPHA = d * d * alive * smoothstep(0.0, size * 0.7, gap);
}
