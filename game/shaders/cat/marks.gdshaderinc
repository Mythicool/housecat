// Marks of the face that the shape and the shaders must agree about: nose, mouth, ears. Millimetres from the middle between the eyes,
// right side (x >= 0). The slit of the eye is in eye_shape.gdshaderinc.

// The leather of the nose.
float nose(vec3 h) {
	vec3 q = vec3(sqrt(h.x * h.x + 0.04), h.yz);
	float d = ell(q - vec3(0.0, -7.6, -24.6), vec3(5.2, 4.6, 5.0));
	d = smin(d, ell(q - vec3(4.0, -8.9, -24.0), vec3(3.0, 3.1, 4.4)), 0.7);                    // wings
	d = smin(d, cone(q, vec3(0.0, -10.8, -26.8), vec3(0.0, -16.2, -25.4), 1.9, 1.1), 0.5);     // down to the lip
	d = smax(d, -cone(q, vec3(0.0, -10.4, -30.0), vec3(0.0, -18.0, -27.1), 0.42, 0.55), 0.35);  // groove in the middle
	d = smax(d, -cone(q, vec3(2.5, -9.5, -30.4), vec3(3.4, -9.0, -25.4), 1.35, 0.9), 0.35);     // nostril
	return smax(d, -cone(q, vec3(3.4, -9.4, -29.4), vec3(6.6, -10.8, -26.8), 0.75, 0.35), 0.35);  // its slit, runs out and back
}

// Height of the line where the lips meet. It hangs a little under the whisker pads and rises to the corner of the mouth.
float mouth_line(vec3 q) {
	float pads = (min(q.x, 16.0) - 5.2) / 3.8;
	return -18.4 - 1.8 * exp(-pads * pads) + 2.4 * smoothstep(-17.0, -8.0, q.z);
}
const vec2 MOUTH_CORNER = vec2(-17.0, -8.0);       // y, z
float mouth_back(vec3 q) { return dot(q.yz - MOUTH_CORNER, vec2(0.40, 0.917)); }

// The ear is a curved leaf. In its own space y runs along the ear, z points out of the opening, x to the outer edge.
const vec3 EAR_FOOT = vec3(24.5, 14.0, 18.0);
const float EAR_LONG = 45.0;
mat3 ear_axes() {
	vec3 y = normalize(vec3(0.42, 0.90, 0.03));
	vec3 z = vec3(0.50, 0.0, -0.86);
	z = normalize(z - y * dot(z, y));
	return mat3(cross(z, y), y, z);
}
vec3 to_ear(vec3 h) { return (h - EAR_FOOT) * ear_axes(); }
// x: height over the middle of the leaf, positive in the opening. y: distance to its rim, negative inside.
vec2 ear_leaf(vec3 e) {
	float t = clamp(e.y / EAR_LONG, 0.0, 1.0);
	float w = 18.0 * pow(max(1.0 - pow(t, 1.8), 0.0), 0.80) + 0.4;
	float x = e.x - 1.8 * sin(3.14 * t), u = clamp(x / w, -1.1, 1.1);
	float deep = 13.0 * (1.0 - 0.85 * t * t), away = 2.0 * deep * u / w;
	return vec2((e.z + deep * (1.0 - u * u)) * inversesqrt(1.0 + away * away), max((abs(x) - w) * 0.85, e.y - EAR_LONG));
}

// How bare the skin is here: x: 1 on lids, nose and lips, y: 1 inside the ear. Worked out for every pixel, so the borders are sharp.
vec2 bare_at(vec3 h) {
	h.x = abs(h.x);
	vec3 e = h - vec3(18.0, 0.0, 0.0);
	float bald = 0.0, r = length(e);
	if (r < 15.0 && h.z < -3.0) {
		vec3 k = eye_space(e);
		vec2 u = k.xy / max(k.z, 2.0) * 10.5;
		float d = max(max(u.y - lid_up(u.x), lid_down(u.x) - u.y) * 0.75, abs(u.x + 0.2) - EYE_WIDE);
		bald = max(smoothstep(1.15, 0.75, d), step(r, 11.4));
	}
	if (h.z < -14.0) {
		bald = max(bald, smoothstep(0.75, 0.45, nose(h)));
		bald = max(bald, smoothstep(0.75, 0.40, abs(h.y - mouth_line(h))) * smoothstep(8.5, 7.0, h.x));
	}
	float ear = 0.0;
	if (h.y > 6.0 && h.z > 2.0) {
		vec3 a = to_ear(h);
		vec2 leaf = ear_leaf(a);
		ear = smoothstep(-0.35, 0.35, leaf.x) * step(leaf.x, 14.0) * step(leaf.y, 1.5) * step(-7.0, a.y) * step(a.z, 3.2);
	}
	return vec2(bald, ear);
}
