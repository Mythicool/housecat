shader_type spatial;
// A cut face has fine, uneven bubbles. The shell browns more, especially
// on the shoulders. Use the loaf's own UVs so the grain rides the carriage.
render_mode diffuse_burley, specular_schlick_ggx;
#include "res://shaders/house/gi.gdshaderinc"

uniform bool loose = false;
uniform bool burnt = false;
uniform bool buttered = false;
varying vec3 slice;
varying flat float crumb;
varying flat vec2 offset;

void vertex() {
	crumb = step(0.50, COLOR.r);
	slice = VERTEX;
	offset = loose ? vec2(0.0) : mix(vec2(0.0), vec2(0.033, 0.014), step(0.0, VERTEX.z));
	COLOR.rgb = pow((COLOR.rgb + 0.055) / 1.055, vec3(2.4));
}

vec2 scatter(vec2 cell) {
	vec3 p = fract(cell.xyx * vec3(0.1031, 0.1030, 0.0973));
	p += dot(p, p.yzx + 33.33);
	return fract((p.xx + p.yz) * p.zy);
}

float speckle(vec2 p) {
	vec2 f = fract(p);
	vec2 i = floor(p);
	f = f * f * (3.0 - 2.0 * f);
	vec2 corners = mix(scatter(i), scatter(i + vec2(1.0, 0.0)), f.x);
	vec2 top = mix(scatter(i + vec2(0.0, 1.0)), scatter(i + vec2(1.0)), f.x);
	return mix(corners.x, top.x, f.y);
}

void fragment() {
	vec2 p = UV + offset;
	float px = max(length(fwidth(UV)), 0.000001);
	float rise = speckle(p * 105.0);
	float flour = speckle(p * 345.0);
	float grain = speckle(p * 1450.0);
	float fine = 1.0 - smoothstep(0.00029, 0.00094, px);
	float close = 1.0 - smoothstep(0.00065, 0.0025, px);
	float mottling = 0.53 * rise + 0.47 * flour;
	float pores = 0.0;
	float edge = 0.0;
	vec2 slope = vec2(0.0);
	if (close > 0.0) {
		vec2 cells = p * vec2(404.0, 464.0) + vec2(1.15 * rise, 0.71 * flour);
		vec2 rnd = scatter(floor(cells));
		vec2 q = fract(cells) - 0.5 - (rnd - 0.5) * 0.44;
		float radius = 0.039 + 0.201 * rnd.x * rnd.x;
		float d = length(q) - radius + (grain - 0.5) * fine * 0.18;
		float aa = max(0.03, px * 254.0);
		pores = (1.0 - smoothstep(-aa, aa, d)) * close;
		edge = (1.0 - smoothstep(0.0, 0.078 + aa, abs(d - 0.046))) * close;
		slope = q * edge * 1.35 + (grain - 0.5) * fine * vec2(0.36, 0.24);
	}
	vec3 base = COLOR.rgb;
	float tone = 0.77 + 0.53 * mottling + 0.44 * fine * (grain - 0.5);
	float baked = smoothstep(0.021, 0.88, mottling);
	vec3 golden = mix(base * vec3(1.05, 0.86, 0.90), vec3(0.88, 0.55, 0.25), 0.22 + 0.54 * baked);
	vec3 crust = mix(base * 0.89, vec3(0.45, 0.164, 0.039), 0.13 + 0.51 * baked);
	vec3 albedo = mix(crust, golden, crumb);
	// A crisp patch in the middle with a narrow gold rim at the crust.
	// The butter is on the same cut face even when the toast turns over.
	float glaze = 0.0;
	float pat = 0.0;
	if (burnt) {
		vec2 q = slice.xz * vec2(21.0, 24.0);
		float band = smoothstep(0.35, 0.97, max(abs(q.x), abs(q.y)));
		float scorch = 1.0 - smoothstep(0.46, 0.83, mottling + 0.27 * band);
		vec3 brown = albedo * vec3(0.36, 0.20, 0.13);
		albedo = mix(brown, vec3(0.030, 0.015, 0.010), scorch);
	} else if (buttered && crumb > 0.5 && slice.y > 0.007) {
		vec2 q = (slice.xz - vec2(0.0025, -0.0015)) * 1000.0;
		q = mat2(vec2(0.94, 0.342), vec2(-0.342, 0.94)) * q;
		float pool = length(q * vec2(0.8, 1.10)) + (rise - 0.5) * 14.0 + (flour - 0.5) * 4.0;
		glaze = 1.0 - smoothstep(15.0, 23.0, pool);
		vec2 b = abs(q + vec2(1.5, 1.0)) - vec2(8.7, 6.2);
		float d = length(max(b, vec2(0.0))) + min(max(b.x, b.y), 0.0) + (flour - 0.5) * 0.9;
		float w = max(0.46, px * 725.0);
		pat = 1.0 - smoothstep(2.4 - w, 2.4 + w, d);
		albedo *= mix(vec3(1.0), vec3(1.18, 0.91, 0.47), glaze);
		albedo = mix(albedo, vec3(0.99, 0.77, 0.30), pat);
		tone = mix(tone, 1.0 - 0.21 * smoothstep(0.3, 2.3, d), pat);
		slope = mix(slope, q / max(length(q), 1.0) * smoothstep(-0.8, 1.9, d) * 0.35, pat);
	}
	float bubbles = mix(0.32, 0.87, crumb) * (1.0 - 0.87 * pat);
	ALBEDO = albedo * tone * (1.0 + (edge * 0.22 - pores * 0.61) * bubbles);
	vec3 flat_n = NORMAL;
	NORMAL = normalize(flat_n + (TANGENT * slope.x - BINORMAL * slope.y) * bubbles);
	ROUGHNESS = mix(mix(0.79, 0.94, crumb), 0.32, glaze);
	SPECULAR = 0.23 + 0.18 * glaze;
	AO = 1.0 - pores * 0.26 * (1.0 - pat);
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
