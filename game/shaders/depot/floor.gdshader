shader_type spatial;
// The floor of the hall: power-floated concrete with everything that has happened to it. Saw cuts, painted lanes that are rubbed off where all walk, arcs of rubber, wet by the open door.
// All places are hall numbers of docs/depot/PLAN.md, metres.
#include "res://shaders/depot/steel_light.gdshaderinc"
#include "res://shaders/house/package_ink.gdshaderinc"
uniform sampler2D stone_col : source_color, filter_linear_mipmap_anisotropic, repeat_enable, hint_default_white;
uniform sampler2D stone_relief : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D wear_map : filter_linear_mipmap_anisotropic, repeat_enable;
varying vec2 at;

void vertex() { at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz - HALL_MID.xz; }

float band(float d, float half_, float aa) { return 1.0 - smoothstep(half_ - aa, half_ + aa, abs(d)); }
float box_line(vec2 p, vec2 mid, vec2 half_, float wide, float aa) {
	vec2 d = abs(p - mid) - half_;
	return band(max(d.x, d.y), wide, aa);
}
// two tyres along an arc: c = middle, r = radius, from and to = the part of the circle
float tyres(vec2 p, vec2 c, float r, float from, float to, float aa) {
	vec2 q = p - c;
	float l = length(q);
	if (abs(l - r) > 0.8) return 0.0;
	float a = atan(q.y, q.x), along = smoothstep(from, from + 0.25, a) * smoothstep(to, to - 0.35, a);
	float track = abs(l - r) - 0.46;
	float ink = band(track, 0.055, aa + 0.012);
	if (ink < 0.001) return 0.0;
	// Two circumferential grooves and staggered shoulders in the rubber
	// transfer. Resolve the whole tread as a grey streak at grazing angles.
	float detail = 1.0 - smoothstep(0.002, 0.014, aa);
	float notch = abs(fract(a * l / 0.085 + track * 3.0) - 0.5);
	float gaps = band(abs(track) - 0.021, 0.004, aa) * 0.57;
	gaps += smoothstep(0.022, 0.044, abs(track)) * (1.0 - smoothstep(0.05, 0.16, notch)) * 0.62;
	return along * ink * mix(1.0, 0.8, step(r, l)) * mix(0.85, 1.0 - gaps, detail);
}

// The open loading bay in a puddle. Replace the broad orange reflection of
// the yard with the dark hold, steel uprights and running lights in front of
// it. Project only the near, wet floor toward the back of the van.
vec3 dock_reflection(vec3 yard, vec2 p, vec3 ray, float rough, float wet) {
	if (p.x > -9.5 || p.y < 15.0 || ray.z <= 0.01 || wet <= 0.0) return yard;
	float distance_z = (21.32 - p.y) / ray.z;
	vec2 hit = vec2(abs(p.x + 14.0 + distance_z * ray.x), distance_z * ray.y);
	float blur = clamp(rough * distance_z * 0.86, 0.04, 0.65);
	float body = 1.0 - smoothstep(-blur, blur, max(hit.x - 1.065, hit.y - 2.08));
	float opening = 1.0 - smoothstep(-blur, blur, max(hit.x - 0.89, hit.y - 1.89));
	vec3 hold = mix(vec3(0.15, 0.105, 0.075), vec3(0.72, 0.68, 0.59), smoothstep(0.22, 1.70, hit.y));
	vec3 van = mix(vec3(0.52, 0.49, 0.45), hold, opening) * (0.3 + depot_light.x * 0.7);
	vec2 delta = max(abs(hit - vec2(0.984, 0.648)) - vec2(0.038, 0.113), vec2(0.0));
	float lens = 1.0 - smoothstep(0.0, 1.0, length(delta / (vec2(0.035, 0.09) + blur)));
	return mix(yard, van, body * wet) + vec3(1.65, 0.06, 0.016) * lens * wet / (1.0 + blur * 4.0);
}

