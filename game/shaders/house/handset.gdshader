shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
#include "res://shaders/house/gi.gdshaderinc"
#include "res://shaders/house/package_ink.gdshaderinc"

// The whole row of controls is one material. The integral U coordinate
// chooses the symbol, and each key carries its own sRGB rubber tint.
void vertex() {
	COLOR.rgb = pow((COLOR.rgb + 0.055) / 1.055, vec3(2.4));
}

float handset_mark(int id, vec2 p, float aa) {
	if (id < 10) return pk_type(p, 0.097, aa, 1, ivec4(27 + id, 0, 0, 0), ivec4(0), ivec4(0));
	if (id == 20) return pk_type(p, 0.063, aa, 2, ivec4(15, 11, 0, 0), ivec4(0), ivec4(0));
	vec2 a = abs(p);
	float d = 2.0;
	float width = 0.035;
	if (id == 10) { // Power
		d = max(abs(length(p - vec2(0.0, 0.026)) - 0.227), min(0.102 - a.x, -p.y));
		d = min(d, pk_line(p, vec2(0.0, -0.272), vec2(0.0, -0.014)));
	} else if (id == 11) { // Input
		d = abs(pk_rect(p - vec2(0.05, 0.0), vec2(0.196, 0.204), 0.051));
		d = max(d, min(-p.x, 0.10 - a.y));
		d = min(d, pk_line(p, vec2(-0.275, 0.0), vec2(0.088, 0.0)));
		d = min(d, pk_line(vec2(p.x, a.y), vec2(-0.025, 0.112), vec2(0.09, 0.0)));
	} else if (id == 12) { // Muted speaker
		d = max(a.y - 0.109, abs(p.x + 0.197) - 0.045);
		d = min(d, max(abs(p.x + 0.086) - 0.055, a.y - p.x - 0.23));
		d = min(d, pk_line(vec2(p.x, a.y), vec2(0.074, 0.086), vec2(0.159, 0.0)));
		d = min(d, pk_line(vec2(p.x, a.y), vec2(0.244, 0.086), vec2(0.159, 0.0)));
	} else if (id == 13) { // Return
		vec2 q = p - vec2(0.085, 0.055);
		d = max(abs(length(q) - 0.15), -q.x);
		d = min(d, pk_line(p, vec2(-0.22, -0.095), vec2(0.085, -0.095)));
		d = min(d, pk_line(p, vec2(-0.06, 0.205), vec2(0.085, 0.205)));
		d = min(d, pk_line(vec2(p.x, abs(p.y + 0.095)), vec2(-0.235, 0.0), vec2(-0.104, 0.128)));
	} else if (id == 14) { // Home
		d = pk_line(vec2(a.x, p.y), vec2(0.0, -0.238), vec2(0.243, -0.017));
		d = min(d, pk_line(vec2(a.x, p.y), vec2(0.176, -0.059), vec2(0.176, 0.203)));
		d = min(d, max(a.x - 0.175, abs(p.y - 0.203)));
	} else if (id == 15) {
		d = max(a.x - 0.206, min(a.y, abs(a.y - 0.166)));
	} else if (id >= 16 && id <= 19) {
		vec2 q = (id % 2 == 0) ? vec2(a.x, p.y) : vec2(a.y, -p.x);
		if (id >= 18) q.y = -q.y;
		d = pk_line(q, vec2(0.0, -0.115), vec2(0.205, 0.092));
		width = 0.054;
	} else if (id == 21 || id == 22) {
		d = max(a.y, a.x - 0.221);
		if (id == 21) d = min(d, max(a.x, a.y - 0.221));
		width = 0.042;
	} else if (id == 23) {
		d = max(p.x - 0.004 + a.y * 1.14, -0.245 - p.x);
		d = min(d, max(abs(abs(p.x - 0.17) - 0.068), a.y - 0.164));
	} else if (id == 24 || id == 25) {
		float x = id == 25 ? p.x : -p.x;
		d = max(x - 0.225 + a.y * 1.14, -x - 0.013);
		d = min(d, max(x + 0.006 + a.y * 1.14, -x - 0.244));
	} else if (id == 26) {
		d = abs(length(p) - 0.22);
	} else if (id == 27) {
		d = abs((a.x + a.y) - 0.262) * 0.707;
	} else if (id == 28) {
		d = pk_line(a, vec2(0.0), vec2(0.18));
		width = 0.044;
	} else if (id == 29) {
		d = min(pk_line(vec2(a.x, p.y), vec2(0.0, -0.234), vec2(0.236, 0.18)),
				max(a.x - 0.232, abs(p.y - 0.18)));
	} else if (id == 31) {
		// A small curled-paw emblem on the centre key.
		d = length(vec2(a.x - 0.048, p.y - 0.114) * vec2(0.90, 1.12)) - 0.081;
		d = min(d, length(vec2(a.x - 0.073, p.y + 0.154)) - 0.029);
		d = min(d, length(vec2(a.x - 0.209, p.y + 0.043)) - 0.023);
	}
	return pk_ink(d - width, aa);
}

void fragment() {
	vec3 flat_n = NORMAL;
	int id = int(floor(UV.x));
	vec2 p = vec2(fract(UV.x), UV.y) - 0.5;
	float aa = max(0.001, 0.49 * length(fwidth(UV)));
	vec3 dye = COLOR.rgb;
	if (id == 30) {
		// The dark gauze sits over a set of concentric driver vents.
		float r = length(p);
		vec2 weave = vec2(p.x + p.y, p.x - p.y) * 30.0;
		float detail = 1.0 - smoothstep(0.003, 0.015, aa);
		float holes = length(fract(weave) - 0.5) - 0.31;
		float grille = mix(0.27, pk_ink(holes, aa * 25.0), detail);
		float ring = smoothstep(0.15, 0.43, r);
		dye = dye * (0.85 + 0.70 * ring) * (1.0 - grille * 0.83);
		dye += vec3(0.009) * pow(max(0.0, cos(85.0 * r)), 4.0);
		ROUGHNESS = 0.81;
	} else {
		float mark = handset_mark(id, p, aa) * (1.0 - smoothstep(0.078, 0.255, aa));
		vec3 ink = vec3(0.90, 0.855, 0.734);
		if (dot(dye, vec3(0.21, 0.72, 0.07)) > 0.39) ink = vec3(0.023, 0.037, 0.039);
		if (id == 31) ink = vec3(0.82, 0.76, 0.68);
		dye = mix(dye, ink, mark);
		ROUGHNESS = 0.49 + 0.13 * mark;
	}
	ALBEDO = dye;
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
