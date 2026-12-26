shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled;
// Dust in the air: soft balls that fly out, stop, grow, hang there and sink. VERTEX: across (x, y) and how far along (z) a ball goes, UV: its corner, COLOR: four random numbers. -Z is the way of the blast.
#include "res://shaders/under/cave.gdshaderinc"
global uniform float game_time;
uniform sampler2D depth_map : hint_depth_texture, filter_nearest, repeat_disable;
uniform float born = 0.0;
uniform float far = 4.0;                 // metres
uniform float spread = 0.6;              // metres to the side for each metre ahead
uniform float big = 1.0;
uniform float thick = 0.5;
uniform float ball = 0.0;                // 1 = to all sides instead of ahead
uniform float floor_y = 0.5;
const vec3 DUST = vec3(0.44, 0.405, 0.36);
varying vec4 rnd;
varying float alive;
varying float round_;
varying vec3 lit;

float number(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float soft(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(number(i), number(i + vec2(1, 0)), f.x), mix(number(i + vec2(0, 1)), number(i + vec2(1, 1)), f.x), f.y);
}

void vertex() {
	rnd = COLOR;
	float age = game_time - born;
	float life = mix(1.5, 4.3, rnd.x) * mix(0.55, 1.0, big);
	float gone = 1.0 - exp(-age * mix(5.5, 3.2, big));
	float along = VERTEX.z * far * gone;
	vec3 out_ = vec3(VERTEX.xy * spread, -1.0);
	if (ball > 0.5) out_ = normalize(vec3(normalize(VERTEX.xy + 1e-4) * mix(0.35, 1.0, rnd.y), 0.3 - rnd.z * 1.1));
	vec3 p = (MODEL_MATRIX * vec4(out_ * along, 1.0)).xyz;
	float size = mix(0.03, mix(0.30, 0.85, rnd.y) * big * mix(0.55, 1.0, VERTEX.z), 1.0 - exp(-age * 3.4));
	p.y += (0.26 * age - 0.06 * age * age * rnd.z) * big;
	p += 0.10 * big * age * vec3(sin(rnd.w * 40.0 + age), 0.0, cos(rnd.z * 40.0 + age * 0.8));
	p.y = max(p.y, floor_y + size * 0.35);
	alive = smoothstep(0.0, 0.04, age) * (1.0 - smoothstep(life * 0.18, life, age));
	round_ = size;
	lit = cave_light(p, vec3(0.0, 1.0, 0.0)) * 0.62 + cave_light(p, vec3(0.0, -1.0, 0.0)) * 0.38;
	float turn = rnd.w * 6.28 + age * (rnd.z - 0.5) * 0.8;
	vec2 c = (UV - 0.5) * 2.0;
	c = vec2(c.x * cos(turn) - c.y * sin(turn), c.x * sin(turn) + c.y * cos(turn)) * size;
	vec4 eye = VIEW_MATRIX * vec4(p, 1.0);
	alive *= smoothstep(0.12, 0.55, -eye.z);          // no gray wall before the lens
	eye.xy += c;
	VERTEX = (inverse(MODELVIEW_MATRIX) * eye).xyz;
	if (alive <= 0.0) VERTEX = vec3(0.0 / 0.0);
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float n = soft(p * 1.9 + rnd.xy * 40.0) * 0.55 + soft(p * 4.7 + rnd.yz * 60.0) * 0.30 + soft(p * 11.0 + rnd.zw * 50.0) * 0.15;
	float d = smoothstep(1.0, 0.0, length(p) + (n - 0.5) * 0.70);
	d *= d;
	float z = texture(depth_map, SCREEN_UV).r;
	vec4 behind = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, z, 1.0);
	float gap = VERTEX.z - behind.z / behind.w;
	ALBEDO = DUST * (0.72 + 0.62 * n + 0.16 * (rnd.y - 0.5)) * lit;
	ALPHA = d * alive * thick * smoothstep(0.0, round_ * 0.7, gap);
}
