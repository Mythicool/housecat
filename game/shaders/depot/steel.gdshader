shader_type spatial;
// Everything hard in the hall: painted sheet, bare steel, rubber, concrete, warning stripes. UV is in metres (Kit), COLOR is a tint, so many colours stay one draw.
#include "res://shaders/depot/steel_light.gdshaderinc"
uniform sampler2D wear_map : filter_linear_mipmap_anisotropic, repeat_enable;          // steel_wear_tex.gdshaderinc
uniform sampler2D wear_relief : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D stone_col : source_color, filter_linear_mipmap_anisotropic, repeat_enable, hint_default_white;
uniform sampler2D stone_relief : filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec4 tint : source_color = vec4(1.0);
uniform int kind = 0;                // 0 paint, 1 bare steel, 2 rubber, 3 concrete, 4 yellow and black stripes
uniform float worn = 0.4;

void vertex() {
	COLOR.rgb = mix(COLOR.rgb / 12.92, pow((COLOR.rgb + 0.055) / 1.055, vec3(2.4)), step(vec3(0.04045), COLOR.rgb));
}

void fragment() {
	vec4 m = texture(wear_map, UV / 1.4), fine = texture(wear_map, UV.yx / 0.37 + 0.3);
	vec2 tilt = (texture(wear_relief, UV / 1.4).xy * 2.0 - 1.0) * 0.10;
	vec3 wide_n = fwidth(NORMAL), wp = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	// where the surface turns quickly is an edge, and there things knock
	float turn = length(wide_n) / max(length(fwidth(VERTEX)), 1e-5);
	float edge = smoothstep(25.0, 160.0, turn);
	float cloud = texture(wear_map, wp.xz * 0.11 + wp.y * vec2(0.09, 0.13)).g;
	vec3 a = tint.rgb * COLOR.rgb;
	float ro = 0.5, me = 0.0, shine = 0.5;
	if (kind == 0 || kind == 4) {
		if (kind == 4) {
			float s = fract((UV.x + UV.y) / 0.20), w = fwidth((UV.x + UV.y) / 0.20);
			a = mix(vec3(0.70, 0.43, 0.018), vec3(0.020, 0.019, 0.018), smoothstep(-w, w, abs(s - 0.5) - 0.25)) * COLOR.rgb;
		}
		ro = 0.40 + 0.20 * m.g + 0.10 * (fine.a - 0.5);
		a *= mix(0.90, 1.05, m.a);
		// chips: first the primer, in the middle steel, rust begins at its rim and runs down
		float height = m.r * 0.62 + fine.r * 0.38, line = 0.80 - 0.20 * worn - edge * 0.26 * (0.4 + worn);
		float gone = smoothstep(line, line + 0.020, height), rust = smoothstep(line - 0.055, line, height) * (1.0 - gone) * smoothstep(0.35, 0.65, cloud);
		a = mix(a, a * 0.72 + vec3(0.040, 0.014, 0.004), smoothstep(line - 0.12, line, height) * 0.35 * worn);
		a = mix(a, vec3(0.155, 0.056, 0.019) * mix(0.6, 1.4, fine.g), rust * 0.85);
		a = mix(a, mix(vec3(0.30, 0.29, 0.28), vec3(0.17, 0.070, 0.028), smoothstep(0.42, 0.70, fine.g + 0.25 * cloud)), gone);
		ro = mix(ro, 0.78, max(rust, gone * 0.5));
		me = gone * 0.55;
		tilt += vec2(dFdx(gone), dFdy(gone)) * 0.0;
		float nick = m.b * (0.25 + 0.55 * worn);
		a = mix(a, a * 1.35 + 0.02, nick * 0.6);
		ro = mix(ro, 0.62, nick);
	} else if (kind == 1) {
		float brush = texture(wear_map, vec2(UV.x * 0.10, UV.y * 5.0)).a;
		a = vec3(0.54, 0.53, 0.51) * COLOR.rgb * tint.rgb * mix(0.82, 1.08, brush);
		me = 0.92;
		ro = 0.30 + 0.22 * brush + 0.18 * m.g * worn + 0.12 * m.b;
		tilt.y += (brush - 0.5) * 0.10;
		float spot = smoothstep(0.74, 0.82, m.r * 0.6 + fine.r * 0.4 + 0.10 * edge) * worn;
		a = mix(a, vec3(0.13, 0.055, 0.022), spot * 0.7);
		me *= 1.0 - spot * 0.8;
		ro = mix(ro, 0.8, spot);
	} else if (kind == 2) {
		a = vec3(0.022, 0.021, 0.021) * COLOR.rgb * tint.rgb * mix(0.8, 1.4, m.g);
		ro = 0.74 + 0.16 * fine.a;
		a = mix(a, vec3(0.095, 0.088, 0.080), smoothstep(0.45, 0.85, cloud * 0.6 + fine.g * 0.4) * 0.30 + m.b * 0.25);
		shine = 0.35;
		tilt += (fine.ar - 0.5) * 0.10;
	} else {
		vec4 s = texture(stone_col, UV / 2.4), r = texture(stone_relief, UV / 2.4);
		a = s.rgb * COLOR.rgb * tint.rgb * mix(0.86, 1.05, cloud);
		tilt = (r.xy * 2.0 - 1.0) / 3.0;
		ro = r.z;
		a = mix(a, a * 1.35 + 0.02, edge * smoothstep(0.4, 0.7, m.r) * 0.6);
	}
	// what falls through the air of a hall lies on all that looks up, and hands and tyres reach its feet
	vec3 flat_wn = normalize(mat3(INV_VIEW_MATRIX) * NORMAL);
	float dust = smoothstep(0.55, 0.95, flat_wn.y) * (0.18 + 0.42 * cloud) * smoothstep(0.25, 0.7, m.g + 0.2 * fine.r) * (0.4 + 0.8 * worn);
	a = mix(a, vec3(0.20, 0.185, 0.165), dust);
	ro = mix(ro, 0.95, dust);
	me *= 1.0 - dust;
	float low = smoothstep(0.55, 0.0, wp.y) * smoothstep(-0.05, 0.0, wp.y) * (0.30 + 0.45 * m.g);
	a *= mix(vec3(1.0), vec3(0.62, 0.57, 0.51), low * step(abs(flat_wn.y), 0.7));
	ro = max(ro, min(length(wide_n) * 1.2, 0.8));
	vec3 n = normalize(NORMAL + (TANGENT * tilt.x + BINORMAL * tilt.y) * (FRONT_FACING ? 1.0 : -1.0));
	ALBEDO = a;
	ROUGHNESS = clamp(ro, 0.05, 1.0);
	METALLIC = me;
	SPECULAR = shine;
	NORMAL = n;
	vec3 wn = normalize(mat3(INV_VIEW_MATRIX) * n);
	IRRADIANCE = vec4(hall_light(wp, wn), 1.0);
	RADIANCE = vec4(hall_mirror(wp, reflect(normalize(mat3(INV_VIEW_MATRIX) * VERTEX), wn), ro), 1.0);
}
