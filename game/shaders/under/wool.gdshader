shader_type spatial;
render_mode diffuse_lambert_wrap, specular_schlick_ggx, cull_disabled;
// Everything knitted in the dunes: hills, jumper, socks, mitten, hat. One shader and one material, so all of it is few draws.
// UV counts stitches (columns, rows), so each stitch has one colour, as in real knitting. COLOR: the dye, alpha = how much the ribs of a cuff pull together. UV2.x: the pattern, UV2.y: 1 = heel, toe and cuff in the second colour.
// Paws leave dents that close again (dents), a fall makes the wool sink in and swing (thump). dunes/wool.gd writes both.
#include "res://shaders/under/cave.gdshaderinc"
#include "res://shaders/under/wool_wear.gdshaderinc"
uniform sampler2D knit_map : filter_linear_mipmap_anisotropic, repeat_enable;           // wool_knit.gdshaderinc: gray, alpha = height
uniform sampler2D knit_relief : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D close_map : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D close_relief : filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec4 dents[12];          // place in the world, how deep (0..1)
uniform vec4 thump = vec4(0.0);  // place in the world, metres down (+) or up (-)
const float WIDE = 0.08;         // metres of one stitch
varying vec3 place;
varying vec3 up;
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
	if (p == 3) {                                                                          // a pattern from the north: stars between two lines of dots
		float y = mod(c.y, 22.0);
		if (y == 1.0 || y == 13.0) return mod(c.x, 2.0) < 1.0 ? b : a;
		vec2 q = vec2(abs(mod(c.x, 12.0) - 6.0), abs(y - 7.0));
		bool star = q.y < 5.0 && (q.x == q.y || q.x < 1.0 || q.y < 1.0) && max(q.x, q.y) < 5.0;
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
	VERTEX.y -= f;
	place.y -= f;
}

void fragment() {
	float dist = -VERTEX.z;
	vec2 g = UV;
	vec3 a = COLOR.rgb, n = NORMAL;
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
		vec2 cell = floor(g);
		vec3 dye = mix(COLOR.rgb, SECOND[pattern], step(0.5, UV2.y));
		vec3 one = UV2.y > 0.5 ? dye : dyed(cell, dye, pattern);
		a = mix(dye, one, clamp(aa * 1.6, 0.0, 1.0));
		a *= (0.94 + 0.12 * number(cell + 7.0)) * mix(0.80, 0.22 + k.r * 0.88, aa);
		tilt += (r.xy - 0.5) * 1.5 * aa;
		ao = mix(0.88, 0.25 + 0.75 * r.a, aa);
		high = k.a;
		if (pattern == 6) {
			float hole = wool_hole(g, fuzz.r * 0.6 + fuzz.a * 0.4);
			if (hole < 0.0) discard;
			float frayed = smoothstep(0.7, 0.0, hole);
			a = mix(a, a * 1.35 + 0.02, frayed * 0.6);
			ao *= 1.0 - 0.35 * frayed;
			if (wool_ladder(g)) {
				// where the stitch is gone, only the rungs between its neighbours are left
				float rung = abs(fract(g.y + 0.12 * sin(g.x * 3.0)) - 0.5) * 2.0;
				float thread = smoothstep(0.75, 0.25, rung);
				a = COLOR.rgb * mix(0.30, 0.80, thread) * (0.8 + 0.4 * fuzz.a);
				ao = mix(0.45, 0.9, thread);
				tilt = vec2(0.0, (fract(g.y) - 0.5) * 0.9 * thread);
			}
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
