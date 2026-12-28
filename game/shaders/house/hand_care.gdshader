shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
#include "res://shaders/house/gi.gdshaderinc"
#include "res://shaders/house/package_ink.gdshaderinc"

// Linden bath goods. The tube faces the bed (+Z), the stick faces the
// dressing stool (-Z). Coordinates follow the prop when it falls or rolls.
uniform bool balm = false;
uniform vec3 to_mm = vec3(1000.0);
varying vec3 mm;

const vec3 GILT = vec3(0.892, 0.476, 0.143);
const vec3 PARCHMENT = vec3(0.923, 0.812, 0.611);
const vec3 PINE = vec3(0.012, 0.082, 0.070);
const vec3 MULBERRY = vec3(0.126, 0.026, 0.084);

void vertex() {
	mm = VERTEX * to_mm;
}

// Five lobes curled around a gold centre. The same stamp fits the
// flower on the sleeve, the tube and the end of the winding wheel.
vec3 flower(vec3 c, vec2 p, vec3 petal, float aa) {
	float r = length(p);
	float a = mod(atan(p.x + 0.0001, -p.y) + 0.628319, 1.256637) - 0.628319;
	vec2 q = vec2(sin(a), cos(a)) * r;
	float lobe = (length((q - vec2(0.0, 0.547)) * vec2(1.52, 1.0)) - 0.451) * 0.76;
	c = mix(c, petal, pk_ink(lobe, aa));
	float vein = pk_line(q, vec2(0.0, 0.13), vec2(0.0, 0.73)) - 0.027;
	c = mix(c, GILT, pk_ink(min(r - 0.28, vein), aa));
	return mix(c, MULBERRY, pk_ink(r - 0.124, aa));
}

vec3 medallion(vec3 c, vec2 p, vec3 ink, float aa) {
	float d = length(p);
	c = mix(c, ink, pk_ink(d - 0.95, aa));
	c = mix(c, GILT, pk_ink(min(abs(d - 0.995) - 0.023, abs(d - 0.864) - 0.012), aa));
	if (d < 0.9) {
		vec2 q = vec2(abs(p.x), p.y);
		float stem = pk_line(p, vec2(0.0, -0.16), vec2(0.0, 0.70)) - 0.022;
		float leaf = length((q - vec2(0.266, 0.375)) * vec2(0.93, 1.0) + vec2(0.0, 0.63 * (q.x - 0.266)));
		float blade = (length(vec2(q.x - 0.266, 2.37 * (q.y + 0.63 * q.x - 0.543))) - 0.31) * 0.51;
		c = mix(c, balm ? vec3(0.657, 0.472, 0.234) : vec3(0.331, 0.566, 0.319), pk_ink(min(blade, stem), aa));
		c = mix(c, GILT, pk_ink(max(leaf - 0.29, abs(q.y + 0.63 * q.x - 0.545) - 0.011), aa));
		vec3 petal = balm ? vec3(1.0, 0.504, 0.492) : PARCHMENT;
		c = flower(c, (p + vec2(0.0, 0.224)) / 0.526, petal, aa / 0.526);
	}
	return c;
}

// Front and reverse of a continuous wrap. Lettering is printed directly
// onto the cream tube. The balm has a short paper sleeve and a back lap.
vec3 label(vec2 p, bool front, float aa, out float foil) {
	vec3 ink = balm ? MULBERRY : PINE;
	vec3 ground = balm ? vec3(0.91, 0.706, 0.613) : PARCHMENT;
	// Work on a common drawing board. The stick uses a smaller version
	// with more open margins on its tight radius.
	if (balm) {
		p *= 2.22;
		aa *= 2.22;
	}
	float bottom = balm ? 19.4 : 21.0;
	vec3 c = mix(ground, ink, pk_ink(bottom - p.y, aa));
	float line = min(abs(p.y - bottom - 1.12) - 0.32, abs(p.y + 33.2) - 0.35);
	line = min(line, abs(p.y - 34.0) - 0.46);
	vec2 ruled = vec2(abs(p.x), p.y);
	if (!balm) ruled.x *= 1.0 + 0.0038 * p.y;
	// End the cartouche just above the coloured band on both sizes.
	float edge = abs(pk_rect(ruled - vec2(0.0, (bottom - 33.55) * 0.5),
			vec2(13.49, (bottom + 30.69) * 0.5), 5.57)) - 0.154;
	line = min(line, edge);
	foil = pk_ink(line, aa);
	c = mix(c, GILT, foil);
	float title = pk_type(p + vec2(0.0, 25.67), 0.763, aa, 6, // LINDEN
			ivec4(12, 9, 14, 4), ivec4(5, 14, 0, 0), ivec4(0));
	c = mix(c, ink, title);
	if (front) {
		c = medallion(c, (p + vec2(0.0, 8.20)) / 10.02, ink, aa / 10.02);
		float kind;
		if (balm) {
			kind = pk_type(p - vec2(0.0, 8.1), 0.523, aa, 8, // LIP BALM
					ivec4(12, 9, 16, 0), ivec4(2, 1, 12, 13), ivec4(0));
		} else {
			kind = pk_type(p - vec2(0.0, 8.1), 0.455, aa, 10, // HAND CREAM
					ivec4(8, 1, 14, 4), ivec4(0, 3, 18, 5), ivec4(1, 13, 0, 0));
		}
		c = mix(c, ink, kind);
		float sprout = pk_rect(vec2(abs(p.x) - 5.47, p.y - 14.84), vec2(3.37, 0.21), 0.21);
		float lozenge = abs(p.x) + abs(p.y - 14.84) - 1.18;
		c = mix(c, GILT, pk_ink(min(sprout, lozenge), aa));
	} else {
		// Groups of fine type and a short stock code for the mirror view.
		c = mix(c, ink, pk_type(p + vec2(0.0, 16.4), 0.371, aa, 11, // WINTER CARE
				ivec4(23, 9, 14, 20), ivec4(5, 18, 0, 3), ivec4(1, 18, 5, 0)));
		float row = floor((p.y + 12.5) * 0.54);
		float baseline = abs(mod(p.y + 12.5, 1.852) - 0.93) - 0.28;
		float line_end = 9.85 - 1.65 * fract(row * 0.783) - 3.43 * step(2.5, mod(row + 1.0, 4.0));
		float type_line = max(max(-p.x - 9.65, p.x - line_end), max(baseline, abs(p.y + 6.04) - 6.45));
		float gap = abs(mod(p.x + 1.91 * row, 4.3 + 0.57 * row) - 1.0);
		float density = (0.68 + 0.14 * cos(7.92 * p.x - row * 1.37)) * smoothstep(0.24, 0.53, gap);
		c = mix(c, ink, density * pk_ink(type_line, aa));
		c = mix(c, ink, pk_barcode(p - vec2(0.0, 7.13), vec2(8.84, 3.44), aa));
		c = mix(c, ink, pk_type(p - vec2(0.0, 14.2), 0.364, aa, 6,
				ivec4(27, 33, 28, 27), ivec4(31, balm ? 32 : 33, 0, 0), ivec4(0)));
	}
	float amount;
	if (balm) {
		amount = pk_type(p - vec2(0.0, 27.27), 0.631, aa, 5, // 4.5 G
				ivec4(31, 37, 32, 0), ivec4(7, 0, 0, 0), ivec4(0));
	} else {
		amount = pk_type(p - vec2(0.0, 27.27), 0.586, aa, 5, // 30 ML
				ivec4(30, 27, 0, 13), ivec4(12, 0, 0, 0), ivec4(0));
	}
	return mix(c, PARCHMENT, amount);
}

