// Marks of the face that the shape and the shaders must agree about: nose, mouth, ears. Millimetres from the middle between the eyes,
// right side (x >= 0). The slit of the eye is in eye_shape.gdshaderinc.

// The leather of the nose: a flat shield with round edges, wide above, narrow at the lip. The nostrils are commas at its lower sides.
float nostril(vec3 q) {
	// A deep inlet with a much thinner slit running under the wing to the outside.
	float d = cone(q, vec3(3.05, -11.65, -30.2), vec3(3.85, -10.3, -24.8), 0.83, 0.67);
	d = smin(d, cone(q, vec3(3.35, -11.15, -28.6), vec3(4.75, -10.56, -27.9), 0.82, 0.53), 0.34);
	return smin(d, cone(q, vec3(4.65, -10.56, -27.9), vec3(7.25, -10.26, -26.5), 0.53, 0.26), 0.23);
}
float nose_outline(vec2 p) {
	p.x = abs(p.x);
	float d = p.y + 6.95 + 0.012 * p.x * p.x - 0.68 * smoothstep(0.0, 3.6, p.x);
	d = smax(d, dot(p - vec2(5.65, -7.25), vec2(0.89, 0.456)), 0.65);
	d = smax(d, dot(p - vec2(6.72, -9.4), vec2(0.94, -0.34)), 0.72);
	return smax(d, dot(vec2(sqrt(p.x * p.x + 0.90), p.y) - vec2(5.65, -11.8), vec2(0.55, -0.835)), 0.58);
}
float nose_solid(vec3 h) {
	vec2 p = vec2(abs(h.x), h.y);
	float d = nose_outline(p);
	float front = -29.9 + p.x * p.x * 0.043 + (p.y + 9.8) * (p.y + 9.8) * 0.056;
	front -= 0.62 * exp(-(p.x - 4.8) * (p.x - 4.8) * 0.45) * smoothstep(-6.5, -9.8, p.y);
	front += 0.19 * exp(-p.x * p.x * 1.6);
	d = smax(d, (front - h.z) * 0.94, 0.55);
	d = max(d, h.z + 18.0);
	vec3 q = vec3(p.x, h.yz);
	return smax(d, -cone(q, vec3(0.0, -10.5, -29.9), vec3(0.0, -15.6, -28.1), 0.19, 0.36), 0.22);     // groove in the middle
}
float nose(vec3 h) { return smax(nose_solid(h), -nostril(vec3(abs(h.x), h.yz)), 0.28); }

// The coat grows around the nose bed, even where a layer stands proud of the leather.
float nose_border(vec3 h) { return max(nose_outline(h.xy), h.z + 18.0); }

// Height of the line where the lips meet. It hangs a little under the whisker pads and rises to the corner of the mouth.
float mouth_line(vec3 q) {
	float pads = (min(q.x, 16.0) - 5.2) / 3.8;
	return -18.4 - 1.8 * exp(-pads * pads) + 1.1 * smoothstep(-17.0, -8.0, q.z);
}
const vec2 MOUTH_CORNER = vec2(-18.2, -8.0);       // y, z
float mouth_back(vec3 q) {
	// The lip turns in under the pad. End the cut inside the high-resolution
	// mouth grid so the cheek stays intact even at the widest yawn.
	float back = dot(q.yz - MOUTH_CORNER, vec2(0.40, 0.917));
	return smax(back, abs(q.x) - 20.3 + 0.010 * (q.z + 14.0) * (q.z + 14.0), 2.5);
}

// The ear is a curved leaf. In its own space y runs along the ear, z points out of the opening, x to the outer edge.
const vec3 EAR_FOOT = vec3(26.5, 14.0, 19.0);
const float EAR_LONG = 41.0;
mat3 ear_axes() {
	vec3 y = normalize(vec3(0.47, 0.88, 0.02));
	vec3 z = vec3(0.50, 0.0, -0.86);
	z = normalize(z - y * dot(z, y));
	return mat3(cross(z, y), y, z);
}
vec3 to_ear(vec3 h) { return (h - EAR_FOOT) * ear_axes(); }

