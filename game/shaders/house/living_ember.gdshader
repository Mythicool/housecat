shader_type spatial;
render_mode diffuse_lambert, specular_schlick_ggx;
// Burnt wood and coals: charcoal with a net of fine cracks, gray ash on top, and glowing where the air reaches it. COLOR.r: how much it glows here, COLOR.g: ash.
#include "res://shaders/house/gi.gdshaderinc"
global uniform float game_time;
uniform float glow = 1.0;              // set by LivingFire
varying vec3 place;

vec3 hash3(vec3 p) { return fract(sin(vec3(dot(p, vec3(127.1, 311.7, 74.7)), dot(p, vec3(269.5, 183.3, 246.1)), dot(p, vec3(113.5, 271.9, 124.6)))) * 43758.5453); }
// distance to the border of square-ish flakes, and a number of the flake
vec2 flakes(vec3 p) {
	vec3 i = floor(p), f = p - i;
	float a = 9.0, b = 9.0, id = 0.0;
	for (int z = -1; z <= 1; z++) for (int y = -1; y <= 1; y++) for (int x = -1; x <= 1; x++) {
		vec3 g = vec3(float(x), float(y), float(z)), r = hash3(i + g);
		vec3 d = abs(g + r * 0.8 + 0.1 - f);
		float l = max(d.x, max(d.y, d.z)) * 0.6 + 0.4 * length(d);
		if (l < a) { b = a; a = l; id = r.x; } else if (l < b) b = l;
	}
	return vec2(b - a, id);
}

void vertex() { place = VERTEX; }

void fragment() {
	vec3 bent = place + 0.006 * sin(place.yzx * 90.0) + 0.002 * sin(place.zxy * 310.0);
	vec2 f = flakes(bent * 74.0);
	float crack = 1.0 - smoothstep(0.0, 0.13, f.x);
	vec2 big = flakes(place * 19.0 + 3.0);
	float breath = 0.75 + 0.25 * sin(game_time * (0.7 + big.y) + big.y * 40.0) * sin(game_time * 1.9 + f.y * 6.0);
	float up = (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).y;
	float heat = COLOR.r * mix(1.5, 0.22, smoothstep(-0.7, 0.8, up)) * glow * (0.35 + 0.65 * smoothstep(0.35, 0.95, big.y + 0.35 * COLOR.r)) * breath;
	float ash = COLOR.g * smoothstep(0.35, 0.8, f.y * 0.6 + 0.45 * up);
	ALBEDO = mix(vec3(0.022, 0.020, 0.019) * (0.7 + 0.9 * f.y), vec3(0.30, 0.285, 0.27), ash * (1.0 - crack * 0.7));
	ROUGHNESS = mix(0.55, 0.95, ash);
	SPECULAR = 0.35;
	float e = heat * (0.05 + 0.10 * smoothstep(0.5, 1.0, f.y) + crack * crack);
	EMISSION = mix(vec3(1.0, 0.075, 0.008), vec3(1.0, 0.36, 0.07), smoothstep(0.45, 1.3, e)) * e * 1.1;
	AO = 1.0 - 0.6 * crack;
	if (gi_on > 0.5) {
		vec3 wp = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
		vec3 wn = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
		IRRADIANCE = vec4(gi_light(wp, wn) * gi_shade(wp, wn), 1.0);
		RADIANCE = IRRADIANCE;
	}
}

// The lamp of the fire stands between the logs. Without a limit everything near it would be plain white.
void light() {
	DIFFUSE_LIGHT += clamp(dot(NORMAL, LIGHT), 0.0, 1.0) * min(ATTENUATION * LIGHT_COLOR, vec3(4.0, 3.0, 2.0)) / PI;
}
