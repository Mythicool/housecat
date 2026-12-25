shader_type spatial;
// A cotton cloth with red checks. UV: metres from its middle. Its points are moved by TableCloth.
render_mode unshaded, cull_disabled;
#include "res://shaders/house/gi.gdshaderinc"
#include "res://shaders/house/near_lens.gdshaderinc"
uniform vec3 red : source_color = vec3(0.62, 0.09, 0.075);
uniform vec3 white : source_color = vec3(0.90, 0.87, 0.80);
uniform float half_wide = 0.62;

void fragment() {
	if (lens_eats(FRAGCOORD.xy, length(VERTEX), 0.80, 0.40, 0.06)) discard;          // it must not hide the table with all the cups on it
	vec3 n = normalize(FRONT_FACING ? NORMAL : -NORMAL);
	vec2 px = max(fwidth(UV), vec2(1e-5));
	vec2 s = abs(fract(UV / 0.062) - 0.5) * 0.062;
	vec2 band = smoothstep(vec2(0.0155) + px, vec2(0.0155) - px, s);
	float twill = 0.5 + 0.5 * sin((UV.x + UV.y) * 2600.0) * smoothstep(0.0009, 0.0002, max(px.x, px.y));
	vec3 c = mix(web_lin3(white), web_lin3(red), max(band.x * band.y, 0.5 * (band.x * twill + band.y * (1.0 - twill))));
	vec2 edge = vec2(half_wide) - abs(UV);
	float hem = smoothstep(0.012, 0.010, min(edge.x, edge.y));
	c = mix(c, web_lin3(red) * 0.9, hem);
	vec2 thread = sin(UV * 4200.0) * smoothstep(vec2(0.0007), vec2(0.0002), px);
	ALBEDO = c * (1.0 + 0.05 * (thread.x + thread.y));
	NORMAL = n;
	ROUGHNESS = 0.95;
	SPECULAR = 0.12;
	BACKLIGHT = c * 0.25;
	if (gi_on > 0.5) {
		vec3 wp = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
		vec3 wn = normalize((INV_VIEW_MATRIX * vec4(n, 0.0)).xyz);
		vec3 l = (gi_light(wp, wn) * 0.85 + gi_light(wp, -wn) * 0.15) * gi_shade(wp, wn);
		IRRADIANCE = vec4(l, 1.0);
		RADIANCE = IRRADIANCE;
	}
	WEB_LIGHT_THIN
}
