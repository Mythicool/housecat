shader_type spatial;
// Browser: scratches as a sheet that lies on the surface (this renderer has no decals). It is drawn 12 mm nearer to the eye on the same line of sight, so a round arm of a sofa does not swallow it.
render_mode unshaded, depth_draw_never;
#include "res://shaders/house/gi.gdshaderinc"
uniform sampler2D marks : source_color, filter_linear_mipmap, repeat_disable;
uniform float deep = 0.35;
varying vec3 falls;

void vertex() {
	vec3 p = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz, n = normalize(MODEL_MATRIX[1].xyz);
	falls = gi_soft(p, n) + gi_lamp(p, n) + sun_color * sun_seen(p, n) * max(dot(n, sun_dir), 0.0);
	vec4 v = VIEW_MATRIX * vec4(p + n * 0.002, 1.0);
	v.xyz *= 1.0 - min(0.012 / length(v.xyz), 0.2);
	VERTEX = (inverse(MODELVIEW_MATRIX) * v).xyz;
}

void fragment() {
	vec4 c = web_lin4(textureLod(marks, UV, clamp(log2(length(VERTEX) * 1.4), 0.0, 6.0)));
	ALBEDO = web_srgb(c.rgb * falls);
	ALPHA = c.a * deep * smoothstep(5.0, 4.0, length(VERTEX));
}
