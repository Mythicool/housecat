shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_back;
// The lenses of the glasses and the glass of the watch: only what they mirror is added to the picture. A thin coat makes the mirror image a little green.
#include "res://shaders/web_bones.gdshaderinc"
#include "res://shaders/house/near_lens.gdshaderinc"
#include "res://shaders/house/gi.gdshaderinc"
uniform float glasses_on = 1.0;
uniform float watch_on = 1.0;
varying flat float kind;

void vertex() {
	WEB_BONES
	kind = CUSTOM0.w;
	if ((kind < 7.5 ? glasses_on : watch_on) < 0.5) VERTEX = vec3(0.0);
}

void fragment() {
	if (lens_eats(FRAGCOORD.xy, length(VERTEX), 0.62, 0.30, 0.0)) discard;
	vec3 n = normalize(NORMAL);
	float edge = pow(1.0 - clamp(dot(n, VIEW), 0.0, 1.0), 5.0), much = 0.045 + 0.85 * edge;
	ALBEDO = vec3(0.0);
	ALPHA = 1.0;
	ROUGHNESS = 0.04;
	SPECULAR = 0.35;
	NORMAL = n;
	LIGHT_VERTEX = VERTEX + n * 0.012;
	if (gi_on > 0.5) {
		vec3 wp = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz, wn = normalize((INV_VIEW_MATRIX * vec4(n, 0.0)).xyz), w = normalize((INV_VIEW_MATRIX * vec4(VERTEX, 0.0)).xyz);
		IRRADIANCE = vec4(0.0, 0.0, 0.0, 1.0);
		RADIANCE = vec4(0.0, 0.0, 0.0, 1.0);
		EMISSION = gi_mirror(wp, reflect(w, wn), 0.04) * much * mix(vec3(0.75, 1.0, 0.85), vec3(1.0), edge);
	}
	WEB_LIGHT
}
