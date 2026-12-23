// Tools for the texture files in this folder (GLSL compute, not Godot shader language). TexBaker puts this text in front of every texture file.
// A texture file defines TILE (metres that one texture covers), PX (pixels) and `Surf surface(vec2 uv)` with uv 0..1 over the tile.
// Everything here repeats without a seam: `per` is the number of noise cells per tile and must be whole numbers.
// Loops start at ZERO. That is 0, but the graphics driver does not know it, so it does not unroll the loop. Unrolled loops make the first start many seconds longer.

struct Surf {
	float h;      // height in millimetres. The normal and the shade in the grooves are made from it
	vec3 col;     // colour as the eye sees it (sRGB, 0..1)
	float rough;  // 0 mirror .. 1 chalk
	float ao;     // extra shade, 1 = none
	float mask;   // free channel, lands in the alpha of the colour texture
};

const float PI = 3.14159265;
const float TAU = 6.2831853;

uvec3 pcg3(uvec3 v) {
	v = v * 1664525u + 1013904223u;
	v.x += v.y * v.z; v.y += v.z * v.x; v.z += v.x * v.y;
	v ^= v >> 16u;
	v.x += v.y * v.z; v.y += v.z * v.x; v.z += v.x * v.y;
	return v;
}
vec3 rnd3(ivec2 c, int seed) { return vec3(pcg3(uvec3(ivec3(c, seed) + 32768))) / 4294967295.0; }
float rnd(ivec2 c, int seed) { return rnd3(c, seed).x; }
float rnd1(int i, int seed) { return rnd3(ivec2(i, i * 7 + 3), seed).x; }
int wrap(int a, int n) { a += a < 0 ? n : 0; a -= a >= n ? n : 0; return a - (a >= n ? n : 0); }     // for -n <= a < 3 n. The % sign takes ten times as long to translate
ivec2 wrap(ivec2 a, ivec2 n) { return ivec2(wrap(a.x, n.x), wrap(a.y, n.y)); }
float sat(float x) { return clamp(x, 0.0, 1.0); }
float remap(float x, float a, float b) { return clamp((x - a) / (b - a), 0.0, 1.0); }
vec3 hex(int c) { return vec3(float((c >> 16) & 255), float((c >> 8) & 255), float(c & 255)) / 255.0; }

// smooth random values 0..1
float vnoise(vec2 p, ivec2 per, int seed) {
	ivec2 i = ivec2(floor(p)); vec2 f = p - vec2(i);
	f = f * f * f * (f * (f * 6.0 - 15.0) + 10.0);
	float a = rnd(wrap(i, per), seed), b = rnd(wrap(i + ivec2(1, 0), per), seed);
	float c = rnd(wrap(i + ivec2(0, 1), per), seed), d = rnd(wrap(i + ivec2(1, 1), per), seed);
	return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}
// gradient noise about -1..1
float gnoise(vec2 p, ivec2 per, int seed) {
	ivec2 i = ivec2(floor(p)); vec2 f = p - vec2(i);
	vec2 u = f * f * f * (f * (f * 6.0 - 15.0) + 10.0);
	ivec2 a = wrap(i, per), b = wrap(i + 1, per);
	vec2 g0 = rnd3(a, seed).xy, g1 = rnd3(ivec2(b.x, a.y), seed).xy, g2 = rnd3(ivec2(a.x, b.y), seed).xy, g3 = rnd3(b, seed).xy;
	return (mix(mix(dot(g0 - 0.5, f), dot(g1 - 0.5, f - vec2(1, 0)), u.x), mix(dot(g2 - 0.5, f - vec2(0, 1)), dot(g3 - 0.5, f - 1.0), u.x), u.y)) * 3.4;
}
// sum of octaves, about -1..1. uv 0..1 over the tile, per = cells per tile of the first octave
float fbm(vec2 uv, ivec2 per, int octaves, int seed) {
	float s = 0.0, a = 0.5, t = 0.0;
	for (int k = ZERO; k < octaves; k++) { s += a * gnoise(uv * vec2(per), per, seed + k * 17); t += a; a *= 0.5; per *= 2; }
	return s / t;
}
// the same with a chosen loss of strength per octave
float fbmg(vec2 uv, ivec2 per, int octaves, float gain, int seed) {
	float s = 0.0, a = 1.0, t = 0.0;
	for (int k = ZERO; k < octaves; k++) { s += a * gnoise(uv * vec2(per), per, seed + k * 17); t += a; a *= gain; per *= 2; }
	return s / t;
}
// sharp crests 0..1
float ridge(vec2 uv, ivec2 per, int octaves, int seed) {
	float s = 0.0, a = 0.5, t = 0.0;
	for (int k = ZERO; k < octaves; k++) { s += a * (1.0 - abs(gnoise(uv * vec2(per), per, seed + k * 17))); t += a; a *= 0.5; per *= 2; }
	return s / t;
}

