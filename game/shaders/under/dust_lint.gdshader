shader_type spatial;
render_mode diffuse_burley, specular_disabled, cull_disabled;
// Flock that hangs in the fur of a cat: small balls in layers, only their hairs stay. COLOR.r: the layer (0 inside .. 1 outside), COLOR.g: another number for each ball.
#include "res://shaders/house/gi.gdshaderinc"
uniform float grown = 1.0;                  // how much of it hangs there
varying vec3 q;
varying vec4 some;

float number(vec3 c) { return fract(sin(dot(c, vec3(127.1, 311.7, 74.7))) * 43758.5453); }
float soft(vec3 p) {
	vec3 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	vec4 a = vec4(number(i), number(i + vec3(1, 0, 0)), number(i + vec3(0, 1, 0)), number(i + vec3(1, 1, 0)));
	vec4 b = vec4(number(i + vec3(0, 0, 1)), number(i + vec3(1, 0, 1)), number(i + vec3(0, 1, 1)), number(i + vec3(1, 1, 1)));
	vec4 m = mix(a, b, f.z);
	return mix(mix(m.x, m.y, f.x), mix(m.z, m.w, f.x), f.y);
}

void vertex() {
	some = COLOR;
	q = VERTEX * 1000.0;
}

void fragment() {
	if (some.g > grown) discard;
	float n = soft(q * vec3(0.9, 0.5, 0.9)) * 0.5 + soft(q * vec3(2.6, 1.1, 2.2)) * 0.5;
	if (n < 0.30 + 0.38 * some.r) discard;
	vec3 wn = normalize(mat3(INV_VIEW_MATRIX) * NORMAL);
	ALBEDO = vec3(0.34, 0.305, 0.265) * mix(0.55, 1.15, some.r) * mix(0.85, 1.15, some.b);
	ROUGHNESS = 1.0;
	BACKLIGHT = vec3(0.15);
	vec3 wp = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	if (gi_on > 0.5) IRRADIANCE = vec4(gi_light(wp, wn), 1.0);
}
