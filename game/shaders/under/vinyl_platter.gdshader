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
	vec3 n = NORMAL;
	// Measure before wrapping around the back. The atan seam otherwise cuts
	// a grey line through the polished rim every time it turns.
	float along = length(fwidth(place.xz)), down = fwidth(place.y);
	if (side) {
		float pitch = (high - 0.10) * 0.25;
		float v = (-place.y - 0.075) / pitch;
		float row = clamp(floor(v), 0.0, 3.0);
		float many = 132.0 + 11.0 * row;
		float step_x = TAU * radius / many;
		vec2 cell = vec2((fract(turn / TAU * many) - 0.5) * step_x, (fract(v) - 0.5) * pitch);
		vec2 bevel = vec2(cell.x - clamp(cell.x, -0.026, 0.026), cell.y);
		float aa = 0.55 * mix(down, along, abs(bevel.x) / max(length(bevel), 0.001)) + 0.0005;
		float close = 1.0 - smoothstep(0.28, 0.68, max(along / step_x, down / pitch));
		float dot_ = 1.0 - smoothstep(0.014 - aa, 0.014 + aa, length(bevel));
		float hollow = step(0.0, v) * step(v, 4.0);
		float paint = hollow * (1.0 - mix(0.28, dot_, close));
		a = mix(a, vec3(0.036, 0.033, 0.030), paint);
		metal *= 1.0 - paint;
		rough = mix(rough, 0.55, paint);
		n = normalize(n + (TANGENT * bevel.x + BINORMAL * bevel.y) * (29.0 * dot_ * hollow * close));
	}
	float grime = smoothstep(0.48, 0.75, mid.r) * 0.45;
	a = mix(a, vec3(0.10, 0.080, 0.058), grime);
	metal *= 1.0 - grime;
	rough = mix(rough, 0.8, grime);
	ALBEDO = a;
	NORMAL = n;
	METALLIC = metal;
	ROUGHNESS = rough;
	vec3 w = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz, wn = normalize(mat3(INV_VIEW_MATRIX) * NORMAL);
	IRRADIANCE = vec4(cave_light(w, wn), 1.0);
	RADIANCE = vec4(cave_mirror(w, reflect(normalize(mat3(INV_VIEW_MATRIX) * VERTEX), wn), rough), 1.0);
}
