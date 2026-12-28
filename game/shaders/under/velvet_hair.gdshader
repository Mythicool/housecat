shader_type spatial;
render_mode cull_disabled, specular_schlick_ggx, diffuse_lambert_wrap;
// Hairs and balls of lint that lie on the velvet, see welcome/velvet.gd, _lint(). The mesh is one bent line for each hair. COLOR: red and green its direction, blue its tone, alpha 1 = lint.
#include "res://shaders/under/cave.gdshaderinc"
#include "res://shaders/under/velvet_shape.gdshaderinc"
varying vec3 place;
varying float thin;

void vertex() {
	vec3 p = VERTEX;
	p.y += 2.4 + velvet_form(p.xz).x + 0.006;
	vec3 eye = CAMERA_POSITION_WORLD - p;
	float far = length(eye);
	vec3 way = vec3(COLOR.r * 2.0 - 1.0, 0.0, COLOR.g * 2.0 - 1.0);
	vec3 side = normalize(cross(way, eye / far));
	float px = far * 2.0 / (abs(PROJECTION_MATRIX[1][1]) * VIEWPORT_SIZE.y);
	float want = (COLOR.a > 0.5 ? 0.00034 : 0.00042) * sin(PI * mix(0.12, 0.92, UV.x));
	float wide = max(want, px * 0.45);
	thin = want / wide * smoothstep(5.0, 2.5, far);          // thinner than a pixel it is only a trace
	place = p + side * UV.y * wide;
	VERTEX = (inverse(MODEL_MATRIX) * vec4(place, 1.0)).xyz;
	NORMAL = normalize(eye / far + vec3(0.0, 0.8, 0.0));
}

void fragment() {
	vec3 gray = mix(vec3(0.10, 0.105, 0.12), vec3(0.46, 0.46, 0.48), COLOR.b * COLOR.b);
	gray = mix(gray, COLOR.b < 0.12 ? vec3(0.42, 0.06, 0.05) : COLOR.b > 0.9 ? vec3(0.10, 0.16, 0.34) : vec3(0.34, 0.31, 0.27), COLOR.a);
	ALBEDO = gray;
	ALPHA = clamp(thin, 0.0, 1.0);
	ROUGHNESS = 0.6;
	SPECULAR = 0.3;
	vec3 n = normalize(vec3(0.0, 1.0, 0.0) + (CAMERA_POSITION_WORLD - place) * 0.3);
	IRRADIANCE = vec4(cave_light(place, n) * 1.2, 1.0);
	RADIANCE = vec4(cave_light(place, n), 1.0);
}
