shader_type spatial;
// Cloth: fibres that stand up catch the light at the edge of the shape, so cloth is brighter where it turns away from the eye. UV is in metres.
render_mode diffuse_lambert_wrap, specular_schlick_ggx;

uniform sampler2D tex_col : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D tex_relief : filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec4 tint : source_color = vec4(1.0);
uniform vec2 tile = vec2(1.0);
uniform float gain = 1.0;
uniform float sheen = 0.35;        // brightness of the edge
uniform float facing = 1.0;        // brightness when seen from straight above: velvet is dark there
uniform float edge_power = 3.0;

void vertex() {
	COLOR.rgb = mix(COLOR.rgb / 12.92, pow((COLOR.rgb + 0.055) / 1.055, vec3(2.4)), step(vec3(0.04045), COLOR.rgb));
}

void fragment() {
	vec2 uv = UV / tile;
	vec4 c = texture(tex_col, uv);
	vec4 r = texture(tex_relief, uv);
	NORMAL_MAP = vec3(r.xy, 1.0);
	NORMAL_MAP_DEPTH = 1.0 / gain;
	vec3 a = c.rgb * tint.rgb * COLOR.rgb;
	float e = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), edge_power);
	float l = dot(a, vec3(0.2126, 0.7152, 0.0722));
	vec3 bright = min(mix(a, vec3(l), 0.25) * (1.0 + 2.2 * sheen) + 0.10 * sheen, vec3(0.95));
	ALBEDO = mix(a * facing, bright, e);
	ROUGHNESS = r.z;
	SPECULAR = 0.18;
	AO = r.w;
	AO_LIGHT_AFFECT = 0.5;
}
