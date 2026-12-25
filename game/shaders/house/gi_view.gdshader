shader_type canvas_item;
render_mode unshaded, blend_disabled;
// Browser: MODE 2 of bounce.gdshaderinc as a picture. Eight round pictures of the rooms, 128 pixels each, four in a row. One quad for each room.
#define GI_WEB
#define GI_COMPUTE
uniform sampler3D gi_far : filter_linear, repeat_disable;
uniform sampler3D paint_of : filter_nearest, repeat_disable;
uniform sampler2D gi_sum : filter_linear, repeat_disable;
uniform vec3 sky_up;
uniform vec3 sky_side;
uniform vec3 sky_down;
uniform vec3 sun_to;
uniform vec3 sun_light;
uniform vec4 lamp_at[24];           // w: reach
uniform vec3 lamp_light[24];
uniform int lamps = 0;
uniform int room = 0;
#include "res://shaders/house/gi_core.gdshaderinc"

float march(vec3 p, vec3 d, float far_end) {
	float t = 0.02;
	for (int i = 0; i < 48; i++) {
		vec3 q = p + d * t;
		if (!gi_inside(q)) return -1.0;
		float s = gi_dist(q);
		if (s < 0.010) return t;
		t += max(s * 0.98, 0.012);
		if (t > far_end) return -1.0;
	}
	return t;
}

vec3 shade(vec3 q) {
	vec3 n = gi_normal(q);
	vec3 a = textureLod(paint_of, gi_uvw(q), 0.0).rgb; a *= a;
	vec3 o = q + n * 0.045;
	vec4 s = gi_rooms(o, n);
	vec3 l = s.a > 0.0 ? s.rgb * s.a : mix(sky_side, sky_up, max(n.y, 0.0)) * 0.5;
	float c = dot(n, sun_to);
	if (c > 0.0 && sun_light.r > 0.0005 && march(o, sun_to, 40.0) < 0.0) l += sun_light * c * 0.78;
	for (int i = 0; i < 24; i++) {
		if (i >= lamps) break;
		vec3 v = lamp_at[i].xyz - o; float d = max(length(v), 0.14);
		float reach = max(1.0 - pow(d / lamp_at[i].w, 4.0), 0.0), cl = dot(n, v) / d;
		vec3 give = lamp_light[i] * max(cl, 0.0) / (d * d) * reach * reach;
		if (give.r + give.g < 0.004) continue;
		float hit = march(o, v / d, d - 0.16);
		if (hit < 0.0 || hit > d - 0.18) l += give;
	}
	return a * l;
}

void fragment() {
	ivec2 p = ivec2(UV * 128.0);
	if (p.x == 0 || p.x == 127) p = ivec2(p.x == 0 ? 1 : 126, 127 - p.y);
	if (p.y == 0 || p.y == 127) p = ivec2(127 - p.x, p.y == 0 ? 1 : 126);
	vec4 r = GI_RECT[room];
	vec3 eye = vec3((r.x + r.z) * 0.5, GI_VIEW_H, (r.y + r.w) * 0.5);
	for (int i = 0; i < 6; i++) { float f = gi_dist(eye); if (f > 0.10) break; eye += gi_normal(eye) * (0.12 - f); }
	vec3 d = gi_unoct((vec2(p) - 0.5) / 126.0);
	float hit = march(eye, d, 40.0);
	vec3 l = hit < 0.0 ? gi_sky(d) * 0.8 : shade(eye + d * hit);
	COLOR = vec4(min(l, vec3(20.0)), 1.0);
}
