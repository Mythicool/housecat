shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
#include "res://shaders/house/gi.gdshaderinc"

// Each wad is wound in alternating directions. Project two offset
// fields in jar space so the grain follows it when the jar rolls.
varying vec3 mm;

void vertex() {
	mm = VERTEX * 1000.0;
	COLOR.rgb = pow((COLOR.rgb + 0.055) / 1.055, vec3(2.4));
}

float random_cell(vec2 p) {
	vec3 a = fract(p.xyx * vec3(0.1031, 0.1030, 0.0973));
	a += dot(a, a.yzx + 33.33);
	return fract((a.x + a.y) * a.z);
}

float field(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f *= f * (3.0 - 2.0 * f);
	return mix(mix(random_cell(i), random_cell(i + vec2(1.0, 0.0)), f.x),
			mix(random_cell(i + vec2(0.0, 1.0)), random_cell(i + vec2(1.0)), f.x), f.y);
}

void fragment() {
	vec3 flat_n = NORMAL;
	vec2 p = mm.xy + vec2(0.53, 0.37) * mm.z;
	vec2 q = vec2(mm.z - 0.46 * mm.y, mm.x + 0.82 * mm.y);
	float pixel = length(fwidth(mm));
	float fine = 1.0 - smoothstep(0.10, 0.78, pixel);
	float broad = field(p * 0.24) + field(q * 0.36) - 1.0;
	vec2 drift = vec2(0.66 * sin(p.x * 0.58 + mm.z * 0.4), 0.59 * cos(q.x * 0.63));
	float threads = field(vec2(0.74, 4.8) * (p + drift.yx));
	float curls = field(vec2(0.84, 3.9) * (q + drift));
	float fibre = (threads + curls - 1.0) * fine;
	float close = 1.0 - smoothstep(0.5, 3.3, pixel);
	// The lid and heel shade the cotton tucked against them.
	float edge = smoothstep(0.0, 17.0, mm.y) * (1.0 - smoothstep(73.0, 98.0, mm.y));
	ALBEDO = COLOR.rgb * (0.86 + 0.21 * broad * close + 0.37 * fibre) * mix(0.66, 1.0, edge);
	ROUGHNESS = 0.935;
	SPECULAR = 0.135;
	NORMAL = normalize(NORMAL + fine * 0.16 * ((threads - 0.5) * TANGENT + (curls - 0.5) * BINORMAL));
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
