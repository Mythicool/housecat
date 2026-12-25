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
uniform int fences = 0;             // the three sides of the rail of the porch (src/goat/porch): its bars draw stripes on the snow
uniform vec4 fence_at[3];           // the end where it begins, on the height 0, w: length
uniform vec4 fence_way[3];          // direction, w: number of bars
uniform vec4 fence_high;            // boards, top of the rail, width of a bar, distance of the posts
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
	for (int i = 0; i < 3; i++) {
		vec3 c = fence_at[i].xyz, x = fence_way[i].xyz, n = vec3(-x.z, 0.0, x.x);
		float f = dot(to, n), size = fence_at[i].w, pitch = size / fence_way[i].w, posts = size / max(floor(size / fence_high.w + 0.5), 2.0);
		f = abs(f) < 1e-3 ? 1e-3 : f;
		float k = dot(c - o, n) / f, slant = 1.0 + min(abs(dot(to, x) / f), 4.0), steep = min(abs(to.y / f), 2.0);          // a square bar and a wide board, seen from the side of the sun
		vec3 q = o + to * k - c;
		float u = dot(q, x), top = fence_high.y - q.y, low = q.y - fence_high.x;
		float bar = step(abs(fract(u / pitch) - 0.5) * pitch, fence_high.z * 0.5 * slant) * step(0.10, low);
		float post = step(abs(fract(u / posts + 0.5) - 0.5) * posts, 0.046 * slant);
		float board = max(step(top, 0.097) * step(-0.05 - 0.05 * steep, top), step(abs(low - 0.13), 0.031 + 0.018 * steep));
		float on = max(max(bar, post) * step(-0.02, top), board) * step(0.0, u) * step(u, size) * step(float(i) + 0.5, float(fences));
		h = max(h, mix(-100.0, k, on));
	}
	COLOR = vec4(h, 0.0, 0.0, 1.0);
}
