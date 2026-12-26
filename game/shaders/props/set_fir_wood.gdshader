shader_type spatial;
// Trunk, branches and the cable of the lights. COLOR: the tone. UV in metres.
render_mode world_vertex_coords;
#include "res://shaders/house/gi.gdshaderinc"
#include "res://shaders/props/set_fir.gdshaderinc"
varying vec3 tone;
varying float inside;
varying float trunk;

// Repeat across the seam of the trunk, never up its length.
float scale_hash(vec2 p) {
	vec3 q = fract(p.xyx * vec3(0.11369, 0.13787, 0.09987));
	q += dot(q, q.yzx + 19.19);
	return fract((q.x + q.y) * q.z);
}

float bark_noise(vec2 p, float columns) {
	vec2 cell = floor(p);
	vec2 uv = smoothstep(vec2(0.0), vec2(1.0), fract(p));
	float x0 = mod(cell.x, columns);
	float x1 = mod(cell.x + 1.0, columns);
	float a = mix(scale_hash(vec2(x0, cell.y)), scale_hash(vec2(x1, cell.y)), uv.x);
	float b = mix(scale_hash(vec2(x0, cell.y + 1.0)), scale_hash(vec2(x1, cell.y + 1.0)), uv.x);
	return mix(a, b, uv.y);
}

void vertex() {
	VERTEX = give_way(VERTEX);
	inside = from_trunk(VERTEX);
	trunk = 1.0 - step(0.75, COLOR.a);
	tone = mix(COLOR.rgb / 12.92, pow((COLOR.rgb + 0.055) / 1.055, vec3(2.4)), step(vec3(0.04045), COLOR.rgb));
}

void fragment() {
	ALBEDO = tone * 0.82;
	if (trunk > 0.5) {
		vec2 p = UV * vec2(1.0 / 0.19, 1.0);
		float fine = 1.0 - smoothstep(0.0007, 0.0043, fwidth(UV.x));
		float bend = bark_noise(p * vec2(9.0, 31.0), 9.0);
		float flake = bark_noise(p * vec2(31.0, 38.0) + vec2(bend * 1.55, 0.0), 31.0);
		float grain = bark_noise(p * vec2(91.0, 86.0) + vec2(flake + bend * 1.8, 0.0), 91.0);
		float plate = smoothstep(0.13, 0.58, flake + fine * (grain - 0.5) * 0.53);
		float height = 0.56 * plate + 0.29 * bend + 0.15 * grain;
		vec2 slope = vec2(dFdx(height), dFdy(height));
		ALBEDO = tone * mix(0.47, 1.48, height) * (1.0 + fine * 0.55 * (grain - 0.5));
		NORMAL = normalize(NORMAL + vec3(-slope.x, slope.y, 0.0) * fine * 0.6);
	}
	ROUGHNESS = 0.9;
	SPECULAR = 0.25;
	float shade = mix(0.6, 1.0, smoothstep(0.05, 0.45, inside));
	AO = shade;
	if (gi_on > 0.5) {
		vec3 wp = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
		vec3 wn = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
		IRRADIANCE = vec4(gi_light(wp, wn) * shade, 1.0);
		RADIANCE = IRRADIANCE;
	}
}
