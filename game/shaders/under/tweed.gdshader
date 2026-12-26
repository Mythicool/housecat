shader_type spatial;
render_mode diffuse_lambert_wrap, specular_schlick_ggx, cull_disabled;
// Tweed of a coat for giants: thick woollen yarns in herringbone, brown and cream, with flecks of rust, green and blue spun into them. UV is in metres.
#include "res://shaders/under/cave.gdshaderinc"
uniform sampler2D close_map : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D close_relief : filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec4 dark : source_color = vec4(0.24, 0.17, 0.12, 1.0);
uniform vec4 pale : source_color = vec4(0.78, 0.69, 0.55, 1.0);
uniform float yarn = 0.045;          // how thick one yarn is
varying vec3 up;

float number(vec2 c) { return fract(sin(dot(c, vec2(127.1, 311.7))) * 43758.5453); }

void vertex() { up = NORMAL; }

void fragment() {
	vec4 fuzz = texture(close_map, UV / 0.32), wide = texture(close_map, UV / 2.3);
	vec2 p = UV / yarn + (fuzz.ra - 0.5) * 0.35;
	// the ribs change their direction every ten yarns
	float rib = floor(p.x / 10.0);
	float way = mod(rib, 2.0) < 0.5 ? 1.0 : -1.0;
	float slant = p.y + way * p.x;
	float row = floor(slant / 2.0);
	float in_row = fract(slant / 2.0);
	bool warp = in_row < 0.5;
	float across = abs(fract(in_row * 2.0) - 0.5) * 2.0;
	vec2 cell = vec2(floor(p.x), row);
	float aa = clamp(1.4 - length(fwidth(p)) * 1.5, 0.0, 1.0);          // far away the yarns melt into one brown
	float body = mix(0.72, 1.0 - 0.75 * across * across, aa);
	vec3 a = mix(dark.rgb, pale.rgb, warp ? 0.80 : 0.12);
	a = mix(mix(dark.rgb, pale.rgb, 0.42), a, aa);
	float dye = number(cell + 3.0);
	vec3 fleck = dye < 0.33 ? vec3(0.36, 0.11, 0.05) : dye < 0.66 ? vec3(0.10, 0.16, 0.07) : vec3(0.08, 0.13, 0.20);
	a = mix(a, fleck, step(0.93, number(cell)) * 0.8 * aa);
	a *= mix(0.45, 1.12, body) * mix(0.75, 1.15, fuzz.a) * mix(0.70, 1.10, wide.g);
	float hair = smoothstep(0.55, 0.85, fuzz.r);
	a = mix(a, vec3(0.42, 0.37, 0.31), hair * 0.35);
	float lies = smoothstep(0.35, 0.95, (FRONT_FACING ? 1.0 : -1.0) * normalize(up).y + (fuzz.r - 0.5) * 0.6);
	a = mix(a, vec3(0.24, 0.21, 0.175), lies * 0.75);
	vec2 s = texture(close_relief, UV / 0.32).xy - 0.5;
	float edge = (fract(in_row * 2.0) - 0.5) * aa;
	vec3 n = normalize(NORMAL + TANGENT * (s.x * 0.7 + way * edge * 0.6) + BINORMAL * (s.y * 0.7 + edge * 0.6));
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	ALBEDO = a * (1.0 + 0.9 * rim);
	NORMAL = n;
	ROUGHNESS = 1.0;
	SPECULAR = 0.1;
	vec3 w = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz, wn = normalize(mat3(INV_VIEW_MATRIX) * n);
	IRRADIANCE = vec4(cave_light(w, wn) * mix(0.6, 1.0, body), 1.0);
	RADIANCE = vec4(cave_light(w, wn), 1.0);
}
