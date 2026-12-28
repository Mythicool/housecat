shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
// The edge of old pages, seen from very near: hundreds of leaves, no two alike, yellow where air and thumbs have reached them, dust on whatever looks up.
// UV in metres: x along the leaves, y through the book. COLOR: the tint of one book.
#include "res://shaders/under/cave.gdshaderinc"
uniform sampler2D close_map : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D close_relief : filter_linear_mipmap_anisotropic, repeat_enable;
varying vec3 up;
varying vec3 paper_at;

float chance(float n) { return fract(sin(n * 91.17) * 4375.85); }

// Depth between leaves and the slope on each side of the cut.
vec2 leaf(vec2 uv, float thick) {
	float row = uv.y / thick;
	float n = floor(row), f = fract(row);
	float own = chance(n) * 0.7 + 0.3 * texture(close_map, vec2(uv.x * 0.35, n * 0.137)).r;
	float face = smoothstep(0.0, 0.25, f) * (1.0 - smoothstep(0.75, 1.0, f));
	float bevel = sin(TAU * f) * (1.0 - smoothstep(0.16, 0.34, min(f, 1.0 - f)));
	return own * vec2(face, bevel);
}

vec3 paper_seed(vec2 cell) {
	vec3 a = fract(cell.xyx * vec3(0.1031, 0.1030, 0.0973));
	a += dot(a, a.yzx + 33.33);
	return fract((a.xxy + a.yzz) * a.zyx);
}

// Damp gets into runs of leaves together. Let the larger stain turn the
// corner of the book, with a few much fainter flecks on the dry paper.
float damp(vec2 p) {
	vec2 i = floor(p), q = smoothstep(vec2(0.0), vec2(1.0), fract(p));
	float lo = mix(paper_seed(i).x, paper_seed(i + vec2(1, 0)).x, q.x);
	float hi = mix(paper_seed(i + vec2(0, 1)).x, paper_seed(i + vec2(1, 1)).x, q.x);
	return smoothstep(0.40, 0.77, mix(lo, hi, q.y));
}

float foxing(vec2 p, float px) {
	vec3 seed = paper_seed(floor(p));
	vec2 q = (fract(p) - 0.24 - 0.52 * seed.xy) * vec2(0.91, 1.24);
	float r = length(q) / (0.061 + 0.15 * fract(seed.x * 9.31 + seed.y * 3.17));
	float edge = mix(0.06, 0.56, fract(seed.y * 13.57));
	return smoothstep(0.49, 0.92, seed.z) * (1.0 - smoothstep(edge, 1.0, r))
		* (1.0 - smoothstep(0.004, 0.015, px));
}

void vertex() {
	up = NORMAL;
	paper_at = VERTEX;
	COLOR.rgb = mix(COLOR.rgb / 12.92, pow((COLOR.rgb + 0.055) / 1.055, vec3(2.4)), step(vec3(0.04045), COLOR.rgb));
}

void fragment() {
	// A slight ripple continues around the corner of the same gathering.
	float run = dot(paper_at, vec3(3.74, 1.21, 2.96));
	float ripple = 0.0023 * sin(run + UV.y * 11.0) + 0.00054 * sin(run * 2.7 + UV.y * 31.0);
	vec2 cut = UV + vec2(0.0, ripple);
	float px = max(fwidth(cut.y), 1e-5);
	vec2 fine = leaf(cut, 0.0065) * (1.0 - smoothstep(0.0022, 0.0065, px));
	vec2 coarse = leaf(cut + 3.1, 0.031) * (1.0 - smoothstep(0.010, 0.031, px));
	vec4 mid = texture(close_map, UV * vec2(0.5, 2.2)), wide = texture(close_map, UV * vec2(0.19, 0.42) + 0.4);
	vec3 a = vec3(0.60, 0.47, 0.29) * COLOR.rgb;
	a *= mix(0.80, 1.16, mid.g) * (1.0 - 0.295 * fine.x - 0.21 * coarse.x);
	a = mix(a, a * vec3(0.62, 0.50, 0.36), smoothstep(0.45, 0.80, wide.g) * 0.75);
	float footprint = max(fwidth(UV.x), px);
	if (footprint < 0.015) {
		vec2 patch_at = vec2(dot(paper_at.xz, vec2(3.7, 3.1)), cut.y * 6.8);
		float stain = damp(patch_at + COLOR.rg + (mid.rg - 0.5) * 0.23);
		vec2 spot = cut + COLOR.rg * vec2(0.82, 0.51) + patch_at * 0.024;
		float marks = foxing(spot * 12.5, footprint) + 0.82 * foxing(spot * 32.0 + 0.7, footprint * 2.0);
		float strength = marks * (0.07 + 1.04 * stain) + 0.12 * stain * (1.0 - smoothstep(0.007, 0.015, footprint));
		a *= mix(vec3(1.0), vec3(0.65, 0.41, 0.22), min(strength, 1.0));
	}
	NORMAL = normalize(NORMAL + BINORMAL * (0.41 * fine.y + 0.22 * coarse.y));
	float lies = smoothstep(0.35, 0.95, normalize(up).y + (mid.r - 0.5) * 0.4);
	a = mix(a, vec3(0.19, 0.165, 0.14) * mix(0.7, 1.3, mid.r), lies * 0.7);
	ALBEDO = a;
	ROUGHNESS = 0.93;
	SPECULAR = 0.25;
	AO = 1.0 - 0.45 * coarse.x - 0.35 * fine.x;
	AO_LIGHT_AFFECT = 0.6;
	vec3 w = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz, wn = normalize(mat3(INV_VIEW_MATRIX) * NORMAL);
	vec3 l = cave_light(w, wn);
	IRRADIANCE = vec4(l, 1.0);
	RADIANCE = vec4(l, 1.0);
}
