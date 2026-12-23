// The passes of SdfMesher (surface nets). sdf_mesher.gd puts "#version", "#define PASS n", the library and the shape in front of this text.
// 1 ask: distance at every grid corner, or around every vertex.  2 cells: one vertex in every cell that the surface crosses.
// 3 quads: joins the cells.  4 settle: moves the vertices exactly onto the surface.  5 paint: normals, colours, fur direction, bone weights.
// A big shape takes the driver's compiler about a second for every place that calls it, so only pass 1 calls it, and only once.
// What the painter needs to know from the shape is handed over in more[] (filled by map) and sky (how open the place is).
#define NONE 0xffffffffu
#define ASKS 5u      // four corners of a small tetrahedron and the middle

layout(push_constant, std430) uniform Push {
	ivec4 grid;      // corners per axis, w: number of vertices
	vec4 misc;       // x: scatter (2), y: size of the small tetrahedron, w: room for vertices or indices
	ivec4 mode;      // x: PART of the shape, y: what pass 1 asks: 0 grid, 1 around vertices, 2 above vertices
};

#if PASS <= 3
layout(local_size_x = 4, local_size_y = 4, local_size_z = 4) in;
#else
layout(local_size_x = 64) in;
#endif
#if PASS <= 2
layout(set = 0, binding = 0, std430) restrict readonly buffer Axes { float axis[]; };
vec3 corner(ivec3 c) { return vec3(axis[c.x], axis[grid.x + c.y], axis[grid.x + grid.y + c.z]); }
// Boxes that are left out because a finer grid covers them. Their corners follow the grid lines in the same buffer.
bool left_out(vec3 p) {
	int at_ = grid.x + grid.y + grid.z;
	for (int i = 0; i < 4; i++, at_ += 6) {
		vec3 a = vec3(axis[at_], axis[at_ + 1], axis[at_ + 2]), b = vec3(axis[at_ + 3], axis[at_ + 4], axis[at_ + 5]);
		if (all(greaterThan(p, a)) && all(lessThan(p, b))) return true;
	}
	return false;
}
#endif
layout(set = 0, binding = 1, std430) restrict buffer Field { float field[]; };
uint at(ivec3 c) { return uint(c.x) + uint(grid.x) * (uint(c.y) + uint(grid.y) * uint(c.z)); }
#if PASS == 2 || PASS == 3
layout(set = 0, binding = 2, std430) restrict buffer Cells { uint cell_vertex[]; };
layout(set = 0, binding = 5, std430) restrict buffer Counts { uint n_vertex; uint n_index; };
#endif
#if PASS != 3
layout(set = 0, binding = 3, std430) restrict buffer Vertices { vec4 vertex[]; };
#endif
#if PASS == 3
layout(set = 0, binding = 4, std430) restrict writeonly buffer Faces { uint face[]; };
#endif
#if PASS == 5
layout(set = 0, binding = 6, std430) restrict writeonly buffer Paint { float result[]; };
layout(set = 0, binding = 8, std430) restrict readonly buffer WideA { float wide_a[]; };
layout(set = 0, binding = 9, std430) restrict readonly buffer WideB { float wide_b[]; };
#endif
#if PASS == 1 || PASS == 5
layout(set = 0, binding = 7, std430) restrict buffer Known { float known[]; };      // for every vertex: sky, then more[]
#endif

vec3 tetra(uint i) { return i == 4u ? vec3(0.0) : vec3((((i + 3u) >> 1) & 1u), ((i >> 1) & 1u), (i & 1u)) * 2.0 - 1.0; }

#if PASS != 2 && PASS != 3
// The answers around vertex i: slope (xyz) and distance (w).
vec4 slope(uint i) {
	vec4 g = vec4(0.0);
	for (uint k = 0u; k < 4u; k++) g.xyz += tetra(k) * field[i * ASKS + k];
	return vec4(g.xyz / (4.0 * misc.y), field[i * ASKS + 4u]);
}
#endif

#if PASS == 1
void main() {
	part_ = mode.x;
	ivec3 c = ivec3(gl_GlobalInvocationID);
	if (any(greaterThanEqual(c, grid.xyz))) return;
	uint slot = at(c), n = uint(grid.w);
	vec3 p;
	if (mode.y == 0) {
		p = corner(c);
	} else if (mode.y == 1) {
		if (slot >= n * ASKS) return;
		p = vertex[slot / ASKS].xyz + tetra(slot % ASKS) * misc.y;
	} else {
		if (slot >= n) return;
		p = vertex[slot].xyz + normalize(slope(slot).xyz) * misc.x;
	}
	float d = map(p);
	if (mode.y == 2) {
		known[slot * (MORE + 1u)] = clamp(d / misc.x, 0.0, 1.0);
		return;
	}
	field[slot] = d;
	if (mode.y == 1 && slot % ASKS == 4u) for (uint k = 0u; k < MORE; k++) known[slot / ASKS * (MORE + 1u) + 1u + k] = more[k];
}
#endif

