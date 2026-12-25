shader_type spatial;
// A puddle: drops that flow into each other, with a round edge, a shine, and the darkness of a wet floor. Drawn on a flat sheet just above the ground.
// What lies lower than the sheet (beyond the edge of a table) is left out by comparing the depth.
render_mode blend_premul_alpha, depth_draw_never, specular_schlick_ggx;
#include "res://shaders/house/gi.gdshaderinc"
uniform sampler2D depth_tex : hint_depth_texture, filter_nearest;
uniform vec4 blob[16];              // x, z, radius
uniform int blobs = 1;
uniform vec3 liquid : source_color = vec3(0.5);
uniform float murk = 0.0;           // 0 clear .. 1 milk
uniform float soak = 0.0;           // 1 = sucked up by a carpet: no shine, soft edge
uniform float dry = 0.0;            // 0 fresh .. 1 gone
varying vec3 wpos;

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float noise(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

float field(vec2 p) {
	float s = 0.0;
	for (int i = 0; i < blobs; i++) {
		vec2 d = p - blob[i].xy;
		float r = max(blob[i].z, 0.0001);
		s += exp(-dot(d, d) / (r * r) * 1.35);
	}
	s += (noise(p * 26.0) - 0.5) * 0.13 + (noise(p * 71.0) - 0.5) * 0.05;
	return s - 0.36 - dry * 0.75;
}

void vertex() { wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }

void fragment() {
	float f = field(wpos.xz);
	if (f < 0.0) discard;
	float z = textureLod(depth_tex, SCREEN_UV, 0.0).r;
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	z = z * 2.0 - 1.0;
#endif
	vec4 v = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, z, 1.0);
	vec3 below = (INV_VIEW_MATRIX * vec4(v.xyz / v.w, 1.0)).xyz;
	if (below.y < wpos.y - 0.011 - 0.004 * length(VERTEX)) discard;
	float e = 0.0025;
	float high = smoothstep(0.0, 0.20, f);
	vec2 g = vec2(smoothstep(0.0, 0.20, field(wpos.xz + vec2(e, 0.0))) - high, smoothstep(0.0, 0.20, field(wpos.xz + vec2(0.0, e))) - high) / e;
	vec3 n = normalize(vec3(-g.x * 0.0042, 1.0, -g.y * 0.0042));
	n = normalize(mix(n, vec3(0.0, 1.0, 0.0), soak));
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
	float cover = mix(0.27, 0.985, murk) * mix(0.55, 1.0, high) * (1.0 - 0.6 * dry);
	cover = mix(cover, mix(0.34, 0.62, murk) * smoothstep(0.0, 0.35, f), soak);
	// a coffee ring: the edge of a drying puddle is darker
	cover = clamp(cover + (1.0 - high) * murk * 0.25 * (0.4 + dry), 0.0, 1.0);
	ALBEDO = mix(vec3(0.012), liquid, max(murk, 0.0)) * cover;
	ALPHA = cover;
	PREMUL_ALPHA_FACTOR = 1.0;
	ROUGHNESS = mix(0.035, 0.9, soak);
	SPECULAR = mix(0.5, 0.1, soak);
	if (gi_on > 0.5) {
		vec3 dir = normalize((INV_VIEW_MATRIX * vec4(VERTEX, 0.0)).xyz);
		IRRADIANCE = vec4(gi_light(wpos, n) * gi_shade(wpos, n), 1.0);
		RADIANCE = vec4(gi_mirror(wpos, reflect(dir, n), ROUGHNESS) * (1.0 - soak), 1.0);
	}
}
