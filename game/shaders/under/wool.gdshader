shader_type spatial;
render_mode diffuse_lambert_wrap, specular_schlick_ggx, cull_disabled;
// Everything knitted in the dunes: hills, jumper, socks, mitten, hat. One shader and one material, so all of it is few draws.
// UV counts stitches (columns, rows), so each stitch has one colour, as in real knitting. COLOR: the dye, alpha = how much the ribs of a cuff pull together. UV2.x: the pattern, UV2.y: 1 = heel, toe and cuff in the second colour.
// Paws leave dents that close again (dents), a fall makes the wool sink in and swing (thump). dunes/wool.gd writes both.
#include "res://shaders/under/cave.gdshaderinc"
#include "res://shaders/under/wool_wear.gdshaderinc"
uniform sampler2D knit_map : filter_linear_mipmap_anisotropic, repeat_enable;           // wool_knit.gdshaderinc: luminance, stitch offset, height
uniform sampler2D knit_relief : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D close_map : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D close_relief : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D yarn_shade : filter_linear_mipmap, repeat_disable;
uniform vec3 yarn_seats[2];      // x, z and inverse span of each loose end
uniform vec4 dents[12];          // place in the world, how deep (0..1)
uniform vec4 thump = vec4(0.0);  // place in the world, metres down (+) or up (-)
const float WIDE = 0.08;         // metres of one stitch
varying vec3 place;
varying vec3 up;
varying float dip;
varying flat int pattern;

const vec3 SECOND[8] = { vec3(0.30, 0.20, 0.13), vec3(0.62, 0.55, 0.42), vec3(0.50, 0.075, 0.05), vec3(0.72, 0.66, 0.53), vec3(0.50, 0.24, 0.05), vec3(0.06, 0.13, 0.16), vec3(0.2), vec3(0.2) };

float number(vec2 c) { return fract(sin(dot(c, vec2(127.1, 311.7))) * 43758.5453); }

// The colour of one stitch.
vec3 dyed(vec2 c, vec3 a, int p) {
	vec3 b = SECOND[p];
	if (p == 1) return mod(c.y, 16.0) < 6.0 ? b : a;                                        // stripes
	if (p == 2) {                                                                          // argyle: diamonds and a thin line over them
		vec2 q = abs(mod(c, vec2(12.0, 20.0)) - vec2(6.0, 10.0));
		float d = q.x / 6.0 + q.y / 10.0;
		vec2 l = abs(mod(c + vec2(6.0, 10.0), vec2(12.0, 20.0)) - vec2(6.0, 10.0));
		if (abs(l.x / 6.0 + l.y / 10.0 - 1.0) < 0.085) return vec3(0.70, 0.62, 0.46);
		return d < 0.86 ? b : a;
	}
	if (p == 3) {                                                                          // eight-point roses with crossed sprigs between them
		float y = mod(c.y, 22.0);
		if (y == 0.0 || y == 14.0) return mix(a, b, 0.74);
		if (y == 1.0 || y == 13.0) return mod(c.x, 4.0) < 2.0 ? b : a;
		vec2 q = vec2(abs(mod(c.x, 12.0) - 6.0), abs(y - 7.0));
		float large = max(q.x, q.y), small = min(q.x, q.y);
		bool star = (large < 5.0 && (small == 0.0 || small == large)) || (large == 3.0 && small == 1.0);
		star = star || (abs(q.x - 6.0) + q.y == 1.0) || (abs(q.x - 3.0) + abs(y - 18.0) == 2.0);
		return star ? b : a;
	}
	if (p == 4) return mod(c.x + 4.0 * floor(c.y / 8.0), 8.0) < 2.0 && mod(c.y, 8.0) < 2.0 ? b : a;          // dots
	if (p == 5) return mix(a, b, step(0.62, number(c)) * 0.55);                             // two threads knitted together
	return a;
}

