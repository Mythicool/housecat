shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
// Old coins as big as saucers. INSTANCE_CUSTOM: x metal, y die, z dirt, w turn. The picture on them is worked out in millimetres: a cat, a paw, a fish, a number, beads along the rim.
#include "res://shaders/under/cave.gdshaderinc"
#include "res://shaders/house/package_ink.gdshaderinc"
uniform sampler2D close_map : filter_linear_mipmap_anisotropic, repeat_enable;
uniform float bright = 1.0;          // of the clean metal: with all of it the strip of sun burns the picture off the coins
varying vec3 place;
varying float side;
varying flat vec4 own;

void vertex() {
	place = VERTEX;
	side = NORMAL.y;
	own = INSTANCE_CUSTOM;
}

float cat_face(vec2 p) {
	vec2 q = vec2(abs(p.x), p.y);
	float d = length((q - vec2(0.0, 0.8)) * vec2(0.92, 1.1)) - 4.2;
	float ear = max(0.8 * q.x - q.y - 7.4, q.y - 0.3);
	ear = max(ear, max(q.x - 4.3 - q.y * 0.08, -q.x - 1.05 * q.y - 1.6));
	d = min(d, ear);
	d = max(d, 0.55 - length((q - vec2(1.8, 0.2)) * vec2(1.0, 1.5)));
	d = max(d, 0.40 - length(q - vec2(0.0, 1.9)));
	return max(d, 0.28 - pk_line(q, vec2(2.2, 2.0), vec2(5.4, 1.6)));
}

float relief(vec2 p, float aa) {
	float r = length(p), a = atan(p.y, p.x);
	float bead = length(vec2(r - 9.9, (fract(a * 48.0 / TAU) - 0.5) * 1.29)) - 0.42;
	float m = max(pk_ink(bead, aa), pk_ink(abs(r - 8.9) - 0.12, aa));
	float pick = side > 0.0 ? floor(own.y * 4.0) : 4.0 + floor(own.w * 2.0);
	float d = 9.0;
	if (pick < 1.0) d = cat_face(p);
	else if (pick < 2.0) {
		d = length(p * vec2(0.82, 1.05) - vec2(0.0, 2.2)) - 3.3;
		d = min(d, length(vec2(abs(p.x) - 1.8, p.y + 4.0) * vec2(1.35, 1.0)) - 1.6);
		d = min(d, length(vec2(abs(p.x) - 4.6, p.y + 1.5) * vec2(1.35, 1.0)) - 1.5);
	} else if (pick < 3.0) {
		d = max(length(p - vec2(0.8, 4.8)) - 7.0, length(p - vec2(0.8, -4.8)) - 7.0);
		d = min(d, max(abs(p.y) - (p.x + 7.4) * -0.9 - 2.6, abs(p.x + 6.0) - 1.7));
		d = max(d, 0.5 - length(p - vec2(3.4, -0.6)));
	} else if (pick < 4.0) d = max(abs(r - 4.6) - 0.5, -0.2 + abs(sin(a * 3.0)) * -0.6);
	if (pick < 4.0) m = max(m, pk_ink(d, aa));
	else {
		int n = pick < 5.0 ? 28 : 32;
		m = max(m, pk_type(p + vec2(0.0, 0.8), 1.35, aa, 1, ivec4(n, 0, 0, 0), ivec4(0), ivec4(0)));
		m = max(m, pk_type(p - vec2(0.0, 6.2), 0.36, aa, 5, ivec4(16, 21, 18, 18), ivec4(19, 0, 0, 0), ivec4(0)));
	}
	return m;
}

void fragment() {
	vec2 p = place.xz * (12.2 / 0.17);
	if (side < 0.0) p.x = -p.x;
	float aa = max(0.05, 0.6 * length(fwidth(p)));
	float fine = 1.0 - smoothstep(0.5, 1.7, aa);
	bool flat_ = abs(side) > 0.6;
	float m = flat_ ? relief(p, aa) : 0.0;
	vec4 near = texture(close_map, place.xz / 0.24 + own.zw), wide = texture(close_map, place.xz / 0.9 + own.wy);
	// gold, brass, copper, nickel
	vec3 clean = own.x < 0.30 ? vec3(0.88, 0.62, 0.22) : (own.x < 0.62 ? vec3(0.74, 0.55, 0.27) : (own.x < 0.86 ? vec3(0.66, 0.33, 0.19) : vec3(0.60, 0.585, 0.55)));
	vec3 old = own.x < 0.62 ? vec3(0.115, 0.078, 0.035) : (own.x < 0.86 ? vec3(0.10, 0.052, 0.034) : vec3(0.10, 0.098, 0.092));
	float high = mix(0.42, m, fine);
	float worn = clamp(0.25 + 0.75 * high + (near.r - 0.5) * 0.9 - own.z * 0.55, 0.0, 1.0);
	vec3 a = mix(old, clean * bright * COLOR.rgb, worn);
	float green = own.x > 0.62 && own.x < 0.86 ? smoothstep(0.55, 0.75, wide.g) * (1.0 - high) * own.z : 0.0;
	a = mix(a, vec3(0.10, 0.25, 0.20), green * 0.7);
	float dust = smoothstep(0.45, 0.85, wide.r * 0.6 + own.z * 0.5) * 0.45;
	vec3 n = NORMAL;
	if (flat_ && fine > 0.01) {
		vec3 sx = dFdx(VERTEX), sy = dFdy(VERTEX);
		float h = m * 0.0032 * fine;
		vec3 tx = cross(sy, n), ty = cross(n, sx);
		float det = dot(sx, tx);
		vec3 g = (dFdx(h) * tx + dFdy(h) * ty) * sign(det) / max(abs(det), 1e-9);
		n = normalize(n - g / max(1.0, length(g) / 1.2));
	}
	if (!flat_) a *= 0.72 + 0.28 * sin(atan(place.z, place.x) * 90.0) * fine;
	a = mix(a, vec3(0.17, 0.145, 0.115), dust);
	ALBEDO = a;
	METALLIC = mix(0.55, 0.95, worn) * (1.0 - dust) * (1.0 - green);
	ROUGHNESS = clamp(mix(0.62, 0.27, worn) + dust * 0.4 + (near.g - 0.5) * 0.12 + 0.12 * (1.0 - fine), 0.18, 0.95);
	SPECULAR = 0.5;
	NORMAL = n;
	vec3 w = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz, wn = normalize(mat3(INV_VIEW_MATRIX) * n);
	IRRADIANCE = vec4(cave_light(w, wn), 1.0);
	RADIANCE = vec4(cave_mirror(w, reflect(normalize(mat3(INV_VIEW_MATRIX) * VERTEX), wn), ROUGHNESS), 1.0);
}
