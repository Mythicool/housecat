shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
#include "res://shaders/house/gi.gdshaderinc"

// Amber and brown resin swirls continue through the spine and all the
// teeth. Use the local section of the comb so a falling piece keeps them.
varying vec3 resin;

void vertex() {
	resin = VERTEX * 1000.0;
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
	vec2 p = resin.xz * vec2(0.15, 0.12) + vec2(0.027, -0.037) * resin.y;
	float px = length(fwidth(p));
	vec2 warp = vec2(field(p * 1.8), field(p * 2.1 + 16.13)) - 0.5;
	p += 0.77 * warp;
	float veins = field(p * 3.8) - 0.5;
	float pigment = field(p) * 0.7 + field(p * 1.7 + 13.7) * 0.3 + veins * 0.12;
	float soft = 0.025 + 0.19 * px;
	float dark = smoothstep(0.50 - soft, 0.51 + soft, pigment);
	float amber = 1.0 - smoothstep(0.25, 0.52, pigment);
	vec3 body = mix(vec3(0.23, 0.053, 0.010), vec3(0.72, 0.268, 0.048), amber);
	body = mix(body, vec3(0.049, 0.012, 0.005), dark);
	float edge = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	ALBEDO = mix(body, vec3(0.203, 0.058, 0.012), smoothstep(0.30, 1.1, px));
	ALBEDO += vec3(0.074, 0.022, 0.003) * edge * (1.0 - dark * 0.7);
	ROUGHNESS = 0.225 + 0.06 * veins;
	SPECULAR = 0.39;
	BACKLIGHT = ALBEDO * 0.32;
	vec3 flat_n = NORMAL;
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
