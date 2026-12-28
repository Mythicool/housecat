shader_type spatial;
// The dust that stands in the sun: one sheet of light for each crack, worked out for every point of the picture. The eye looks along a line, and the shader knows exactly where that line enters the sheet and where it leaves it.
// In the grid of the fog the same sheets were wide and pale, and the grid cost more than all walls together.
// Everything is counted along the way of the sun: u along the crack, v across it, s metres below the boards. There a sheet is a plain box, and wood, splinters and whatever stands in the light throw their shade straight down in s.
render_mode unshaded, blend_premul_alpha, cull_front, depth_test_disabled, depth_draw_never, shadows_disabled, fog_disabled;
#include "res://shaders/under/cave.gdshaderinc"
global uniform float game_time;
global uniform vec3 sun_color;
uniform sampler2D depth_map : hint_depth_texture, repeat_disable, filter_nearest;
uniform sampler3D veil : repeat_enable, filter_linear;          // clouds that repeat
uniform sampler2D ends : repeat_disable, filter_linear;         // how deep the light falls until something stops it: four rows for each crack, see air_beams.gd
uniform int number = 0;
uniform float thick = 0.030;                                    // how much of the light one metre of dust throws aside
uniform float bright = 1.45;
const float HALF = 0.74;                                        // half of the sheet, with its soft rim
const float DEEP = 23.5;

// What a soft edge at 0 has let through from far below up to x. r: half the width of the edge
float run(float x, float r) {
	float y = clamp((x + r) / (2.0 * r), 0.0, 1.0);
	return 2.0 * r * y * y * y * (1.0 - 0.5 * y) + max(x - r, 0.0);
}

// The same for the beams of wood, one every 6 m from 21 on. half_: half the width of the shade
float past_beams(float u, float half_, float r) {
	float m = (u - 21.0) / 6.0, k = floor(m + 0.5), x = (m - k) * 6.0;
	return k * 2.0 * run(3.0 - half_, r) + sign(x) * run(abs(x) - half_, r);
}

// How deep the picture is here. On this card (driver of October 2026, edges smoothed twice) the copy of the depth has holes: four of eight rows are empty wherever one flat thing fills a block of 8 x 8 points.
// Nothing in the hall is endlessly far away, so an empty point is always such a hole, and the rows above and below know better.
float depth_at(ivec2 at) {
	float z = texelFetch(depth_map, at, 0).r;
	if (z > 0.00004) return z;
	float over = texelFetch(depth_map, at - ivec2(0, 4), 0).r, under = texelFetch(depth_map, at + ivec2(0, 4), 0).r;
	return min(over, under) > 0.00004 ? 0.5 * (over + under) : max(over, under);
}

