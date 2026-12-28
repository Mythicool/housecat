shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
// Thread wound on a reel, and the round cord that drives the records. UV.x runs along the thread in metres, UV.y across it. Each thread is twisted from three strands.
#include "res://shaders/under/cave.gdshaderinc"
uniform sampler2D close_map : filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 dye : source_color = vec3(0.62, 0.15, 0.10);
uniform float thick = 0.055;          // of one thread
uniform float runs = 0.0;             // metres that the cord has run
uniform bool wound = true;            // on a reel each round lies a little higher than the one before
uniform float spool_height = 0.0;
uniform float around = 1.0;
varying vec3 place;

void vertex() { place = VERTEX; }

void fragment() {
	vec2 p = UV;
	p.x += runs;
	// At the join the thread is one row higher. Take that row's twist
	// out of the winding and tile both scales of lint a whole number of times.
	float u = p.x / around;
	vec2 stain_uv = p / vec2(3.1, 1.1);
	vec2 lint_uv = p / 0.21;
	float phase = p.x / (thick * 1.9);
	if (wound) {
		stain_uv.x = u * round(around / 3.1);
		lint_uv.x = u * round(around / 0.21);
		phase = u * (round(around / (thick * 1.9)) - 0.37);
	}
	vec4 wide = texture(close_map, stain_uv);
	if (wound) p.y += 0.018 * (wide.g - 0.5) + u * thick;
	float v = p.y / thick, row = floor(v), f = fract(v) - 0.5;
	float near = 1.0 - smoothstep(0.25, 0.7, fwidth(v));
	float strand = fract(phase + f * 0.9 + row * 0.37) - 0.5;
	float round_ = wound ? sqrt(max(1.0 - 3.6 * f * f, 0.0)) : 1.0;
	float twist = 1.0 - 2.6 * strand * strand;
	vec4 lint = texture(close_map, lint_uv);
	vec3 a = dye * mix(0.72, 1.18, wide.r) * mix(0.75, 1.2, lint.r);
	float deep = mix(0.62, round_ * mix(0.62, 1.0, twist), near);
	if (wound && spool_height > 0.0) {
		float to_wood = min(place.y, spool_height - place.y);
		deep *= mix(0.35, 1.0, smoothstep(0.135, 0.31, to_wood));
	}
	a *= mix(0.35, 1.0, deep);
	a = mix(a, vec3(0.20, 0.175, 0.145), clamp(smoothstep(0.5, 0.85, wide.g) * 0.35 + smoothstep(0.64, 0.8, lint.g) * 0.4, 0.0, 0.7));
	vec3 n = NORMAL;
	if (wound) n = normalize(n + BINORMAL * f * 1.5 * near);
	n = normalize(n + TANGENT * strand * 0.9 * near);
	ALBEDO = a;
	NORMAL = n;
	ROUGHNESS = 0.72;
	SPECULAR = 0.3;
	RIM = 0.25;
	vec3 w = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz, wn = normalize(mat3(INV_VIEW_MATRIX) * n);
	vec3 l = cave_light(w, wn);
	IRRADIANCE = vec4(l * mix(0.45, 1.0, deep), 1.0);
	RADIANCE = vec4(l, 1.0);
}
