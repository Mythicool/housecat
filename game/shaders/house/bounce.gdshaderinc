// Compute shader of the light probes (GLSL). MODE 0 fills the distance field from the solid boxes, MODE 1 lets every probe look around,
// MODE 2 takes a round picture of one room, MODE 3 makes its blurred versions.
#if MODE == 0
layout(local_size_x = 4, local_size_y = 4, local_size_z = 4) in;
#elif MODE == 1
// One workgroup per probe column. Eight lanes trace the rays of each of its seven heights.
layout(local_size_x = 8, local_size_y = 7) in;
#else
layout(local_size_x = 8, local_size_y = 8) in;
#endif

struct Box { vec4 rx; vec4 ry; vec4 rz; vec4 half_round; vec4 paint; };   // rows of the inverse transform, half size, colour
struct Lamp { vec4 at_reach; vec4 light; };
layout(set = 0, binding = 0, std430) restrict readonly buffer Boxes { Box boxes[]; };
layout(set = 0, binding = 1, std430) restrict readonly buffer Now {
	vec4 sun_to; vec4 sun_light; vec4 up; vec4 side; vec4 down;       // sun_to.w: number of lamps
	vec4 geometry; vec4 offsets; vec4 band; vec4 above;               // WinterClouds.parameters
	Lamp lamps[24];
} now;
layout(push_constant, std430) uniform Push { ivec4 from; ivec4 to; int count; int frame; float blend; int zero; } pc;

#if MODE == 0
layout(set = 0, binding = 2, r16f) uniform restrict writeonly image3D out_far;
layout(set = 0, binding = 3, rgba8) uniform restrict writeonly image3D out_paint;

void main() {
	ivec3 c = ivec3(gl_GlobalInvocationID) + pc.from.xyz;
	if (any(greaterThanEqual(c, pc.to.xyz))) return;
	vec3 p = vec3(-7.2, -0.2, -5.6) + (vec3(c) + 0.5) * 0.05;
	float best = 4.0; vec3 paint = vec3(0.5);
	for (int i = pc.zero; i < pc.count; i++) {
		Box b = boxes[i];
		vec3 q = abs(vec3(dot(b.rx, vec4(p, 1.0)), dot(b.ry, vec4(p, 1.0)), dot(b.rz, vec4(p, 1.0)))) - b.half_round.xyz;
		float d = length(max(q, 0.0)) + min(max(q.x, max(q.y, q.z)), 0.0);
		if (d < best) { best = d; paint = b.paint.rgb; }
	}
	imageStore(out_far, c, vec4(best));
	imageStore(out_paint, c, vec4(sqrt(paint), 1.0));
}
#else
layout(set = 0, binding = 2) uniform sampler3D gi_far;
layout(set = 0, binding = 3) uniform sampler3D gi_paint;
layout(set = 0, binding = 4) uniform sampler3D gi_r;
layout(set = 0, binding = 5) uniform sampler3D gi_g;
layout(set = 0, binding = 6) uniform sampler3D gi_b;
#if MODE == 1
layout(set = 0, binding = 7, rgba16f) uniform restrict writeonly image3D out_r;
layout(set = 0, binding = 8, rgba16f) uniform restrict writeonly image3D out_g;
layout(set = 0, binding = 9, rgba16f) uniform restrict writeonly image3D out_b;
#else
layout(set = 0, binding = 7) uniform sampler2D sharper;                  // MODE 3: the level above
layout(set = 0, binding = 8, rgba16f) uniform restrict image2D out_view;
#endif
#define sky_up now.up.rgb
#define sky_side now.side.rgb
#define sky_down now.down.rgb
#define GI_COMPUTE
//CORE
#if MODE == 1 || MODE == 2
layout(set = 0, binding = 10) uniform sampler2D cloud_map;
#define cloud_geometry now.geometry
#define drift now.offsets
#define cloud_band now.band
#define sun_light now.above.rgb
#define dark now.above.a
//CLOUDS
#undef sun_light

// Every ray escaping through a window sees its own patch of sky. No disc:
// the directional light and its shadows already account for the direct beam.
vec3 window_sky(vec3 d) {
	float through;
	return cloud_light(gi_sky(d), d, now.sun_to.xyz, MODE == 1 ? 2.0 : 1.0, through);
}
#endif
const int RAYS = 48;

// Walks from p along d. Returns the distance to the first box, or -1 when the ray leaves the house.
float march(vec3 p, vec3 d, float far_end) {
	float t = 0.02;
	for (int i = pc.zero; i < 48; i++) {
		vec3 q = p + d * t;
		if (!gi_inside(q)) return -1.0;
		float s = gi_dist(q);
		if (s < 0.010) return t;
		t += max(s * 0.98, 0.012);
		if (t > far_end) return -1.0;
	}
	return t;
}

