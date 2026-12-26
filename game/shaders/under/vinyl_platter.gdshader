shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
// The cast plate below the large record. Four rows of dots run around its edge: under a lamp that flickers they seem to stand still when the speed is right.
#include "res://shaders/under/cave.gdshaderinc"
uniform sampler2D close_map : filter_linear_mipmap_anisotropic, repeat_enable;
uniform float radius = 4.2;
uniform float high = 0.30;
varying vec3 place;
varying vec3 up;

void vertex() {
	place = VERTEX;
	up = NORMAL;
}

void fragment() {
	float turn = atan(place.z, place.x);
	bool side = abs(up.y) < 0.5;
	vec2 p = side ? vec2(turn * radius, place.y) : place.xz;
	vec4 fine = texture(close_map, p / 0.27), mid = texture(close_map, p / 1.7);
	vec3 a = vec3(0.56, 0.545, 0.52) * mix(0.82, 1.08, mid.g);
	float rough = mix(0.30, 0.44, fine.r), metal = 0.95;
	if (side) {
		float v = (-place.y - 0.075) / (high - 0.10) * 4.0;
		float row = clamp(floor(v), 0.0, 3.0);
		float many = 132.0 + 11.0 * row;
		vec2 cell = vec2(abs(fract(turn / TAU * many) - 0.5) / many * TAU * radius, (abs(fract(v) - 0.5)) * (high - 0.10) / 4.0);
		float aa = fwidth(place.y) + 0.0008;
		float dot_ = smoothstep(aa, -aa, max(cell.x - 0.044, cell.y - 0.019)) * step(0.0, v) * step(v, 4.0);
		float soft = smoothstep(0.35, 0.9, fwidth(turn) / TAU * many);
		a = mix(a, a * 0.45, soft * 0.5 * step(0.0, v) * step(v, 4.0));
		dot_ *= 1.0 - soft;
		float hollow = step(0.0, v) * step(v, 4.0);
		a = mix(a, vec3(0.055, 0.054, 0.052), hollow * (1.0 - dot_) * (1.0 - soft));          // black paint between the polished dots
		metal = mix(metal, 0.0, hollow * (1.0 - dot_) * (1.0 - soft));
		rough = mix(rough, 0.55, hollow * (1.0 - dot_));
	}
	float grime = smoothstep(0.48, 0.75, mid.r) * 0.45;
	a = mix(a, vec3(0.10, 0.080, 0.058), grime);
	metal *= 1.0 - grime;
	rough = mix(rough, 0.8, grime);
	ALBEDO = a;
	METALLIC = metal;
	ROUGHNESS = rough;
	vec3 w = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz, wn = normalize(mat3(INV_VIEW_MATRIX) * NORMAL);
	IRRADIANCE = vec4(cave_light(w, wn), 1.0);
	RADIANCE = vec4(cave_mirror(w, reflect(normalize(mat3(INV_VIEW_MATRIX) * VERTEX), wn), rough), 1.0);
}
