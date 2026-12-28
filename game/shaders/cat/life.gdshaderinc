// What lives in the skin between the bones: lids, breath, raised fur. Used by the vertex step of skin, coat and guard hairs.
#include "eye_shape.gdshaderinc"
#include "flow.gdshaderinc"
uniform mat4 head_now = mat4(1.0);       // from the rest place of the head to where it is now
uniform vec2 lids = vec2(0.0);           // left, right: -0.3 wide open, 0 normal, 1 closed
uniform float breath = 0.0;              // 0 empty .. 1 full
uniform float jaw_open = 0.0;            // bend the lip corners in a wide yawn
uniform float puff = 0.0;                // 0 calm .. 1 every hair stands up
uniform float wet = 0.0;
uniform float powder = 0.0;              // 0 .. 1 snow that hangs in the tips of the hair
uniform vec4 collar = vec4(0.0);         // xyz: axis of the collar, w: 1 = the cat wears it
uniform vec3 collar_at = vec3(0.0);      // its middle, millimetres
const vec3 EYE_AT = vec3(18.0, 288.0, -234.0);        // the joint "eye_r" in cat_body_bones.gd

// Moves the lids in the rest pose. rest: metres. Returns the new place, "turn" is the turn about the axis of the lids.
vec3 close_lids(vec3 rest, out vec3 axis, out float turn) {
	turn = 0.0;
	axis = vec3(1.0, 0.0, 0.0);
	float side = rest.x < 0.0 ? -1.0 : 1.0, shut = rest.x < 0.0 ? lids.x : lids.y;
	vec3 e = rest * 1000.0 * vec3(side, 1.0, 1.0) - EYE_AT;
	float r = length(e) / EYE_BIG;
	if (r > 22.0 || abs(shut) < 0.002) return rest;
	vec3 k = eye_space(e);
	if (k.z < 0.0) return rest;
	float u = k.x / max(k.z, 2.0) * 10.5, a = atan(k.y, k.z);
	float up = atan(lid_up(u), 10.5), down = atan(lid_down(u), 10.5), line = mix(down, up, 0.22);
	float to;
	// the round rims of the lids stand a little behind the ideal line, so the lids aim past each other
	if (a > line) to = a > 1.25 ? a : mix(mix(up, line - 0.14, shut), 1.25, (a - up) / (1.25 - up));
	else to = a < -1.15 ? a : mix(mix(down, line + 0.09, shut), -1.15, (a - down) / (-1.15 - down));
	// Pin both ends of the blink. Without this falloff the bridge of the nose
	// also rolls about the eye and folds over the fur beside the tear duct.
	turn = (to - a) * smoothstep(18.0, 13.2, r) * smoothstep(EYE_WIDE + 2.3, EYE_WIDE - 0.8, abs(u + 0.2));
	// Travel over the corneal bulge, with the upper lid just outside the lower lid.
	float bulge = smoothstep(14.5, 12.0, r) * smoothstep(9.5, 5.0, abs(u)) * smoothstep(0.75, 0.2, abs(to));
	float over = 1.0 + (a > line ? 0.115 : 0.085) * clamp(shut, 0.0, 1.0) * bulge;
	float s = sin(turn), c = cos(turn);
	k = vec3(k.x, c * k.y + s * k.z, c * k.z - s * k.y) * over;
	axis = normalize(eye_space_back(vec3(1.0, 0.0, 0.0)) * vec3(side, 1.0, 1.0)) * side;      // + lifts what points ahead
	return (eye_space_back(k) + EYE_AT) * vec3(side, 1.0, 1.0) * 0.001;
}

vec3 spin(vec3 v, vec3 axis, float a) { float c = cos(a); return v * c + cross(axis, v) * sin(a) + axis * dot(axis, v) * (1.0 - c); }

