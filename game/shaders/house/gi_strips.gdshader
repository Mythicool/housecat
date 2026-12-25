shader_type canvas_item;
render_mode unshaded, blend_disabled;
// Browser: MODE 3 of bounce.gdshaderinc. The blurred pictures of one room below each other: 128, 64 and 32 pixels. One quad (128 x 224) for each room.
#define GI_WEB
#define GI_COMPUTE
uniform sampler3D gi_far : filter_linear, repeat_disable;
uniform sampler2D gi_sum : filter_linear, repeat_disable;
uniform sampler2D sharp : filter_linear, repeat_disable;
uniform vec3 sky_up;
uniform vec3 sky_side;
uniform vec3 sky_down;
uniform int room = 0;
#include "res://shaders/house/gi_core.gdshaderinc"

void fragment() {
	ivec2 p = ivec2(UV * vec2(128.0, 224.0));
	int s = p.y < 128 ? 128 : p.y < 192 ? 64 : 32;
	float wide = s == 128 ? 0.10 : s == 64 ? 0.20 : 0.38;
	p.y -= 256 - 2 * s;
	p = min(p, ivec2(s - 1));
	if (p.x == 0 || p.x == s - 1) p = ivec2(p.x == 0 ? 1 : s - 2, s - 1 - p.y);
	if (p.y == 0 || p.y == s - 1) p = ivec2(s - 1 - p.x, p.y == 0 ? 1 : s - 2);
	vec3 d = gi_unoct((vec2(p) - 0.5) / float(s - 2));
	vec3 a = normalize(cross(d, abs(d.y) < 0.9 ? vec3(0.0, 1.0, 0.0) : vec3(1.0, 0.0, 0.0))), b = cross(d, a);
	vec2 corner = vec2(float(room % 4), float(room / 4)) * 128.0;
	vec3 sum = vec3(0.0); float all = 0.0;
	for (int i = 0; i < 40; i++) {
		float u = sqrt((float(i) + 0.5) / 40.0), t = float(i) * 2.3999632, w = exp(-u * u * 1.6);
		vec3 v = normalize(d + (a * cos(t) + b * sin(t)) * u * wide);
		sum += w * textureLod(sharp, (corner + gi_oct(v) * 126.0 + 1.0) / vec2(512.0, 256.0), 0.0).rgb;
		all += w;
	}
	COLOR = vec4(sum / all, 1.0);
}
