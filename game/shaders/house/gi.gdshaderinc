// BROWSER VERSION. All light of the house, for every material. No material here is lit by the engine: all are `unshaded` and end fragment() with WEB_LIGHT.
// Why: Chrome hands every program to the compiler of Direct3D, one after the other, and the page stands still meanwhile. A lit material of the engine takes seconds and exists several times (with and without
// lamps, sun, shadows), and every lamp with a shadow draws the whole room again. So the light is prepared in a few small pictures (src/house/bounce_web.gd), and a material only looks them up.
//   gi_sum     light that walls, floor and sky throw back: a grid of probes for each room, red green blue side by side, seven heights below each other
//   gi_strips  round pictures of the rooms for mirror images, three steps of blur below each other
//   gi_lamps   direct light of all lamps with soft shadows, in cells of 15 cm: left colour, right the side it comes from
//   gi_far     for every 5 cm the distance to the next solid box, for soft shade below furniture
//   gi_sun     what the sun (or the moon) sees of the house: how far up the first solid thing lies
// Rules: textureLod everywhere, and no loop with a texture in it. The compiler unrolls every loop.
// Use:  #include this, write ALBEDO ROUGHNESS METALLIC SPECULAR NORMAL AO EMISSION and IRRADIANCE, RADIANCE (gi_all) as ever, then WEB_LIGHT as the last line.
global uniform sampler2D gi_sum : filter_linear, repeat_disable;
global uniform sampler2D gi_strips : filter_linear, repeat_disable;
global uniform sampler2D gi_lamps : filter_linear, repeat_disable;
global uniform sampler3D gi_far : filter_linear, repeat_disable;
global uniform sampler2D gi_sun : filter_nearest, repeat_disable;
global uniform float gi_on;             // 0 when a test runs without the house
global uniform vec3 sky_up;             // light from straight above, from the horizon, from the snow on the ground
global uniform vec3 sky_side;
global uniform vec3 sky_down;
global uniform vec3 sun_dir;            // to the sun, at night to the moon
global uniform vec3 sun_color;          // linear colour times strength
global uniform vec4 gi_sun_x;           // directions of the picture gi_sun, xyz. w of x: 1 when the picture is there
global uniform vec4 gi_sun_y;
global uniform vec4 gi_cat;             // middle and radius of the cat and of Robin, they throw a soft round shadow
global uniform vec4 gi_man;
#define GI_WEB
#include "res://shaders/house/web_color.gdshaderinc"
#include "res://shaders/house/gi_core.gdshaderinc"

// The room of a place and the second one that blends into it in a passage: x and y numbers of the rooms, z share of the second, w 0 outside of the house.
vec4 gi_pick(vec3 w_q) {
	vec2 best = vec2(-1.0), id = vec2(0.0);
	for (int i = 0; i < GI_ROOMS; i++) {
		vec4 r = GI_RECT[i];
		vec2 o = max(max(r.xy - w_q.xz, w_q.xz - r.zw), vec2(0.0));
		float w = 1.0 - (o.x + o.y) / GI_WALL;
		bool first = w > best.x, second = w > best.y;
		id = first ? vec2(float(i), id.x) : second ? vec2(id.x, float(i)) : id;
		best = first ? vec2(w, best.x) : second ? vec2(best.x, w) : best;
	}
	best = max(best, vec2(0.0));
	float high = step(-0.25, w_q.y) * step(w_q.y, GI_TOP + 0.3);
	return vec4(id, best.y / max(best.x + best.y, 1e-4), clamp(best.x * 4.0, 0.0, 1.0) * high);
}

vec3 gi_room_light(int i, vec3 w_q, vec3 n) {
	vec4 r = GI_RECT[i];
	vec3 g = GI_GRID[i];
	vec2 t = clamp((w_q.xz - r.xy - GI_EDGE) / (r.zw - r.xy - 2.0 * GI_EDGE), vec2(0.0), vec2(1.0));
	float h = clamp((w_q.y - GI_EDGE) / (GI_TOP - 2.0 * GI_EDGE), 0.0, 1.0) * (GI_CELLS.y - 1.0), h0 = min(floor(h), GI_CELLS.y - 2.0), f = h - h0;
	vec2 lo = vec2(g.x + 0.5 + t.x * (g.y - 1.0), h0 * GI_CELLS.z + 0.5 + t.y * (g.z - 1.0)), hi = lo + vec2(0.0, GI_CELLS.z);
	return vec3(gi_l1(mix(gi_probe(lo, 0.0), gi_probe(hi, 0.0), f), n), gi_l1(mix(gi_probe(lo, 1.0), gi_probe(hi, 1.0), f), n), gi_l1(mix(gi_probe(lo, 2.0), gi_probe(hi, 2.0), f), n));
}

