shader_type spatial;
#include "res://shaders/depot/steel_light.gdshaderinc"

uniform sampler2D wear_map : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D wear_relief : filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec2 travel = vec2(0.0);

void fragment() {
	float s = UV.y + mix(travel.x, travel.y, COLOR.r);
	vec2 uv = vec2(UV.x, s);
	vec4 dust = texture(wear_map, uv * vec2(2.0, 1.25));
	vec4 wear = texture(wear_map, uv * vec2(7.0, 5.0));
	vec2 relief = texture(wear_relief, uv * vec2(7.0, 5.0)).xy - 0.5;
	float grit = 0.65 * wear.r + 0.35 * dust.g;
	float edge = smoothstep(0.4, 0.49, abs(UV.x - 0.5));
	// Rubber polished by the parcels, with raised moulding left near the
	// edges. Exactly 160 ribs per 2.4 m loop so the tread never skips.
	float dx = fwidth(UV.x), ds = fwidth(s);
	float close = 1.0 - smoothstep(0.003, 0.013, max(dx, ds));
	float across = abs(UV.x - 0.5);
	float polish = 1.0 - smoothstep(0.22, 0.39, across + (dust.g - 0.5) * 0.12);
	float ribs = s / 0.015 - across * 9.0;
	float tread = sin(TAU * ribs) * close * (1.0 - 0.65 * polish);
	float groove = 1.0 - smoothstep(0.002, 0.004 + dx, abs(across - 0.447));
	vec3 a = vec3(0.029, 0.035, 0.041) * (0.86 + dust.b + 0.46 * grit + 0.16 * tread);
	a = mix(a, vec3(0.15, 0.128, 0.092), edge * grit * 0.58);
	a *= 1.0 - 0.68 * groove * close;
	float ro = 0.55 + grit * 0.23 - 0.24 * polish;
	float metal = 0.0;
	if (COLOR.g > 0.5) {
		metal = 0.87;
		ro = 0.3 + dust.g * 0.3;
		a = vec3(0.47, 0.48, 0.5) * (0.77 + dust.a * 0.2 + wear.g * 0.1 + 0.09 * cos(s * 104.72));
		tread = 0.0;
	} else {
		// A steel hinge crosses the web on a slight bias. Its two rows of
		// clenched tabs and rivets merge into a silver line at a distance.
		float seam = (fract(s / 2.4 + 0.025 * UV.x) - 0.5) * 2.4;
		float y = abs(seam);
		float x = abs(fract(UV.x * 40.0) - 0.5) * 0.025;
		float aa = max(0.00025, 0.55 * max(ds, dx));
		float tab = 1.0 - smoothstep(0.009 - aa, 0.009 + aa, x + max(y - 0.016, 0.0));
		float pin = 1.0 - smoothstep(0.002 - aa, 0.002 + aa, y);
		float strip = (1.0 - smoothstep(0.020 - aa, 0.020 + aa, y)) * min(1.0, 0.02 / aa);
		float fastener = strip * mix(0.64, max(pin, tab), close) * (1.0 - smoothstep(0.46, 0.49, across));
		float stud = 1.0 - smoothstep(0.003 - aa, 0.003 + aa, length(vec2(x, y - 0.012)));
		a = mix(a, vec3(0.39, 0.36, 0.31) * (0.72 + 0.32 * grit + close * (0.5 * stud - 0.45 * pin)), fastener);
		ro = mix(ro, 0.35, fastener);
		metal = 0.67 * fastener;
		tread += fastener * close * sign(seam) * (pin - stud);
	}
	vec3 n = normalize(NORMAL + (TANGENT * relief.x + BINORMAL * (relief.y + tread * 0.75)) * 0.11);
	vec3 wp = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec3 wn = normalize(mat3(INV_VIEW_MATRIX) * n);
	ALBEDO = a;
	METALLIC = metal;
	ROUGHNESS = ro;
	NORMAL = n;
	IRRADIANCE = vec4(hall_light(wp, wn), 1.0);
	RADIANCE = vec4(hall_mirror(wp, reflect(normalize(mat3(INV_VIEW_MATRIX) * VERTEX), wn), ro), 1.0);
}
