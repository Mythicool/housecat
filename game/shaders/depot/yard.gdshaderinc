// The night outside: one sodium lamp, sky full of snow. Light for everything behind the doors.
#ifndef YARD_KNOWN
#define YARD_KNOWN
const vec3 YARD_LAMP = vec3(-55.9, 5.6, 28.6);
vec3 yard_light(vec3 p, vec3 n) {
	vec3 d = YARD_LAMP * vec3(1.0, 0.0, 1.0) + vec3(0.0, -1.0, 0.0) - p;
	float r2 = dot(d, d);
	return vec3(0.030, 0.034, 0.048) * (0.65 + 0.35 * n.y) + vec3(1.0, 0.58, 0.26) * max(0.4 + 0.6 * dot(d, n) / sqrt(r2 + 0.5), 0.0) * 3.2 / (r2 + 22.0);
}
#endif