// Light that falls on a surface from walls, floor and sky.
vec3 gi_soft(vec3 p, vec3 n) {
	vec3 w_q = p + n * 0.07;
	vec4 k = gi_pick(w_q);
	vec3 outside = mix(sky_side, n.y > 0.0 ? sky_up : sky_down, abs(n.y)) * 0.8;
	vec3 inside = gi_room_light(int(k.x), w_q, n);
	if (k.z > 0.004) inside = mix(inside, gi_room_light(int(k.y), w_q, n), k.z);
	return mix(outside, inside, k.w);
}

// Direct light of the lamps. The cells are 15 cm wide: 96 x 91 on the floor, 16 heights, four in a row.
const vec3 GI_LAMP_CELLS = vec3(96.0, 91.0, 16.0);
const vec2 GI_LAMP_SIZE = vec2(768.0, 364.0);
vec2 gi_lamp_at(vec3 p, float w_level) { return (vec2(mod(w_level, 4.0) * GI_LAMP_CELLS.x, floor(w_level / 4.0) * GI_LAMP_CELLS.y) + clamp((p.xz - GI_FROM.xz) / 0.15, vec2(0.5), GI_LAMP_CELLS.xy - 0.5)) / GI_LAMP_SIZE; }
vec3 gi_lamp(vec3 p, vec3 n) {
	vec3 w_q = p + n * 0.10;
	float h = clamp((w_q.y - 0.05) / 0.17, 0.0, GI_LAMP_CELLS.z - 1.0), h0 = min(floor(h), GI_LAMP_CELLS.z - 2.0), f = h - h0;
	vec2 lo = gi_lamp_at(w_q, h0), hi = gi_lamp_at(w_q, h0 + 1.0), side = vec2(0.5, 0.0);
	vec3 c = mix(textureLod(gi_lamps, lo, 0.0).rgb, textureLod(gi_lamps, hi, 0.0).rgb, f);
	vec3 d = mix(textureLod(gi_lamps, lo + side, 0.0).xyz, textureLod(gi_lamps, hi + side, 0.0).xyz, f);
	float l = length(d), one = clamp(l / max(dot(c, vec3(0.2126, 0.7152, 0.0722)), 1e-5), 0.0, 1.0);        // 1: all of it comes from one side
	return c * (one * max(dot(d, n) / max(l, 1e-5), 0.0) + (1.0 - one) * 0.30);
}

// The same outside of the house: warm light on the snow before a window, and the lamp of the porch. Behind the last cell it gets weaker with every metre.
vec3 gi_lamp_out(vec3 p, vec3 n) {
	vec2 w_far = max(abs(p.xz - GI_FROM.xz - vec2(7.2, 6.825)) - vec2(7.1, 6.72), vec2(0.0));
	return gi_lamp(p, n) * exp(-0.8 * (w_far.x + w_far.y));
}

// Light that falls on a surface from all sides, without the sun.
vec3 gi_light(vec3 p, vec3 n) { return gi_soft(p, n) + gi_lamp(p, n); }

vec4 gi_irradiance(vec3 p, vec3 n) {
	if (gi_on < 0.5) return vec4(0.0);
	return vec4(gi_light(p, n), 1.0);
}

