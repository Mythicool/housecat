shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
#include "res://shaders/house/gi.gdshaderinc"
#include "res://shaders/house/package_ink.gdshaderinc"

uniform int part = 0;

float paper_grain(vec2 p) {
	vec3 q = fract(p.xyx * vec3(0.1631, 0.1050, 0.1103));
	q += dot(q, q.yzx + 32.31);
	return fract((q.x + q.y) * q.z) - 0.5;
}

// Two impressions inside the tube. Each is seen across the opening.
vec3 lining(vec2 p, float aa) {
	vec3 pulp = vec3(0.713, 0.578, 0.352);
	vec3 teal = vec3(0.011, 0.112, 0.097);
	vec3 gold = vec3(0.787, 0.268, 0.023);
	float border = abs(p.y);
	vec3 dye = mix(pulp, teal, pk_ink(7.33 - border, aa));
	dye = mix(dye, gold, pk_ink(abs(border - 6.46) - 0.263, aa));
	dye = mix(dye, vec3(0.366, 0.222, 0.098), pk_ink(9.29 - border, aa));
	// Three cells of honeycomb beside the name.
	vec2 h = p + vec2(11.21, 0.0);
	vec2 q = abs(h + vec2(1.67, 0.0));
	vec2 a = abs(vec2(h.x - 2.26, abs(h.y) - 2.29));
	float d = min(max(dot(q, vec2(0.8660254, 0.5)), q.y), max(dot(a, vec2(0.8660254, 0.5)), a.y));
	dye = mix(dye, gold, pk_ink(d - 2.04, aa));
	dye = mix(dye, teal, pk_ink(abs(d - 1.98) - 0.232, aa));
	float maker = pk_type(p - vec2(5.35, -2.12), 1.01, aa, 3,
			ivec4(2, 5, 5, 0), ivec4(0), ivec4(0));
	float width = pk_type(p - vec2(5.36, 3.62), 0.581, aa, 5,
			ivec4(28, 36, 0, 13), ivec4(13, 0, 0, 0), ivec4(0));
	return mix(dye, teal, max(maker, width));
}

void fragment() {
	vec3 flat_n = NORMAL;
	if (part == 0) {
		vec2 paper = UV * vec2(81.6814, 19.6);
		float aa = max(0.035, 0.5 * length(fwidth(paper)));
		vec2 p = vec2((fract(UV.x * 2.0 + 0.25) - 0.5) * 40.8407, paper.y - 9.8);
		float dots = paper_grain(floor(paper * 7.6)) * (1.0 - smoothstep(0.08, 0.41, aa));
		ALBEDO = lining(p, aa) * (1.0 + 0.14 * dots);
		ROUGHNESS = 0.89;
		SPECULAR = 0.22;
	} else {
		// Wound edges reflect in small groups. Filter both the individual
		// layers and the broader stepped bands at grazing angles.
		float theta = UV.x * TAU;
		float r = UV.y;
		float layer = r * 137.0 + sin(theta) * 0.26 + sin(theta * 3.0) * 0.15;
		float bands = layer * 0.154 + 0.09 * sin(theta + r * 32.0);
		float detail = 1.0 - smoothstep(0.23, 0.77, fwidth(layer));
		float broad = 1.0 - smoothstep(0.14, 0.66, fwidth(bands));
		float ridge = 0.263 * cos(layer * TAU) * detail + 0.144 * cos(bands * TAU) * broad;
		vec3 tint = mix(vec3(0.158, 0.056, 0.009), vec3(0.377, 0.177, 0.045), 0.19 + 0.74 * r);
		float rim = smoothstep(0.937, 1.0, r);
		ALBEDO = tint * (1.0 + ridge + 0.12 * rim);
		ROUGHNESS = 0.584 + 0.37 * ridge - 0.119 * rim;
		SPECULAR = 0.225;
		NORMAL = normalize(flat_n + BINORMAL * (0.148 * sin(layer * TAU) * detail + 0.061 * sin(bands * TAU) * broad));
	}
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