struct Cell { float d1; float d2; float edge; ivec2 id; vec2 to; };
// nearest points of a jittered grid. d1, d2: distances in cells. edge: distance to the border between cells. id: the cell (already wrapped). to: vector to its centre
Cell voronoi(vec2 uv, ivec2 per, float jitter, int seed) {
	vec2 p = uv * vec2(per);
	ivec2 i = ivec2(floor(p)); vec2 f = p - vec2(i);
	Cell c; c.d1 = 9.0; c.d2 = 9.0; c.edge = 9.0; c.id = ivec2(0); c.to = vec2(0.0);
	ivec2 best = ivec2(0);
	for (int y = -1 + ZERO; y <= 1; y++) for (int x = -1 + ZERO; x <= 1; x++) {
		ivec2 o = ivec2(x, y);
		vec2 r = vec2(o) + 0.5 + (rnd3(wrap(i + o, per), seed).xy - 0.5) * jitter - f;
		float d = length(r);
		if (d < c.d1) { c.d2 = c.d1; c.d1 = d; c.id = wrap(i + o, per); c.to = r; best = o; }
		else if (d < c.d2) c.d2 = d;
	}
	for (int y = -2 + ZERO; y <= 2; y++) for (int x = -2 + ZERO; x <= 2; x++) {
		ivec2 o = best + ivec2(x, y);
		vec2 r = vec2(o) + 0.5 + (rnd3(wrap(i + o, per), seed).xy - 0.5) * jitter - f;
		if (dot(c.to - r, c.to - r) > 1e-5) c.edge = min(c.edge, dot(0.5 * (c.to + r), normalize(r - c.to)));
	}
	return c;
}

// Thin random lines (scratches, hairs, fibres). cells: how many per tile in each direction. len and width in cells. Gives the strength 0..1 of the strongest line here.
// dir: main direction in radians, spread: how much it varies. share: how many cells have a line
float lines(vec2 uv, ivec2 per, float len, float width, float dir, float spread, float share, int seed) {
	vec2 p = uv * vec2(per);
	ivec2 i = ivec2(floor(p));
	float best = 0.0;
	int R = int(ceil(len * 0.5)) + 0;
	R = clamp(R, 1, 3);
	for (int y = -R + ZERO; y <= R; y++) for (int x = -R + ZERO; x <= R; x++) {
		ivec2 c = wrap(i + ivec2(x, y), per);
		vec3 a = rnd3(c, seed), b = rnd3(c, seed + 91);
		if (b.z > share) continue;
		vec2 q = p - (vec2(i + ivec2(x, y)) + a.xy);
		float t = dir + (a.z - 0.5) * 2.0 * spread;
		vec2 d = vec2(cos(t), sin(t)), nrm = vec2(-d.y, d.x);
		float along = dot(q, d), l = len * 0.5 * (0.35 + 0.65 * b.x);
		float bend = dot(q, nrm) + (b.y - 0.5) * 0.35 * along * along / max(l, 0.001);
		float w = width * (0.5 + 0.5 * b.y);
		float e = sat(1.0 - abs(along) / l);
		best = max(best, sat(1.0 - abs(bend) / w) * smoothstep(0.0, 0.35, e) * (0.4 + 0.6 * b.x));
	}
	return best;
}

vec3 to_linear(vec3 c) { return mix(c / 12.92, pow((c + 0.055) / 1.055, vec3(2.4)), step(vec3(0.04045), c)); }
vec3 to_srgb(vec3 c) { c = clamp(c, 0.0, 1.0); return mix(c * 12.92, 1.055 * pow(c, vec3(1.0 / 2.4)) - 0.055, step(vec3(0.0031308), c)); }
vec3 luma_mix(vec3 c, float amount) { return mix(vec3(dot(c, vec3(0.2126, 0.7152, 0.0722))), c, amount); }
vec3 rgb2hsv(vec3 c) {
	vec4 K = vec4(0.0, -1.0 / 3.0, 2.0 / 3.0, -1.0);
	vec4 p = mix(vec4(c.bg, K.wz), vec4(c.gb, K.xy), step(c.b, c.g));
	vec4 q = mix(vec4(p.xyw, c.r), vec4(c.r, p.yzx), step(p.x, c.r));
	float d = q.x - min(q.w, q.y);
	return vec3(abs(q.z + (q.w - q.y) / (6.0 * d + 1e-8)), d / (q.x + 1e-8), q.x);
}
vec3 hsv2rgb(vec3 c) { vec3 p = abs(fract(c.xxx + vec3(1.0, 2.0 / 3.0, 1.0 / 3.0)) * 6.0 - 3.0); return c.z * mix(vec3(1.0), clamp(p - 1.0, 0.0, 1.0), c.y); }

// --- wood ---
struct Wood { float ring; float early; float fibre; float pore; float fleck; float knot; float halo; float tone; };      // halo: darker wood around a knot

