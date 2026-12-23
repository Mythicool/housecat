// What the face does: lids, brows and lips move by a formula in the rest pose. Skin, brows and lashes share it, so they never part. h: millimetres from the middle between the eyes.
#include "face.gdshaderinc"
uniform vec2 lids = vec2(0.0);           // left, right: -0.4 wide open, 0 normal, 1 shut
uniform vec2 brow_up = vec2(0.0);        // left, right: -1 down .. 1 up
uniform float brow_in = 0.0;             // 0 .. 1 the inner ends come together (worry, anger)
uniform float smile = 0.0;               // -1 .. 1
uniform float pucker = 0.0;              // 0 .. 1 lips round, as for "oo"
uniform float part = 0.0;                // 0 .. 1 the upper lip goes up, teeth show
uniform mat4 head_now = mat4(1.0);       // from the rest pose to where the head is now, in the space of the skeleton

float fall(float d, float w) { d /= w; return exp(-d * d); }

vec3 move_lids(vec3 h) {
	float s = h.x < 0.0 ? -1.0 : 1.0, shut = h.x < 0.0 ? lids.x : lids.y;
	if (shut == 0.0 && smile <= 0.0) return h;
	vec3 e = vec3(abs(h.x) - EYE_X, h.yz);
	if (e.z > 4.0 || length(e) > BALL + 12.0) return h;
	vec2 u = on_ball(e);
	float up = lid_up(u.x), down = lid_down(u.x), line = mix(down, up, 0.12), mid = (up + down) * 0.5;
	float squint = max(smile, 0.0) * 0.16 * (1.0 - clamp(shut, 0.0, 1.0));
	float move = u.y > mid ? (line - up) * shut * smoothstep(up + 11.0, up - 0.5, u.y) : (line - down) * (clamp(shut, -0.2, 1.0) + squint * 3.0) * smoothstep(down - 8.0, down + 0.5, u.y);
	move *= smoothstep(SLIT_IN - 4.0, SLIT_IN + 3.0, u.x) * smoothstep(SLIT_OUT + 6.0, SLIT_OUT - 3.0, u.x) * smoothstep(BALL + 11.0, BALL + 4.0, length(e));
	float a = move / (BALL + 1.0), c = cos(a), n = sin(a);
	e = vec3(e.x, c * e.y - n * e.z, c * e.z + n * e.y);
	// a lid that lies on the ball stays on it
	return vec3((e.x + EYE_X) * s, e.yz);
}

vec3 move_face(vec3 h) {
	if (h.z > 45.0 || h.y < -125.0) return h;
	float s = h.x < 0.0 ? -1.0 : 1.0, x = abs(h.x);
	vec3 d = vec3(0.0);
	float front = smoothstep(30.0, 5.0, h.z);
	float raise = (h.x < 0.0 ? brow_up.x : brow_up.y) * smoothstep(-3.0, 3.0, h.x * s);
	float at_brow = smoothstep(8.0, 19.0, h.y) * smoothstep(62.0, 26.0, h.y) * front;
	d.y += at_brow * (raise * 5.0 - brow_in * 3.2 * fall(x - 10.0, 17.0));
	d.x -= at_brow * brow_in * 2.6 * fall(x - 17.0, 12.0);
	vec3 corner = vec3(MOUTH, -66.5, -10.0);
	float at = exp(-dot(vec3(x, h.yz) - corner, vec3(x, h.yz) - corner) / (15.0 * 15.0));
	d += vec3(3.6, 4.2, 2.2) * at * smile;
	vec3 cheek = vec3(x, h.yz) - vec3(40.0, -33.0, -6.0);
	d += vec3(0.8, 3.0, -1.8) * exp(-dot(cheek, cheek) / (19.0 * 19.0)) * max(smile, 0.0);
	float lips = fall(h.y + 69.0, 13.0) * smoothstep(36.0, 20.0, x) * smoothstep(14.0, -6.0, h.z);
	d.x -= x * 0.30 * pucker * lips;
	d.z -= 4.2 * pucker * lips * fall(x, 18.0);
	d.y += part * 2.4 * lips * step(mouth_y(x), h.y) * fall(x, 20.0);
	return h + vec3(d.x * s, d.yz);
}

// Moves a point of the head and turns its normal along. rest: metres in the rest pose, v and n: already where the bones have put them.
void live_face(vec3 rest, vec3 rest_n, inout vec3 v, inout vec3 n) {
	vec3 mid = vec3(0.0, 1606.0, -78.0), h = rest * 1000.0 - mid;
	vec3 to = move_face(move_lids(h));
	vec3 by = to - h;
	if (dot(by, by) < 1e-7) return;
	vec3 t = normalize(cross(rest_n, abs(rest_n.y) < 0.8 ? vec3(0.0, 1.0, 0.0) : vec3(1.0, 0.0, 0.0))), b = cross(rest_n, t);
	vec3 m = cross(move_face(move_lids(h + t * 0.4)) - to, move_face(move_lids(h + b * 0.4)) - to);
	mat3 turn = mat3(head_now);
	v += turn * by * 0.001;
	if (dot(m, m) > 1e-8) n = normalize(turn * (normalize(m) * sign(dot(m, rest_n))) + (n - turn * rest_n));
}
