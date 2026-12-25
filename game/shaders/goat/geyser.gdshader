shader_type spatial;
// A column of water that shoots up and spreads below the ceiling. UV.y 0 at the bottom .. 1 at the top. UV2.x: 0 the clear outside, 1 the white inside.
render_mode blend_mix, depth_draw_never, cull_disabled, specular_schlick_ggx;
#include "res://shaders/house/gi.gdshaderinc"
global uniform float game_time;
uniform float tall = 1.8;      // metres from the water to the ceiling
uniform float up = 1.0;        // how far it has come, 0 .. 1
uniform float force = 1.0;     // 0 .. 1, it gets thin at the end
varying float v;
varying float inside;
varying vec3 p0;

float rnd(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }
float noise(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(rnd(i), rnd(i + vec2(1.0, 0.0)), f.x), mix(rnd(i + vec2(0.0, 1.0)), rnd(i + vec2(1.0, 1.0)), f.x), f.y);
}
// noise that closes round the column
float round_noise(float a, float y, float many) {
	float k = a * many;
	float m = fract(a);
	return mix(noise(vec2(k, y)), noise(vec2(k - many, y)), smoothstep(0.8, 1.0, m));
}

void vertex() {
	v = UV.y;
	inside = UV2.x;
	float y = v * tall * up;
	float a = UV.x;
	float r = mix(0.075, 0.115, smoothstep(0.0, 0.35, v)) * mix(1.0, 0.62, inside);
	float top = smoothstep(0.80, 1.0, v) * smoothstep(0.85, 1.0, up);
	r += top * top * mix(0.34, 0.22, inside);
	r += 0.05 * smoothstep(0.92, 1.0, v) * (1.0 - smoothstep(0.85, 1.0, up));                       // a round head while it still rises
	r *= mix(0.35, 1.0, force) * (1.0 + 0.55 * (round_noise(a, y * 5.0 - game_time * 21.0, 6.0) - 0.5) + 0.3 * (round_noise(a, y * 14.0 - game_time * 43.0, 11.0) - 0.5));
	vec2 d = vec2(cos(a * TAU), sin(a * TAU));
	VERTEX = vec3(d.x * r, y - top * 0.05 * (1.0 - inside) - 0.16 * top * top * force * smoothstep(0.22, 0.45, r), d.y * r);
	VERTEX.x += 0.02 * v * sin(game_time * 11.0 + y * 5.0);
	VERTEX.z += 0.02 * v * sin(game_time * 9.0 + y * 6.0 + 1.0);
	NORMAL = normalize(vec3(d.x, 0.15, d.y));
	p0 = vec3(a, y, r);
}

void fragment() {
	float up_ = p0.y;
	float s1 = round_noise(p0.x, up_ * 4.0 - game_time * 17.0, 9.0);
	float s2 = round_noise(p0.x, up_ * 11.0 - game_time * 39.0, 23.0);
	float strands = s1 * 0.6 + s2 * 0.4;
	vec3 n = normalize(NORMAL * (FRONT_FACING ? 1.0 : -1.0) + (VIEW_MATRIX * vec4(vec3(s2 - 0.5, s1 - 0.5, 0.5 - s2) * 1.5, 0.0)).xyz);
	NORMAL = n;
	float white = mix(smoothstep(0.52, 0.80, strands), smoothstep(0.25, 0.60, strands), inside);
	float hole = mix(smoothstep(0.20, 0.42, strands), 1.0, inside * 0.6);
	ALBEDO = mix(vec3(0.62, 0.74, 0.77), vec3(0.95, 0.97, 0.98), white);
	ALPHA = clamp((0.20 + 0.62 * white) * hole * smoothstep(0.0, 0.25, force) * mix(1.0, 0.75, smoothstep(0.85, 1.0, v)), 0.0, 0.92);
	ROUGHNESS = mix(0.06, 0.5, white);
	SPECULAR = 0.5;
	if (gi_on > 0.5) {
		vec3 wp = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
		vec3 wn = normalize((INV_VIEW_MATRIX * vec4(n, 0.0)).xyz);
		IRRADIANCE = vec4(gi_light(wp, wn), 1.0);
		RADIANCE = vec4(gi_mirror(wp, reflect(normalize((INV_VIEW_MATRIX * vec4(VERTEX, 0.0)).xyz), wn), 0.1) * 1.2, 1.0);
	}
}