vec3 shade(vec3 q) {
	vec3 n = gi_normal(q);
	vec3 a = textureLod(gi_paint, gi_uvw(q), 0.0).rgb; a *= a;
	vec3 o = q + n * 0.045;
	vec4 s = gi_rooms(o, n);
	vec3 l = s.a > 0.0 ? s.rgb * s.a : mix(sky_side, sky_up, max(n.y, 0.0)) * 0.5;
	float c = dot(n, now.sun_to.xyz);
	if (c > 0.0 && now.sun_light.w > 0.0 && march(o, now.sun_to.xyz, 40.0) < 0.0) l += now.sun_light.rgb * c * 0.78;      // window bars and glass take a fifth
	int m = int(now.sun_to.w);
	for (int i = pc.zero; i < m; i++) {
		vec3 v = now.lamps[i].at_reach.xyz - o; float d = max(length(v), 0.14);
		float reach = max(1.0 - pow(d / now.lamps[i].at_reach.w, 4.0), 0.0), cl = dot(n, v) / d;
		vec3 give = now.lamps[i].light.rgb * max(cl, 0.0) / (d * d) * reach * reach;
		if (give.r + give.g < 0.004) continue;                              // most lamps are in other rooms
		float hit = march(o, v / d, d - 0.16);
		if (hit < 0.0 || hit > d - 0.18) l += give;
	}
	return a * l;
}

#if MODE == 1
// Three batches while settling, one otherwise. Keep the same accumulation order.
const int MAX_RAYS = 24;
shared vec3 ray_dir[7 * MAX_RAYS];
shared vec3 ray_rgb[7 * MAX_RAYS];

// The old value, mixed a little with its neighbours in the same room. This takes away cloudy spots on walls that get their light only through a door.
vec4 calm(sampler3D t, ivec3 c, ivec3 lo, ivec3 hi, float k) {
	vec4 s = texelFetch(t, max(c - ivec3(1, 0, 0), lo), 0) + texelFetch(t, min(c + ivec3(1, 0, 0), hi), 0) + texelFetch(t, max(c - ivec3(0, 1, 0), lo), 0)
		+ texelFetch(t, min(c + ivec3(0, 1, 0), hi), 0) + texelFetch(t, max(c - ivec3(0, 0, 1), lo), 0) + texelFetch(t, min(c + ivec3(0, 0, 1), hi), 0);
	return mix(texelFetch(t, c, 0), s / 6.0, k);
}

void main() {
	// All early exits are uniform across the column so every lane reaches the barrier.
	ivec3 c = ivec3(gl_WorkGroupID.x, gl_LocalInvocationID.y, gl_WorkGroupID.z);
	int lane = int(gl_LocalInvocationID.x);
	int base = c.y * MAX_RAYS;
	int room = -1;
	for (int i = pc.zero; i < GI_ROOMS; i++) if (c.x >= int(GI_GRID[i].x) && c.x < int(GI_GRID[i].x + GI_GRID[i].y)) room = i;
	if (room < 0 || c.z >= int(GI_GRID[room].z)) return;
	vec4 r = GI_RECT[room]; vec3 g = GI_GRID[room];
	vec3 t = vec3(float(c.x) - g.x, float(c.y), float(c.z)) / vec3(g.y - 1.0, GI_CELLS.y - 1.0, g.z - 1.0);
	vec3 p = vec3(mix(r.x + GI_EDGE, r.z - GI_EDGE, t.x), mix(GI_EDGE, GI_TOP - GI_EDGE, t.y), mix(r.y + GI_EDGE, r.w - GI_EDGE, t.z));
	// a probe inside of a sofa moves out to the nearest free place
	for (int i = pc.zero; i < 6; i++) {
		float s = gi_dist(p);
		if (s > 0.045) break;
		p += gi_normal(p) * (0.06 - s);
	}
	p = clamp(p, vec3(r.x + 0.02, 0.03, r.y + 0.02), vec3(r.z - 0.02, GI_TOP - 0.03, r.w - 0.02));
	// pc.count rays now, all 48 directions after some frames, then the whole set turns. The turns follow the golden ratio, not chance: together they cover
	// all directions evenly and the light does not waver. Few rays for all probes are much faster than many rays for few probes, the card likes company.
	uint h = uint(c.x + c.y * 131 + c.z * 7919) * 2654435761u; h ^= h >> 15u;
	int first = pc.frame * pc.count + int(h & 31u);
	for (int j = lane; j < pc.count; j += 8) {
		int k = first + j, i = ((k % RAYS) * 29) % RAYS;
		float turn = float((k / RAYS) % 4096);
		float u0 = fract(float(h & 1023u) / 1024.0 + turn * 0.7548776662), a0 = fract(float(h >> 22u) / 1024.0 + turn * 0.5698402910) * 6.2831853;
		float z = 1.0 - 2.0 * fract((float(i) + u0) / float(RAYS));
		float a = a0 + float(i) * 2.3999632, w = sqrt(max(1.0 - z * z, 0.0));
		vec3 d = vec3(cos(a) * w, z, sin(a) * w);
		float hit = march(p, d, 40.0);
		vec3 l = hit < 0.0 ? window_sky(d) * 0.80 : shade(p + d * hit);
		ray_dir[base + j] = d;
		ray_rgb[base + j] = min(l, vec3(6.0));
	}
	barrier();
	if (lane != 0) return;
	vec4 sr = vec4(0.0), sg = vec4(0.0), sb = vec4(0.0);
	for (int j = pc.zero; j < pc.count; j++) {
		vec3 l = ray_rgb[base + j];
		vec4 b = vec4(1.0, ray_dir[base + j]) / float(pc.count);
		sr += b * l.r; sg += b * l.g; sb += b * l.b;
	}
	float k = pc.blend;
	ivec3 lo = ivec3(int(g.x), 0, 0), hi = ivec3(int(g.x + g.y) - 1, int(GI_CELLS.y) - 1, int(g.z) - 1);
	imageStore(out_r, c, mix(calm(gi_r, c, lo, hi, k), sr, k));
	imageStore(out_g, c, mix(calm(gi_g, c, lo, hi, k), sg, k));
	imageStore(out_b, c, mix(calm(gi_b, c, lo, hi, k), sb, k));
}
#else
// direction of a pixel (off: place inside of it), the border takes the pixel from the other side
vec3 pixel_dir(ivec2 p, int s, vec2 off) {
	if (p.x == 0 || p.x == s - 1) p = ivec2(p.x == 0 ? 1 : s - 2, s - 1 - p.y);
	if (p.y == 0 || p.y == s - 1) p = ivec2(s - 1 - p.x, p.y == 0 ? 1 : s - 2);
	return gi_unoct((vec2(p) - 0.5 + off) / float(s - 2));
}

