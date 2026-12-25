shader_type canvas_item;
render_mode unshaded, blend_disabled;
// Browser: what a round mirror in the middle of each room shows. Eight pictures of 128 pixels, four in a row, one quad for each room. The rays go through the rough copy of the house, the light of what they
// hit comes from the pictures that the materials use, too. One loop with textures, without a way out: see gi_lamps.gdshader.
#include "res://shaders/house/gi.gdshaderinc"
uniform sampler3D paint_of : filter_nearest, repeat_disable;
uniform vec4 lamp_at[24];
uniform vec3 lamp_light[24];
uniform int room_nr = 0;

void fragment() {
	ivec2 p = ivec2(UV * 128.0);
	if (p.x == 0 || p.x == 127) p = ivec2(p.x == 0 ? 1 : 126, 127 - p.y);
	if (p.y == 0 || p.y == 127) p = ivec2(127 - p.x, p.y == 0 ? 1 : 126);
	vec4 r = GI_RECT[room_nr];
	vec3 eye = vec3((r.x + r.z) * 0.5, GI_VIEW_H, (r.y + r.w) * 0.5);
	eye += gi_normal(eye) * clamp(0.12 - gi_dist(eye), 0.0, 0.2);
	eye += gi_normal(eye) * clamp(0.12 - gi_dist(eye), 0.0, 0.2);
	vec3 d = gi_unoct((vec2(p) - 0.5) / 126.0);
	vec3 lo = GI_FROM + GI_SPAN * vec3(0.004, 0.01, 0.004), hi = GI_FROM + GI_SPAN * vec3(0.996, 0.99, 0.996), e = max((lo - eye) / d, (hi - eye) / d);
	float end = min(e.x, min(e.y, e.z)), t = 0.02, hit = 0.0;
	for (int i = 0; i < 48; i++) {
		float s = gi_dist(eye + d * t);
		hit = max(hit, step(s, 0.010) * step(t + 0.002, end));
		t = min(t + max(s * 0.98, 0.012) * (1.0 - hit), end);
	}
	vec3 q = eye + d * t, n = gi_normal(q), a = textureLod(paint_of, gi_uvw(q), 0.0).rgb;
	vec3 o = q + n * 0.045, l = a * a * (gi_soft(o, n) + gi_lamp(o, n) + sun_color * max(dot(n, sun_dir), 0.0) * sun_seen(o, n));
	l = mix(gi_sky(d) * 0.8, l, hit);
	for (int i = 0; i < 24; i++) {            // the bulbs themselves
		vec3 v = lamp_at[i].xyz - eye;
		float far = dot(v, d);
		l += min(lamp_light[i] * 90.0, vec3(14.0)) * smoothstep(0.10, 0.06, length(v - d * far)) * step(0.0, far) * step(far - 0.25, t);
	}
	COLOR = vec4(min(l, vec3(20.0)), 1.0);
}
