shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled;
// Specks and flakes of dust in the column: short streaks that turn and rise, and a skirt that is drawn in along the floor. VERTEX: angle, radius, height 0..1. COLOR: four random numbers. UV: the corner.
#include "res://shaders/under/cave.gdshaderinc"
#include "res://shaders/under/storm_way.gdshaderinc"
uniform float now = 0.0;
uniform float rise = 0.0;                // seconds that the wind has blown upwards. It runs backwards while the sock is stuck
uniform float thick = 0.0;               // 0 .. 1
uniform float shine = 0.0;               // the golden breath: every mote glints
varying vec4 rnd;
varying float alive;
varying vec3 lit;
varying float soft_;

vec3 where(float t, float a, float rr, float hh, float up) {
	float h = fract(hh + up);
	float y = 0.55 + 23.0 * pow(h, 1.35);
	float wide = mix(5.6, 2.2, smoothstep(0.0, 0.9, h)) + 4.0 * exp(-(y - 0.5) * 1.6);
	vec2 c = way_lean(t, y);
	float w = a + t * mix(2.6, 1.2, rr);
	return vec3(c.x + cos(w) * wide * rr, y, c.y + sin(w) * wide * rr);
}

void vertex() {
	rnd = COLOR;
	float quick = mix(0.16, 0.34, rnd.x);
	float t = min(now, WAY_LONG);
	vec3 p = where(t, VERTEX.x, VERTEX.y, VERTEX.z, rise * quick), q = where(t - 0.035, VERTEX.x, VERTEX.y, VERTEX.z, (rise - 0.035) * quick);
	if (distance(p, q) > 1.5) q = p - vec3(0.0, 0.1, 0.0);
	vec4 e = VIEW_MATRIX * vec4(p, 1.0), e2 = VIEW_MATRIX * vec4(q, 1.0);
	bool flake = rnd.w > 0.90;
	float size = flake ? mix(0.16, 0.50, rnd.y) : mix(0.006, 0.020, rnd.y * rnd.y);
	float px = -e.z * 2.0 / (abs(PROJECTION_MATRIX[1][1]) * VIEWPORT_SIZE.y), want = max(size, px * 1.2);
	soft_ = flake ? 1.0 : 0.0;
	float h = (p.y - 0.5) / 23.5;
	alive = thick * smoothstep(0.25, 1.1, -e.z) * smoothstep(0.0, 0.03, h) * (flake ? 0.17 : min(size / want, 1.0) * 0.85);
	lit = (cave_light(p, vec3(0.0, 1.0, 0.0)) + cave_light(p, vec3(0.0, -1.0, 0.0))) * 0.5;
	// in the shaft of a crack it glows
	for (int i = 0; i < 4; i++) {
		float down = CAVE_SKY - p.y;
		vec2 s = vec2(p.x - CAVE_FALL.x * down, p.z - CAVE_FALL.z * down);
		float in_ = smoothstep(0.55, 0.15, abs(s.y - CAVE_CRACK[i].z)) * step(CAVE_CRACK[i].x, s.x) * step(s.x, CAVE_CRACK[i].y);
		lit += vec3(3.2, 2.2, 1.15) * in_ * under_cracks[i];
	}
	lit += vec3(1.5, 0.95, 0.42) * shine * (0.4 + 0.6 * sin(TIME * 3.0 + rnd.x * 40.0));
	vec2 along = e.xy - e2.xy;
	float l = length(along);
	along = l > 1e-4 ? along / l : vec2(0.0, 1.0);
	float stretch = flake ? 1.0 : 1.0 + min(l / max(want, 1e-4), 9.0) * 0.5;
	vec2 c = (UV - 0.5) * 2.0 * want;
	e.xy += vec2(along.y, -along.x) * c.x + along * c.y * stretch;
	VERTEX = (inverse(MODELVIEW_MATRIX) * e).xyz;
	if (alive <= 0.002) VERTEX = vec3(0.0 / 0.0);
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float d = smoothstep(1.0, 0.0, length(p));
	if (soft_ > 0.5) d *= d * (0.6 + 0.4 * sin(p.x * 5.0 + rnd.x * 30.0) * sin(p.y * 6.0 + rnd.y * 30.0));
	ALBEDO = mix(vec3(0.62, 0.55, 0.46), vec3(0.42, 0.37, 0.31), soft_) * lit;
	ALPHA = d * alive;
}