// v, n, t: the skinned place, normal and lie of the fur. Returns how far a lid is turned here (radians).
float live(vec3 rest, float on_head, inout vec3 v, inout vec3 n, inout vec3 t) {
	float turn = 0.0;
	if (on_head > 0.5) {
		vec3 axis;
		vec3 to = close_lids(rest, axis, turn);
		if (turn != 0.0) {
			v += mat3(head_now) * (to - rest);
			axis = normalize(mat3(head_now) * axis);
			n = spin(n, axis, turn);
			t = spin(t, axis, turn);
		}
		if (jaw_open > 0.06 && rest.y < 0.277 && rest.z < -0.229) {
			// Share of the jaw rotation at the lip, measured in moving head space.
			// Roll the corners in and stretch the cheeks as the jaw drops.
			vec3 h = rest * 1000.0 - vec3(0.0, EYE_AT.yz);
			float side = smoothstep(2.5, 11.5, abs(h.x)), corner = smoothstep(8.5, 15.5, abs(h.x));
			float lip = smoothstep(23.0, 14.0, abs(h.x)) * smoothstep(5.0, -9.0, h.z);
			lip *= smoothstep(-11.0, -17.0, h.y) * smoothstep(-34.0, -24.0, h.y);
			vec3 still = (head_now * vec4(rest, 1.0)).xyz;
			float a = 0.85 * jaw_open;
			float travel = (26.0 - h.z) * sin(a) + (h.y + 12.0) * (1.0 - cos(a));
			float fall = clamp(dot(still - v, head_now[1].xyz) * 1000.0 / max(travel * dot(head_now[1].xyz, head_now[1].xyz), 0.5), 0.0, 1.0);
			float fold = 4.0 * fall * (1.0 - fall);
			// Let the corner recede without pulling the chin to a point.
			vec3 cup = vec3(h.x * (0.09 * fold - 0.10 * fall - 0.18 * corner * (1.0 - fall)),
					mix(-0.95, 3.1, side) * fall - 3.5 * corner * (1.0 - fall),
					side * (4.2 * fold + 0.8 * fall + 2.4 * corner));
			v += mat3(head_now) * cup * (0.001 * lip * smoothstep(0.06, 0.63, jaw_open));
		}
	}
	vec3 c = (rest - vec3(0.0, 0.165, -0.005)) / vec3(0.07, 0.06, 0.09);
	v += n * breath * 0.0028 * exp(-dot(c, c));
	return abs(turn);
}

float press(float s) { return mix(0.12, 1.0, s > 0.0 ? smoothstep(3.0, 24.0, s) : smoothstep(-3.0, -13.0, s)); }      // longer on the side of the head

// The collar presses the fur down. Returns how much of its length is left. rest: metres.
float pressed(vec3 rest) { return mix(1.0, press(dot(rest * 1000.0 - collar_at, collar.xyz)), collar.w); }

// Angle between hair and skin at the root and at the tip, radians. flat_: 0 plush .. 1 lies close to the skin.
vec2 rise_of(float flat_, float on_head) {
	vec2 a = mix(vec2(1.10, 0.60), vec2(0.40, 0.15), flat_);
	return mix(mix(a, a * 0.55, wet), vec2(1.50, 1.35), puff * (1.0 - on_head * 0.6));
}

const vec3 SNOW = vec3(0.86, 0.90, 0.95);
// Snow in the coat: legs and belly first, then the back and the top of the head, always in clots. rest: metres, h: height on the hair 0..1, clot: two numbers 0..1 of a noise, wide and fine.
float snow_on(vec3 rest, float on_head, float h, vec2 clot) {
	float low = smoothstep(0.165, 0.060, rest.y), top = on_head > 0.5 ? smoothstep(0.306, 0.330, rest.y) * 0.9 : smoothstep(0.215, 0.262, rest.y) * smoothstep(-0.175, -0.095, rest.z);      // not on the throat
	float much = powder * (0.10 + 0.95 * max(low, top * 0.75));
	return smoothstep(1.02 - much, 1.20 - much, clot.x * 0.75 + clot.y * 0.35) * smoothstep(0.25, 0.75, h);
}