void fragment() {
	vec3 way = normalize(mat3(INV_VIEW_MATRIX) * VERTEX), eye = CAMERA_POSITION_WORLD;
	vec4 behind = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, depth_at(ivec2(FRAGCOORD.xy)), 1.0);
	float far = length(behind.xyz / behind.w);
	vec4 c = CAVE_CRACK[number];
	vec3 from = vec3(eye.xz - CAVE_FALL.xz * (CAVE_SKY - eye.y) - vec2(0.0, c.z + 0.0825), CAVE_SKY - eye.y);
	vec3 go = vec3(way.xz + CAVE_FALL.xz * way.y, -way.y);
	go = mix(go, vec3(1e-5), step(abs(go), vec3(1e-5)));
	vec3 a = (vec3(c.x - 0.25, -HALF, 0.0) - from) / go, b = (vec3(c.y + 0.25, HALF, DEEP) - from) / go;
	vec3 in_ = min(a, b), out_ = max(a, b);
	float t = max(max(in_.x, in_.y), max(in_.z, 0.02)), end = min(min(out_.x, out_.y), min(out_.z, far));
	if (end <= t) discard;
	int steps = int(clamp(ceil((end - t) / 0.9), 1.0, 8.0));
	float part = (end - t) / float(steps), lit = 0.0, now = game_time;
	float fine = 1.0 / (1.0 + pow(go.x * part / 0.13, 2.0)), broad = 1.0 / (1.0 + pow(go.x * part / 0.45, 2.0));          // one step that crosses several streaks sees their mean
	for (int i = 0; i < steps; i++) {
		vec3 p0 = from + go * t, p1 = p0 + go * part, m = 0.5 * (p0 + p1);
		float s = max(m.z, 0.0), r = s * 0.0068 + 0.014, lean = clamp(s, 0.0, 2.6) * 0.175;
		// across the sheet: chewed edges, soft rim
		float wide = c.w * 0.72 * smoothstep(-0.25, 0.9, min(m.x - c.x, c.y - m.x)) * (0.92 + 0.10 * sin(m.x * 2.3 + c.z) + 0.07 * sin(m.x * 7.1)) - 0.0825;
		float dv = p1.y - p0.y;
		float across = abs(dv) > 0.004 ? (run(p1.y + wide, r) - run(p1.y - wide, r) - run(p0.y + wide, r) + run(p0.y - wide, r)) / dv
				: smoothstep(-r, r, m.y + wide) - smoothstep(-r, r, m.y - wide);
		// along it: the shade of the beams
		float half_ = 0.55 + lean, du_ = p1.x - p0.x;
		float along = abs(du_) > 0.004 ? (past_beams(p1.x - lean, half_, r) - past_beams(p0.x - lean, half_, r)) / du_
				: smoothstep(-r, r, abs(fract((m.x - lean - 21.0) / 6.0 + 0.5) - 0.5) * 6.0 - half_);
		float share = across * along * step(0.0, wide);
		if (share > 0.002) {
			float stop = texture(ends, vec2((m.x - c.x + 0.3) / (c.y - c.x + 0.6), (float(number) * 4.0 + clamp((m.y / HALF * 0.5 + 0.5) * 4.0, 0.5, 3.5)) / 16.0)).r;
			share *= smoothstep(stop + 0.25, stop - 0.15, s);
			// the dust hangs in long veils and drifts
			vec3 q = vec3(m.x, m.y + c.z, s);
			float slow = texture(veil, vec3(q.x * 0.55 + now * 0.021, q.y * 1.1, q.z * 0.16 - now * 0.017) * 0.21).r;
			float quick = texture(veil, vec3(q.x * 1.9 - now * 0.043, q.y * 2.3 + now * 0.02, q.z * 0.42 + now * 0.03) * 0.21).r;
			float dust = mix(0.22, 1.35, smoothstep(0.18, 0.95, slow * 0.68 + quick * 0.42));
			// splinters and lint in the crack draw streaks. The sun is no point, so the finest are gone after some metres
			dust *= 1.0 + 0.34 * fine * exp(-s * 0.16) * sin(m.x * 19.0 + 2.0 * sin(m.x * 5.3)) + 0.30 * broad * exp(-s * 0.05) * sin(m.x * 6.1 + 1.7 * sin(m.x * 1.9 + c.z));
			dust *= smoothstep(0.4, 6.5, CAVE_SKY - CAVE_FLOOR - s) * mix(1.0, 0.72, smoothstep(12.0, 23.0, CAVE_SKY - s));
			lit += share * dust * part * smoothstep(0.2, 2.4, t + 0.5 * part);          // right before the eye there is no veil
		}
		t += part;
	}
	float to_sun = dot(way, normalize(-CAVE_FALL));
	float phase = 0.0796 * mix(1.0, (1.0 - 0.2025) / pow(1.2025 - 0.9 * to_sun, 1.5), 0.42);          // dust throws most of the light on in its own way, so a sheet is brightest when one looks up into it
	float mist = 1.0 - exp(-thick * lit);
	ALBEDO = sun_color * vec3(1.0, 0.93, 0.81) * min(under_cracks[number], 1.0) * phase * bright * mist;
	ALPHA = mist * 0.3;          // the wall behind stays a wall
}
