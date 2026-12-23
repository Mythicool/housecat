// Folds and the ways of the threads, shared by the shape (GLSL for SdfMesher) and by the cloth shader. Plain GLSL, millimetres.

// Folds: round ridges with narrow valleys, 0 in a valley .. 1 on a ridge.
float ridge(float x) { return 1.0 - pow(1.0 - abs(sin(x)), 1.5); }
float bell(float x, float w) { return exp(-x * x / (w * w)); }

// A sleeve or a trouser leg: x how far along (from the first joint), yz the way out from the axis (y towards "ahead"), w 0 on the first piece .. 1 on the second.
// Two straight pieces a-b-c that meet in a round bend.
vec4 limb(vec3 q, vec3 a, vec3 b, vec3 c, vec3 ahead) {
	vec3 u = normalize(b - a), v = normalize(c - b);
	float l = length(b - a), s1 = dot(q - a, u), s2 = dot(q - b, v), k = smoothstep(-50.0, 50.0, dot(q - b, normalize(u + v)));
	vec3 w = normalize(mix(u, v, k)), r = mix(q - a - u * s1, q - b - v * s2, k), f = normalize(ahead - w * dot(ahead, w));
	return vec4(mix(s1, l + s2, k), dot(r, f), dot(r, cross(w, f)), k);
}
