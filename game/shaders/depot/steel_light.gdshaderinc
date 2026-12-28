// The light of the hall for every surface in it, instead of probes: islands of lamp light lie on the floor and go out again from there, a skylight gives faint blue, and the lanes between are never black.
// Worked out from the places of the islands, so it costs no picture. src/depot/light.gd knows the same numbers (tests/t_depot_hall.gd compares them).
// An own shader of a part:  #include "res://shaders/depot/steel_light.gdshaderinc"  and in fragment()  IRRADIANCE = vec4(hall_light(place, normal), 1.0); RADIANCE = vec4(hall_mirror(place, mirrored, roughness), 1.0);
// Load it only after Steel.need_light().
#ifndef HALL_KNOWN
#define HALL_KNOWN
const vec3 HALL_MID = vec3(-39.0, 0.0, 0.0);
const int HALL_ISLES = 9;
// x, z in hall numbers, radius, power: stage, grid, packing, city, pool, fits, den, gate, control room
const vec4 HALL_ISLE[9] = { vec4(0.0, 3.0, 6.0, 1.0), vec4(11.2, 0.0, 7.0, 1.0), vec4(11.0, -13.0, 4.8, 0.95), vec4(-11.0, 5.5, 5.5, 0.62), vec4(-12.5, -9.0, 3.8, 0.70), vec4(11.0, 13.2, 3.8, 0.62), vec4(0.0, -18.7, 2.6, 0.42), vec4(-14.0, 19.0, 2.4, 0.30), vec4(-0.5, -15.0, 2.6, 0.22) };
const vec3 HALL_TINT[9] = { vec3(1.0, 0.90, 0.76), vec3(1.0, 0.96, 0.90), vec3(1.0, 0.83, 0.62), vec3(1.0, 0.89, 0.74), vec3(1.0, 0.87, 0.70), vec3(1.0, 0.79, 0.55), vec3(1.0, 0.66, 0.36), vec3(1.0, 0.60, 0.28), vec3(0.72, 0.94, 1.0) };
const float HALL_GAIN = 1.0;
global uniform vec4 depot_light;          // x: how bright the lamps are, 0..1. y: the yellow lamps turn, 0..1

// Light from all sides onto n at p. Linear, the same measure as sky_up of the house.
vec3 hall_light(vec3 p, vec3 n) {
	vec3 q = p - HALL_MID;
	vec3 lamps = vec3(0.0);
	for (int i = 0; i < HALL_ISLES; i++) {
		vec4 c = HALL_ISLE[i];
		vec3 d = vec3(c.x, 0.0, c.y) - q;
		float r2 = dot(d, d), R2 = c.z * c.z;
		float f = max(0.30 + 0.70 * dot(d, n) / sqrt(r2 + 0.6), 0.0);
		lamps += HALL_TINT[i] * (c.w * f * R2 * 0.34 / (r2 + R2 * 0.55));
	}
	// the sheet of the roof throws a little of it back, so what looks up is never the darkest
	lamps += vec3(0.030, 0.029, 0.027) * (0.60 + 0.40 * n.y);
	lamps *= mix(1.0, 0.26, smoothstep(2.5, 11.0, q.y));          // the lamps hang below the roof: what is above them gets only what the floor throws back
	vec3 s = vec3(clamp(q.x, -1.5, 1.5), 12.5, clamp(q.z, -14.0, 6.0)) - q;
	float s2 = dot(s, s);
	vec3 sky = vec3(0.34, 0.51, 0.82) * (0.27 + 0.73 * max(dot(s, n) / sqrt(s2 + 0.01), 0.0)) * 15.0 / (s2 + 88.0);
	return (lamps * depot_light.x + sky + vec3(0.007, 0.009, 0.013) + vec3(0.05, 0.026, 0.004) * depot_light.y) * HALL_GAIN;
}

// What a smooth surface sees of the hall when it looks along d: the islands on the floor, the lit window of the control room, the open door, the skylight, dark steel.
vec3 hall_mirror(vec3 p, vec3 d, float ro) {
	vec3 dull = hall_light(p, d);
	if (ro > 0.66) return dull;
	vec3 q = p - HALL_MID;
	float blur = ro * ro * 1.5 + 0.010;
	vec3 seen = vec3(0.012, 0.012, 0.014);
	// the wall that the ray meets
	vec2 to = vec2((d.x > 0.0 ? 18.0 : -18.0) - q.x, (d.z > 0.0 ? 21.0 : (abs(q.x) < 5.0 && q.z > -16.5 ? -16.5 : -21.0)) - q.z) / (abs(d.xz) + 1e-4) * vec2(d.x > 0.0 ? 1.0 : -1.0, d.z > 0.0 ? 1.0 : -1.0);
	float t = min(to.x, to.y);
	vec3 h = q + d * t;
	if (h.y > 0.0 && h.y < 12.5) {
		float s = blur * t + 0.04;
		if (to.y < to.x) {
			if (d.z < 0.0) {
				vec2 o = abs(h.xy - vec2(-0.5, 5.9)) - vec2(4.4, 1.25);
				seen += vec3(0.62, 0.80, 0.78) * smoothstep(s, -s, o.x) * smoothstep(s, -s, o.y) * depot_light.x;
				o = abs(h.xy - vec2(0.0, 1.6)) - vec2(3.9, 1.7);
				seen += vec3(0.45, 0.20, 0.05) * smoothstep(s, -s, o.x) * smoothstep(s, -s, o.y) * depot_light.x;
			} else {
				vec2 o = abs(h.xy - vec2(-14.0, 1.6)) - vec2(1.6, 1.6);
				seen += vec3(0.75, 0.38, 0.12) * smoothstep(s, -s, o.x) * smoothstep(s, -s, o.y);
			}
		}
		seen += hall_light(h + HALL_MID, vec3(0.0, 0.0, d.z > 0.0 ? -1.0 : 1.0)) * 0.35;
	} else if (h.y <= 0.0) {
		t = -q.y / min(d.y, -1e-4);
		h = q + d * t;
		for (int i = 0; i < 8; i++) {
			vec4 c = HALL_ISLE[i];
			float r = length(h.xz - c.xy) / c.z;
			seen += HALL_TINT[i] * c.w * 0.30 * smoothstep(1.25, 0.55, r) * depot_light.x;
		}
	} else {
		t = (12.5 - q.y) / max(d.y, 1e-4);
		h = q + d * t;
		float s = blur * t + 0.05;
		seen += vec3(0.07, 0.10, 0.16) * smoothstep(1.5 + s, 1.5 - s, abs(h.x)) * smoothstep(10.0 + s, 10.0 - s, abs(h.z + 4.0));
	}
	return mix(seen * HALL_GAIN, dull, smoothstep(0.36, 0.66, ro));
}
#endif
