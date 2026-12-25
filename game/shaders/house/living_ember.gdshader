shader_type spatial;
render_mode diffuse_lambert, specular_schlick_ggx;
// Burnt wood and coals: black charcoal that has cracked along and across the grain, powdery ash where nothing disturbs it, and a glow deep in the cracks where the air reaches it.
// COLOR.r: how much it glows here, COLOR.g: ash. The logs lie along x, so the cracks are longer that way.
#include "res://shaders/house/gi.gdshaderinc"
global uniform float game_time;
uniform float glow = 1.0;              // set by LivingFire
varying vec3 place;

vec3 hash3(vec3 p) { return fract(sin(vec3(dot(p, vec3(127.1, 311.7, 74.7)), dot(p, vec3(269.5, 183.3, 246.1)), dot(p, vec3(113.5, 271.9, 124.6)))) * 43758.5453); }
float soft(vec3 p) {
	vec3 i = floor(p), f = p - i;
	f = f * f * (3.0 - 2.0 * f);
	vec4 a = vec4(hash3(i).x, hash3(i + vec3(1, 0, 0)).x, hash3(i + vec3(0, 1, 0)).x, hash3(i + vec3(1, 1, 0)).x);
	vec4 b = vec4(hash3(i + vec3(0, 0, 1)).x, hash3(i + vec3(1, 0, 1)).x, hash3(i + vec3(0, 1, 1)).x, hash3(i + vec3(1, 1, 1)).x);
	a = mix(a, b, f.z);
	return mix(mix(a.x, a.y, f.x), mix(a.z, a.w, f.x), f.y);
}
// distance to the border of a flake, and a number of the flake
vec2 flakes(vec3 p) {
	vec3 i = floor(p), f = p - i;
	float a = 9.0, b = 9.0, id = 0.0;
	for (int z = -1; z <= 1; z++) for (int y = -1; y <= 1; y++) for (int x = -1; x <= 1; x++) {
		vec3 g = vec3(float(x), float(y), float(z)), r = hash3(i + g);
		vec3 d = abs(g + r * 0.8 + 0.1 - f);
		float l = max(d.x, max(d.y, d.z)) * 0.7 + 0.3 * length(d);
		if (l < a) { b = a; a = l; id = r.x; } else if (l < b) b = l;
	}
	return vec2(b - a, id);
}

void vertex() { place = VERTEX; }

void fragment() {
	float big = soft(place * 21.0), mid = soft(place * 74.0 + 5.0), fine = soft(place * 260.0);
	vec3 bent = place + 0.011 * (vec3(big, mid, soft(place * 48.0 + 9.0)) - 0.5);
	// Char splits along the log grain. The little coals on the grate
	// break into more nearly round flakes. Filter narrow distant cracks.
	float wood = smoothstep(0.095, 0.155, place.y);
	vec3 scale = mix(vec3(79.0), vec3(31.0, 110.0, 97.0), wood);
	vec2 f = flakes(bent * scale);
	float width = 0.048 + 0.12 * mid;
	float pixel = min(0.5, length(fwidth(bent * scale)) * 0.48);
	float crack = (1.0 - smoothstep(-pixel, width + pixel, f.x)) * smoothstep(0.18, 0.55, mid + 0.35 * big);
	crack = mix(crack, 0.12, smoothstep(0.12, 0.48, pixel));
	float up = (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).y;
	float breath = 0.72 + 0.28 * sin(game_time * (0.6 + 0.7 * big) + big * 30.0) * sin(game_time * 1.7 + mid * 9.0);
	float hot = COLOR.r * mix(1.35, 0.30, smoothstep(-0.6, 0.7, up)) * smoothstep(0.30, 0.72, big + 0.30 * COLOR.r) * breath * glow;
	float ash = COLOR.g * smoothstep(0.52, 0.95, 0.42 * mid + 0.20 * fine + 0.30 * big + 0.42 * up) * (1.0 - 0.75 * crack);
	ALBEDO = mix(vec3(0.020, 0.018, 0.017) * (0.7 + 0.8 * f.y * fine), vec3(0.27, 0.255, 0.24) * (0.75 + 0.4 * fine), ash);
	ROUGHNESS = mix(0.50, 0.97, ash);
	SPECULAR = 0.4 * (1.0 - ash);
	// a thin skin of ash glows through in deep red, cracks burn orange, only the hottest places turn yellow
	float e = hot * (crack + 0.09 * (1.0 - ash) * smoothstep(0.35, 0.8, mid + 0.4 * f.y));
	EMISSION = mix(vec3(1.0, 0.034, 0.002), vec3(1.0, 0.26, 0.031), smoothstep(0.14, 0.98, e)) * e * 1.33;
	AO = 1.0 - 0.6 * crack;
	if (gi_on > 0.5) {
		vec3 wp = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
		vec3 wn = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
		IRRADIANCE = vec4(gi_light(wp, wn) * gi_shade(wp, wn), 1.0);
		RADIANCE = IRRADIANCE;
	}
}

// The lamp of the fire stands a hand away. Without a limit everything near it would be plain white.
void light() {
	DIFFUSE_LIGHT += clamp(dot(NORMAL, LIGHT), 0.0, 1.0) * min(ATTENUATION, 2.2) * LIGHT_COLOR / PI;
}
