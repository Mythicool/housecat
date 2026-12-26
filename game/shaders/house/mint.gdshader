shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
#include "res://shaders/house/gi.gdshaderinc"
#include "res://shaders/house/package_ink.gdshaderinc"

// Coordinates and relief in mm. One die carries a cat's mask, its
// partner a single numeral, crossed bay branches and the year of issue.
float dies(vec2 p, float aa, bool heads) {
	float r = length(p);
	float angle = atan(p.y, p.x + 0.0001);
	float bead = length(vec2(r - 6.08, fract(angle * (44.0 / TAU) + 0.5) - 0.5));
	float mark = max(pk_ink(bead - 0.172, aa), pk_ink(abs(r - 5.57) - 0.067, aa));
	if (heads) {
		vec2 q = vec2(abs(p.x), p.y);
		float chin = length((q - vec2(0.0, 0.54)) * vec2(0.90, 1.08)) - 3.02;
		float ear = max(0.79 * q.x - q.y - 5.99, q.y - 0.3);
		ear = max(ear, max(q.x - 3.18 - q.y * 0.08, -q.x - 1.05 * q.y - 1.22));
		float relief = pk_ink(min(chin, ear) - 0.06, aa);
		relief *= 1.0 - 0.67 * pk_ink(ear + 0.42, aa) * pk_ink(-chin - 0.06, aa);
		vec2 e = q - vec2(1.43, 0.18);
		float eye = abs(e.y + e.x * 0.28) + 0.72 * e.x * e.x - 0.39;
		float nose = max(-q.y + 0.73, q.x + 0.92 * q.y - 1.25);
		float muzzle = abs(length(q - vec2(0.53, 1.40)) - 0.54) - 0.096;
		float cut = min(min(eye, nose), max(muzzle, 1.37 - q.y));
		cut = min(cut, max(abs(q.y + 1.82) - 0.76, q.x - 0.23 + (q.y + 1.82) * 0.14));
		relief *= 1.0 - pk_ink(cut, aa);
		relief = max(relief, pk_ink(length(e * vec2(2.8, 1.0)) - 0.37, aa));
		float whisker = min(pk_line(q, vec2(1.73, 1.27), vec2(4.64, 1.52)),
				pk_line(q, vec2(1.74, 1.63), vec2(4.19, 2.61)));
		relief = mix(relief, 0.14, pk_ink(whisker - 0.18, aa));
		mark = max(mark, max(relief, 0.98 * pk_ink(whisker - 0.086, aa)));
		float star = min(abs(q.x), abs(q.y + 3.83)) + 0.23 * length(q - vec2(0.0, -3.83));
		mark = max(mark, pk_ink(star - 0.211, aa));
	} else {
		vec2 q = vec2(abs(p.x), p.y + 0.35);
		float bough = abs(length(q) - 4.15) - 0.079;
		float a = atan(q.y, q.x + 0.0001);
		float row = round(a * 3.6);
		float turn = row / 3.6;
		vec2 v = vec2(cos(turn), sin(turn));
		vec2 leaf = vec2(dot(q, v) - 4.15, dot(q, vec2(-v.y, v.x)));
		leaf.x = abs(leaf.x) + leaf.y * 0.44 - 0.37;
		float blade = length(leaf * vec2(2.78, 1.0)) - 0.60;
		mark = max(mark, pk_ink(max(min(bough, blade), abs(a) - (a > 0.0 ? 0.971 : 1.23)), aa));
		float stem = pk_line(p, vec2(0.25, -3.62), vec2(0.25, 1.55));
		float hook = pk_line(p, vec2(-1.25, -2.48), vec2(0.18, -3.65));
		float serif = pk_rect(p - vec2(0.10, 1.66), vec2(1.58, 0.29), 0.077);
		mark = max(mark, pk_ink(min(min(stem - 0.50, hook - 0.362), serif), aa));
		mark = max(mark, pk_type(p - vec2(0.0, 3.39), 0.246, aa, 4, ivec4(29,27,28,33), ivec4(0), ivec4(0)));
	}
	return mark;
}

void fragment() {
	vec3 flat_n = NORMAL;
	vec2 p = (fract(UV) - 0.5) * 13.655;
	float aa = max(0.025, 0.52 * length(fwidth(p)));
	float detail = 1.0 - smoothstep(0.24, 0.80, aa);
	float mark = dies(vec2(p.y, -p.x), aa, UV.x < 1.0);
	float depth = mark * 0.122 * detail;
	vec3 sx = dFdx(VERTEX) * 1000.0;
	vec3 sy = dFdy(VERTEX) * 1000.0;
	vec3 tx = cross(sy, flat_n);
	vec3 ty = cross(flat_n, sx);
	float det = dot(sx, tx);
	vec3 grad = dFdx(depth) * tx + dFdy(depth) * ty;
	NORMAL = normalize(flat_n - grad * sign(det) / max(abs(det), 0.000001));
	float polish = mix(0.40, mark, detail);
	ALBEDO = mix(vec3(0.361, 0.192, 0.051), vec3(0.908, 0.669, 0.264), polish);
	METALLIC = 0.79;
	ROUGHNESS = 0.429 - 0.158 * polish;
	SPECULAR = 0.48;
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
