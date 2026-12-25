shader_type spatial;
render_mode blend_add, unshaded, cull_disabled, depth_draw_never, fog_disabled, skip_vertex_transform;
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
	float t = game_time * (0.92 + 0.23 * fract(id * 0.37)) + id * 7.3;
	float h = 1.0 - UV.y;
	// Increasing lateral motion as gas rises off the logs. Successive
	// eddies travel up the tongue instead of scaling the whole flame.
	float draft = noise(vec2(t * 1.23, id * 2.5));
	float curl = noise(vec2(h * 3.7 - t * 2.9, id + t * 0.47));
	float x = UV.x - 0.5 + h * (0.24 * draft + 0.38 * curl);
	vec2 q = vec2(4.8 * x + 0.55 * curl, h * 2.9 - t * 2.1);
	float wave = noise(q + id);
	float ripple = noise(q * 2.17 + vec2(wave * 1.42, -t * 1.1));
	float n = wave + 0.56 * ripple + 0.21 * noise(q * 5.3 - vec2(0.0, t * 1.85));
	float tall = 0.80 + 0.21 * draft + 0.07 * sin(t * 3.8);
	float y = h / tall;
	float wide = 0.255 * pow(max(1.0 - y, 0.0), 0.71) * smoothstep(-0.06, 0.15, h);
	float d = wide - abs(x) + (0.085 + 0.23 * h) * n;
	float edge = 0.024 + 0.051 * h + min(0.05, fwidth(d));
	float fuel = smoothstep(0.0, 0.062, h) * (1.0 - smoothstep(0.73, 1.14, y));
	float veil = smoothstep(-edge, 0.035, d) * fuel;
	float core = smoothstep(0.025, 0.21, d + ripple * 0.048) * (1.0 - 0.79 * h);
	// A hot narrow inner streak and an ochre veil can overlap without
	// turning the whole stack of log faces white.
	float wisp = smoothstep(0.31, 0.51, n + 0.21 - abs(x) * 1.32 - abs(y - 0.86)) * 0.26;
	vec3 c = mix(vec3(1.0, 0.069, 0.004), vec3(1.0, 0.39, 0.032), smoothstep(0.015, 0.72, core));
	c = mix(c, vec3(1.0, 0.66, 0.21), smoothstep(0.61, 1.0, core));
	c += vec3(0.015, 0.045, 0.26) * (1.0 - smoothstep(0.0, 0.11, h)) * veil;
	float v = veil * (0.33 + 1.04 * core * core) * (0.96 + 0.40 * ripple) + wisp;
	v *= smoothstep(0.0, 0.10, 0.5 - abs(UV.x - 0.5)) * smoothstep(0.0, 0.10, UV.y);
	ALBEDO = c * v * power * 0.66 * smoothstep(0.0, 0.25, strength);
}
