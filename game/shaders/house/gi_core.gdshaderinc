// Shared by the materials (Godot shader language) and by the compute shader of the light probes (GLSL). Only things that both languages understand.

const vec3 GI_FROM = vec3(-7.2, -0.2, -5.6);      // corner of the distance field
const vec3 GI_SPAN = vec3(14.4, 3.2, 13.6);
const int GI_ROOMS = 8;
const float GI_EDGE = 0.07;                        // distance of the outer probes from the walls
const float GI_TOP = 2.6;
const float GI_WALL = 0.115;                       // rooms blend into each other over this distance in a passage. Less than a wall is thick, or light shines through at corners
const vec3 GI_CELLS = vec3(82.0, 7.0, 15.0);      // size of the probe texture
// free space of a room: x0, z0, x1, z1
const vec4 GI_RECT[8] = {
	vec4(-6.60, -5.00, -1.66, -1.06),   // kitchen
	vec4(-1.54, -5.00, 0.34, -2.46),    // utility
	vec4(0.46, -5.00, 2.84, -2.46),     // bath
	vec4(2.96, -5.00, 6.60, -1.06),     // office
	vec4(-1.54, -2.34, 2.84, -1.06),    // hall
	vec4(0.46, -1.06, 2.34, 5.00),      // entry
	vec4(-6.60, -0.94, 0.34, 5.00),     // living
	vec4(2.46, -0.94, 6.60, 5.00) };    // bedroom
// probes: first column in the texture, number along x, number along z
const vec3 GI_GRID[8] = {
	vec3(0.0, 12.0, 10.0), vec3(12.0, 6.0, 7.0), vec3(18.0, 7.0, 7.0), vec3(25.0, 10.0, 10.0),
	vec3(35.0, 12.0, 4.0), vec3(47.0, 6.0, 15.0), vec3(53.0, 18.0, 15.0), vec3(71.0, 11.0, 15.0) };

vec3 gi_uvw(vec3 p) { return (p - GI_FROM) / GI_SPAN; }
bool gi_inside(vec3 p) { vec3 u = gi_uvw(p); return u.x > 0.004 && u.y > 0.01 && u.z > 0.004 && u.x < 0.996 && u.y < 0.99 && u.z < 0.996; }
// GI_WEB: the browser has no compute shaders. The distances come finished in 8 bits, and the light of all probes is one flat picture that src/house/bounce_web.gd adds up
// from the finished answers of the house to every lamp, the sun and the sky: red, green and blue side by side, the seven heights below each other.
#ifdef GI_WEB
float gi_dist(vec3 p) { return textureLod(gi_far, gi_uvw(p), 0.0).r * 0.64 - 0.04; }
vec4 gi_probe(vec2 c_at, float column) { return textureLod(gi_sum, vec2(c_at.x + column * GI_CELLS.x, c_at.y) / vec2(GI_CELLS.x * 3.0, GI_CELLS.y * GI_CELLS.z), 0.0); }
#else
float gi_dist(vec3 p) { return textureLod(gi_far, gi_uvw(p), 0.0).r; }
#endif
vec3 gi_normal(vec3 p) {
	const float e = 0.035;
	return normalize(vec3(
		gi_dist(p + vec3(e, 0.0, 0.0)) - gi_dist(p - vec3(e, 0.0, 0.0)),
		gi_dist(p + vec3(0.0, e, 0.0)) - gi_dist(p - vec3(0.0, e, 0.0)),
		gi_dist(p + vec3(0.0, 0.0, e)) - gi_dist(p - vec3(0.0, 0.0, e))) + vec3(1e-5));
}

// Light that arrives at n from a mean value (x) and a direction (yzw). Never negative, unlike the plain sum of the two.
float gi_l1(vec4 c, vec3 n) {
	float m = max(c.x, 1e-6);
	float l = min(length(c.yzw), m * 0.98);
	float k = l / m;
	float c_q = 0.5 + 0.5 * dot(c.yzw, n) / max(length(c.yzw), 1e-6);
	float a = (1.0 - k) / (1.0 + k);
	float p = 1.0 + 2.0 * k;
	return m * (a + (1.0 - a) * (p + 1.0) * pow(max(c_q, 1e-4), p));
}

