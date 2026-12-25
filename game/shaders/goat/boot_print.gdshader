shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never;
// The sole of a big boot, in soot. COLOR.a: how much of it is left. The heel is at +y of the sheet.
#include "res://shaders/house/gi.gdshaderinc"
varying float dirt;
varying float seed;
varying float round_one;                  // COLOR.r = 0: only a smudge
float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float soft(vec2 p) { vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f); return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y); }
void vertex() { dirt = COLOR.a; seed = float(INSTANCE_ID) * 3.7; round_one = step(COLOR.r, 0.5); }
float disc(vec2 p, vec2 at, vec2 r) { return length((p - at) / r) - 1.0; }
void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float front = min(disc(p, vec2(0.05, -0.45), vec2(0.86, 0.52)), max(abs(p.x) - 0.50, abs(p.y + 0.10) - 0.24)), heel = max(disc(p, vec2(0.0, 0.66), vec2(0.62, 0.34)), 0.42 - p.y);
	float a = smoothstep(0.06, -0.06, min(front, heel));
	a *= 0.55 + 0.45 * smoothstep(0.24, 0.44, abs(fract(p.y * 7.0 + 0.25 * abs(p.x)) - 0.5) + 0.06);          // the ribs of the sole
	a = mix(a, smoothstep(1.0, 0.35, length(p)), round_one);
	float n = soft(p * 3.0 + seed) * 0.6 + soft(p * 9.0 + seed) * 0.4;
	a *= smoothstep(0.80 - dirt * 0.62, 1.15 - dirt * 0.62, n + 0.25);
	ALBEDO = vec3(0.016, 0.015, 0.014);
	ALPHA = a * min(dirt * 1.3, 0.92);
	ROUGHNESS = 0.95;
	SPECULAR = 0.1;
	if (gi_on > 0.5) {
		vec3 wp = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz, n3 = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
		IRRADIANCE = vec4(gi_light(wp, n3) * gi_shade(wp, n3), 1.0);
	}
	WEB_LIGHT
}
