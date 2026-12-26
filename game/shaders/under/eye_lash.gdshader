shader_type spatial;
render_mode cull_disabled;
// The lashes of the great eye, as thick as a cat's tail at the root. They hang out of the crack and move with the lids. UV: along the lash, around it. COLOR: where on the lid, upper (1) or lower (0), two random numbers.
#include "res://shaders/under/cave.gdshaderinc"
#include "eye_shape.gdshaderinc"
uniform vec3 back_light = vec3(0.0);
varying float along;

vec3 lash(float t, float ax, float s, vec2 rnd) {
	float m = lid_line(ax, s);
	vec3 base = face_place(ax, m + s * 0.022, 0.050 + cornea_lift(ax, m)), out_ = normalize(face_place(ax, m, 1.0) - face_place(ax, m, 0.0));
	float long_ = (s > 0.0 ? mix(0.46, 0.66, rnd.x) : mix(0.20, 0.31, rnd.x)) * mix(1.0, 0.62, smoothstep(0.55, 1.0, abs(ax) / WIDE));
	vec3 curl = vec3(0.0, s, 0.0);
	return base + long_ * (out_ * (0.95 * t - 0.22 * t * t) + curl * (0.10 * t + 0.62 * t * t) + vec3(1.0, 0.0, 0.0) * (ax * 0.45 + (rnd.y - 0.5) * 0.55) * t);
}

void vertex() {
	float ax = (COLOR.r * 2.0 - 1.0) * WIDE * 0.965, s = COLOR.g > 0.5 ? 1.0 : -1.0, t = UV.x;
	along = t;
	vec3 p = lash(t, ax, s, COLOR.ba), q = lash(t + 0.03, ax, s, COLOR.ba), way = normalize(q - p);
	vec3 x = normalize(cross(way, vec3(1.0, 0.0, 0.03))), y = cross(way, x);
	float a = UV.y * 6.2831853;
	vec3 n = x * cos(a) + y * sin(a);
	VERTEX = p + n * (s > 0.0 ? 0.0135 : 0.009) * pow(1.0 - t, 0.62) * mix(0.8, 1.2, COLOR.b);
	NORMAL = n;
}

void fragment() {
	ALBEDO = mix(vec3(0.020, 0.013, 0.010), vec3(0.050, 0.030, 0.020), along);
	ROUGHNESS = 0.42;
	SPECULAR = 0.5;
	vec3 wp = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz, wn = normalize(mat3(INV_VIEW_MATRIX) * NORMAL);
	IRRADIANCE = vec4(cave_light(wp, wn) + back_light, 1.0);
	RADIANCE = vec4(cave_light(wp, wn) + back_light * 0.5, 1.0);
}
