shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
#include "res://shaders/house/gi.gdshaderinc"
#include "res://shaders/house/package_ink.gdshaderinc"

// The colour's fourth channel selects the finish of each tiny part.
// None of the miniatures is translucent. The separate shell is glass.
uniform int scene_id = 0;
global uniform vec3 sun_color;
global uniform vec3 sun_dir;

varying vec3 object_mm;

void vertex() {
	object_mm = VERTEX * 1000.0;
	COLOR.rgb = pow((COLOR.rgb + 0.055) / 1.055, vec3(2.4));
}

float powder(vec3 q) {
	q = fract(q * vec3(0.131, 0.173, 0.127));
	q += dot(q, q.zxy + 31.56);
	return fract((q.x + q.y) * q.z);
}

float plaque(vec2 p, float aa) {
	if (scene_id == 0) return pk_type(p, 0.805, aa, 10, ivec4(16, 9, 14, 5), ivec4(0, 12, 15, 4), ivec4(7, 5, 0, 0));
	if (scene_id == 1) return pk_type(p, 0.805, aa, 10, ivec4(2, 5, 12, 12), ivec4(0, 20, 15, 23), ivec4(5, 18, 0, 0));
	if (scene_id == 2) return pk_type(p, 0.805, aa, 10, ivec4(14, 15, 18, 20), ivec4(8, 0, 12, 9), ivec4(14, 5, 0, 0));
	return pk_type(p, 0.853, aa, 9, ivec4(8, 9, 7, 8), ivec4(0, 16, 1, 19), ivec4(19, 0, 0, 0));
}

// An enamel cartouche, two rivets and small interrupted diamonds in the
// turned band. A second title faces out if the globe rolls onto its back.
vec3 band(vec2 p, float aa, out float metal) {
	vec3 brass = vec3(0.752, 0.431, 0.116);
	vec3 stain = vec3(0.211, 0.082, 0.019);
	vec3 enamel = scene_id == 0 ? vec3(0.145, 0.018, 0.011) : vec3(0.012, 0.059, 0.071);
	if (scene_id == 1) enamel = vec3(0.021, 0.053, 0.141);
	if (scene_id == 3) enamel = vec3(0.019, 0.098, 0.063);
	vec2 q = abs(p);
	float turn = abs(q.y - 4.61);
	float rule = min(turn - 0.246, abs(q.y - 3.75) - 0.113);
	vec3 gold = mix(brass, stain, pk_ink(rule, aa));
	float d = pk_rect(p, vec2(25.13, 4.05), 2.21);
	float coat = pk_ink(d, aa);
	float pin = length(q - vec2(22.56, 0.0));
	float trim = min(abs(d + 0.57) - 0.117, pin - 0.904);
	float letters = plaque(p, aa);
	float inlay = max(pk_ink(trim, aa), letters);
	gold = mix(gold, enamel, coat);
	gold = mix(gold, mix(brass, vec3(0.988, 0.865, 0.526), letters), inlay);
	gold = mix(gold, stain, pk_ink(max(pin - 0.61, abs(p.y) - 0.087), aa));
	float x = abs(mod(q.x - 25.04, 4.904) - 2.452);
	float cut = abs(x * 1.12 + q.y * 0.937 - 2.39) - 0.198;
	cut = min(cut, length(vec2(x, q.y)) - 0.539);
	gold = mix(gold, stain, pk_ink(max(cut, 25.07 - q.x), aa));
	metal = mix(0.68, 0.08, coat * (1.0 - inlay));
	return gold;
}

void fragment() {
	vec3 flat_n = NORMAL;
	vec3 local = object_mm;
	float grain = powder(floor(local * 4.0));
	float fine = 1.0 - smoothstep(0.13, 0.46, length(fwidth(local)));
	float aa = max(0.038, 0.50 * length(fwidth(UV * vec2(198.235, 11.0))));
	float finish = COLOR.a;
	vec3 dye = COLOR.rgb;
	vec3 glow = vec3(0.0);
	float metal = 0.0;
	float rough = 0.67;
	if (finish < 0.12) {
		float shine = pow(1.0 - max(0.0, dot(flat_n, VIEW)), 3.0);
		dye = mix(dye, vec3(1.0), 0.52);
		glow = dye * (0.17 + 0.68 * shine);
		metal = 0.54;
		rough = 0.19;
	} else if (finish < 0.30) {
		vec2 p = vec2((fract(2.0 * UV.x) - 0.5) * 99.117, (0.5 - UV.y) * 11.0);
		dye = band(p, aa, metal);
		rough = 0.358 - metal * 0.134;
	} else if (finish < 0.41) {
		metal = 0.73;
		rough = 0.29;
	} else if (finish < 0.63) {
		glow = vec3(1.0, 0.392, 0.069) * 0.79;
		rough = 0.25;
	} else if (finish < 0.88) {
		dye *= vec3(0.86, 0.927, 1.0) * (1.0 + 0.17 * fine * (grain - 0.5));
		rough = 0.89 - fine * smoothstep(0.965, 1.0, grain) * 0.46;
	} else {
		dye *= 1.0 + 0.069 * (grain - 0.5) * fine;
	}
	// The mantel globe catches direct light through the south windows.
	// Attenuate the sunward face through the thick curved glass.
	if (scene_id == 0 && finish > 0.63) {
		vec3 wn = normalize((INV_VIEW_MATRIX * vec4(flat_n, 0.0)).xyz);
		float beam = max(0.0, dot(wn, sun_dir)) * sun_color.g;
		dye /= 1.0 + (finish < 0.88 ? 0.49 : 0.31) * beam;
	}
	ALBEDO = dye;
	METALLIC = metal;
	ROUGHNESS = rough;
	EMISSION = glow;
	SPECULAR = 0.406;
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
