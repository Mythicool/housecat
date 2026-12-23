// Small library of distance functions for SdfMesher. Plain GLSL, so shape files and spatial shaders can both use it.
// k in the smooth functions is the height of the fillet at the seam, in the same unit as the distances.

float smin(float a, float b, float k) {
	k *= 4.0;
	float h = max(k - abs(a - b), 0.0) / k;
	return min(a, b) - h * h * k * 0.25;
}
float smax(float a, float b, float k) { return -smin(-a, -b, k); }

vec3 turn_x(vec3 p, float a) { float s = sin(a), c = cos(a); return vec3(p.x, c * p.y - s * p.z, s * p.y + c * p.z); }
vec3 turn_y(vec3 p, float a) { float s = sin(a), c = cos(a); return vec3(c * p.x + s * p.z, p.y, c * p.z - s * p.x); }
vec3 turn_z(vec3 p, float a) { float s = sin(a), c = cos(a); return vec3(c * p.x - s * p.y, s * p.x + c * p.y, p.z); }

float ball(vec3 p, float r) { return length(p) - r; }

float ell(vec3 p, vec3 r) {
	float k0 = length(p / r);
	float k1 = length(p / (r * r));
	return k1 < 1e-6 ? -min(r.x, min(r.y, r.z)) : k0 * (k0 - 1.0) / k1;
}

float ell2(vec2 p, vec2 r) {
	float k0 = length(p / r);
	float k1 = length(p / (r * r));
	return k1 < 1e-6 ? -min(r.x, r.y) : k0 * (k0 - 1.0) / k1;
}

// A capsule with two radii: the exact distance (Inigo Quilez).
float cone(vec3 p, vec3 a, vec3 b, float r1, float r2) {
	vec3 ba = b - a;
	float l2 = dot(ba, ba), rr = r1 - r2, a2 = l2 - rr * rr, il2 = 1.0 / l2;
	vec3 pa = p - a;
	float y = dot(pa, ba), z = y - l2;
	vec3 q = pa * l2 - ba * y;
	float x2 = dot(q, q), y2 = y * y * l2, z2 = z * z * l2, k = sign(rr) * rr * rr * x2;
	if (sign(z) * a2 * z2 > k) return sqrt(x2 + z2) * il2 - r2;
	if (sign(y) * a2 * y2 < k) return sqrt(x2 + y2) * il2 - r1;
	return (sqrt(x2 * a2 * il2) + y * rr) * il2 - r1;
}

// The same, pressed flat along one direction (unit vector n) by the factor f < 1.
float flat_cone(vec3 p, vec3 a, vec3 b, float r1, float r2, vec3 n, float f) {
	vec3 s = n * (1.0 / f - 1.0);
	return cone(p + s * dot(p - a, n), a, b + s * dot(b - a, n), r1, r2) * mix(f, 1.0, 0.35);
}

float box(vec3 p, vec3 b, float r) {
	vec3 q = abs(p) - b + r;
	return length(max(q, 0.0)) + min(max(q.x, max(q.y, q.z)), 0.0) - r;
}

// How far along the piece from a to b, 0..1.
float along(vec3 p, vec3 a, vec3 b) { vec3 d = b - a; return clamp(dot(p - a, d) / dot(d, d), 0.0, 1.0); }

float hash1(vec3 p) {
	p = fract(p * vec3(0.1031, 0.1030, 0.0973));
	p += dot(p, p.yzx + 33.33);
	return fract((p.x + p.y) * p.z);
}
vec3 hash3(vec3 p) {
	p = fract(p * vec3(0.1031, 0.1030, 0.0973));
	p += dot(p, p.yxz + 33.33);
	return fract((p.xxy + p.yxx) * p.zyx);
}
// Smooth noise, -1..1.
float noise(vec3 p) {
	vec3 i = floor(p), f = fract(p), u = f * f * (3.0 - 2.0 * f);
	float a = mix(mix(mix(hash1(i), hash1(i + vec3(1, 0, 0)), u.x), mix(hash1(i + vec3(0, 1, 0)), hash1(i + vec3(1, 1, 0)), u.x), u.y),
		mix(mix(hash1(i + vec3(0, 0, 1)), hash1(i + vec3(1, 0, 1)), u.x), mix(hash1(i + vec3(0, 1, 1)), hash1(i + vec3(1, 1, 1)), u.x), u.y), u.z);
	return a * 2.0 - 1.0;
}
