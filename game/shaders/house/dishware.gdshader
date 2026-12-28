shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
#include "res://shaders/house/gi.gdshaderinc"

uniform sampler2D tex_col : source_color, filter_linear_mipmap_anisotropic, repeat_enable, hint_default_white;
uniform sampler2D tex_relief : filter_linear_mipmap_anisotropic, repeat_enable;
uniform float radius = 0.08;
uniform float circumference = 0.5;
uniform int motif = 0;
varying vec3 local;

void vertex() {
	local = VERTEX / radius;
	COLOR.rgb = pow((COLOR.rgb + 0.055) / 1.055, vec3(2.4));
}

float dab(float d, float aa) {
	return 1.0 - smoothstep(-aa, aa, d);
}

float leaf(vec2 p, vec2 tilt, vec2 size) {
	vec2 q = vec2(dot(p, tilt), dot(p, vec2(-tilt.y, tilt.x)));
	return (length(q / size) - 1.0) * min(size.x, size.y);
}

// Small repeat units are measured in hundredths of the dish radius.
// The two sides share the same painting and meet at a dipped lip.
vec3 slip(vec3 c, float u, float h, float aa, vec2 xz) {
	vec3 green = vec3(0.034, 0.142, 0.128);
	vec3 amber = vec3(0.57, 0.242, 0.065);
	vec3 cream = vec3(1.00, 0.884, 0.637);
	vec3 red = vec3(0.465, 0.074, 0.047);
	vec3 ink = green;
	float count = 18.0;
	if (motif == 1) count = 16.0;
	if (motif == 2) { ink = vec3(0.243, 0.077, 0.035); count = 15.0; }
	if (motif == 3) { ink = vec3(0.164, 0.224, 0.382); count = 22.0; }
	if (motif == 4) { ink = vec3(0.061, 0.148, 0.103); count = 20.0; }
	if (motif == 5) { ink = vec3(0.04, 0.108, 0.177); count = 16.0; }
	float wavering = 0.12 * sin(u * TAU * 5.0) + 0.072 * sin(u * TAU * 23.0);
	float y = h + wavering;
	float line = motif == 0 ? 49.1 : 44.7;
	float rim = motif == 0 ? 54.75 : 58.55;
	c = mix(c, ink, dab(abs(y - line) - (motif == 0 ? 1.32 : 0.52), aa));
	c = mix(c, amber, dab(abs(y - rim) - 0.56, aa));
	c = mix(c, motif == 3 ? amber : ink, 0.83 * dab(60.85 - y, aa));
	float cell = u * count;
	vec2 q = vec2((fract(cell + 0.5) - 0.5) * TAU * 91.0 / count, y - 51.55);
	vec2 pair = vec2(abs(q.x), q.y);
	float left = fract(cell * 0.5 + 0.25);
	if (motif == 0) {
		// Keep the two breakfast stripes, with ochre moons below them.
		q.y += 7.94;
		float moon = max(length(q) - 3.08, 2.66 - length(q - vec2(1.53, 0.73)));
		c = mix(c, amber, dab(moon, aa));
		c = mix(c, ink, dab(length(abs(q) - vec2(8.1, 0.0)) - 0.76, aa));
	} else if (motif == 1) {
		// Small red and orange fruit painted two to a stem.
		float fruit = length(pair - vec2(3.13, -1.52)) - 2.83;
		float twig = abs(pair.x - (1.98 - q.y * 0.54)) - 0.26;
		c = mix(c, ink, dab(max(twig, abs(q.y - 0.91) - 2.96), aa));
		c = mix(c, q.x < 0.0 ? red : amber, dab(fruit, aa));
		float sprig = leaf(pair - vec2(6.1, 2.75), vec2(0.989, -0.145), vec2(4.64, 1.29));
		c = mix(c, green, dab(sprig, aa));
		c = mix(c, green, dab(length(pair - vec2(13.54, -0.16)) - 0.88, aa));
	} else if (motif == 2) {
		// A little acorn and a pair of angled leaves.
		float nut = length(vec2(q.x, (q.y + 0.44) * 0.78)) - 3.54;
		c = mix(c, amber, dab(nut, aa));
		float cap = length(vec2(q.x, (q.y - 1.65) * 2.03)) - 4.14;
		c = mix(c, ink, dab(min(cap, max(abs(q.y - 4.02) - 1.1, abs(q.x) - 0.42)), aa));
		float bough = leaf(pair - vec2(9.58, 0.59), vec2(0.817, 0.577), vec2(5.46, 1.53));
		c = mix(c, green, dab(bough, aa));
		c = mix(c, cream, dab(length(pair - vec2(14.35, -2.22)) - 0.94, aa));
	} else if (motif == 3) {
		// Paired forget-me-nots and gold centres, echoing the garnet.
		vec2 s = abs(q);
		float petal = min(length(s - vec2(0, 3.24)), length(s - vec2(2.86, 1.62))) - 1.49;
		c = mix(c, left < 0.5 ? ink : red, dab(petal, aa));
		c = mix(c, amber, dab(length(q) - 1.44, aa));
		c = mix(c, green, dab(leaf(pair - vec2(8.22, 0.0), vec2(0.84, 0.54), vec2(3.44, 0.91)), aa));
		// A fine slip ring at the foot of the well, clear of the jewellery.
		c = mix(c, amber, dab(abs(length(xz) - 40.22) - 0.47, aa));
	} else if (motif == 4) {
		float lattice = abs(abs(q.x) * 0.54 + abs(q.y) - 4.64) - 0.48;
		c = mix(c, ink, dab(lattice, aa));
		c = mix(c, amber, dab(length(q) - 1.19, aa));
		c = mix(c, cream, dab(length(pair - vec2(11.3, 0.0)) - 1.04, aa));
		// A patch of exposed buff stoneware on the room-facing side.
		float chip = length(vec2((u - 0.776) * 605.0 + 0.29 * (y - 62.3), (y - 62.3) * 1.21));
		chip += 0.51 * sin(y * 1.47) + 0.72 * sin(u * 1329.0) + 0.33 * sin(u * 2879.0 + y * 4.7);
		c = mix(c, vec3(0.307, 0.160, 0.097), dab(chip - 4.4, aa));
		c = mix(c, vec3(0.605, 0.413, 0.246), dab(chip - 3.77, aa));
	} else {
		// White winter stars in the blue glaze.
		vec2 s = abs(q);
		float star = min(max(s.x, s.y - 5.04), abs(s.x * 0.5 - s.y * 0.866));
		c = mix(c, cream, dab(max(star - 0.54, length(s) - 5.22), aa));
		c = mix(c, ink, dab(length(pair - vec2(11.0, 0.0)) - 1.11, aa));
		c = mix(c, cream, dab(abs(length(xz) - 37.0) - 0.78, aa));
	}
	return c;
}

