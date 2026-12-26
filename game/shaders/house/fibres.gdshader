shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
#include "res://shaders/house/gi.gdshaderinc"

uniform int product = 0;

// The strand colour is painted on the mesh. The loose end and the
// feather's two vanes carry their own coordinates, even when tumbling.
void vertex() {
	COLOR.rgb = pow((COLOR.rgb + 0.055) / 1.055, vec3(2.4));
}

float lint(vec2 p) {
	vec3 q = fract(p.xyx * vec3(0.113, 0.123, 0.109));
	q += dot(q, q.yzx + 31.73);
	return fract((q.x + q.y) * q.z) - 0.5;
}

void fragment() {
	vec3 flat_n = NORMAL;
	vec3 dye = COLOR.rgb;
	vec2 bump;
	if (product == 0) {
		// Each turn is a bundle of twisted plies. Fade the finest
		// filaments before the ply and finally the entire groove.
		vec2 p = vec2(UV.x, UV.y * 1000.0);
		float u = p.x + 0.019 * sin(0.97 * p.y + p.x * 1.47);
		float turn = u * TAU;
		float twist = p.y * 0.456 + u * 1.69 + sin(turn) * 0.062;
		float fil = twist * 4.0 + sin(p.y * 0.72) * 0.26;
		float ridge = 1.0 - smoothstep(0.21, 0.86, fwidth(u));
		float winding = 1.0 - smoothstep(0.16, 0.69, fwidth(twist));
		float close_up = 1.0 - smoothstep(0.29, 0.89, fwidth(fil));
		float groove = pow(0.5 + 0.5 * cos(turn), 6.0);
		float hairs = lint(floor(vec2(p.y * 1.37, fil * 2.04)));
		float w = cos(twist * TAU);
		dye *= 1.0 + ridge * (0.074 - 0.342 * groove - 0.068 * cos(turn));
		dye *= 1.0 + 0.115 * w * winding + (0.076 * sin(fil * TAU) + 0.19 * hairs) * close_up;
		bump = vec2(-0.438 * sin(turn) * ridge, 0.0);
		bump += vec2(0.102, 0.148) * sin(twist * TAU) * winding;
		bump += vec2(hairs, -hairs) * close_up * 0.21;
	} else {
		// The vane mesh bends along each barb. Group the slender
		// filaments into slightly uneven, tapering fans.
		float strand = UV.y * 212.0 + 0.46 * sin(UV.y * 93.0) + 0.07 * sin(UV.x * 7.0);
		float fan = 1.0 - smoothstep(0.25, 0.92, fwidth(strand));
		float barb = 1.0 - smoothstep(0.13, 0.55, fwidth(strand));
		float fibre = strand * 3.0 + 0.2 * sin(strand * 2.05);
		float mark = lint(vec2(floor(strand), 1.0));
		float pale = smoothstep(0.72, 1.0, UV.x);
		dye *= 0.94 + pale * 0.125 + fan * (0.182 * mark - 0.138 * cos(strand * TAU));
		dye *= 1.0 + barb * (0.082 * sin(fibre * TAU) + 0.14 * lint(floor(vec2(UV.x * 8.0, fibre))));
		bump = vec2(0.067 * pale, fan * (-0.215 * sin(strand * TAU) + 0.08 * mark));
		bump.y += 0.092 * cos(fibre * TAU) * barb;
	}
	NORMAL = normalize(flat_n + TANGENT * bump.x + BINORMAL * bump.y);
	ALBEDO = dye;
	ROUGHNESS = product == 0 ? 0.91 : 0.742;
	SPECULAR = product == 0 ? 0.26 : 0.34;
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
