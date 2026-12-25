shader_type spatial;
render_mode diffuse_lambert_wrap, specular_schlick_ggx;
// What the people who ring the bell wear. CUSTOM0: place in the rest pose (metres), w = which piece (the shapes: callers.gdshaderinc).
// Pat: 50 sweatshirt, 51 dungarees, 52 boots, 53 flat cap, 54 moustache.      Alex: 60 roll-neck, 61 trousers, 62 shoes, 7 coat of camel wool.
// COLOR: r openness to the light, g inside of a hem, b on a sleeve, a height of the fold.
#include "res://shaders/house/near_lens.gdshaderinc"
#include "res://shaders/house/gi.gdshaderinc"
#include "res://src/gen/sdf_mesher_lib.gdshaderinc"
#include "res://shaders/human/cloth.gdshaderinc"
uniform float breath = 0.0;
uniform vec3 sway = vec3(0.0);
uniform float wet = 0.0;                     // 0 .. 1: a pipe has said something
uniform vec4 fur[24];                        // tufts of gray cat hair: middle in the rest pose (mm), w = size (mm), 0 = none
uniform vec3 fur_tone : source_color = vec3(0.60, 0.61, 0.63);
uniform bool still = false;                  // hangs on a hook: no bones, no breath
uniform vec3 j_upperarm;                     // joints of the right side in the rest pose, millimetres
uniform vec3 j_forearm;
uniform vec3 j_hand;
uniform vec3 j_thigh;
uniform vec3 j_shin;
uniform vec3 j_foot;
varying vec3 rest;
varying flat float piece;

void vertex() {
	rest = CUSTOM0.xyz * 1000.0;
	piece = CUSTOM0.w;
	bool top = abs(piece - 50.0) < 0.5 || abs(piece - 60.0) < 0.5 || abs(piece - 7.0) < 0.5, over = abs(piece - 51.0) < 0.5;
	if (!still && (top || over)) {
		float lungs = bell(rest.y - 1290.0, 120.0) * smoothstep(190.0, 120.0, abs(rest.x)), belly = over || piece > 49.0 && piece < 51.0 ? bell(rest.y - 1090.0, 110.0) * smoothstep(200.0, 130.0, abs(rest.x)) * smoothstep(20.0, -80.0, rest.z) : 0.0;
		VERTEX += NORMAL * (lungs * 0.0055 + belly * 0.0085) * breath;
		if (abs(piece - 7.0) < 0.5) VERTEX += sway * smoothstep(1000.0, 520.0, rest.y) * 1.6;
	}
}

// Thread of a stitched seam: d how far from the seam, s along it, both in millimetres. 0 .. 1
float stitches(float d, float s, float px) { return smoothstep(0.55 + px, 0.25, abs(d)) * mix(0.62, smoothstep(0.16, 0.24, abs(fract(s / 3.4) - 0.5)), smoothstep(1.3, 0.5, px)); }