// A longitudinal skin, a pale ground scar on the hazelnut, and toasted
// edges on cashews. The three shapes share a material and a shadow mesh.
vec3 kernel(vec3 c, float kind, vec2 uv, float px, out vec2 bump) {
	float along = uv.y;
	float phase = uv.x * TAU;
	float grain = phase * 17.0 + 0.32 * sin(phase * 5.0 + 11.0 * along);
	float streak = sin(grain) + 0.51 * sin(1.94117647 * grain + along * 9.0);
	float fade = 1.0 - smoothstep(0.012, 0.064, px);
	bump = vec2(0.0);
	if (kind < 0.35) {
		float thread = 0.5 + 0.5 * cos(10.0 * phase + along * 4.4);
		c *= 0.91 + 0.085 * streak * fade + 0.12 * thread;
		c *= 0.75 + 0.25 * smoothstep(0.0, 0.18, min(along, 1.0 - along));
		bump.x = 0.055 * streak * fade;
	} else if (kind < 0.65) {
		float scar = 1.0 - smoothstep(0.133, 0.163, along + 0.012 * sin(phase * 6.0));
		float bark = max(0.0, 0.69 * streak + sin(phase * 7.0 + along * 3.2));
		c *= 0.86 + 0.24 * bark * fade;
		c = mix(c, vec3(0.634, 0.341, 0.131) * (1.0 + 0.08 * streak), scar);
		bump.x = 0.024 * streak * fade;
	} else {
		c *= mix(vec3(0.72, 0.54, 0.392), vec3(1.0), smoothstep(0.02, 0.25, min(along, 1.0 - along)));
		c *= 0.98 + 0.029 * streak * fade;
		bump.x = 0.012 * streak * fade;
	}
	return c;
}

void fragment() {
	vec3 flat_n = NORMAL;
	vec2 relief;
	if (motif == 6) {
		// Short-range shade where each kernel actually meets the turned
		// well. Only the removable fill receives it.
		float d = length(local.xz);
		float floor_y = mix(0.009, 0.011, min(d / 0.42, 1.0));
		floor_y += max(0.0, d - 0.42) * (radius * 0.42 - 0.011) / 0.44;
		float gap = radius * local.y - floor_y;
		float contact = smoothstep(0.0, 0.006, gap);
		ALBEDO = kernel(COLOR.rgb, COLOR.a, UV, length(fwidth(UV)), relief) * (0.62 + 0.38 * contact);
		AO = 0.55 + 0.45 * contact;
		AO_LIGHT_AFFECT = 0.65;
		ROUGHNESS = COLOR.a < 0.65 ? 0.53 : 0.67;
		SPECULAR = 0.31;
	} else {
		vec2 uv = UV / 0.4;
		vec4 glaze = texture(tex_relief, uv);
		float u = UV.x / circumference;
		float aa = max(0.075, length(fwidth(local)) * 49.0);
		vec3 paint = slip(COLOR.rgb, u, local.y * 100.0, aa, local.xz * 100.0);
		float foot = smoothstep(0.012, 0.053, local.y);
		ALBEDO = texture(tex_col, uv).rgb * mix(vec3(0.64, 0.459, 0.284), paint, foot);
		ROUGHNESS = mix(0.68, clamp(glaze.z, 0.11, 0.32), foot);
		relief = (2.0 * glaze.xy - 1.0) / 6.0;
		SPECULAR = 0.47;
	}
	NORMAL = normalize(flat_n + TANGENT * relief.x + BINORMAL * relief.y);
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
