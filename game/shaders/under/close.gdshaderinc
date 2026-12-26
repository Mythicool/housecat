// Put behind the fragment() of an old material by close.gd: what one sees of a small thing when it is ten times as big. Lint, grime, hairline scratches, worn edges, and the light of the hall.
// All sizes are metres of the finished thing. Dust lies on what was its upper side.
#include "res://shaders/under/cave.gdshaderinc"
uniform sampler2D old_map : filter_linear_mipmap_anisotropic, repeat_enable;           // tex_close.gdshaderinc
uniform sampler2D old_relief : filter_linear_mipmap_anisotropic, repeat_enable;
uniform float old_dust = 0.6;
uniform float old_worn = 0.5;
uniform float old_grime = 0.6;
uniform vec4 old_felt : source_color = vec4(0.46, 0.42, 0.37, 1.0);
varying vec3 old_place;
varying vec3 old_up;

void old_close(inout vec3 a, inout float ro, inout vec3 n, inout float me, mat3 to_view) {
	const float old_tile = 0.55;
	vec3 un = normalize(old_up), w = pow(abs(un), vec3(6.0));
	w /= w.x + w.y + w.z;
	vec3 p = old_place / old_tile;
	vec4 m = vec4(0.0);
	vec3 bump = vec3(0.0);
	if (w.x > 0.03) { m += w.x * texture(old_map, p.zy); vec2 s = texture(old_relief, p.zy).xy - 0.5; bump += w.x * vec3(0.0, s.y, s.x); }
	if (w.y > 0.03) { m += w.y * texture(old_map, p.xz); vec2 s = texture(old_relief, p.xz).xy - 0.5; bump += w.y * vec3(s.x, 0.0, s.y); }
	if (w.z > 0.03) { m += w.z * texture(old_map, p.xy); vec2 s = texture(old_relief, p.xy).xy - 0.5; bump += w.z * vec3(s.x, s.y, 0.0); }
	vec2 slow = abs(un.y) > 0.6 ? p.xz : vec2(p.x + p.z, p.y);
	float cloud = texture(old_map, slow * 0.137 + 0.21).g;
	// edges that paws and forty years have rubbed: where the surface turns quickly
	float turn = length(fwidth(old_up)) / max(length(fwidth(old_place)), 1e-5);
	float rub = smoothstep(9.0, 34.0, turn) * smoothstep(0.30, 0.62, m.g * 0.6 + cloud * 0.5) * old_worn;
	float lum = dot(a, vec3(0.2126, 0.7152, 0.0722));
	a = mix(a, mix(a * 1.35 + 0.03, vec3(lum * 1.2 + 0.05), 0.35), rub * (1.0 - me * 0.6));
	ro = mix(ro, me > 0.5 ? ro * 0.72 : min(ro + 0.12, 1.0), rub);
	// grime: in clouds, never the same twice
	float soot = old_grime * smoothstep(0.30, 0.80, cloud * 0.65 + m.g * 0.45);
	a *= mix(vec3(1.0), vec3(0.66, 0.60, 0.52), soot * 0.75) * mix(0.92, 1.08, m.a);
	ro = clamp(ro + soot * 0.16 + (m.a - 0.5) * 0.06, 0.04, 1.0);
	// scratches: bright on paint, dull on what shines
	float nick = m.b * old_worn;
	a = mix(a, a * 1.25 + 0.035, nick * 0.65);
	ro = mix(ro, max(ro, 0.55), nick * 0.6);
	// lint and dust
	float lies = smoothstep(0.20, 0.96, un.y + (m.r - 0.5) * 0.55 + (cloud - 0.5) * 0.7);
	float lay = clamp(old_dust * lies * (0.55 + 0.9 * m.r), 0.0, 0.97);
	lay = max(lay, old_dust * 0.30 * smoothstep(0.50, 0.85, m.r) * smoothstep(-0.75, 0.2, un.y));          // single hairs hang on the sides too
	a = mix(a, old_felt.rgb * (0.62 + 0.62 * m.r), lay);
	ro = mix(ro, 1.0, min(lay * 1.6, 1.0));
	me *= 1.0 - min(lay * 1.3, 1.0);
	n = normalize(n - to_view * bump * (0.25 + 1.5 * lay));
	ro = max(ro, min(length(fwidth(old_up)) * 1.1, 0.85));          // a rounded edge smaller than a pixel would glitter
}
