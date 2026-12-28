shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
#include "res://shaders/house/gi.gdshaderinc"

varying vec3 clay;

void vertex() {
	clay = VERTEX;
}

// One turn of the pot is 32 cells. Wrap the seed across the lathe seam.
vec2 seed(vec2 p) {
	p.x = mod(p.x, 32.0);
	vec3 h = fract(p.xyx * vec3(0.1031, 0.1030, 0.0973));
	h += dot(h, h.yzx + 33.33);
	return fract((h.xx + h.yz) * h.zy);
}

// A fine hairline where two patches of cooling glaze meet.
float crazing(vec2 p) {
	p += 0.057 * sin(vec2(4.6 * p.y, TAU * p.x * 0.75) + 0.9 * sin(p.y * 2.0));
	vec2 nearest = vec2(9.0);
	for (int y = -1; y <= 1; y++) {
		for (int x = -1; x <= 1; x++) {
			vec2 cell = vec2(float(x), float(y));
			vec2 q = cell + 0.08 + 0.84 * seed(floor(p) + cell) - fract(p);
			float d = dot(q, q);
			nearest = vec2(min(nearest.x, d), min(nearest.y, max(nearest.x, d)));
		}
	}
	float px = max(0.018, length(fwidth(p)));
	return (1.0 - smoothstep(0.0, px, nearest.y - nearest.x)) * min(1.0, 0.09 / px);
}

void fragment() {
	vec2 p = UV * (32.0 / (TAU * 0.043));
	float seam = crazing(p);
	float wave = sin(3.3 * p.y + sin(TAU * p.x * 0.125));
	float height = clay.y + 0.00020 * sin(TAU * p.x * 0.25) + 0.00007 * wave;
	float lip = smoothstep(0.1026, 0.1032, height);
	float foot = 1.0 - smoothstep(0.0014, 0.0023, height);
	float inside = 1.0 - smoothstep(0.0391, 0.041, length(clay.xz));
	float well = inside * (1.0 - smoothstep(0.028, 0.106, clay.y));
	vec3 celadon = vec3(0.503, 0.565, 0.452) * (1.0 + 0.015 * wave - 0.21 * seam);
	ALBEDO = mix(celadon, vec3(0.39, 0.164, 0.061), max(lip, foot));
	ROUGHNESS = mix(0.192 + 0.015 * wave + 0.033 * seam, 0.63, foot);
	SPECULAR = 0.49;
	AO = (1.0 - well * 0.81) * mix(0.53, 1.0, smoothstep(0.0, 0.011, clay.y));
	AO_LIGHT_AFFECT = 0.38;
	if (gi_on > 0.5) {
		vec3 wp = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
		vec3 wn = normalize(mat3(INV_VIEW_MATRIX) * NORMAL);
		vec3 wv = normalize(mat3(INV_VIEW_MATRIX) * VERTEX);
		vec4 irr, rad;
		gi_all(wp, wn, wn, wv, ROUGHNESS, irr, rad);
		IRRADIANCE = irr;
		RADIANCE = rad;
	}
}
