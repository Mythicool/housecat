shader_type spatial;
// Dry dust that something has stirred up, and nobody was there: small soft clouds. WallSigns moves them. MODEL_MATRIX: place and size.
// INSTANCE_CUSTOM: x how much of the cloud is left, y and z random numbers, w how far it is turned.
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled, skip_vertex_transform;
#include "res://shaders/house/gi.gdshaderinc"
uniform vec4 tone : source_color = vec4(0.80, 0.77, 0.72, 0.55);
varying flat vec4 cloud;
varying flat vec3 room;                   // the light that falls on it: dust in a dark room does not glow

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float soft(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}

void vertex() {
	cloud = INSTANCE_CUSTOM;
	vec3 at = MODEL_MATRIX[3].xyz;
	room = gi_on > 0.5 ? gi_light(at, vec3(0.0, 1.0, 0.0)) : vec3(0.5);
	vec2 c = (UV - 0.5) * 2.0;
	float s = sin(cloud.w), k = cos(cloud.w);
	VERTEX = (VIEW_MATRIX * vec4(at, 1.0)).xyz + vec3(c.x * k - c.y * s, c.x * s + c.y * k, 0.0) * length(MODEL_MATRIX[0].xyz);
	NORMAL = vec3(0.0, 0.0, 1.0);
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float n = soft(p * 2.1 + cloud.yz * 40.0) * 0.6 + soft(p * 4.7 + cloud.zy * 60.0) * 0.4;
	ALBEDO = tone.rgb * room * mix(1.1, 1.7, n);
	ALPHA = smoothstep(1.0, 0.1, length(p) + (n - 0.5) * 1.1) * cloud.x * tone.a;
}
