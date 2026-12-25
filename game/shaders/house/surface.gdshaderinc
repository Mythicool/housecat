// The common material of the house: a texture set from TexBaker, the bounce light of the room, and mirror images of the room on smooth things. UV is in metres.
#include "res://shaders/house/gi.gdshaderinc"

uniform sampler2D tex_col : source_color, filter_linear_mipmap_anisotropic, repeat_enable, hint_default_white;
uniform sampler2D tex_relief : filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec4 tint : source_color = vec4(1.0);
uniform vec2 tile = vec2(1.0);
uniform float gain = 0.0;           // 0: no texture
uniform float rough = 1.0;          // times the roughness of the texture
uniform float metal = 0.0;
uniform float shiny = 0.5;          // SPECULAR, 0.5 = 4 % mirror
#ifdef CLOTH
uniform float sheen = 0.35;         // cloth is brighter where it turns away from the eye, because fibres stand up
uniform float facing = 1.0;         // brightness seen from straight above: velvet is dark there
uniform float edge_power = 3.0;
#endif
#ifdef THIN
uniform vec4 through : source_color = vec4(0.4, 0.4, 0.4, 1.0);     // light that comes through from behind
#endif

void vertex() {
	COLOR.rgb = mix(COLOR.rgb / 12.92, pow((COLOR.rgb + 0.055) / 1.055, vec3(2.4)), step(vec3(0.04045), COLOR.rgb));
#ifdef MORE_VERTEX
	MORE_VERTEX          // a cloth that moves, see props/set_blanket.gdshader
#endif
}

void fragment() {
	vec4 c = vec4(1.0), r = vec4(0.5, 0.5, 1.0, 1.0);
	vec3 flat_n = NORMAL, n = NORMAL;
	if (gain > 0.0) {
		vec2 uv = UV / tile;
		c = web_lin4(texture(tex_col, uv));
		r = texture(tex_relief, uv);
		vec2 s = (r.xy * 2.0 - 1.0) / gain;
		n = normalize(NORMAL + TANGENT * s.x + BINORMAL * s.y);
	}
	vec3 a = c.rgb * web_lin4(tint).rgb * COLOR.rgb;
	float ro = clamp(r.z * rough, 0.03, 1.0);
#ifdef CLOTH
	float e = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), edge_power);
	vec3 bright = min(mix(a, vec3(dot(a, vec3(0.2126, 0.7152, 0.0722))), 0.25) * (1.0 + 2.2 * sheen) + 0.08 * sheen, vec3(0.95));
	a = mix(a * facing, bright, e);
#endif
	ALBEDO = a;
	NORMAL = n;
	ROUGHNESS = ro;
	METALLIC = metal;
	SPECULAR = shiny;
	AO = r.w;
	AO_LIGHT_AFFECT = 0.5;
#ifdef THIN
	BACKLIGHT = web_lin4(through).rgb * a;
#endif
	if (gi_on > 0.5) {
		vec3 wp = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
		vec3 wn = normalize((INV_VIEW_MATRIX * vec4(n, 0.0)).xyz);
		vec3 wv = normalize((INV_VIEW_MATRIX * vec4(VERTEX, 0.0)).xyz);
		vec4 irr, rad;
		gi_all(wp, wn, normalize((INV_VIEW_MATRIX * vec4(flat_n, 0.0)).xyz), wv, ro, irr, rad);
#ifdef THIN
		irr.rgb = irr.rgb * 0.65 + (gi_soft(wp, -wn) + gi_lamp(wp, -wn)) * 0.45;
#endif
		IRRADIANCE = irr;
		RADIANCE = rad;
	}
#ifdef THIN
	WEB_LIGHT_THIN
#else
	WEB_LIGHT
#endif
}
