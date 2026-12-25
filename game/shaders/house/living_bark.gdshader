shader_type spatial;
render_mode diffuse_burley, specular_disabled;
#include "res://shaders/house/gi.gdshaderinc"

// Dry bark on the short logs beside the fire. U runs along the grain, in metres.
float grain_hash(vec2 p) {
	vec3 q = fract(p.xyx * vec3(0.1031, 0.1030, 0.0973));
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}

float grain(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(grain_hash(i), grain_hash(i + vec2(1.0, 0.0)), f.x),
	           mix(grain_hash(i + vec2(0.0, 1.0)), grain_hash(i + vec2(1.0)), f.x), f.y);
}

void fragment() {
	float footprint = max(fwidth(UV.x), fwidth(UV.y));
	float detail = 1.0 - smoothstep(0.0006, 0.0032, footprint);
	float ridges = 1.0 - smoothstep(0.002, 0.012, footprint);
	vec2 p = UV;
	float sway = grain(p * vec2(12.0, 33.0));
	float chip = grain(p * vec2(96.0, 131.0));
	p.y += 0.012 * (sway - 0.5) + 0.002 * (chip - 0.5);
	float plate = grain(p * vec2(24.0, 108.0));
	float fibre = grain(p * vec2(64.0, 391.0));
	float fleck = grain(p * vec2(485.0, 725.0));
	float cut = (1.0 - smoothstep(0.02, 0.135, abs(plate - 0.48) + 0.11 * (fibre - 0.5))) * ridges;
	float value = 0.47 + 0.37 * (sway - 0.5) + 0.27 * (chip - 0.5);
	value += ridges * (0.45 * (plate - 0.5) - 0.41 * cut);
	value += detail * (0.47 * (fibre - 0.5) + 0.4 * (fleck - 0.5));
	vec3 dark = vec3(0.022, 0.011, 0.006);
	vec3 pale = vec3(0.22, 0.155, 0.101);
	ALBEDO = mix(dark, pale, pow(clamp(value, 0.0, 1.0), 1.7));
	ROUGHNESS = 0.94;
	AO = 1.0 - 0.32 * cut;
	float across = ridges * (plate - 0.5) * 0.65 + detail * (fibre - 0.5) * 0.36;
	NORMAL = normalize(NORMAL + BINORMAL * across + TANGENT * (chip - 0.5) * ridges * 0.20);
	if (gi_on > 0.5) {
		vec3 wp = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
		vec3 wn = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
		IRRADIANCE = vec4(gi_light(wp, wn) * gi_shade(wp, wn), 1.0);
		RADIANCE = vec4(0.0, 0.0, 0.0, 1.0);
	}
}
