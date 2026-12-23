// Marks of the face, shared by the shape (GLSL for SdfMesher) and by the skin shader. Plain GLSL.
// Millimetres from the middle between the eyeballs: x to the right of the human, y up, -z ahead. Functions with a "q" want x >= 0 (one side).
const float EYE_X = 31.0;
const float BALL = 12.0;                 // radius of the eyeball
const float LID = 1.75;                  // thickness of the lids

// Where a point lies on the eyeball: x along the slit (+ = outwards), y up, both in millimetres along the ball.
vec2 on_ball(vec3 e) { return vec2(atan(e.x, -e.z), atan(e.y, length(e.xz))) * (BALL + 1.0); }

// The edges of the lids of a relaxed eye. u: along the slit, -15.4 inner corner .. 15.0 outer corner.
const float SLIT_IN = -15.4;
const float SLIT_OUT = 15.0;
float slit_t(float u) { return clamp((u - SLIT_IN) / (SLIT_OUT - SLIT_IN), 0.0, 1.0); }
float lid_up(float u) { float t = slit_t(u); return mix(-1.7, 1.5, t) + 4.2 * pow(max(4.0 * pow(t, 0.86) * (1.0 - pow(t, 0.86)), 0.0), 0.66); }
float lid_down(float u) { float t = slit_t(u); return mix(-1.7, 1.5, t) - 5.0 * pow(max(4.0 * pow(t, 1.12) * (1.0 - pow(t, 1.12)), 0.0), 0.78); }
// The fold of the upper lid.
float lid_fold(float u) { return lid_up(u) + mix(3.4, 4.6, slit_t(u)); }

// Height of the line between the lips, from the middle (x = 0) to the corner (x = 25). The corners go up a little.
const float MOUTH = 25.5;
float mouth_y(float x) { float t = clamp(x / MOUTH, 0.0, 1.0); return -68.6 - 0.9 * exp(-x * x / 9.0) + 0.9 * sin(3.0 * t) * t * (1.0 - t) + 3.1 * t * t * t; }
// Teeth and lips stand on an arch.
float arch_z(float x) { return 0.0165 * x * x; }

// 1 on the red of the lips. q: one side.
float lip_red(vec3 q) {
	float t = clamp(q.x / MOUTH, 0.0, 1.0), y = q.y - mouth_y(q.x);
	float up = 7.0 * pow(max(1.0 - t, 0.0), 0.62) * (1.0 - 0.17 * exp(-q.x * q.x / 12.0)) - 0.2;
	float down = 8.6 * pow(max(1.0 - t * t, 0.0), 0.72) - 0.2;
	return smoothstep(0.5, -0.5, max(y - up, -y - down)) * step(q.x, MOUTH + 1.0) * step(q.z, 4.0);
}

// The middle line of an eyebrow and its half height. x: from the nose outwards, 9 .. 53.
float brow_t(float x) { return clamp((x - 9.5) / 43.0, 0.0, 1.0); }
float brow_y(float x) { float t = brow_t(x); return 17.2 + 7.2 * sin(2.25 * t) - 3.6 * t * t; }
float brow_wide(float x) { float t = brow_t(x); return mix(4.0, 1.3, t * t) * smoothstep(0.0, 0.10, t + 0.04); }

// How far inside the hairline a point of the head lies, millimetres. The same as HumanHair.scalp.
float scalp(vec3 h) {
	float front = h.y - mix(mix(63.0, 33.0, smoothstep(-14.0, 40.0, h.z)), -16.0, smoothstep(42.0, 55.0, h.z));
	float line = mix(front, h.y + 74.0, smoothstep(90.0, 104.0, h.z));
	float ear = (length(vec2((h.y + 9.0) / 34.0, (h.z - 87.0) / 18.0)) - 1.0) * 18.0;
	return min(line, abs(h.x) > 40.0 ? ear : 99.0);
}
