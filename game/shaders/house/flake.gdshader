shader_type spatial;
// Snow in the air of the garden, browser version: one mesh for each side of the house, every flake is a square that looks at the eye. The vertex shader lets it fall, sway and begin again at the top,
// so nothing is worked out before the first picture. A flake is never smaller than a pixel, but then it gets thinner, so far snow does not flicker.
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled;
#include "res://shaders/house/web_color.gdshaderinc"
global uniform vec3 sky_side;
global uniform vec3 sky_up;
global uniform vec3 sun_color;
global uniform float game_time;
uniform vec3 box = vec3(1.0);            // half the size of the air it falls in
uniform float amount = 1.0;
varying float thin;
void vertex() {
	// VERTEX: place in the box, -1 .. 1. COLOR: speed, sway, size, number
	vec3 r = COLOR.rgb * 6.2831853;
	float t = game_time;
	vec3 p = VERTEX;
	p.y = 1.0 - 2.0 * fract(0.5 - 0.5 * p.y + t * mix(0.45, 0.85, COLOR.r) / (2.0 * box.y));
	float down = (1.0 - p.y) * box.y, there = smoothstep(1.0, 0.8, abs(p.y));          // it comes and goes softly at the ends of its way
	p = p * box + vec3(0.25 * down + 0.16 * sin(t * 0.9 + r.x) + 0.10 * sin(t * 2.1 + r.y), 0.05 * sin(t * 1.7 + r.z), 0.08 * down + 0.16 * sin(t * 0.8 + r.y) + 0.10 * sin(t * 1.9 + r.z));
	vec4 v = MODELVIEW_MATRIX * vec4(p, 1.0);
	float size = 0.022 * mix(0.5, 1.3, COLOR.b), px = -v.z * 2.0 / (PROJECTION_MATRIX[1][1] * VIEWPORT_SIZE.y), want = max(size, px * 1.6);
	thin = COLOR.a > amount ? 0.0 : clamp(size * size / (want * want), 0.0, 1.0) * there;
	v.xy += (UV - 0.5) * (COLOR.a > amount ? 0.0 : want);
	POSITION = PROJECTION_MATRIX * v;
}
void fragment() {
	ALBEDO = sky_side * 0.75 + sky_up * 0.35 + sun_color * 0.10;
	ALPHA = smoothstep(1.0, 0.25, length(UV - 0.5) * 2.0) * thin * 0.9;
	WEB_OUT
}