#if PASS == 2
const ivec2 EDGES[12] = ivec2[](ivec2(0, 1), ivec2(2, 3), ivec2(4, 5), ivec2(6, 7), ivec2(0, 2), ivec2(1, 3), ivec2(4, 6), ivec2(5, 7), ivec2(0, 4), ivec2(1, 5), ivec2(2, 6), ivec2(3, 7));
void main() {
	ivec3 c = ivec3(gl_GlobalInvocationID);
	if (any(greaterThanEqual(c, grid.xyz))) return;
	uint slot = NONE;
	if (all(lessThan(c, grid.xyz - 1)) && !left_out(corner(c))) {
		float d[8];
		int inside = 0;
		for (int i = 0; i < 8; i++) {
			d[i] = field[at(c + ivec3(i & 1, (i >> 1) & 1, i >> 2))];
			if (d[i] < 0.0) inside++;
		}
		if (inside > 0 && inside < 8) {
			vec3 sum = vec3(0.0);
			float n = 0.0;
			for (int e = 0; e < 12; e++) {
				int i = EDGES[e].x, j = EDGES[e].y;
				if ((d[i] < 0.0) == (d[j] < 0.0)) continue;
				sum += mix(vec3(i & 1, (i >> 1) & 1, i >> 2), vec3(j & 1, (j >> 1) & 1, j >> 2), d[i] / (d[i] - d[j]));
				n += 1.0;
			}
			slot = atomicAdd(n_vertex, 1u);
			vec3 a = corner(c), b = corner(c + 1), s = b - a, p = mix(a, b, sum / n);
			float room = min(s.x, min(s.y, s.z));
			p += (hash3(p * 7919.0) - 0.5) * misc.x * room;
			if (slot < uint(misc.w)) vertex[slot] = vec4(p, room);
		}
	}
	cell_vertex[at(c)] = slot;
}
#endif

#if PASS == 3
void quad(uint a, uint b, uint c, uint d, bool turn) {
	if (a == NONE || b == NONE || c == NONE || d == NONE) return;
	uint i = atomicAdd(n_index, 6u);
	if (i + 6u > uint(misc.w)) return;
	if (turn) { uint t = b; b = d; d = t; }
	face[i] = a; face[i + 1u] = b; face[i + 2u] = c;
	face[i + 3u] = a; face[i + 4u] = c; face[i + 5u] = d;
}
void main() {
	ivec3 c = ivec3(gl_GlobalInvocationID);
	if (any(greaterThanEqual(c, grid.xyz - 1)) || any(lessThan(c, ivec3(1)))) return;
	bool in0 = field[at(c)] < 0.0;
	const ivec3 X = ivec3(1, 0, 0), Y = ivec3(0, 1, 0), Z = ivec3(0, 0, 1);
	if (in0 != (field[at(c + X)] < 0.0)) quad(cell_vertex[at(c - Y - Z)], cell_vertex[at(c - Z)], cell_vertex[at(c)], cell_vertex[at(c - Y)], in0);
	if (in0 != (field[at(c + Y)] < 0.0)) quad(cell_vertex[at(c - Z - X)], cell_vertex[at(c - X)], cell_vertex[at(c)], cell_vertex[at(c - Z)], in0);
	if (in0 != (field[at(c + Z)] < 0.0)) quad(cell_vertex[at(c - X - Y)], cell_vertex[at(c - Y)], cell_vertex[at(c)], cell_vertex[at(c - X)], in0);
}
#endif

#if PASS == 4
void main() {
	uint i = gl_GlobalInvocationID.x;
	if (i >= uint(grid.w)) return;
	vec4 g = slope(i);
	float room = vertex[i].w;
	vertex[i].xyz -= clamp(g.w / max(dot(g.xyz, g.xyz), 0.1), -room, room) * g.xyz;
}
#endif

#if PASS == 5
void main() {
	uint i = gl_GlobalInvocationID.x, n = uint(grid.w);
	if (i >= n) return;
	Point o;
	o.p = vertex[i].xyz;
	o.n = normalize(slope(i).xyz);
	o.along = vec3(0.0, 0.0, 1.0);
	o.color = vec4(1.0);
	o.custom0 = vec4(o.p, 0.0);
	o.custom1 = vec4(0.0);
	o.uv = vec4(0.0);
	for (int b = 0; b < BONES; b++) weight_of[b] = 0.0;
	part_ = mode.x;
	soft = vec3(0.0);
	for (uint k = 0u; k < 4u; k++) soft += tetra(k) * (wide_a[i * ASKS + k] - wide_b[i * ASKS + k]);
	soft = normalize(soft);
	sky = known[i * (MORE + 1u)];
	for (uint k = 0u; k < MORE; k++) more[k] = known[i * (MORE + 1u) + 1u + k];
	paint(o);
	vec3 t = o.along - o.n * dot(o.along, o.n);
	t = length(t) > 1e-4 ? normalize(t) : normalize(cross(o.n, abs(o.n.x) < 0.7 ? vec3(1.0, 0.0, 0.0) : vec3(0.0, 1.0, 0.0)));
	ivec4 who = ivec4(0);
	vec4 how = vec4(0.0);
	for (int k = 0; k < 4; k++) {
		int best = 0;
		for (int b = 1; b < BONES; b++) if (weight_of[b] > weight_of[best]) best = b;
		who[k] = weight_of[best] > 0.0 ? best : 0;
		how[k] = weight_of[best];
		weight_of[best] = 0.0;
	}
	float sum = how.x + how.y + how.z + how.w;
	how = sum > 0.0 ? how / sum : vec4(1.0, 0.0, 0.0, 0.0);
	uint a = 0u;
	for (int k = 0; k < 3; k++) result[a + i * 3u + k] = o.p[k];
	a += n * 3u;
	for (int k = 0; k < 3; k++) result[a + i * 3u + k] = o.n[k];
	a += n * 3u;
	for (int k = 0; k < 4; k++) {
		result[a + i * 4u + k] = k < 3 ? t[k] : 1.0;
		result[a + (n + i) * 4u + k] = o.color[k];
		result[a + (n * 2u + i) * 4u + k] = o.custom0[k];
		result[a + (n * 3u + i) * 4u + k] = o.custom1[k];
		result[a + (n * 4u + i) * 4u + k] = how[k];
		result[a + (n * 5u + i) * 4u + k] = intBitsToFloat(who[k]);
		result[a + (n * 6u + i) * 4u + k] = o.uv[k];
	}
}
#endif
