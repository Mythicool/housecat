shader_type spatial;
render_mode unshaded, cull_disabled;
// The long list of the man in the chimney. names: the picture that the pen has written, UV.y above 1 is only paper with faint lines.
#include "res://shaders/house/gi.gdshaderinc"
uniform sampler2D names : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float soft(vec2 p) { vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f); return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y); }
void fragment() {
	vec2 p = UV;
	vec3 plain = vec3(0.83, 0.75, 0.58);
	float row = p.y * 34.0, line = floor(row);
	float scrawl = smoothstep(0.11, 0.04, abs(fract(row) - 0.5 - 0.55 * (soft(vec2(p.x * 64.0, line * 7.3)) - 0.5)));                 // the hand of somebody who writes for a whole year
	scrawl *= smoothstep(0.32, 0.38, soft(vec2(p.x * 11.0, line * 3.7))) * step(0.05, abs(p.x - 0.5)) * step(abs(p.x - 0.5), 0.42);
	vec3 c = p.y < 0.995 ? web_lin4(texture(names, p)).rgb : mix(plain, vec3(0.10, 0.12, 0.25), 0.8 * scrawl);
	c *= 0.90 + 0.14 * soft(p * vec2(7.0, 30.0));
	c *= 1.0 - 0.18 * smoothstep(0.46, 0.5, abs(p.x - 0.5));
	ALBEDO = c;
	ROUGHNESS = 0.88;
	SPECULAR = 0.25;
	if (!FRONT_FACING) ALBEDO = plain * 0.92;
	if (gi_on > 0.5) {
		vec3 wp = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz, n3 = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
		IRRADIANCE = vec4(gi_light(wp, n3) * gi_shade(wp, n3), 1.0);
	}
	WEB_LIGHT
}