void fragment() {
	if (lens_eats(FRAGCOORD.xy, length(VERTEX), 0.62, 0.30, 0.0)) discard;
	vec3 p = rest, q = vec3(abs(p.x), p.yz), n = NORMAL, c = vec3(0.5);
	float open_ = COLOR.r, fold = COLOR.a, arm_ = COLOR.b, rough = 0.92, spec = 0.22, metal = 0.0, sheen = 0.5, high = 0.0;
	float px = max(length(fwidth(p)), 0.001), near = smoothstep(1.4, 0.35, px);
	float shade = mix(0.62, 1.0, smoothstep(0.02, 0.62, fold)) * mix(0.55, 1.0, open_);
	int k = int(piece + 0.5);
	bool legs = k == 51 && p.y < 905.0 || k == 61;
	vec4 l = legs ? limb(q, j_thigh, j_shin, j_foot, vec3(0.0, 0.0, -1.0)) : limb(q, j_upperarm, j_forearm, j_hand, vec3(-0.35, 0.0, -1.0));
	bool on_limb = legs || arm_ > 0.5;
	// m: millimetres around and along the threads
	vec2 m = on_limb ? vec2(atan(l.z, l.y) * (legs ? 74.0 : 50.0), l.x) : vec2(atan(p.x, -(p.z + 20.0)) * 165.0, p.y);
	if (k == 50) {                                   // gray sweatshirt, washed a hundred times
		float speck = noise(p * 0.62) * 0.55 + noise(p * vec3(1.7, 0.9, 1.7)) * 0.45, big = noise(p * 0.012);
		c = vec3(0.330, 0.335, 0.345) * (1.0 + 0.07 * big + 0.30 * speck * near);
		vec2 v = vec2(m.x * 0.95, m.y * 0.75);
		high = 0.00018 * sin(v.x * TAU * 0.5) * sin(v.y * TAU * 0.5 + abs(sin(v.x * PI * 0.5)) * 2.0) * smoothstep(1.2, 0.5, px);
		vec3 a = p - vec3(0.0, 1447.0, 22.0);        // ribs around the neck
		float ring = length(vec2(a.x, a.z)) < 96.0 && a.y > -26.0 ? 1.0 : 0.0;
		if (ring > 0.5) { high += 0.0005 * sin(atan(a.x, a.z) * 74.0) * smoothstep(1.6, 0.8, px); c *= 0.94; }
		sheen = 0.8;
	} else if (k == 51) {                            // dungarees: blue twill, pale where it rubs
		float t = m.x + m.y * 0.55, twill = 0.5 + 0.5 * sin(t * TAU / 1.5), slub = noise(vec3(m.x * 0.05, m.y * 1.4, 3.0)) * 0.5 + noise(vec3(m.x * 1.4, m.y * 0.05, 9.0)) * 0.5;
		float knee = bell(p.y - 505.0, 74.0) * smoothstep(0.25, 0.9, cos(atan(l.z, l.y))), seat = bell(p.y - 900.0, 70.0) * smoothstep(20.0, 90.0, p.z) * bell(q.x - 80.0, 60.0);
		float worn = clamp(0.62 * smoothstep(0.66, 0.98, fold) + 0.55 * knee + 0.4 * seat + 0.22 * noise(p * 0.02), 0.0, 1.0);
		c = mix(vec3(0.040, 0.066, 0.125), vec3(0.205, 0.270, 0.370), worn * 0.72 + 0.10 * slub * near);
		c *= mix(1.0, 0.86 + 0.28 * twill, smoothstep(1.0, 0.35, px));
		high = 0.00016 * twill * smoothstep(1.0, 0.35, px);
		// plaster, paint, an old stain: he works
		float drop = smoothstep(0.60, 0.68, noise(p * 0.050 + 17.0) + 0.30 * noise(p * 0.23)) * smoothstep(0.16, 0.42, noise(p * 0.0065 + 2.0)) * smoothstep(960.0, 760.0, p.y);
		c = mix(c, vec3(0.46, 0.45, 0.42), 0.6 * drop);
		if (p.z < 0.0 || p.y > 1000.0) {             // thread of the colour of honey along the edges
			float line = 0.0;
			vec2 b = abs(vec2(p.x, p.y - 1208.0)) - vec2(60.5, 50.5);
			if (p.z < 0.0) {
				line = max(line, stitches(max(b.x, b.y), abs(b.x) < abs(b.y) ? p.y : p.x, px));
				line = max(line, stitches(p.x - 6.0, p.y, px) * step(p.y, 1254.0) * step(1160.0, p.y));
				line = max(line, stitches(p.y - 1262.0, p.x, px) * step(q.x, 118.0) + stitches(p.y - 1066.0, p.x, px) * step(q.x, 190.0) + stitches(p.y - 1030.0, p.x, px) * step(q.x, 190.0));
			}
			float sx = p.z < 25.0 ? mix(97.0, 93.0, smoothstep(1420.0, 1290.0, p.y)) : mix(97.0, 44.0, smoothstep(1440.0, 1240.0, p.y));
			if (p.y > 1270.0) line = max(line, stitches(abs(q.x - sx) - 15.5, p.y, px));
			c = mix(c, vec3(0.62, 0.40, 0.13), 0.85 * clamp(line, 0.0, 1.0));
		}
		vec2 u = abs(vec2(q.x, p.y) - vec2(93.0, 1296.0));           // brass buckles
		if (p.z < 0.0 && u.x < 21.5 && u.y < 17.5 && !(u.x < 16.0 && u.y < 6.0 && p.y > 1287.0)) {
			float a = noise(p * 0.4);
			c = vec3(0.80, 0.58, 0.25) * (0.9 + 0.2 * a);
			metal = 1.0;
			rough = 0.32 + 0.12 * a;
			spec = 0.5;
		}
		sheen = 0.25;
	} else if (k == 52) {                            // boots of oiled leather with laces and a thick sole
		vec3 f = q - vec3(j_foot.x, 0.0, j_foot.z);
		float a = noise(p * 0.5) * 0.5 + noise(p * 1.2) * 0.5, b = noise(p * 0.03 + 3.0);
		c = mix(vec3(0.205, 0.105, 0.045), vec3(0.420, 0.255, 0.130), clamp(0.55 * smoothstep(0.45, 0.95, fold) + 0.35 * smoothstep(0.0, 0.6, b), 0.0, 1.0)) * (1.0 + 0.10 * a);
		rough = 0.60 + 0.10 * a;
		spec = 0.4;
		high = 0.00022 * a * near;
		sheen = 0.0;
		float up = f.z + 52.0 - 0.55 * (p.y - 70.0);
		if (p.y < 19.0) { c = vec3(0.045, 0.040, 0.036) * (1.0 + 0.3 * a); rough = 0.88; }
		else {
			shade *= 1.0 - 0.55 * smoothstep(5.0, 1.0, abs(p.y - 20.5));
			c = mix(c, vec3(0.60, 0.48, 0.28), 0.8 * stitches(p.y - 25.5, p.z + p.x, px));
			if (abs(f.x - 2.0) < 21.0 && abs(up) < 46.0 && p.y > 58.0) {               // laces, crossed
				float row = fract(up / 15.0) - 0.5, x = (f.x - 2.0) / 21.0;
				float lace = min(abs(row - 0.42 * x), abs(row + 0.42 * x)) * 15.0;
				float on = smoothstep(2.6 + px * 0.5, 1.7, lace);
				c = mix(c * 0.62, vec3(0.66, 0.50, 0.20) * (0.85 + 0.15 * sin((f.x + up) * 3.0) * near), on);
				high += 0.0012 * on;
			}
		}
	} else if (k == 53) {                            // a flat cap of tweed: herring bones, flecks
		vec2 u = vec2(p.x, p.z + p.y * 0.35);
		float col = u.x / 9.0, way = abs(fract(col * 0.5) - 0.5) * 2.0, bone = fract((u.y + way * 9.0) / 3.2);
		float line = mix(smoothstep(0.30, 0.42, abs(bone - 0.5)), 0.36, smoothstep(0.35, 0.95, px));
		c = mix(vec3(0.115, 0.098, 0.080), vec3(0.330, 0.290, 0.235), line);
		float fleck = noise(p * 0.9);
		c = mix(c, vec3(0.42, 0.20, 0.09), 0.6 * smoothstep(0.52, 0.62, fleck) * near);
		c = mix(c, vec3(0.16, 0.23, 0.17), 0.6 * smoothstep(0.55, 0.64, noise(p * 0.8 + 30.0)) * near);
		high = 0.0004 * line * near;
		sheen = 0.7;
	} else if (k == 54) {                            // what lies below the hairs of the moustache
		float a = noise(vec3(p.x * 0.35, p.y * 0.9, p.z * 0.4));
		c = vec3(0.150, 0.118, 0.092) * (1.0 + 0.35 * a);
		sheen = 0.2;
	} else if (k == 60) {                            // a fine roll-neck, the colour of oats
		float r = m.x / 3.1, rib = 0.5 + 0.5 * cos(r * TAU), soft = smoothstep(1.0, 0.45, px);
		vec3 a = p - vec3(0.0, 1447.0, 22.0);
		bool collar = length(vec2(a.x, a.z)) < 92.0 && a.y > -18.0;
		if (collar) rib = 0.5 + 0.5 * cos(atan(a.x, a.z) * 108.0);
		float v = abs(fract(m.y / 2.1 + 0.5 * abs(fract(r) - 0.5)) - 0.5) * 2.0;
		c = vec3(0.780, 0.715, 0.610) * mix(1.0, mix(0.74, 1.05, rib), soft) * mix(0.90, 1.0, soft) * (1.0 + 0.05 * noise(p * 0.02));
		high = 0.00045 * rib * soft + 0.00012 * v * smoothstep(0.8, 0.3, px);
		sheen = 0.7;
	} else if (k == 61) {                            // black trousers. Pressed. Not one hair on them. Yet
		float t = m.x + m.y * 0.8, twill = 0.5 + 0.5 * sin(t * TAU / 1.1), a = noise(p * 1.1);
		c = vec3(0.0125, 0.0125, 0.0145) * (1.0 + 0.5 * twill * smoothstep(0.8, 0.3, px) + 0.25 * a * near);
		high = 0.00008 * twill * smoothstep(0.8, 0.3, px);
		rough = 0.84;
		sheen = 0.5;
	} else if (k == 62) {                            // black shoes that have been polished for this
		float a = noise(p * 0.6), b = noise(p * 0.03);
		c = vec3(0.012, 0.011, 0.011) + 0.010 * smoothstep(0.6, 1.0, fold);
		rough = 0.20 + 0.07 * smoothstep(0.0, 0.6, b) + 0.05 * a * near;
		spec = 0.6;
		sheen = 0.0;
		if (p.y < 11.5) { c = vec3(0.022); rough = 0.7; }
		else shade *= 1.0 - 0.5 * smoothstep(4.0, 1.0, abs(p.y - 12.5));
	} else {                                         // the coat: brushed wool, camel
		float a = noise(p * vec3(0.7, 0.22, 0.7)) * 0.6 + noise(p * vec3(1.9, 0.6, 1.9)) * 0.4, b = noise(p * 0.02);
		c = vec3(0.500, 0.305, 0.150) * (1.0 + 0.10 * b + 0.18 * a * near);
		high = 0.0004 * a;
		sheen = 1.0;
	}
	c *= 1.0 - 0.72 * COLOR.g;
	if (wet > 0.0) {
		float s = noise(p * 0.014 + 60.0) + 0.4 * noise(p * 0.06), on = smoothstep(0.9 - 1.9 * wet, 1.2 - 1.9 * wet, s + 0.5 * smoothstep(1000.0, 1300.0, p.y));
		c *= 1.0 - 0.48 * on;
		rough = mix(rough, 0.42, on * 0.8);
		spec = mix(spec, 0.5, on);
		sheen *= 1.0 - on;
	}
	// hairs of a cat: thin, bent, in all directions, thick in the middle of a tuft
	if (k == 61 || k == 51 || k == 7 || k == 60) {
		float hair = 0.0;
		for (int i = 0; i < 24; i++) {
			if (fur[i].w <= 0.0) break;
			vec3 d = p - fur[i].xyz;
			float r = length(d) / fur[i].w;
			if (r > 1.0) continue;
			float some = float(i) * 1.7, much = 1.0 - r * r;
			for (int s = 0; s < 3; s++) {
				float w = some + float(s) * 1.05, cw = cos(w), sw = sin(w);
				vec2 u = vec2(m.x * cw + m.y * sw, m.y * cw - m.x * sw);
				u.y += 2.2 * sin(u.x * 0.16 + some) + 1.4 * noise(vec3(u * 0.05, some));
				float cell = floor(u.y / 1.7), at = u.x / 26.0 + hash1(vec3(cell, some, float(s))) * 9.0, there = step(hash1(vec3(cell, floor(at), some + 3.0)), much * 0.75);
				float e = abs(fract(u.y / 1.7) - 0.5) * 1.7;
				hair = max(hair, there * mix(smoothstep(0.42, 0.18, e), 0.34, smoothstep(0.5, 1.5, px)) * smoothstep(0.0, 0.2, fract(at)) * smoothstep(1.0, 0.8, fract(at)));
			}
			hair = max(hair, 0.42 * much * much * (0.6 + 0.4 * noise(p * 0.3)));
		}
		c = mix(c, fur_tone, hair * 0.85);
		high += 0.0003 * hair * near;
	}
	vec3 dx = dFdx(VERTEX), dy = dFdy(VERTEX), r1 = cross(dy, n), r2 = cross(n, dx);
	float det = dot(dx, r1);
	if (abs(det) > 1e-12) {
		vec3 lean = -(r1 * dFdx(high) + r2 * dFdy(high)) / det;
		n = normalize(n + lean * min(1.0, 1.4 / max(length(lean), 0.001)));
	}
	if (!FRONT_FACING) n = -n;
	float edge = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	c = mix(c, min(c * (1.0 + 1.6 * sheen) + 0.02 * sheen, vec3(0.95)), edge * step(0.01, sheen));
	ALBEDO = c * mix(0.72, 1.0, shade);
	NORMAL = n;
	METALLIC = metal;
	ROUGHNESS = rough;
	SPECULAR = spec;
	AO = shade * mix(1.0, 0.4, COLOR.g);
	AO_LIGHT_AFFECT = 0.5;
	LIGHT_VERTEX = VERTEX + NORMAL * 0.004;
	if (gi_on > 0.5) {
		vec3 wp = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz, wn = normalize((INV_VIEW_MATRIX * vec4(n, 0.0)).xyz), look = normalize((INV_VIEW_MATRIX * vec4(VERTEX, 0.0)).xyz);
		float dim = gi_shade(wp, normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz));
		IRRADIANCE = vec4(gi_light(wp, wn) * dim, 1.0);
		RADIANCE = vec4((rough < 0.6 ? gi_mirror(wp, reflect(look, wn), rough) : gi_light(wp, wn)) * dim, 1.0);
	}
}