// The soft shadow of a ball in the light that comes from `to`. wide: how fast it gets softer.
float gi_ball(vec3 p, vec3 w_to, vec4 ball, float w_wide) {
	vec3 o = ball.xyz - p;
	float along = dot(o, w_to), side = sqrt(max(dot(o, o) - along * along, 0.0));
	return along < 0.0 || ball.w <= 0.0 ? 1.0 : mix(1.0 - 0.8 / (1.0 + along * 3.0 * w_wide), 1.0, smoothstep(ball.w * 0.6, ball.w * 1.1 + along * w_wide, side));
}
// Darker below the cat and below Robin, in any light.
float gi_near(vec3 p, vec3 n) {
#ifdef GI_MOVER
	return 1.0;
#else
	return gi_ball(p, n, gi_cat, 1.1) * gi_ball(p, n, gi_man, 1.1);
#endif
}

// Soft shade of big things: under a sofa, behind a door, below a table.
float gi_block(vec3 p, vec3 n, float d) {
	float o = max(d - gi_dist(p + n * d), 0.0) / d;
	return o < 1.0 ? 0.15 * o * o : min(0.15 + (o - 1.0) * 1.5, 1.0);
}
float gi_shade(vec3 p, vec3 n) {
	return clamp(1.0 - 0.36 * gi_block(p, n, 0.09) - 0.46 * gi_block(p, n, 0.21) - 0.42 * gi_block(p, n, 0.45), 0.035, 1.0) * gi_near(p, n);
}

// How much of the sun gets here: 0 .. 1, with an edge two centimetres wide.
float gi_sun_tap(vec2 px, float h) { return step(texelFetch(gi_sun, ivec2(px), 0).r, h); }
float sun_seen(vec3 p, vec3 n) {
	if (gi_sun_x.w < 0.5) return 0.0;
	vec3 w_q = p + n * 0.02;
	vec2 w_at = vec2(dot(w_q, gi_sun_x.xyz), dot(w_q, gi_sun_y.xyz)) / 20.0 + 0.5;
	if (w_at.x < 0.002 || w_at.y < 0.002 || w_at.x > 0.998 || w_at.y > 0.998) return 1.0;
	w_at = w_at * 1024.0 - 0.5;
	vec2 f = fract(w_at), i = floor(w_at);
	float h = dot(w_q, sun_dir) + 0.11;
	float s = mix(mix(gi_sun_tap(i, h), gi_sun_tap(i + vec2(1.0, 0.0), h), f.x), mix(gi_sun_tap(i + vec2(0.0, 1.0), h), gi_sun_tap(i + vec2(1.0, 1.0), h), f.x), f.y);
#ifndef GI_MOVER
	s *= gi_ball(p, sun_dir, gi_cat, 0.03) * gi_ball(p, sun_dir, gi_man, 0.03);
#endif
	return s;
}

// What a surface mirrors. The ray is followed to the wall of the room, so a window appears at its right place in the floor.
vec3 gi_mirror(vec3 p, vec3 w_dir, float ro) {
	float w_level = ro < 0.20 ? max(ro - 0.10, 0.0) * 10.0 : ro < 0.32 ? 1.0 + (ro - 0.20) / 0.12 : min(2.0 + (ro - 0.32) / 0.13, 3.0);
	w_level = clamp(w_level, 1.0, 3.0);
	vec4 k = gi_pick(p);
	int i = int(k.x);
	vec4 r = GI_RECT[i];
	vec3 lo = vec3(r.x, 0.0, r.y), hi = vec3(r.z, GI_TOP, r.w);
	vec3 w_q = clamp(p, lo + 0.004, hi - 0.004);
	vec3 e = max((lo - w_q) / w_dir, (hi - w_q) / w_dir);
	vec3 w_v = w_q + w_dir * min(e.x, min(e.y, e.z)) - vec3((r.x + r.z) * 0.5, GI_VIEW_H, (r.y + r.w) * 0.5);
	float l0 = min(floor(w_level), 2.0);
	return mix(gi_sky(w_dir), mix(gi_view_level(w_v, i, l0), gi_view_level(w_v, i, l0 + 1.0), w_level - l0), k.w);
}

// Light and mirror for one point, ready for IRRADIANCE and RADIANCE. n: normal with relief, flat_n: without.
void gi_all(vec3 p, vec3 n, vec3 w_flat_n, vec3 w_look, float ro, out vec4 irradiance, out vec4 radiance) {
	float shade = gi_shade(p, w_flat_n);
	vec3 m = reflect(w_look, n), all = gi_soft(p, n) * shade + gi_lamp(p, n) * mix(shade, 1.0, 0.35);
	irradiance = vec4(all, 1.0);
	float dull = smoothstep(0.32, 0.46, ro);
	radiance = vec4(mix(gi_mirror(p + w_flat_n * 0.01, m, ro) * mix(1.0, shade, 0.5), all, dull), 1.0);
}