void fragment() {
	vec2 p = at;
	float aa = max(max(fwidth(p.x), fwidth(p.y)) * 0.6, 0.0006);
	mat2 turn = mat2(vec2(0.80, 0.60), vec2(-0.60, 0.80));
	vec2 u1 = p / 2.4, u2 = turn * p / 3.7 + 0.37;
	vec4 slow = texture(wear_map, p / 17.0), mid = texture(wear_map, turn * p / 5.3), near = texture(wear_map, p / 1.4);
	float swap = smoothstep(0.40, 0.60, mid.g);
	vec3 a = mix(texture(stone_col, u1).rgb, texture(stone_col, u2).rgb, swap);
	vec4 r = mix(texture(stone_relief, u1), texture(stone_relief, u2), swap);
	vec2 tilt = (r.xy * 2.0 - 1.0) / 3.0 * 0.55;
	float ro = r.z;
	a *= mix(0.72, 1.12, slow.g) * mix(0.90, 1.06, mid.g);
	// each field between the cuts was poured on another day
	vec2 field = vec2(6.0, 5.25), cell = floor((p + vec2(3.0, 2.625)) / field), joint = abs(fract((p + vec2(3.0, 2.625)) / field) - 0.5) * field;
	a *= 0.92 + 0.14 * fract(sin(dot(cell, vec2(12.99, 78.23))) * 43758.5);
	float cut = field.x * 0.5 - joint.x, cut2 = field.y * 0.5 - joint.y, d = min(cut, cut2);
	float spall = 0.012 * smoothstep(0.62, 0.80, near.r);

	// --- paint. It goes first where wheels and feet pass, and in flakes
	float rubbed = smoothstep(0.42, 0.72, near.r * 0.55 + mid.r * 0.35 + slow.g * 0.22);
	vec3 paint = vec3(0.0);
	float on = 0.0;
	float yellow = max(box_line(p, vec2(0.0, -0.35), vec2(16.72, 15.95), 0.05, aa), box_line(p, vec2(0.0, 5.0), vec2(1.15), 0.05, aa));
	yellow = max(yellow, band(length(p - vec2(-12.5, -9.0)) - 3.45, 0.05, aa));
	yellow = max(yellow, band(abs(p.y - 17.6), 0.05, aa) * step(abs(p.x), 17.9));
	for (int i = 0; i < 4; i++) {          // before each door a lane, and its number
		float x = i == 0 ? -14.0 : i == 1 ? -8.0 : i == 2 ? 8.0 : 14.0;
		if (abs(p.x - x) > 2.2 || p.y < 16.0) continue;
		yellow = max(yellow, band(abs(p.x - x) - 1.75, 0.05, aa) * step(17.6, p.y));
	}
	paint = mix(paint, vec3(0.62, 0.38, 0.030), yellow);
	on = max(on, yellow);
	float white = max(box_line(p, vec2(11.0, -13.5), vec2(5.35, 2.85), 0.04, aa), box_line(p, vec2(11.25, 13.25), vec2(5.1, 2.1), 0.04, aa));
	white = max(white, box_line(p, vec2(-11.1, 4.5), vec2(4.95, 7.4), 0.04, aa));
	// the squares of the movers: crosses at the corners, a coded sticker in the middle
	vec2 g = p - vec2(6.0, -9.0);
	if (g.x > -0.2 && g.y > -0.2 && g.x < 10.7 && g.y < 18.2) {
		vec2 q = fract(g / 1.5 + 0.5) * 1.5 - 0.75;
		white = max(white, max(band(q.x, 0.012, aa) * step(abs(q.y), 0.09), band(q.y, 0.012, aa) * step(abs(q.x), 0.09)));
		q = fract(g / 1.5) * 1.5 - 0.75;
		vec2 id = floor(g / 1.5);
		if (max(abs(q.x), abs(q.y)) < 0.075 && all(lessThan(id, vec2(7.0, 12.0))) && id.x >= 0.0 && id.y >= 0.0) {
			vec2 bit = floor((q + 0.06) / 0.015);
			float ink = max(abs(q.x), abs(q.y)) < 0.06 ? step(0.5, fract(sin(dot(bit + id * 17.0, vec2(12.9, 78.2))) * 43758.5)) : 0.0;
			if (max(abs(q.x), abs(q.y)) < 0.06 && (bit.x < 1.0 || bit.y < 1.0)) ink = 1.0;
			paint = mix(vec3(0.60), vec3(0.03), mix(ink, 0.45, smoothstep(0.004, 0.012, aa)));
			on = 1.0;
			rubbed *= 0.35;
			ro = 0.4;
		}
	}
	for (int i = 0; i < 4; i++) {
		float x = i == 0 ? -14.0 : i == 1 ? -8.0 : i == 2 ? 8.0 : 14.0;
		vec2 q = p - vec2(x, 16.75);
		if (max(abs(q.x), abs(q.y)) < 0.55) white = max(white, pk_type(q, 0.17, aa, 1, ivec4(28 + i, 0, 0, 0), ivec4(0), ivec4(0)));
	}
	// arrows on the way round
	for (int i = 0; i < 4; i++) {
		vec2 q = i == 0 ? p - vec2(17.35, 8.0) : i == 1 ? -(p - vec2(-17.35, -2.0)) : i == 2 ? vec2(-(p.y - 16.6), p.x - 3.6) : vec2(p.y + 18.0, -(p.x + 7.0));
		if (max(abs(q.x), abs(q.y)) > 0.7) continue;
		white = max(white, 1.0 - smoothstep(-aa, aa, min(max(abs(q.x) - 0.06, abs(q.y - 0.12) - 0.42), max(abs(q.x) * 1.5 - q.y - 0.62, q.y + 0.24))));
	}
	paint = mix(paint, vec3(0.56, 0.56, 0.53), white);
	on = max(on, white);
	float hatch = step(20.35, p.y) * step(p.y, 20.6) * step(min(min(abs(p.x + 14.0), abs(p.x + 8.0)), min(abs(p.x - 8.0), abs(p.x - 14.0))), 1.6);
	paint = mix(paint, mix(vec3(0.62, 0.38, 0.03), vec3(0.025), step(0.5, fract((p.x + p.y) / 0.24))), hatch);
	on = max(on, hatch);
	on *= 1.0 - rubbed * 0.93;
	a = mix(a, paint * mix(0.75, 1.05, near.g), on * 0.92);
	ro = mix(ro, 0.50, on);

	// --- rubber, oil, grease of years
	float black = tyres(p, vec2(-2.0, 13.8), 5.6, -1.4, 0.3, aa) + tyres(p, vec2(9.0, 12.0), 6.4, 1.2, 2.9, aa) + tyres(p, vec2(-10.0, 12.6), 4.6, 0.2, 1.5, aa) + tyres(p, vec2(2.0, -12.0), 5.2, -0.7, 1.1, aa)
		+ tyres(p, vec2(5.0, 3.2), 4.4, 1.7, 3.1, aa) + tyres(p, vec2(-4.0, -6.0), 7.4, -2.6, -1.3, aa) + tyres(p, vec2(12.6, 21.0), 4.0, -2.8, -1.5, aa) + tyres(p, vec2(0.4, 9.4), 2.7, -0.4, 1.7, aa);
	black += 0.7 * band(p.x - 16.98 - 0.14 * sin(p.y * 0.35), 0.06, 0.05 + aa) + 0.7 * band(p.x + 17.2 + 0.12 * sin(p.y * 0.41), 0.06, 0.05 + aa) + 0.6 * band(p.y - 16.35 - 0.12 * sin(p.x * 0.33), 0.06, 0.05 + aa);
	black = clamp(black, 0.0, 1.0) * smoothstep(0.30, 0.62, near.a * 0.4 + mid.r * 0.4 + near.r * 0.3);
	a = mix(a, vec3(0.030, 0.029, 0.028), black * 0.72);
	ro = mix(ro, 0.62, black * 0.6);
	float oil = smoothstep(0.70, 0.78, slow.r * 0.55 + mid.r * 0.45);
	a *= mix(vec3(1.0), vec3(0.46, 0.43, 0.40), oil * 0.75);
	ro = mix(ro, 0.26, oil * 0.7);
	a *= 1.0 - 0.18 * mid.b - 0.14 * near.b;
	float wall = min(18.0 - abs(p.x), 21.0 - abs(p.y));
	a *= mix(0.52, 1.0, smoothstep(0.0, 0.9, wall + 0.5 * (mid.g - 0.5)));
	a = mix(a, vec3(0.16, 0.15, 0.135), smoothstep(0.35, 0.0, wall + 0.25 * (near.g - 0.5)) * 0.6);
	// what all have walked on shines a little
	float walked = max(max(band(abs(p.x) - 17.2, 0.5, 0.5), band(p.y - 16.6, 0.5, 0.6)), smoothstep(7.0, 3.0, length((p - vec2(0.0, 5.0)) * vec2(1.0, 0.8))));
	// The wheel paths polish the aggregate around each stain. Break up the
	// sheen across the pour so long reflections don't read as a wet floor.
	float polish = smoothstep(0.24, 0.72, 0.65 * slow.g + 0.35 * mid.g);
	ro = max(0.27, ro - (0.075 + 0.21 * walked) * polish * (1.0 - 0.8 * black));
	tilt *= 1.0 - 0.38 * walked * polish;

	// --- the cuts are older than the paint
	float line = (1.0 - smoothstep(0.0025, 0.0045 + aa + spall, d)) * min(1.0, 0.006 / aa);
	// Exposed, crumbled lips above the inset sealant. Tilt the two sides
	// away from each other so each catches a different bank of lamps.
	float lip = band(d - (0.005 + spall), 0.0024 + 0.003 * near.b, aa) * (1.0 - smoothstep(0.003, 0.019, aa));
	vec2 face = sign(fract((p + vec2(3.0, 2.625)) / field) - 0.5);
	tilt += (cut < cut2 ? vec2(face.x, 0.0) : vec2(0.0, face.y)) * lip * 0.34;
	a = mix(a, vec3(0.28, 0.255, 0.215), lip * (0.18 + 0.56 * near.r));
	a *= 1.0 - 0.86 * line;
	a *= 1.0 - 0.22 * smoothstep(0.06, 0.0, d) * mid.g;
	ro = mix(ro, 0.95, line);

	// --- snow comes in and melts
	vec2 w1 = (p - vec2(-14.0, 20.2)) / vec2(2.9, 2.6), w2 = (p - vec2(13.8, 19.4)) / vec2(2.6, 2.3);
	float wet = max(1.0 - length(w1), 1.0 - length(w2)) + (mid.g - 0.5) * 0.9 + (near.g - 0.5) * 0.35 + (slow.r - 0.5) * 0.3;
	float damp = smoothstep(-0.12, 0.10, wet), pool = smoothstep(0.16, 0.24, wet);
	a *= mix(vec3(1.0), vec3(0.50, 0.50, 0.52), damp);
	ro = mix(ro, 0.30, damp * 0.8);
	ro = mix(ro, 0.045, pool);
	tilt *= 1.0 - 0.9 * pool;
	// Small ripples through the reflection break up the straight highlights.
	tilt += (near.ag - 0.5) * 0.044 * pool;

	vec3 n = normalize(NORMAL + (TANGENT * tilt.x + BINORMAL * tilt.y));
	ALBEDO = a;
	ROUGHNESS = clamp(ro, 0.04, 1.0);
	SPECULAR = 0.5;
	NORMAL = n;
	AO = r.w;
	vec3 wp = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz, wn = normalize(mat3(INV_VIEW_MATRIX) * n);
	IRRADIANCE = vec4(hall_light(wp, wn), 1.0);
	vec3 ray = reflect(normalize(mat3(INV_VIEW_MATRIX) * VERTEX), wn);
	RADIANCE = vec4(dock_reflection(hall_mirror(wp, ray, ro), p, ray, ro, damp), 1.0);
}