void vertex() {
	place = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	up = normalize(mat3(MODEL_MATRIX) * NORMAL);
	pattern = int(UV2.x + 0.5);
	vec3 far = place - thump.xyz;
	float f = thump.w * exp(-dot(far, far) * 3.2);
	dip = f;
	VERTEX.y -= f;
	place.y -= f;
}

void fragment() {
	float dist = -VERTEX.z;
	vec2 g = UV;
	vec3 a = COLOR.rgb, n = NORMAL;
	vec2 dx = dFdx(UV), dy = dFdy(UV);
	vec2 edge_change = vec2(dFdx(UV2.y), dFdy(UV2.y));
	float ao = 1.0, high = 0.6, aa = clamp(1.25 - length(fwidth(UV)) * 0.9, 0.0, 1.0);
	vec4 fuzz = texture(close_map, UV * WIDE / 0.42), wide = texture(close_map, UV * WIDE / 2.9);
	vec2 hairs = texture(close_relief, UV * WIDE / 0.42).xy - 0.5;
	vec2 tilt = hairs * 0.30;
	if (pattern == 7) {
		// a single thread: UV.x goes round it (0..1), UV.y along it in turns of its thickness
		float ply = abs(fract(g.x * 3.0 + g.y * 0.55) - 0.5) * 2.0;
		ao = mix(1.0, 0.62, pow(ply, 2.0) * aa);
		tilt.x += (fract(g.x * 3.0 + g.y * 0.55) - 0.5) * -0.5 * aa + hairs.x * 0.5;
		a *= 0.80 + 0.35 * fuzz.a;
	} else {
		if (dist < 3.5) {
			// so near the threads stand out: the eye looks between them
			vec3 v = vec3(dot(VIEW, TANGENT), -dot(VIEW, BINORMAL), max(dot(VIEW, NORMAL), 0.25));
			vec2 go = -v.xy / v.z * 0.36 * smoothstep(3.5, 2.2, dist) / 7.0;
			float low = 1.0;
			for (int i = 0; i < 7; i++) {
				if (textureLod(knit_map, g / vec2(8.0, 10.0), 1.0).a > low) break;
				g += go;
				low -= 1.0 / 7.0;
			}
		}
		vec2 uv = g / vec2(8.0, 10.0);
		vec4 k = texture(knit_map, uv);
		vec4 r = texture(knit_relief, uv);
		// An arm of one V runs over the next row. Colour that whole loop, even where
		// it crosses the grid. At a distance the map averages back to a regular stitch.
		vec2 cell = floor(g + (2.0 * k.gb - 1.0));
		vec3 dye = mix(COLOR.rgb, SECOND[pattern], step(0.5, UV2.y));
		vec3 one = UV2.y > 0.5 ? dye : dyed(cell, dye, pattern);
		if (pattern == 0 && UV2.y < 0.0) {
			// The old throw has a double selvedge in petrol blue. The line follows
			// the folded hem, picked out in whole stitches with little brass flecks.
			// UV2.y holds the edge distance at the fragment. Walk it back to
			// the stitch centre in screen space, also around the curved corners.
			vec2 shift = cell + 0.5 - UV;
			float det = dx.x * dy.y - dx.y * dy.x;
			vec2 at = vec2(shift.x * dy.y - shift.y * dy.x, dx.x * shift.y - dx.y * shift.x);
			float offset = abs(det) > 0.0000001 ? dot(at, edge_change) / det : 0.0;
			float row = floor((UV2.y + 0.78 + clamp(offset, -0.12, 0.12)) / 0.064);
			float band = abs(row - 6.0);
			float pick = mod(cell.x + cell.y, 4.0);
			vec3 blue = vec3(0.10, 0.20, 0.22);
			if (band == 3.0 || band == 1.0 || (band < 3.0 && pick < 2.0)) one = blue;
			else if (band == 0.0) one = vec3(0.47, 0.24, 0.07);
		}
		a = mix(dye, one, clamp(aa * 1.6, 0.0, 1.0));
		a *= (0.94 + 0.12 * number(cell + 7.0)) * mix(0.80, 0.22 + k.r * 0.88, aa);
		tilt += (r.xy - 0.5) * 1.5 * aa;
		ao = mix(0.88, 0.25 + 0.75 * r.a, aa);
		high = k.a;
		if (pattern == 6) {
			float hole = wool_hole(UV, fuzz.r * 0.6 + fuzz.a * 0.4);
			// The real strands in Wear._ladder span these unshifted columns.
			if (hole < 0.0 || wool_ladder(UV)) discard;
			float frayed = smoothstep(0.7, 0.0, hole);
			a = mix(a, a * 1.35 + 0.02, frayed * 0.6);
			ao *= 1.0 - 0.35 * frayed;
		}
		// ribs: two columns up, two columns down
		float rib = cos((g.x + 0.5) * TAU / 4.0);
		ao *= mix(1.0, 0.72 + 0.28 * smoothstep(-0.9, 0.3, rib), COLOR.a);
		tilt.x += sin((g.x + 0.5) * TAU / 4.0) * 0.34 * COLOR.a;
	}
	if (!FRONT_FACING) ao *= 0.30;          // the inside of a jumper is dark
	// loose fluff and forty years of dust
	float lint = smoothstep(0.52, 0.86, fuzz.r);
	a = mix(a, a * 0.80 + vec3(0.08, 0.07, 0.055), lint * 0.55);
	a *= mix(0.74, 1.10, wide.g);
	float lies = smoothstep(0.55, 1.0, up.y * (FRONT_FACING ? 1.0 : -1.0) + (wide.g - 0.5) * 0.7);
	a = mix(a, vec3(0.30, 0.27, 0.23) * (0.6 + 0.6 * fuzz.r), lies * 0.15 * (0.4 + high));
	// The loose yarn stays still when the blanket sinks under a landing.
	if (pattern == 0 && dist < 9.0) {
		vec3 seat = place.x < (yarn_seats[0].x + yarn_seats[1].x) * 0.5 ? yarn_seats[0] : yarn_seats[1];
		vec2 q = (place.xz - seat.xy) * seat.z;
		if (all(lessThan(abs(q - 0.5), vec2(0.5)))) {
			float contact = textureLod(yarn_shade, q, max(0.0, log2(max(dist, 1.0) * 0.35))).a;
			a *= 1.0 - contact * (1.0 - smoothstep(0.0, 0.06, abs(dip))) * (1.0 - smoothstep(5.0, 9.0, dist));
		}
	}
	// paws
	vec3 push = vec3(0.0);
	for (int i = 0; i < 12; i++) {
		if (dents[i].w <= 0.0) continue;
		vec3 q = place - dents[i].xyz;
		float r2 = dot(q, q);
		if (r2 > 0.03) continue;
		float f = dents[i].w * exp(-r2 * 170.0);
		push += q * f * 17.0;
		ao *= 1.0 - 0.58 * f;
	}
	n = normalize(NORMAL + TANGENT * tilt.x + BINORMAL * tilt.y);
	n = normalize(n - mat3(VIEW_MATRIX) * push);
	float rim = pow(1.0 - clamp(dot(normalize(NORMAL), VIEW), 0.0, 1.0), 2.6);
	ALBEDO = a * (1.0 + 0.75 * rim);          // the fluff at the edge of all wool catches the light
	NORMAL = n;
	ROUGHNESS = 1.0;
	SPECULAR = 0.08;
	AO = ao;
	AO_LIGHT_AFFECT = 0.7;
	vec3 wn = normalize(mat3(INV_VIEW_MATRIX) * n);
	vec3 all = cave_light(place, wn);
	IRRADIANCE = vec4(all * ao, 1.0);
	RADIANCE = vec4(all * ao, 1.0);
	BACKLIGHT = a * 0.10;
}