// Two low ridges curve around the ear canal. Both taper away into the thin
// upper pinna. Use the same profile for the mesh, its shadow and the skin.
vec2 ear_folds(vec2 p) {
	float inner = p.x + 8.4 - 0.56 * p.y + 0.017 * p.y * p.y;
	float outer = p.x - 3.1 - 0.51 * p.y + 0.014 * p.y * p.y;
	vec2 ridges = smoothstep(vec2(3.1, 3.7), vec2(0.1), abs(vec2(inner, outer)));
	return ridges * smoothstep(-3.0, 6.0, p.y) * smoothstep(vec2(34.0, 31.0), vec2(11.0, 13.0), vec2(p.y));
}

// x: height over the middle of the leaf, positive in the opening. y: distance to its rim, negative inside.
vec2 ear_leaf(vec3 e) {
	float t = clamp(e.y / EAR_LONG, 0.0, 1.0);
	float w = max(18.0 * pow(max(1.0 - t * t, 0.0), 0.72) + 0.4 + 0.9 * min(e.y, 0.0), 0.35);
	float x = e.x - 1.8 * sin(3.14 * t), u = clamp(x / w, -1.1, 1.1);
	float deep = 13.0 * (1.0 - 0.85 * t * t), away = 2.0 * deep * u / w;
	float rim = max((abs(x) - w) * 0.85, e.y - EAR_LONG);
	float height = (e.z + deep * (1.0 - u * u)) * inversesqrt(1.0 + away * away);
	if (rim < 4.0 && e.y > -4.0 && e.y < 36.0) {
		vec2 folds = ear_folds(e.xy);
		height -= (1.44 * folds.x + 1.75 * folds.y) * smoothstep(0.0, -4.0, rim);
		// A small fold in the lower outside edge, just above the base.
		float pocket = smoothstep(4.1, 0.0, abs(e.y - 8.6 + 0.38 * (x - w))) * smoothstep(7.0, 14.0, x);
		rim += 0.63 * pocket;
		height += 0.74 * pocket;
	}
	return vec2(height, rim);
}

// How bare the skin is here: x: 1 on lids, nose and lips, y: 1 inside the ear. Worked out for every pixel, so the borders are sharp.
vec2 bare_at(vec3 h) {
	h.x = abs(h.x);
	vec3 e = h - vec3(18.0, 0.0, 0.0);
	float bald = 0.0, r = length(e) / EYE_BIG;
	if (r < 15.0 && h.z < -3.0) {
		vec3 k = eye_space(e);
		vec2 u = k.xy / max(k.z, 2.0) * 10.5;
		float d = smax(max(u.y - lid_up(u.x), lid_down(u.x) - u.y) * 0.75, abs(u.x + 0.2) - EYE_WIDE + 0.45, 0.8);
		bald = max(smoothstep(0.85, 0.45, d), step(r, 11.4));
	}
	if (h.z < -14.0 && h.x < 9.0 && h.y < -2.0 && h.y > -23.0) {
		bald = max(bald, smoothstep(0.22, -0.16, nose_border(h)));
		bald = max(bald, smoothstep(0.55, 0.25, abs(h.y - mouth_line(h))) * smoothstep(8.5, 7.0, h.x));
		bald = max(bald, smoothstep(0.42, 0.22, h.x) * step(h.y, -11.0) * step(mouth_line(h), h.y));
	}
	float ear = 0.0;
	if (h.y > 6.0 && h.z > 2.0 && h.x > 8.0) {
		vec3 a = to_ear(h);
		if (a.y > -7.0 && a.z < 3.2 && a.z > -16.0) {
			vec2 leaf = ear_leaf(a);
			ear = smoothstep(-0.35, 0.35, leaf.x) * step(leaf.x, 14.0) * step(leaf.y, 1.5);
		}
	}
	return vec2(bald, ear);
}

// How deep a place lies in the furrows between the toes, 0..1. p: rest place, millimetres. The paws stand at J_TOES and J_FOOT.
float toe_gap(vec3 p) {
	vec3 q = vec3(abs(p.x), p.yz) - (p.z < 0.0 ? vec3(33.0, 0.0, -93.0) : vec3(35.0, 0.0, 128.0));
	float w = mix(5.7, 7.6, smoothstep(-1.0, -14.0, q.z));
	float k = clamp(round(q.x / w), -1.0, 1.0);
	float z = q.z - 0.66 * k;
	float front = smoothstep(-5.0, -14.0, z) * mix(1.0, smoothstep(-23.0, -17.0, z), abs(k));
	return smoothstep(1.55, 0.18, abs(q.x - w * k)) * front * smoothstep(21.0, 13.5, p.y) * 0.77;
}
