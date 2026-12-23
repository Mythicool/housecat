// The nose as a mesh of its own, because its nostrils need a much finer grid than the head.
const vec3 EYES = vec3(0.0, J_EYE.y, J_EYE.z);

float map(vec3 p) { return nose(p * 1000.0 - EYES) * 0.001; }

void paint(inout Point o) {
	vec3 h = o.p * 1000.0 - EYES;
	weight_of[B_HEAD] = 1.0;
	vec3 q = vec3(abs(h.x), h.yz);
	float deep = min(cone(q, vec3(2.5, -9.2, -31.0), vec3(3.0, -8.6, -25.0), 1.05, 0.8), cone(q, vec3(3.0, -9.0, -30.0), vec3(6.4, -9.4, -26.6), 0.62, 0.30));
	float hole = smoothstep(0.35, 0.0, deep) * smoothstep(0.0, 1.2, h.z + 29.3 - q.x * q.x * 0.05);
	o.color = vec4(clamp(hole, 0.0, 1.0), 0.0, 0.0, 1.0);
	o.along = vec3(0.0, -1.0, 0.0);
}
