// The bounce light of the house, for every material. The light module (src/house/bounce.gd) keeps two things up to date on the graphics card:
//  - gi_r gi_g gi_b: a grid of light probes per room. Each probe knows from which side how much light comes (mean value + direction per colour).
//  - gi_far: for every 5 cm the distance to the next solid box of the house, gi_paint: the colour of that box.
//  - gi_view: a round picture of every room for mirror images.
// Use in fragment():   IRRADIANCE = gi_irradiance(world_position, world_normal);
// Rooms have their own grids, so light never leaks through a wall. The numbers here must fit Plan (tests/t_house.gd compares them).

global uniform sampler3D gi_r : filter_linear, repeat_disable;
global uniform sampler3D gi_g : filter_linear, repeat_disable;
global uniform sampler3D gi_b : filter_linear, repeat_disable;
global uniform sampler3D gi_far : filter_linear, repeat_disable;
global uniform sampler3D gi_paint : filter_nearest, repeat_disable;
global uniform sampler2DArray gi_view : filter_linear_mipmap, repeat_disable;
global uniform float gi_on;             // 0 when a test runs without the house: then the normal light of the environment stays
global uniform vec3 sky_up;             // light from straight above, from the horizon, from the snow on the ground
global uniform vec3 sky_side;
global uniform vec3 sky_down;

#include "res://shaders/house/gi_core.gdshaderinc"

// All the light samples of a fragment are at most 7 cm from its surface.
// Include every room whose blend strip can reach any of them. Extra candidates
// at corners are harmless: use the exact per-sample weights below, in plan order.
int gi_candidates(vec2 p) {
	int gi_bits = 0;
	const float gi_reach = GI_WALL + 0.071;
	for (int i = 0; i < GI_ROOMS; i++) {
		vec4 r = GI_RECT[i];
		vec2 gi_gap = max(r.xy - p, p - r.zw);
		gi_bits |= max(gi_gap.x, gi_gap.y) < gi_reach ? (1 << i) : 0;
	}
	return gi_bits;
}

// Light that falls on a surface from all sides (without the sun and the lamps themselves).
vec3 gi_light_in(vec3 p, vec3 n, int gi_bits) {
	vec4 s = gi_room_light(p + n * 0.07, n, gi_bits);
	vec3 outside = mix(sky_side, n.y > 0.0 ? sky_up : sky_down, abs(n.y)) * 0.8;
	return mix(outside, s.rgb, s.a);
}

vec3 gi_light(vec3 p, vec3 n) {
	return gi_light_in(p, n, gi_candidates(p.xz));
}

vec4 gi_irradiance(vec3 p, vec3 n) {
	if (gi_on < 0.5) return vec4(0.0);
	return vec4(gi_light(p, n), 1.0);
}

// Soft shade of big things: under a sofa, behind a door, below a table. The probes are too far apart to see that, the screen shade is too short.
// A plain corner between two walls stays almost bright, because the walls light each other. Only places with something in front of them get dark.
float gi_block(vec3 p, vec3 n, float d) {
	float o = max(d - gi_dist(p + n * d), 0.0) / d;
	return o < 1.0 ? 0.15 * o * o : min(0.15 + (o - 1.0) * 1.5, 1.0);
}
float gi_shade(vec3 p, vec3 n) {
	return clamp(1.0 - 0.36 * gi_block(p, n, 0.09) - 0.46 * gi_block(p, n, 0.21) - 0.42 * gi_block(p, n, 0.45), 0.035, 1.0);
}

// What a surface mirrors. Every room has a round picture of itself, taken at its middle by the bounce light, sharp and in five steps of blur.
// The ray is followed to the wall of the room, so a window appears at its right place in the floor.
vec3 gi_mirror_in(vec3 p, vec3 dir, float ro, int gi_bits) {
	if (p.y <= -0.1 || p.y >= GI_TOP + 0.1) return gi_sky(dir);
	float level = ro < 0.20 ? max(ro - 0.10, 0.0) * 10.0 : ro < 0.32 ? 1.0 + (ro - 0.20) / 0.12 : ro < 0.45 ? 2.0 + (ro - 0.32) / 0.13 : min(3.0 + (ro - 0.45) / 0.16, 5.0);
	vec3 sum = vec3(0.0);
	float all = 0.0;
	while (gi_bits != 0) {
		int i = findLSB(gi_bits);
		gi_bits &= gi_bits - 1;
		vec4 r = GI_RECT[i];
		vec2 o = max(max(r.xy - p.xz, p.xz - r.zw), vec2(0.0));
		float w = 1.0 - (o.x + o.y) / GI_WALL;
		if (w <= 0.0) continue;
		vec3 lo = vec3(r.x, 0.0, r.y), hi = vec3(r.z, GI_TOP, r.w);
		vec3 q = clamp(p, lo + 0.004, hi - 0.004);
		vec3 e = max((lo - q) / dir, (hi - q) / dir);
		vec3 v = q + dir * min(e.x, min(e.y, e.z)) - vec3((r.x + r.z) * 0.5, GI_VIEW_H, (r.y + r.w) * 0.5);
		float l0 = floor(level);
		vec3 c = gi_view_level(v, i, l0);
		if (level > l0) c = mix(c, gi_view_level(v, i, l0 + 1.0), level - l0);
		sum += w * c;
		all += w;
	}
	return all > 0.0 ? sum / all : gi_sky(dir);
}

vec3 gi_mirror(vec3 p, vec3 dir, float ro) {
	return gi_mirror_in(p, dir, ro, gi_candidates(p.xz));
}

// Light and mirror for one point, ready for IRRADIANCE and RADIANCE. n: normal with relief, flat_n: without.
void gi_all(vec3 p, vec3 n, vec3 flat_n, vec3 look, float ro, out vec4 irradiance, out vec4 radiance) {
	int gi_bits = gi_candidates(p.xz);
	float shade = gi_shade(p, flat_n);
	vec3 m = reflect(look, n);
	irradiance = vec4(gi_light_in(p, n, gi_bits) * shade, 1.0);
	float dull = smoothstep(0.42, 0.62, ro);
	vec3 r = vec3(0.0);
	if (dull < 1.0) r = gi_mirror_in(p + flat_n * 0.01, m, ro, gi_bits) * mix(1.0, shade, 0.5);
	if (dull > 0.0) r = mix(r, gi_light_in(p, m, gi_bits) * shade, dull);
	radiance = vec4(r, 1.0);
}