// What the engine would do with a surface. sun: light of the sun that arrives here (already with its shadow).
vec3 web_light(vec3 albedo, float w_metal, float ro, float w_spec, float ao, vec3 n, vec3 w_v, vec3 to_sun, vec3 sun, vec3 irr, vec3 rad) {
	vec3 f0 = mix(vec3(0.08 * w_spec), albedo, w_metal);
	float nv = clamp(abs(dot(n, w_v)), 0.001, 1.0), nl = max(dot(n, to_sun), 0.0);
	vec4 r = ro * vec4(-1.0, -0.0275, -0.572, 0.022) + vec4(1.0, 0.0425, 1.04, -0.04);
	vec2 env = vec2(-1.04, 1.04) * min(r.x * r.x, exp2(-9.28 * nv)) * r.x + vec2(-1.04, 1.04) * r.y + r.zw;
	vec3 h = normalize(w_v + to_sun);
	float a = max(ro * ro, 0.002), nh = clamp(dot(n, h), 0.0, 1.0), lh = clamp(dot(to_sun, h), 0.0, 1.0), e = nh * nh * (a * a - 1.0) + 1.0;
	float lobe = min(a * a / (e * e), 400.0) * 0.5 / max(mix(2.0 * nl * nv, nl + nv, a), 0.001);
	vec3 shine = (f0 + (1.0 - f0) * pow(1.0 - lh, 5.0)) * lobe;
	return albedo * (1.0 - w_metal) * (irr * ao + sun * nl) + rad * ao * max(f0 * env.x + clamp(50.0 * f0.g, w_metal, 1.0) * env.y, vec3(0.0)) + sun * nl * shine * step(0.001, w_spec);
}
#define WEB_PLACE (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz
#define WEB_TURN(d) normalize((INV_VIEW_MATRIX * vec4(d, 0.0)).xyz)
#define WEB_SUN (sun_color * sun_seen(WEB_PLACE, WEB_TURN(NORMAL)))
#define WEB_LIGHT ALBEDO = web_srgb(EMISSION + web_light(ALBEDO, METALLIC, ROUGHNESS, SPECULAR, AO, WEB_TURN(NORMAL), WEB_TURN(VIEW), sun_dir, WEB_SUN, IRRADIANCE.rgb, RADIANCE.rgb));
// for thin things: BACKLIGHT is what comes through from behind
#define WEB_LIGHT_THIN { vec3 web_s_ = WEB_SUN, web_n_ = WEB_TURN(NORMAL); ALBEDO = web_srgb(EMISSION + web_light(ALBEDO, METALLIC, ROUGHNESS, SPECULAR, AO, web_n_, WEB_TURN(VIEW), sun_dir, web_s_, IRRADIANCE.rgb, RADIANCE.rgb) + BACKLIGHT * web_s_ * max(-dot(web_n_, sun_dir), 0.0)); }
// for materials with an answer of their own to the light of the sun:   void sun_on(vec3 L, vec3 C, vec3 N, vec3 V, vec3 A, float R, inout vec3 D, inout vec3 S)      all directions in the space of the camera
#define WEB_LIGHT_OWN { vec3 web_s_ = WEB_SUN, web_d_ = vec3(0.0), web_g_ = vec3(0.0); sun_on(normalize((VIEW_MATRIX * vec4(sun_dir, 0.0)).xyz), web_s_ * PI, NORMAL, VIEW, ALBEDO, ROUGHNESS, web_d_, web_g_); ALBEDO = web_srgb(EMISSION + ALBEDO * (1.0 - METALLIC) * web_d_ + web_g_ + web_light(ALBEDO, METALLIC, ROUGHNESS, SPECULAR, AO, WEB_TURN(NORMAL), WEB_TURN(VIEW), sun_dir, vec3(0.0), IRRADIANCE.rgb, RADIANCE.rgb)); }