// rgb: light at a free point for a surface that looks along n, a: 1 inside of the house, 0 outside.
vec4 gi_rooms(vec3 c_q, vec3 n) {
	vec3 sum = vec3(0.0);
	float all = 0.0;
	float ty = clamp((c_q.y - GI_EDGE) / (GI_TOP - 2.0 * GI_EDGE), 0.0, 1.0);
	for (int i = 0; i < GI_ROOMS; i++) {
		vec4 r = GI_RECT[i];
		vec2 o = max(max(r.xy - c_q.xz, c_q.xz - r.zw), vec2(0.0));
		float w = 1.0 - (o.x + o.y) / GI_WALL;
		if (w <= 0.0) continue;
		vec3 g = GI_GRID[i];
		vec2 t = clamp((c_q.xz - r.xy - GI_EDGE) / (r.zw - r.xy - 2.0 * GI_EDGE), vec2(0.0), vec2(1.0));
#ifdef GI_WEB
		float h = ty * (GI_CELLS.y - 1.0), h0 = min(floor(h), GI_CELLS.y - 2.0);
		vec2 lo = vec2(g.x + 0.5 + t.x * (g.y - 1.0), h0 * GI_CELLS.z + 0.5 + t.y * (g.z - 1.0)), hi = lo + vec2(0.0, GI_CELLS.z);
		sum += w * vec3(gi_l1(mix(gi_probe(lo, 0.0), gi_probe(hi, 0.0), h - h0), n), gi_l1(mix(gi_probe(lo, 1.0), gi_probe(hi, 1.0), h - h0), n),
			gi_l1(mix(gi_probe(lo, 2.0), gi_probe(hi, 2.0), h - h0), n));
#else
		vec3 c = vec3(g.x + 0.5 + t.x * (g.y - 1.0), 0.5 + ty * (GI_CELLS.y - 1.0), 0.5 + t.y * (g.z - 1.0)) / GI_CELLS;
		sum += w * vec3(gi_l1(textureLod(gi_r, c, 0.0), n), gi_l1(textureLod(gi_g, c, 0.0), n), gi_l1(textureLod(gi_b, c, 0.0), n));
#endif
		all += w;
	}
	if (c_q.y > GI_TOP + 0.3 || c_q.y < -0.25) return vec4(0.0);
	return vec4(sum / max(all, 1e-4), clamp(all * 4.0, 0.0, 1.0));
}

// Rough picture of the sky and the snow for a direction. The real sky is drawn by sky.gdshader.
vec3 gi_sky(vec3 d) {
	return d.y < 0.0 ? sky_down : mix(sky_side, sky_up, pow(clamp(d.y * 1.4, 0.0, 1.0), 0.6));
}

// Directions on a square (octahedron). Every picture has a border of one pixel that repeats the other side, so smooth reading has no seam.
vec2 gi_oct(vec3 d) {
	vec2 p = d.xz / (abs(d.x) + abs(d.y) + abs(d.z));
	if (d.y < 0.0) p = (1.0 - abs(p.yx)) * vec2(p.x < 0.0 ? -1.0 : 1.0, p.y < 0.0 ? -1.0 : 1.0);
	return p * 0.5 + 0.5;
}
vec3 gi_unoct(vec2 u) {
	vec2 p = u * 2.0 - 1.0;
	vec3 d = vec3(p.x, 1.0 - abs(p.x) - abs(p.y), p.y);
	if (d.y < 0.0) d.xz = (1.0 - abs(d.zx)) * vec2(d.x < 0.0 ? -1.0 : 1.0, d.z < 0.0 ? -1.0 : 1.0);
	return normalize(d);
}
const float GI_VIEW = 256.0;                       // pixels of the sharpest room picture
const float GI_VIEW_H = 1.0;                       // height of the eye that takes it
#ifndef GI_COMPUTE
#ifdef GI_WEB
// Only three steps of blur, for each room a strip: 128 pixels, below it 64, below it 32. What is duller mirrors the light of the probes.
vec3 gi_view_level(vec3 c_v, int c_room, float c_level) {
	float l = clamp(c_level, 1.0, 3.0) - 1.0, s = 128.0 / exp2(l);
	return textureLod(gi_strips, (vec2(float(c_room) * 128.0, 256.0 - 2.0 * s) + gi_oct(c_v) * (s - 2.0) + 1.0) / vec2(1024.0, 224.0), 0.0).rgb;
}
#else
vec3 gi_view_level(vec3 c_v, int c_room, float c_level) {
	float s = GI_VIEW / exp2(c_level);
	return textureLod(gi_view, vec3((gi_oct(c_v) * (s - 2.0) + 1.0) / s, float(c_room)), c_level).rgb;
}
#endif
#endif
