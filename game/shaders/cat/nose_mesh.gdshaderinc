// The nose as a mesh of its own, because its nostrils need a much finer grid than the head.
const vec3 EYES = vec3(0.0, J_EYE.y, J_EYE.z);

float map(vec3 p) { return nose(p * 1000.0 - EYES) * 0.001; }

void paint(inout Point o) {
	vec3 h = o.p * 1000.0 - EYES;
	weight_of[B_HEAD] = 1.0;
	float hole = smoothstep(0.30, 0.0, nostril(vec3(abs(h.x), h.yz))) * smoothstep(0.1, 1.1, h.z + 28.7 - h.x * h.x * 0.032);
	o.color = vec4(clamp(hole, 0.0, 1.0), 0.0, 0.0, 1.0);
	o.along = vec3(0.0, -1.0, 0.0);
}
