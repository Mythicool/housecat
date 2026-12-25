shader_type spatial;
// Bulbs, white glass and lamp shades. `on` is set by the light module (0 off .. 1 on).
render_mode unshaded, cull_disabled;
#include "res://shaders/house/gi.gdshaderinc"
instance uniform float on : instance_index(2) = 0.0;
uniform vec4 light : source_color = vec4(1.0, 0.8, 0.56, 1.0);
uniform vec4 body : source_color = vec4(0.93, 0.92, 0.9, 1.0);
uniform float strength = 1.0;
uniform float weave = 0.0;          // 1 for cloth and paper
uniform float power = 9.0;          // how bright the surface is, in the units of the lamps

void fragment() {
	float e = clamp(abs(dot(NORMAL, VIEW)), 0.0, 1.0);
	float w = 1.0;
	if (weave > 0.0) {
		float s = clamp(0.0012 / max(fwidth(UV.x), 1e-6), 0.0, 1.0);
		w = 1.0 + s * (0.10 * sin(UV.x * 4200.0) + 0.10 * sin(UV.y * 4200.0));
	}
	ALBEDO = web_lin4(body).rgb * w;
	ROUGHNESS = mix(0.12, 0.9, weave);
	SPECULAR = 0.4;
	BACKLIGHT = web_lin4(body).rgb * 0.4 * weave;
	EMISSION = web_lin4(light).rgb * on * strength * power * mix(0.55 + 0.45 * e, 1.0, weave) * w;
	if (gi_on > 0.5) {
		vec3 wp = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
		vec3 wn = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
		vec4 irr, rad;
		gi_all(wp, wn, wn, normalize((INV_VIEW_MATRIX * vec4(VERTEX, 0.0)).xyz), ROUGHNESS, irr, rad);
		IRRADIANCE = irr;
		RADIANCE = rad;
	}
	WEB_LIGHT_THIN
}
