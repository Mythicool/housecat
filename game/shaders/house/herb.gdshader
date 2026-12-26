shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
#include "res://shaders/house/gi.gdshaderinc"

// PropPlants batches the pots by material. The alpha byte identifies
// the UV layout, never surface opacity. Colours are packed as sRGB.
void vertex() {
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
	if (!FRONT_FACING) NORMAL = -NORMAL;
	vec3 flat_n = NORMAL;
	float kind = COLOR.a;
	vec2 fw = max(fwidth(UV), vec2(0.0001));
	float u = abs(UV.x - 0.5) * 2.0;
	float t = UV.y;
	float lightness = 1.0;
	float vein = 0.0;
	float thin = 0.0;
	vec2 relief = vec2(0.0);
	vec3 leaf = COLOR.rgb;
	if (kind > 0.7) {
		// Side veins sweep towards the tip. Shorter, denser branching
		// on parsley, looser and more deeply puckered on the basil.
		bool basil = kind > 0.9;
		float rows = basil ? 5.0 : 3.0;
		float reach = (1.0 - 0.52 * t) * (basil ? 1.14 : 0.78);
		vec2 cell = UV * vec2(19.0, 27.0);
		float near_veins = 1.0 - smoothstep(0.008, 0.048, length(fw));
		float pulp = (field(cell) - 0.5) * near_veins;
		float stipple = (field(2.87 * cell) - 0.5) * near_veins;
		float phase = 0.14 * pulp + t * rows - reach * u * (0.53 + 0.62 * u);
		float distance_v = abs(fract(phase + 0.5) - 0.5);
		float width = min(0.48, fw.y * rows + 2.4 * fw.x);
		float rib = 1.0 - smoothstep(0.0, mix(0.075, 0.019, t) + fw.x, u);
		float side = (1.0 - smoothstep(0.0, 0.054 + width, distance_v))
				* (1.0 - smoothstep(0.0, 0.45, width)) * (1.0 - u * u);
		vein = max(rib, side * 0.72) * (1.0 - smoothstep(0.025, 0.21, fw.x));
		float fold = cos(phase * TAU) * (1.0 - smoothstep(0.08, 0.48, width));
		lightness = 0.80 + 0.21 * t + 0.11 * u - 0.056 * fold + 0.22 * pulp + 0.15 * stipple;
		relief = vec2(pulp * 0.15, 0.078 * sin(phase * TAU) * near_veins + stipple * 0.11);
		leaf = mix(leaf * vec3(0.81, 0.94, 1.11), vec3(0.055, 0.12, 0.068), 0.13);
		leaf = mix(leaf, vec3(0.33, 0.47, 0.11), 0.42 * vein);
		thin = 0.18;
	} else if (kind > 0.30) {
		float ridges = cos(UV.x * TAU * 7.0) * (1.0 - smoothstep(0.012, 0.072, fw.x));
		lightness = 0.78 + 0.30 * t + 0.08 * ridges;
		leaf = mix(leaf, vec3(0.39, 0.49, 0.15), 0.26 * (1.0 - smoothstep(0.0, 0.22, t)));
		thin = 0.09;
	} else if (kind > 0.10) {
		float crest = cos(UV.x * TAU * 10.0) * (1.0 - smoothstep(0.012, 0.056, fw.x));
		vec2 areole_uv = UV * vec2(18.0, 12.0);
		float close_up = 1.0 - smoothstep(0.003, 0.026, length(fw));
		float bloom = field(areole_uv) - 0.5;
		float fleck = (field(areole_uv * 4.7) - 0.5) * close_up;
		lightness = 0.79 + 0.31 * t + 0.18 * crest + 0.22 * bloom + 0.23 * fleck;
		relief = vec2(0.15 * fleck, 0.075 * bloom);
		leaf = mix(leaf, vec3(0.053, 0.119, 0.060), 0.23);
		leaf += vec3(0.042, 0.043, 0.003) * max(0.0, crest) * t;
	} else {
		lightness = 0.76 + 0.42 * t;
		thin = 0.35;
	}
	NORMAL = normalize(NORMAL + TANGENT * relief.x + BINORMAL * relief.y);
	ALBEDO = leaf * lightness;
	BACKLIGHT = ALBEDO * thin;
	ROUGHNESS = 0.52 + 0.13 * vein;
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
