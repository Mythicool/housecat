shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
// A single surface for all the colours and sizes on the spire.
// UV on the barrel counts revolutions and rows. On the crossing thread
// (low vertex alpha) UV counts metres along and turns around the cord.
#include "res://shaders/under/cave.gdshaderinc"
uniform sampler2D close_map : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D close_relief : filter_linear_mipmap_anisotropic, repeat_enable;

void vertex() {
	COLOR.rgb = mix(COLOR.rgb / 12.92, pow((COLOR.rgb + 0.055) / 1.055, vec3(2.4)), step(vec3(0.04045), COLOR.rgb));
}

void fragment() {
	bool barrel = COLOR.a > 0.75;
	// Whole repeats across both seams. Slightly skew the fine fibres
	// along the twist, without breaking their continuity over the join.
	vec2 weave = barrel ? UV * vec2(6.0, 0.23) : UV * vec2(5.0, 1.0);
	if (barrel) weave.x += 0.26 * weave.y;
	vec4 lint = texture(close_map, weave);
	vec2 fibre = texture(close_relief, weave).xy - 0.5;
	float row = UV.y + (lint.g - 0.5) * 0.19;
	float across = fract(row) - 0.5;
	float resolve = 1.0 - smoothstep(0.17, 0.55, fwidth(UV.y));
	// Measure the footprint before staggering neighbouring turns. A jump
	// at the edge of a row would otherwise blur both sides of the join.
	float spin = barrel ? UV.x * 68.0 + row * 1.57 : UV.x * 51.0 + weave.y * 3.0;
	spin += 0.23 * (lint.g - 0.5) + 0.07 * (lint.r - 0.33);
	float phase = spin;
	if (barrel) phase += 0.26 * sin(2.8 * floor(row)) - 1.18 * (floor(row) + 0.5);
	float near = 1.0 - smoothstep(0.18, 0.55, fwidth(spin));
	float ply = fract(phase) - 0.5;
	float valley = barrel ? smoothstep(0.20, 0.51, abs(across)) * resolve : 0.0;
	float groove = smoothstep(0.21, 0.51, abs(ply)) * near;
	// Smaller fibres spiral in each ply. Let them merge as soon as a
	// pixel would span more than half a fibre, before fading the twist.
	float fine = phase * 6.0 + 0.42 * lint.a;
	float nap = sin(TAU * fine) * (1.0 - smoothstep(0.17, 0.49, fwidth(spin * 6.0 + 0.42 * lint.a)));
	float light = (1.0 - 0.33 * valley) * (1.0 - 0.23 * groove);
	vec3 a = COLOR.rgb * light * (0.85 + 0.30 * lint.r + 0.18 * lint.a);
	a *= 1.0 + nap * 0.08;
	a = mix(a, vec3(0.47, 0.37, 0.26), 0.22 * smoothstep(0.49, 0.95, lint.r));
	float turn = ply * near + 0.11 * nap;
	float roll = barrel ? across * 1.22 * resolve : 0.0;
	vec3 n = normalize(NORMAL + TANGENT * (0.73 * turn + fibre.x * 0.47)
		+ BINORMAL * (roll + 0.48 * turn + fibre.y * 0.56));
	ALBEDO = a;
	NORMAL = n;
	AO = light;
	AO_LIGHT_AFFECT = 0.48;
	ROUGHNESS = 0.82;
	SPECULAR = 0.28;
	RIM = 0.26;
	vec3 w = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec3 l = cave_light(w, normalize(mat3(INV_VIEW_MATRIX) * n));
	IRRADIANCE = vec4(l, 1.0);
	RADIANCE = vec4(l, 1.0);
}
