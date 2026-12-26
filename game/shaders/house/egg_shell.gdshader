shader_type spatial;
// Brown shell pigment is concentrated at the blunt end. Sample in shell
// coordinates so a rolling egg keeps its freckles and there is no UV seam.
render_mode diffuse_burley, specular_schlick_ggx;
#include "res://shaders/house/gi.gdshaderinc"

varying vec3 shell;

void vertex() {
	shell = VERTEX - vec3(0.0, 0.0205, 0.0);
	COLOR.rgb = pow((COLOR.rgb + 0.055) / 1.055, vec3(2.4));
}

vec3 scramble(vec3 p) {
	p = fract(p * vec3(0.1031, 0.1030, 0.0973));
	p += dot(p, p.yxz + 33.33);
	return fract((p.xxy + p.yxx) * p.zyx);
}

float pigment(vec3 p, float px) {
	vec3 id = floor(p);
	vec3 rnd = scramble(id);
	vec3 d = fract(p) - 0.20 - 0.60 * rnd;
	float r = 0.066 + 0.126 * rnd.z * rnd.z;
	float spot = 1.0 - smoothstep(r - px, r + px, length(d));
	return spot * (0.44 + rnd.y * 0.56) * (1.0 - smoothstep(0.082, 0.27, px));
}

void fragment() {
	float px = max(length(fwidth(shell)), 0.000001);
	float base = 1.0 - smoothstep(-0.025, 0.013, shell.z);
	vec3 q = shell * 404.0 + vec3(12.39, 9.74, 41.13);
	float fine = 1.0 - smoothstep(0.00016, 0.00064, px);
	float grain = (scramble(floor(q * 7.4)).x - 0.5) * fine;
	float flecks = pigment(q, px * 227.0) + 0.68 * pigment(q * 2.13, px * 480.0);
	float bloom = 0.035 * sin(q.x) * sin(q.y + q.z) + 0.075 * grain;
	vec3 shell_color = COLOR.rgb * mix(vec3(1.07, 1.13, 1.16), vec3(0.99, 0.88, 0.79), base);
	ALBEDO = mix(shell_color, vec3(0.211, 0.069, 0.032), min(1.0, flecks * (0.54 + 0.43 * base))) * (1.0 + bloom);
	vec3 flat_n = NORMAL;
	NORMAL = normalize(flat_n + (TANGENT - BINORMAL) * grain * 0.082);
	ROUGHNESS = 0.63 + 0.11 * grain;
	SPECULAR = 0.30;
	BACKLIGHT = ALBEDO * 0.056;
	if (gi_on > 0.5) {
		vec3 wp = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
		vec3 wn = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
		vec3 wv = normalize((INV_VIEW_MATRIX * vec4(VERTEX, 0.0)).xyz);
		vec4 irr, rad;
		gi_all(wp, wn, normalize((INV_VIEW_MATRIX * vec4(flat_n, 0.0)).xyz), wv, ROUGHNESS, irr, rad);
		IRRADIANCE = irr;
		RADIANCE = rad;
	}
}
