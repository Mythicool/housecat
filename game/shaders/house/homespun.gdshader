shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
#include "res://shaders/house/gi.gdshaderinc"

uniform int product = 0;

void vertex() {
	COLOR.rgb = pow((COLOR.rgb + 0.055) / 1.055, vec3(2.4));
}

vec3 wool_hash(vec2 xy) {
	vec3 p = fract(xy.xyx * vec3(0.1031, 0.1030, 0.0973));
	p += dot(p, p.yzx + 33.33);
	return fract((p.xxy + p.yzz) * p.zyx);
}

// An eight-point Norwegian star worked in the contrasting yarn. Quantise
// to the nearest loop up close. At a distance sample the whole motif.
float border(vec2 st, float aa) {
	vec2 q = abs(vec2(fract(st.x / 14.0 + 0.5) * 14.0 - 7.0, st.y));
	vec2 f = vec2(max(q.x, q.y), min(q.x, q.y));
	float axis = max(f.y - 0.51, f.x - 4.53);
	float branch = max(f.x - 3.65, abs(f.x - f.y) - 0.617);
	float ray = max(abs(f.x + f.y - 4.0) - 0.65, f.y - 1.32);
	float star = min(min(axis, branch), ray);
	star = max(star, 0.62 - f.x);
	star = min(star, abs(q.x - 6.5) + q.y - 1.49);
	star = min(star, abs(q.y - 6.0) - 0.56);
	return 1.0 - smoothstep(-aa, aa, star);
}

// Return a bump gradient for a pair of overlapping loops and a cavity
// term. Both sides of each V meet their neighbours on the next course.
vec3 knit(vec2 st, float visible) {
	vec2 q = fract(st) - 0.5;
	q.y = fract(q.y + 1.33 * abs(q.x) + 0.37) - 0.5;
	float warp = q.y + 0.052 * sin(11.0 * q.x);
	float crown = 1.0 - smoothstep(0.04, 0.48, abs(warp));
	float split = smoothstep(0.0, 0.175, abs(q.x));
	vec2 slope = vec2(sign(q.x) * (1.2 * warp - 0.48 * (1.0 - split)), warp);
	return vec3(slope * visible, mix(1.0, 0.72 + 0.42 * crown + 0.15 * split, visible));
}

void fragment() {
	vec3 flat_n = NORMAL;
	vec3 yarn = COLOR.rgb;
	vec2 bump;
	vec2 mm = UV * (product == 1 ? vec2(1000.0) : (product == 0 ? vec2(144.0, 142.0) : vec2(164.0, 225.0)));
	float footprint = max(0.02, 0.5 * length(fwidth(mm)));
	float close_up = 1.0 - smoothstep(0.12, 0.62, footprint);
	vec3 fiber = wool_hash(floor(mm * vec2(2.55, 1.92))) - 0.5;
	if (product == 1) {
		// Fleece. Break up the curls with short, fine fibres so the
		// same nap also works on the much narrower welts.
		vec2 cell = mm / 1.85;
		cell += vec2(0.15 * sin(3.1 * cell.y), 0.18 * cos(2.37 * cell.x));
		vec3 tuft = wool_hash(floor(cell));
		vec2 q = fract(cell) - 0.5 + (tuft.xy - 0.5) * 0.26;
		float ring = 1.0 - smoothstep(0.031, 0.308, abs(length(q) - 0.24));
		float nap = 1.0 - smoothstep(0.31, 1.02, footprint);
		yarn *= 0.773 + nap * (0.19 * (ring - 0.45) + 0.13 * (tuft.z - 0.5));
		bump = nap * (q * 0.214 + (tuft.xy - 0.5) * 0.197);
	} else {
		vec2 st = product == 0 ? UV * vec2(70.0, 78.0) : UV * vec2(92.0, 144.0);
		float loops = 1.0 - smoothstep(0.21, 0.94, footprint);
		vec3 stitches = knit(st, loops);
		bump = stitches.xy * 0.625;
		float lightness = dot(yarn, vec3(0.24, 0.62, 0.14));
		float pale = smoothstep(0.12, 0.38, lightness);
		vec3 trim = mix(vec3(0.88, 0.717, 0.456), vec3(0.146, 0.04, 0.024), pale);
		if (product == 0) {
			vec2 chart = st - vec2(35.0, 63.0);
			vec2 nearest = floor(chart + 0.5);
			float edge = max(0.148, footprint / 1.83);
			float star = mix(border(chart, edge), border(nearest, 0.28), loops);
			float stripe = 1.0 - smoothstep(7.33 - edge, 7.33 + edge, abs(chart.y));
			yarn *= 0.93;
			yarn = mix(yarn, yarn * 0.496, stripe);
			yarn = mix(yarn, trim, star * 0.92);
			// A row of running stitches at each side of the upper.
			float seam = abs(abs(chart.x) - 30.0);
			float dashes = abs(fract(st.y * 0.37) - 0.5);
			float stitch = max(abs(seam - 0.61) - 0.21, dashes - 0.32);
			yarn = mix(yarn, trim, 0.55 * (1.0 - smoothstep(-edge, edge, stitch)) * (1.0 - stripe));
			yarn *= 1.0 - 0.31 * (1.0 - smoothstep(0.0, 0.73 + edge, seam));
		} else {
			// Reinforced toe and short rows at the heel. Keep the dark
			// inner face dark all the way through the ribbed cuff.
			float aa = max(0.16, footprint);
			float heel = length((UV - vec2(0.25, 0.543)) * vec2(127.0, 225.0)) - 22.1;
			float toe = mm.y - 30.4 + 1.45 * cos(UV.x * TAU);
			float panel = 1.0 - smoothstep(-aa, aa, min(toe, heel));
			vec3 patch_yarn = mix(yarn * 0.64 + vec3(0.086, 0.071, 0.054), yarn * vec3(0.427, 0.318, 0.26), pale);
			yarn = mix(yarn, patch_yarn, panel);
			float seam = 1.0 - smoothstep(0.31, 0.64 + aa, abs(min(toe, heel)));
			yarn *= 1.0 - 0.33 * seam;
			float stripe = min(abs(mm.y - 165.0) - 1.4, abs(mm.y - 175.0) - 3.94);
			yarn = mix(yarn, trim, (1.0 - smoothstep(-aa, aa, stripe)) * 0.76);
			float cuff = smoothstep(182.0, 185.0, mm.y) * (1.0 - smoothstep(0.82, 2.0, footprint));
			float rib = UV.x * TAU * 36.0;
			yarn *= 1.0 + 0.217 * cos(rib) * cuff;
			bump.x += 0.364 * sin(rib) * cuff;
		}
		yarn *= stitches.z;
	}
	bump += fiber.xy * close_up * (product == 1 ? 0.15 : 0.23);
	NORMAL = normalize(flat_n + TANGENT * bump.x + BINORMAL * bump.y);
	ALBEDO = yarn * (1.0 + 0.204 * fiber.z * close_up);
	ROUGHNESS = 0.92;
	SPECULAR = 0.26;
	if (gi_on > 0.5) {
		vec3 wp = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
		vec3 wn = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
		vec3 wv = normalize((INV_VIEW_MATRIX * vec4(VERTEX, 0.0)).xyz);
		vec4 irr, rad;
		gi_all(wp, wn, normalize((INV_VIEW_MATRIX * vec4(flat_n, 0.0)).xyz), wv, ROUGHNESS, irr, rad);
		IRRADIANCE = irr;
		RADIANCE = rad;
	}
}