// One sawn board. x along the grain in metres, repeats after len. y across, in metres from its middle. id picks the tree and the cut.
// ring_mm: distance of the year rings. pores.x: share of open pores in the spring wood, pores.y: in the rest. knots: share of boards with a knot
Wood board(float x, float y, float len, int id, float ring_mm, vec2 pores, float knots) {
	float u = x / len;
	vec3 a = rnd3(ivec2(id, 11), 3), b = rnd3(ivec2(id, 12), 3), c = rnd3(ivec2(id, 13), 3);
	Wood w;
	// The board is a flat cut through a trunk. Its rings are circles around the heart, which runs behind the board and wanders. That draws the arches.
	float side = (a.x - 0.5) * 0.22 + 0.010 * gnoise(vec2(u * 2.0, 0.5), ivec2(2, 64), id * 7) + 0.004 * gnoise(vec2(u * 5.0, 0.5), ivec2(5, 64), id * 7 + 1);
	float deep = 0.014 + a.y * 0.045 + 0.022 * gnoise(vec2(u * 2.0, 3.5), ivec2(2, 64), id * 7 + 2) + 0.007 * gnoise(vec2(u * 5.0, 3.5), ivec2(5, 64), id * 7 + 3);
	float dy = y - side;
	float kn = 0.0, push = 0.0;
	w.halo = 0.0;
	if (c.x < knots) {
		float R = mix(0.003, 0.009, c.y);
		float dx = (fract(u - b.x + 0.5) - 0.5) * len;
		float e = length(vec2(dx / 1.7, y - (b.y - 0.5) * 0.09));
		push = 0.014 * exp(-e * e / (R * R * 7.0)) * sign(dy + 1e-5);
		float rag = e + 0.0011 * gnoise(vec2(u * round(len * 260.0), y * 260.0), ivec2(int(round(len * 260.0)), 4096), id);
		kn = (1.0 - smoothstep(0.45 * R, 1.10 * R, rag)) * (0.70 + 0.30 * smoothstep(0.0, 0.5 * R, abs(rag - 0.55 * R)));
		w.halo = exp(-e * e / (R * R * 5.0));
	}
	float r = sqrt(dy * dy + deep * deep) + abs(push);
	r += 0.0011 * gnoise(vec2(u * round(len * 9.0), y * 55.0), ivec2(int(round(len * 9.0)), 4096), id * 7 + 4);
	r += 0.00035 * gnoise(vec2(u * round(len * 30.0), y * 220.0), ivec2(int(round(len * 30.0)), 4096), id * 7 + 5);
	float q = r * 1000.0 / ring_mm + 1.6 * vnoise(vec2(r * 90.0, 0.5), ivec2(4096, 64), id * 7 + 6);
	float ph = fract(q);
	float yr = rnd(ivec2(int(floor(q)), id), 77);                                  // every year is different
	w.early = smoothstep(0.0, 0.05, ph) * (1.0 - smoothstep(0.18 + 0.2 * yr, 0.45 + 0.25 * yr, ph));
	w.ring = pow(ph, 1.6) * (1.0 - smoothstep(0.93, 1.0, ph)) * (0.55 + 0.45 * yr);
	w.fibre = gnoise(vec2(u * round(len * 22.0), y * 1500.0), ivec2(int(round(len * 22.0)), 65536), id * 7 + 7) * 0.6
		+ gnoise(vec2(u * round(len * 60.0), y * 3100.0), ivec2(int(round(len * 60.0)), 65536), id * 7 + 8) * 0.4;
	// open pores: thin dark dashes along the grain, crowded in the spring wood
	w.pore = 0.0;
	for (int k = ZERO; k < 2; k++) {
		float row = y * 1000.0 / (k == 0 ? 0.34 : 0.22);
		int ry = int(floor(row));
		int n = int(round(len * 1000.0 / (k == 0 ? 11.0 : 5.0)));
		float px = u * float(n) + rnd1(ry, id + k) * float(n);
		vec3 h = rnd3(ivec2(wrap(int(floor(px)), n), ry), id * 7 + 9 + k);
		float share = mix(pores.y, pores.x, w.early);
		float f = fract(px), g = abs(fract(row) - 0.5) * 2.0;
		w.pore = max(w.pore, step(h.x, share) * smoothstep(0.0, 0.16, f - h.y * 0.3) * smoothstep(0.0, 0.16, 0.7 + 0.3 * h.z - f) * (1.0 - g * g * 0.7) * (0.6 + 0.4 * h.z));
	}
	// silver flecks where the cut runs towards the heart
	float radial = smoothstep(0.80, 0.97, abs(dy) / max(r, 1e-4));
	vec2 fp = vec2(u * round(len * 55.0), y * 330.0);
	w.fleck = radial * smoothstep(0.55, 0.8, vnoise(fp, ivec2(int(round(len * 55.0)), 65536), id * 7 + 12));
	w.knot = kn;
	w.tone = b.z;
	return w;
}