void fragment() {
	vec3 c;
	float foil = 0.0;
	float rough = balm ? 0.53 : 0.425;
	float relief = 0.0;
	vec3 normal0 = NORMAL;
	vec2 p = vec2(mm.x, 61.0 - mm.y);
	bool front = mm.z > 0.0;
	if (balm) {
		front = !front;
		p = vec2(7.51 * atan(-mm.x, max(0.0001, abs(mm.z))), 40.16 - mm.y);
	}
	float aa = max(0.012, 0.49 * length(fwidth(p)));
	float wheel_aa = max(0.012, 0.52 * length(fwidth(mm.xz)));
	if (!front) p.x *= -1.0;
	if (mm.y < (balm ? 20.0 : 14.0)) {
		c = GILT;
		foil = 1.0;
	} else if (balm && mm.y > 60.0) {
		// A lacquered button in the recessed end of the twist wheel.
		float w = wheel_aa;
		c = flower(MULBERRY, mm.xz / 3.59, PARCHMENT, w / 3.59);
		foil = pk_ink(abs(length(mm.xz) - 4.52) - 0.21, w);
		c = mix(c, GILT, foil);
	} else if (!balm && mm.y > 103.1) {
		float flutes = cos(mm.x * 7.67);
		float press = pk_ink(abs(mm.y - 106.65) - 2.44, aa);
		press *= 1.0 - smoothstep(0.13, 0.51, aa);
		relief = 0.38 * flutes * press;
		c = PARCHMENT * (0.96 + press * (0.115 * flutes - 0.074));
		c *= 1.0 - 0.18 * pk_ink(abs(mm.y - 104.09) - 0.21, aa);
	} else if (!balm && mm.y < 25.65) {
		c = mix(PARCHMENT, PINE, pk_ink(abs(mm.y - 19.36) - 0.45, aa));
	} else {
		c = label(p, front, aa, foil);
		if (balm) {
			float seam = pk_ink(abs(p.x + 10.7) - 0.12, aa);
			c *= 1.0 - 0.14 * seam;
			relief += 0.19 * seam;
		}
	}
	float fibre = fract(52.982 * fract(dot(floor(p * 7.0), vec2(0.067, 0.00584)))) - 0.5;
	c *= 1.0 + 0.059 * fibre * (1.0 - smoothstep(0.05, 0.2, aa));
	vec2 slope = vec2(dFdx(relief), dFdy(relief));
	NORMAL = normalize(normal0 - vec3(slope.x, -slope.y, 0.0));
	ALBEDO = c;
	METALLIC = 0.54 * foil;
	ROUGHNESS = mix(rough, 0.32, foil);
	SPECULAR = 0.36;
	if (gi_on > 0.5) {
		vec3 wp = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
		vec3 wn = normalize((INV_VIEW_MATRIX * vec4(normal0, 0.0)).xyz);
		vec3 wv = normalize((INV_VIEW_MATRIX * vec4(VERTEX, 0.0)).xyz);
		vec4 irr, rad;
		gi_all(wp, wn, normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz), wv, ROUGHNESS, irr, rad);
		IRRADIANCE = irr;
		RADIANCE = rad;
	}
}