void main() {
	ivec2 p = ivec2(gl_GlobalInvocationID.xy);
	int s = pc.to.x, room = pc.from.x;
	if (any(greaterThanEqual(p, ivec2(s)))) return;
	vec3 d = pixel_dir(p, s, vec2(0.0));
#if MODE == 2
	vec4 r = GI_RECT[room];
	vec3 eye = vec3((r.x + r.z) * 0.5, GI_VIEW_H, (r.y + r.w) * 0.5);
	for (int i = pc.zero; i < 6; i++) { float f = gi_dist(eye); if (f > 0.10) break; eye += gi_normal(eye) * (0.12 - f); }
	float hit = march(eye, d, 40.0);
	vec3 l = min(hit < 0.0 ? window_sky(d) * 0.8 : shade(eye + d * hit), vec3(20.0));
	// Where the picture has an edge, four rays instead of one: polished stone shows the steps of single pixels like the teeth of a saw.
	vec3 old = imageLoad(out_view, p).rgb, side = max(max(abs(imageLoad(out_view, p + ivec2(1, 0)).rgb - l), abs(imageLoad(out_view, p - ivec2(1, 0)).rgb - l)),
		max(abs(imageLoad(out_view, p + ivec2(0, 1)).rgb - l), abs(imageLoad(out_view, p - ivec2(0, 1)).rgb - l)));
	if (side.g > 0.12 * l.g + 0.004 || side.r > 0.12 * l.r + 0.004) {
		l = vec3(0.0);
		for (int i = pc.zero; i < 4; i++) {
			d = pixel_dir(p, s, vec2(float(i & 1), float(i >> 1)) * 0.5 - 0.25);
			hit = march(eye, d, 40.0);
			l += 0.25 * min(hit < 0.0 ? window_sky(d) * 0.8 : shade(eye + d * hit), vec3(20.0));
		}
	}
	imageStore(out_view, p, vec4(mix(old, l, pc.blend), 1.0));
#else
	// a soft disc around the direction, read from the sharper level
	vec3 a = normalize(cross(d, abs(d.y) < 0.9 ? vec3(0.0, 1.0, 0.0) : vec3(1.0, 0.0, 0.0))), b = cross(d, a);
	vec3 sum = vec3(0.0); float all = 0.0;
	for (int i = pc.zero; i < 32; i++) {
		float u = sqrt((float(i) + 0.5) / 32.0), t = float(i) * 2.3999632;
		float w = exp(-u * u * 1.6);
		vec3 v = normalize(d + (a * cos(t) + b * sin(t)) * u * pc.blend);
		sum += w * textureLod(sharper, (gi_oct(v) * (float(s) * 2.0 - 2.0) + 1.0) / (float(s) * 2.0), 0.0).rgb;
		all += w;
	}
	imageStore(out_view, p, vec4(sum / all, 1.0));
#endif
}
#endif
#endif
