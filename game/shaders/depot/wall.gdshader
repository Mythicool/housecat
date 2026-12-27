shader_type spatial;
// Folded sheet steel of walls and roof: overlapping plates, screws with a tear of rust, dust on what looks up, forty winters of grime. UV: metres along the wall and up. COLOR is a tint.
#include "res://shaders/depot/steel_light.gdshaderinc"
uniform sampler2D wear_map : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D wear_relief : filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec4 tint : source_color = vec4(0.62, 0.64, 0.64, 1.0);

void vertex() {
	COLOR.rgb = mix(COLOR.rgb / 12.92, pow((COLOR.rgb + 0.055) / 1.055, vec3(2.4)), step(vec3(0.04045), COLOR.rgb));
}

void fragment() {
	vec2 p = UV;
	float aa = max(fwidth(p.x), fwidth(p.y)) * 0.6;
	vec4 m = texture(wear_map, p / 1.4), slow = texture(wear_map, p / vec2(9.0, 13.0)), run = texture(wear_map, vec2(p.x / 0.9, p.y / 14.0));
	vec2 tilt = (texture(wear_relief, p / 1.4).xy * 2.0 - 1.0) * 0.16;
	vec3 a = tint.rgb * COLOR.rgb * (0.94 + 0.10 * fract(sin(floor(p.x) * 71.3) * 913.7));
	float ro = 0.52 + 0.18 * m.g;
	float over = abs(fract(p.y / 5.8 + 0.5) - 0.5) * 5.8, side = abs(fract(p.x + 0.5) - 0.5);
	a *= 1.0 - 0.45 * smoothstep(0.006 + aa, 0.0, over) * min(1.0, 0.005 / aa) - 0.25 * smoothstep(0.003 + aa, 0.0, side) * min(1.0, 0.004 / aa);
	// screws in every second rib, near each overlap and halfway
	vec2 q = vec2(fract(p.x / 0.5 + 0.35) - 0.5, fract(p.y / 1.45 + 0.42) - 0.5) * vec2(0.5, 1.45);
	float s = length(q);
	a = mix(a, vec3(0.16), smoothstep(0.009 + aa, 0.007, s) * min(1.0, 0.012 / aa));
	float tear = smoothstep(0.012, 0.0, abs(q.x + 0.004 * sin(q.y * 60.0))) * step(q.y, 0.0) * smoothstep(-0.55 * slow.r, 0.0, q.y) * smoothstep(0.45, 0.65, slow.r);
	a = mix(a, vec3(0.17, 0.070, 0.028), tear * 0.55);
	// water that has run down inside, soot that climbs from the floor
	a *= mix(vec3(1.0), vec3(0.58, 0.54, 0.48), smoothstep(0.50, 0.85, run.g * 0.7 + slow.g * 0.35) * 0.65);
	a *= mix(vec3(0.55, 0.51, 0.46), vec3(1.0), smoothstep(0.8, 3.2, p.y + 1.2 * (m.g - 0.5)));
	float knock = smoothstep(0.74, 0.77, m.r + 0.10 * smoothstep(2.6, 1.0, p.y));
	a = mix(a, mix(vec3(0.15, 0.060, 0.024), vec3(0.28), m.a), knock * 0.7);
	a = mix(a, a * 1.3, m.b * 0.25);
	vec3 n = normalize(NORMAL + (TANGENT * tilt.x + BINORMAL * tilt.y));
	ALBEDO = a;
	ROUGHNESS = ro;
	NORMAL = n;
	vec3 wp = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz, wn = normalize(mat3(INV_VIEW_MATRIX) * n);
	IRRADIANCE = vec4(hall_light(wp, wn), 1.0);
	RADIANCE = vec4(hall_mirror(wp, reflect(normalize(mat3(INV_VIEW_MATRIX) * VERTEX), wn), ro), 1.0);
}
