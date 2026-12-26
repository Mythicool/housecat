// The great eye in the crack: where its lids are. Local space: -z is where the head looks (down into the hall), x runs along the crack, y is up for the one who looks. Metres.
// A place on the face is two angles seen from the middle of the ball: ax to the side, ay up.
const float BALL = 1.75;
const float MM = 12.0 / BALL;            // the ball of a person has a radius of 12 mm
const float WIDE = 1.02;                 // from the middle to the corner of the eye
uniform vec2 lids = vec2(0.0);           // upper and lower: 0 shut, 1 open, 1.3 torn open
uniform vec2 gaze = vec2(0.0);           // where the ball looks: to the side, up

float lid_line(float ax, float side) {
	float a = ax / WIDE + (side > 0.0 ? 0.10 : -0.06) * (1.0 - ax * ax / (WIDE * WIDE));
	float f = pow(max(1.0 - a * a, 0.0), 0.66);
	return side > 0.0 ? mix(-0.23, 0.44, lids.x) * f : mix(-0.10, -0.35, lids.y) * f;          // shut, they lie on each other
}

// From two angles to a place, h above the ball. Beside the eye the face gets flat.
vec3 face_place(float ax, float ay, float h) {
	float bx = clamp(ax, -1.0, 1.0), by = clamp(ay, -0.95, 0.95), r = BALL + h;
	float dx = abs(ax) - abs(bx), dy = abs(ay) - abs(by);
	vec3 p = r * vec3(sin(bx) * cos(by), sin(by), -max(cos(bx) * cos(by), 0.50));          // never so far back that the shadow box of air.gd stands before it
	return p + vec3(sign(ax) * dx * 2.6, sign(ay) * dy * 2.0, -0.55 * dx - 0.55 * dy);
}

mat3 gaze_axes() {
	float a = gaze.x, b = gaze.y;
	mat3 side = mat3(vec3(cos(a), 0.0, -sin(a)), vec3(0.0, 1.0, 0.0), vec3(sin(a), 0.0, cos(a)));
	mat3 up = mat3(vec3(1.0, 0.0, 0.0), vec3(0.0, cos(b), sin(b)), vec3(0.0, -sin(b), cos(b)));
	return side * up;
}

// So much the cornea stands out of the ball there. A lid that slides over it has to bulge, and one sees the eye move behind it.
float cornea_lift(float ax, float ay) {
	vec3 d = vec3(sin(ax) * cos(ay), sin(ay), -cos(ax) * cos(ay)) * gaze_axes();
	float along = 5.35 * max(-d.z, 0.0);
	return d.z < -0.7 ? max(along + sqrt(max(along * along - 5.35 * 5.35 + 7.8 * 7.8, 0.0)) - 12.0, 0.0) / MM : 0.0;
}
