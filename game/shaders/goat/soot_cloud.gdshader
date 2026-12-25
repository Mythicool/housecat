shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled;
// A load of soot in the air: soft black balls that fly out, slow down, grow and sink. One mesh, the graphics card does the rest. VERTEX is the way of a ball, UV its corner, COLOR random numbers.
#include "res://shaders/house/gi.gdshaderinc"
uniform float age = 0.0;                 // seconds
uniform float big = 1.0;
uniform vec3 push = vec3(0.0);           // where it is blown, metres per second
uniform vec4 tone : source_color = vec4(0.09, 0.085, 0.08, 0.85);
varying vec4 rnd;
varying float a;
varying vec3 room;                        // the light that falls on it: soot in a dark room is no white fog
float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float soft(vec2 p) { vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f); return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y); }
void vertex() {
	rnd = COLOR;
	float slow = (1.0 - exp(-age * 3.4)) / 3.4, life = mix(1.3, 3.2, rnd.x) * mix(0.6, 1.0, big);
	vec3 at = VERTEX * slow * big + push * slow * mix(0.5, 1.4, rnd.y) + vec3(0.0, 0.10 * age - 0.055 * age * age * rnd.z, 0.0) * big;
	float size = big * mix(0.05, 0.30, 1.0 - exp(-age * 2.6)) * mix(0.55, 1.25, rnd.y);
	a = smoothstep(0.0, 0.05, age) * (1.0 - smoothstep(life * 0.25, life, age));
	room = gi_on > 0.5 ? gi_light((MODEL_MATRIX * vec4(at, 1.0)).xyz, vec3(0.0, 1.0, 0.0)) : vec3(0.5);
	float turn = rnd.w * 6.28 + age * (rnd.z - 0.5);
	vec2 c = (UV - 0.5) * 2.0;
	c = vec2(c.x * cos(turn) - c.y * sin(turn), c.x * sin(turn) + c.y * cos(turn)) * size;
	vec4 eye = MODELVIEW_MATRIX * vec4(at, 1.0);
	eye.xy += c;
	VERTEX = (inverse(MODELVIEW_MATRIX) * eye).xyz;
	if (a <= 0.0) VERTEX = vec3(0.0 / 0.0);
}
void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float n = soft(p * 2.2 + rnd.xy * 40.0) * 0.6 + soft(p * 5.1 + rnd.yz * 60.0) * 0.4;
	float d = smoothstep(1.0, 0.15, length(p) + (n - 0.5) * 0.85);
	ALBEDO = web_lin4(tone).rgb * (0.7 + 0.8 * n) * room * 1.6;
	ALPHA = d * a * web_lin4(tone).a;
	WEB_OUT
}
