shader_type spatial;
// The wet way of a snowball over a floor, browser version: water that shines, and crumbs of snow along the sides. UV: across (-1 .. 1), metres along.
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled;
#include "res://shaders/house/gi.gdshaderinc"
uniform float dry = 0.0;
varying vec3 wp;
float hash(vec2 p) { uvec2 q = uvec2(ivec2(p) + 65536); uint n = q.x * 1597334677u ^ q.y * 3812015801u; n = n * 1664525u + 1013904223u; n ^= n >> 16u; n *= 1664525u; return float(n ^ (n >> 15u)) / 4294967295.0; }
float noise(vec2 p) { vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f); return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y); }
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	float a = abs(UV.x);
	float n = noise(wp.xz * 26.0) * 0.6 + noise(wp.xz * 90.0) * 0.4;
	float wet = smoothstep(1.0, 0.45, a + (n - 0.5) * 0.9) * smoothstep(0.0, 0.25, n + 0.35 - dry * 1.2);
	// crumbs, most of them where the side of the ball has lost them, and a few flat pieces
	float crumbs = noise(wp.xz * 145.0) * 0.55 + noise(wp.xz * 310.0 + 5.0) * 0.25 + noise(wp.xz * 34.0 + 11.0) * 0.42;
	float side_ = 0.16 * smoothstep(0.30, 0.62, a) * smoothstep(1.0, 0.72, a) - 0.30 * smoothstep(0.70, 1.0, a);
	float snow = smoothstep(0.735, 0.775, crumbs + side_ - dry * 0.6) * smoothstep(0.55, 0.1, dry);
	vec3 up = vec3(0.0, 1.0, 0.0);
	vec3 bump = normalize(vec3((noise(wp.xz * 40.0) - 0.5) * 0.25, 1.0, (noise(wp.xz * 40.0 + 9.0) - 0.5) * 0.25));
	NORMAL = normalize((VIEW_MATRIX * vec4(bump, 0.0)).xyz);
	ALBEDO = mix(vec3(0.02), vec3(0.86, 0.90, 0.95), snow);
	ROUGHNESS = mix(0.05, 0.9, snow);
	SPECULAR = 0.35;
	if (gi_on > 0.5) {
		vec4 irr, rad;
		gi_all(wp, bump, up, normalize(wp - CAMERA_POSITION_WORLD), ROUGHNESS, irr, rad);
		IRRADIANCE = irr;
		RADIANCE = rad;
	}
	ALPHA = max(snow * 0.95, wet * 0.42 * (1.0 - dry));
	WEB_LIGHT
}
