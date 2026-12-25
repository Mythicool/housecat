shader_type canvas_item;
render_mode unshaded, blend_disabled;
// Browser: the house as the sun sees it, 20 x 20 m in 1024 x 1024 pixels. red: how far up (metres along the way to the sun, from the origin) the first solid thing lies, -100: nothing.
// Rays go through the rough copy of the house; the bars of the windows are too thin for it and are worked out one by one. One quad for each of eight strips.
#define GI_WEB
#define GI_COMPUTE
uniform sampler3D gi_far : filter_linear, repeat_disable;
uniform sampler2D gi_sum : filter_linear, repeat_disable;
uniform vec3 sky_up;
uniform vec3 sky_side;
uniform vec3 sky_down;
uniform vec3 to;                    // to the sun
uniform vec3 way_x;
uniform vec3 way_y;
uniform float strip = 0.0;
uniform int windows = 0;
uniform vec4 window_at[16];         // lower left corner, w: width
uniform vec4 window_along[16];      // direction of the width, w: height
uniform vec2 window_panes[16];      // panes side by side, above each other
#include "res://shaders/house/gi_core.gdshaderinc"

void fragment() {
	vec2 at = (vec2(UV.x, (strip + UV.y) / 8.0) - 0.5) * 20.0;
	vec3 o = way_x * at.x + way_y * at.y, lo = GI_FROM + GI_SPAN * 0.012, hi = GI_FROM + GI_SPAN * 0.988;
	vec3 a = (lo - o) / -to, b = (hi - o) / -to, near = min(a, b), far = max(a, b);
	float t = max(near.x, max(near.y, near.z)) + 0.001, end = min(far.x, min(far.y, far.z));
	float h = -100.0;
	float hit = 0.0;                   // no way out of the loop: Direct3D translates it much faster
	end = max(end, t);
	for (int i = 0; i < 80; i++) {
		float s = gi_dist(o - to * t);
		hit = max(hit, step(s, 0.008) * step(t + 0.001, end));
		t = min(t + max(s * 0.95, 0.012) * (1.0 - hit), end);
	}
	h = mix(h, -t, hit);
	for (int i = 0; i < 8; i++) {
		vec3 c = window_at[i].xyz, x = window_along[i].xyz, n = vec3(-x.z, 0.0, x.x);
		float f = dot(to, n);
		float k = dot(c - o, n) / (abs(f) < 1e-4 ? 1e-4 : f);
		vec3 q = o + to * k - c;
		vec2 u = vec2(dot(q, x), q.y), size = vec2(window_at[i].w, window_along[i].w), pane = size / window_panes[i];
		vec2 bar = abs(fract(u / pane + 0.5) - 0.5) * pane;
		if (i < windows && u.x > 0.0 && u.y > 0.0 && u.x < size.x && u.y < size.y && (bar.y < 0.0105 || bar.x < (abs(u.x - size.x * 0.5) < pane.x * 0.5 ? 0.042 : 0.0105))) h = max(h, k);
	}
	COLOR = vec4(h, 0.0, 0.0, 1.0);
}
