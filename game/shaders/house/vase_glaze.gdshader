shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
#include "res://shaders/house/gi.gdshaderinc"
#include "res://shaders/house/package_ink.gdshaderinc"

uniform int motif = 0;

void vertex() {
	COLOR.rgb = pow((COLOR.rgb + 0.055) / 1.055, vec3(2.4));
}

float clay_fleck(vec2 p) {
	vec3 q = fract(p.xyx * vec3(0.1031, 0.1030, 0.0973));
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}

// A stem with alternating tapered strokes and a central vein. The signed
// width of the stroke comes from the distance along each leaf.
vec3 willow(vec3 c, vec2 p, float aa, vec3 slip, vec3 vein) {
	p.x -= 4.2 * sin(0.070 * p.y);
	float stalk = abs(p.x) - 0.79 + p.y * 0.006;
	c = mix(c, slip, pk_ink(max(stalk, abs(p.y + 2.0) - 36.0), aa));
	// Each stroke may rise into the next row. Evaluate it to its tip
	// before starting the leaf on the opposite side of the stem.
	for (int i = -2; i <= 2; i++) {
		float j = float(i);
		float sign_x = 2.0 * mod(j, 2.0) - 1.0;
		vec2 q = vec2(p.x * sign_x, p.y - j * 10.5 + 6.0);
		float span = 12.3 - 1.04 * j;
		float u = clamp(q.x / span, 0.0, 1.0);
		float blade = q.y - (12.8 + j * 0.8) * u + 2.25 * sin(PI * u);
		float d = max(abs(blade) - 4.77 * sin(PI * u), max(-q.x, q.x - span));
		c = mix(c, slip, pk_ink(d, aa));
		c = mix(c, vein, pk_ink(max(abs(blade) - 0.46, d + 0.82), aa));
	}
	return c;
}

vec3 rosette(vec3 c, vec2 p, float aa, vec3 slip, vec3 rust) {
	float r = length(p);
	float a = atan(p.y, p.x + 0.00001);
	float petal = 0.5 + 0.5 * cos(8.0 * a);
	float flower = r - 11.6 - 8.8 * petal;
	c = mix(c, slip, pk_ink(flower, aa));
	c = mix(c, rust, pk_ink(abs(r - 5.6) - 1.22, aa));
	c = mix(c, rust, pk_ink(length(vec2((petal - 1.0) * 26.0, (r - 13.9) * 0.40)) - 1.39, aa));
	return mix(c, rust, pk_ink(r - 2.76, aa));
}

void fragment() {
	vec3 flat_n = NORMAL;
	float angle = UV.x * TAU;
	vec2 clay = UV * vec2(298.0, 168.0);
	float aa = max(0.06, 0.53 * length(fwidth(clay)));
	float drag = 0.30 * sin(angle * 4.0 + UV.y * 5.6) + 0.15 * cos(angle * 11.0);
	float y = clay.y + drag;
	float rings = sin(y * 2.3 + sin(0.88 * y)) * (1.0 - smoothstep(0.24, 1.3, aa));
	float dust = clay_fleck(floor(clay * 2.2));
	float pores = smoothstep(0.963, 1.0, dust) * (1.0 - smoothstep(0.17, 0.57, aa));
	vec3 base = COLOR.rgb;
	vec3 slip = motif == 1 ? vec3(0.033, 0.119, 0.157) : vec3(0.89, 0.796, 0.569);
	vec3 ochre = motif == 1 ? vec3(0.58, 0.093, 0.034) : vec3(0.731, 0.395, 0.110);
	vec3 c = base;
	float gilding = 0.0;
	if (COLOR.a > 0.5) {
		vec2 p = vec2((fract(UV.x * 6.0 + 0.5) - 0.5) * 49.66, y - 68.0);
		if (motif == 2) {
			// Overlapping scallops with a dot inside each fan.
			float row = floor((y - 22.0) / 15.0);
			float u = UV.x * 11.0 + row * 0.5;
			vec2 arc = vec2((fract(u) - 0.5) * 27.1, mod(y - 22.0, 15.0) + 6.0);
			float rim = length(arc);
			float wave = min(abs(rim - 15.0) - 0.94, abs(rim - 11.2) - 0.54);
			float mask = abs(y - 67.0) - 44.6;
			c = mix(c, slip, pk_ink(max(mask, wave), aa) * 0.92);
			c = mix(c, ochre, pk_ink(max(mask, length(arc - vec2(0.0, 7.9)) - 1.71), aa));
		} else if (motif == 3) {
			c = rosette(c, p, aa, slip, vec3(0.19, 0.041, 0.015));
			vec2 bud = vec2(fract(UV.x * 12.0 + 0.5) * 24.83 - 12.415, abs(p.y) - 31.0);
			c = mix(c, slip, pk_ink(dot(abs(bud), vec2(0.83, 1.08)) - 5.7, aa));
		} else {
			c = willow(c, p, aa, slip, base);
			vec2 berry = p - vec2(3.21, 33.1);
			float fruit = min(length(berry - vec2(0.0, 1.9)), length(vec2(abs(berry.x) - 3.17, berry.y + 3.23)));
			c = mix(c, ochre, pk_ink(fruit - 2.91, aa));
		}
		float trim = min(abs(y - 16.3), abs(y - 118.0));
		float line = min(abs(trim - 2.3) - 0.71, min(abs(y - 141.0) - 0.65, abs(y - 155.0) - 0.77));
		c = mix(c, slip, pk_ink(line, aa));
		float bead = min(abs(y - 7.0) - 1.62, min(abs(y - 135.0), abs(y - 163.0)) - 1.16);
		gilding = pk_ink(min(bead, trim - 0.78), aa);
		c = mix(c, ochre, gilding);
	} else {
		c *= 0.55 + 0.45 * smoothstep(0.62, 1.0, UV.y);
	}
	ALBEDO = c * (1.0 + 0.013 * rings - 0.42 * pores + 0.021 * sin(31.0 * UV.y + drag));
	ROUGHNESS = 0.247 + 0.022 * rings + 0.18 * pores;
	METALLIC = (motif == 1 ? 0.0 : 0.47) * gilding;
	SPECULAR = 0.51;
	CLEARCOAT = 0.32;
	CLEARCOAT_ROUGHNESS = 0.18;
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
