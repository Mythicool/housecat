// The slit between the lids, shared by the shape of the skin and by the shaders that close the lids. Millimetres.
// e: from the middle of the right eye, x to the outside, y up, z back.
const float EYE_OUT = 0.10;        // the eyes look this much outwards (radians)
const float EYE_TILT = 0.12;       // the outer corner stands higher
const float EYE_WIDE = 10.2;

vec3 eye_space(vec3 e) {
	float s = sin(EYE_OUT), c = cos(EYE_OUT);
	e = vec3(c * e.x + s * e.z, e.y, c * e.z - s * e.x);
	s = sin(EYE_TILT);
	c = cos(EYE_TILT);
	return vec3(c * e.x + s * e.y, c * e.y - s * e.x, -e.z);       // x outer corner, y up, z ahead
}
vec3 eye_space_back(vec3 k) {
	float s = sin(EYE_TILT), c = cos(EYE_TILT);
	vec3 e = vec3(c * k.x - s * k.y, s * k.x + c * k.y, -k.z);
	s = sin(EYE_OUT);
	c = cos(EYE_OUT);
	return vec3(c * e.x - s * e.z, e.y, c * e.z + s * e.x);
}
float lid_up(float u) { float s = clamp((u + 0.2) / EYE_WIDE, -1.0, 1.0); return 6.7 * pow(1.0 - s * s, 0.60) * (1.0 + 0.07 * s); }
float lid_down(float u) { float s = clamp((u + 0.2) / EYE_WIDE, -1.0, 1.0); return -6.6 * pow(1.0 - s * s, 0.72) * (1.0 - 0.10 * s) - 1.5 * smoothstep(-5.0, -10.0, u); }
