shader_type spatial;
// The bathroom swims: one thin sheet of clean water over the whole floor. It bends what lies below it, carries rings, and throws bright lines onto the tiles.
// The mesh lies in the world, its height comes from here. At its edge it is as thin as nothing.
render_mode unshaded, blend_mix, depth_draw_never;
#include "res://shaders/house/gi.gdshaderinc"
global uniform float game_time;
uniform sampler2D screen_tex : hint_screen_texture, repeat_disable, filter_linear_mipmap;
uniform sampler2D depth_tex : hint_depth_texture, filter_nearest;
uniform vec4 room = vec4(0.4, -5.0, 2.9, -2.4);     // x0, z0, x1, z1
uniform vec2 door = vec2(1.3, 2.15);                // from, to
uniform vec2 from_at = vec2(2.44, -3.59);           // where it comes from
uniform float deep = 0.018;                         // metres
uniform float level = 0.0;                          // 0 .. 1
uniform float far = 0.0;                            // metres that it has run
uniform float rough = 0.0;                          // 0 .. 1: the column still stands in it
uniform vec4 ring[8];                               // x, z, seconds since then, how strong
varying vec3 wpos;

float rnd(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }
float noise(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(rnd(i), rnd(i + vec2(1.0, 0.0)), f.x), mix(rnd(i + vec2(0.0, 1.0)), rnd(i + vec2(1.0, 1.0)), f.x), f.y);
}

// metres to the edge of the water, + = inside
float inside(vec2 p) {
	vec2 d = max(room.xy - p, p - room.zw);
	float hall = max(max(door.x - p.x, p.x - door.y) - 0.10 * smoothstep(0.0, 0.3, p.y - room.w), 0.0) + smoothstep(0.0, 1.0, p.y - room.w) * 0.0;
	float in_room = -max(d.x, d.y);
	float out_door = p.y > room.w - 0.05 ? min(-hall + 0.07, 0.42 - (p.y - room.w)) : -1.0;
	float run = far - distance(p, from_at);
	float edge = (noise(p * 5.0) - 0.5) * 0.24 + (noise(p * 17.0) - 0.5) * 0.06;
	return min(max(in_room + 0.02, out_door + edge * 0.6), run + edge) - (1.0 - level) * (0.25 + noise(p * 2.3) * 0.9);
}

float high(vec2 p) {
	float t = game_time;
	float h = 0.0009 * (sin(dot(p, vec2(9.0, 4.0)) + t * 1.9) + sin(dot(p, vec2(-5.0, 11.0)) - t * 2.3) + 0.6 * sin(dot(p, vec2(17.0, -13.0)) + t * 3.1));
	h += rough * 0.0022 * (noise(p * 14.0 + vec2(t * 2.0, -t)) + noise(p * 23.0 - vec2(t, t * 2.6)) - 1.0);
	for (int i = 0; i < 8; i++) {
		if (ring[i].w <= 0.0) continue;
		float d = distance(p, ring[i].xy);
		float r = ring[i].z * 0.62;
		h += ring[i].w * 0.0021 * sin((d - r) * 80.0) * exp(-pow((d - r) * 15.0, 2.0)) * exp(-ring[i].z * 1.7);
	}
	return h;
}

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float lift = deep * level * smoothstep(0.0, 0.10, inside(wpos.xz)) + 0.0022;
	VERTEX.y += lift;
	wpos.y += lift;
}

void fragment() {
	float to_edge = inside(wpos.xz);
	if (to_edge < 0.0) discard;
	const float e = 0.004;
	float h = high(wpos.xz);
	float hx = high(wpos.xz + vec2(e, 0.0)), hz = high(wpos.xz + vec2(0.0, e));
	float lx = high(wpos.xz - vec2(e, 0.0)), lz = high(wpos.xz - vec2(0.0, e));
	float round_edge = smoothstep(0.035, 0.0, to_edge) * 0.35;
	vec2 g = vec2(hx - lx, hz - lz) / (2.0 * e);
	vec3 n = normalize(vec3(-g.x, 1.0, -g.y));
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
	vec2 bend = (VIEW_MATRIX * vec4(n.x, 0.0, n.z, 0.0)).xy * vec2(1.0, -1.0) * 0.10 / max(-VERTEX.z, 0.35) * smoothstep(0.0, 0.06, to_edge);
	vec2 at = SCREEN_UV + bend;
	// not the leg of the cat that stands in front of the water
	float z = textureLod(depth_tex, at, 0.0).r;
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	z = z * 2.0 - 1.0;
#endif
	vec4 v = INV_PROJECTION_MATRIX * vec4(at * 2.0 - 1.0, z, 1.0);
	if (v.z / v.w > VERTEX.z + 0.01) at = SCREEN_UV;
	vec3 below = web_lin3(textureLod(screen_tex, at, 0.0).rgb);
	float curve = (hx + lx + hz + lz - 4.0 * h) / (e * e);
	float light = clamp(1.0 - curve * 0.085, 0.72, 1.7);
	float f = 0.02 + 0.98 * pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 5.0);
	EMISSION = below * vec3(0.74, 0.86, 0.88) * light * (1.0 - f) * (1.0 - round_edge);
	ALBEDO = vec3(0.0);
	ROUGHNESS = 0.03;
	SPECULAR = 0.5;
	ALPHA = smoothstep(0.0, 0.006, to_edge);
	if (gi_on > 0.5) {
		vec3 dir = normalize((INV_VIEW_MATRIX * vec4(VERTEX, 0.0)).xyz);
		IRRADIANCE = vec4(0.0, 0.0, 0.0, 1.0);
		RADIANCE = vec4(gi_mirror(wpos, reflect(dir, n), 0.03), 1.0);
	}
	WEB_LIGHT
}
