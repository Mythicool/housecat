shader_type spatial;
render_mode blend_add, unshaded, cull_disabled, depth_draw_never, fog_disabled, skip_vertex_transform;
#include "res://shaders/house/web_color.gdshaderinc"
// One tongue of the log fire: an upright card that turns to the eye around +y. Several of them stand between the logs. UV2.x: number of the card.
global uniform float game_time;
uniform float strength = 1.0;          // 0 out .. 1 a good fire
uniform float power = 1.6;
varying flat float id;

void vertex() {
	id = UV2.x;
	vec3 mid = (MODELVIEW_MATRIX * vec4(CUSTOM0.xyz, 1.0)).xyz;
	vec3 up = normalize((MODELVIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz);
	vec3 side = normalize(cross(up, -mid));
	vec2 s = CUSTOM0.w * vec2(0.62, 1.0) * mix(0.25, 1.0, strength);
	VERTEX = mid + side * (UV.x - 0.5) * s.x + up * (1.0 - UV.y) * s.y;
	NORMAL = normalize(-mid);
}

vec2 hash(vec2 p) { return fract(sin(vec2(dot(p, vec2(127.1, 311.7)), dot(p, vec2(269.5, 183.3)))) * 43758.5453) * 2.0 - 1.0; }
float noise(vec2 p) {
	vec2 i = floor(p), f = p - i, u = f * f * (3.0 - 2.0 * f);
	return mix(mix(dot(hash(i), f), dot(hash(i + vec2(1, 0)), f - vec2(1, 0)), u.x), mix(dot(hash(i + vec2(0, 1)), f - vec2(0, 1)), dot(hash(i + vec2(1, 1)), f - vec2(1, 1)), u.x), u.y);
}

void fragment() {
	float t = game_time * (0.95 + 0.17 * fract(id * 0.37)) + id * 7.3;
	vec2 p = vec2(UV.x - 0.5, 1.0 - UV.y);
	// the air pulls the flame up and apart: slow swaying of the whole tongue, faster and finer ragged edges
	p.x += 0.16 * p.y * noise(vec2(id * 3.1, t * 0.9)) + 0.10 * p.y * noise(vec2(p.y * 2.2 - t * 2.4, id));
	vec2 q = vec2(p.x * 3.4, p.y * 1.9 - t * 1.75);
	float n = noise(q + id) + 0.5 * noise(q * 2.1 + vec2(id, -t * 0.9)) + 0.25 * noise(q * 4.3 - vec2(0.0, t * 1.4));
	float alive = 0.72 + 0.28 * noise(vec2(t * 1.3, id * 5.0)) * 2.0;
	float tall = (0.52 + 0.40 * alive);
	float wide = 0.30 * pow(max(1.0 - p.y / tall, 0.0), 0.62) * smoothstep(-0.02, 0.14, p.y + 0.05);
	float d = wide - abs(p.x) + n * (0.055 + 0.26 * p.y);
	float body = smoothstep(0.0, 0.075, d) * smoothstep(0.0, 0.06, p.y) * (1.0 - smoothstep(tall * 0.7, tall * 1.15, p.y));
	float core = smoothstep(0.03, 0.22, d) * (1.0 - 0.80 * p.y);
	// loose flakes of flame above
	float flake = smoothstep(0.30, 0.42, n + 0.22 - abs(p.x) * 1.6 - abs(p.y - 0.72) * 1.1) * 0.35;
	vec3 c = mix(vec3(1.0, 0.12, 0.008), vec3(1.0, 0.33, 0.035), core);
	c = mix(c, vec3(1.0, 0.60, 0.16), smoothstep(0.5, 1.0, core));
	c += vec3(0.02, 0.06, 0.30) * smoothstep(0.10, 0.0, p.y) * body;
	float v = body * (0.42 + 1.1 * core * core) + flake;
	v *= smoothstep(0.0, 0.12, UV.x) * smoothstep(1.0, 0.88, UV.x) * smoothstep(0.0, 0.10, UV.y);
	ALBEDO = c * v * power * 0.72 * smoothstep(0.0, 0.25, strength);
	WEB_OUT
}
