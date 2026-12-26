shader_type spatial;
render_mode specular_schlick_ggx;
// Two fingers and a piece of the hand, thirty times as big. VERTEX is the straight finger: -z from the root to the tip, +y the side of the nail. Four bones bend it, COLOR holds their weights.
// UV: metres along the finger, angle around it in turns (0 = below, 0.5 = the nail). Creases, the lines of the fingertip and the nail are worked out here.
#include "res://src/gen/sdf_mesher_lib.gdshaderinc"
#include "res://shaders/under/cave.gdshaderinc"
float sq(float x) { return x * x; }
uniform mat4 bones[4];
uniform vec4 marks = vec4(2.2, 3.4, 4.2, 4.85);          // where the joints and the tip are, metres
uniform float palm = 0.0;                                 // 1: the piece of the hand
uniform vec3 skin_tone : source_color = vec3(0.80, 0.605, 0.50);
uniform vec3 blush : source_color = vec3(0.80, 0.42, 0.34);
uniform float number = 0.0;
varying vec3 rest;
varying vec3 rest_n;

void vertex() {
	rest = VERTEX;
	rest_n = NORMAL;
	vec4 w = COLOR / dot(COLOR, vec4(1.0));          // stored in 8 bits, and 22 m from the middle of the world one 255th is a hand wide
	mat4 m = bones[0] * w.r + bones[1] * w.g + bones[2] * w.b + bones[3] * w.a;
	VERTEX = (m * vec4(VERTEX, 1.0)).xyz;
	NORMAL = normalize(mat3(m) * NORMAL);
	TANGENT = normalize(mat3(m) * vec3(0.0, 0.0, -1.0));
	BINORMAL = cross(NORMAL, TANGENT);
}

// The lines of a fingertip: a whorl on the pad, arches towards the joint. In turns.
float ridge_way(vec2 p) {
	vec2 q = p - vec2(0.02 * sin(number * 5.0), 0.0);
	q += 0.018 * vec2(sin(q.y * 14.0 + number), sin(q.x * 17.0));
	float whorl = length(q * vec2(1.25, 0.85)) + atan(q.y, q.x) * 0.0032;
	float arch = -q.y * 0.9 + 0.16 * exp(-q.x * q.x * 22.0) + 0.35;
	return mix(whorl, arch, smoothstep(-0.10, -0.30, q.y)) / 0.0205;
}

void fragment() {
	float s = -rest.z, below = smoothstep(0.1, -0.55, rest_n.y), above = smoothstep(0.1, 0.6, rest_n.y);
	vec3 mm = rest * 33.0;          // as if it were a hand of the usual size
	float n1 = noise(mm * 0.16 + number * 9.0), n2 = noise(mm * 0.5), n3 = noise(mm * 1.9), n4 = noise(mm * 5.5);
	vec3 c = skin_tone * (1.0 + 0.06 * n1 + 0.06 * n2 + 0.04 * n3);
	float tip = smoothstep(marks.w - 0.95, marks.w - 0.15, s) * (1.0 - palm);
	c = mix(c, blush, clamp(0.17 + 0.12 * n1 + 0.20 * tip + 0.10 * below, 0.0, 0.6));
	float rough = 0.55 + 0.06 * n2, shine = 0.40, shade = 1.0;
	vec2 bump = vec2(noise(mm * 2.4), noise(mm * 2.4 + 17.0)) * 0.05 + vec2(noise(mm * 6.5), noise(mm * 6.5 + 9.0)) * 0.045;          // x along the finger, y around it
	// fine net of lines, as on every back of a hand
	float net = abs(noise(mm * vec3(1.1, 1.1, 2.3) + 3.0)) + abs(noise(mm * vec3(2.4, 2.4, 1.0) + 13.0));
	c *= 1.0 - 0.13 * smoothstep(0.22, 0.0, net) * (0.4 + 0.6 * above);
	float round_ = rest.x;
	for (int i = 0; i < 3; i++) {
		if (palm > 0.5 && i > 0) break;
		float d = s - marks[i];
		// above: a field of wrinkles over the joint. below: two deep folds
		float w = above * exp(-d * d / 0.030) * (0.5 + 0.5 * sin(d * 66.0 + 3.0 * sin(round_ * 7.0) + 2.0 * n2));
		float knuckle = above * exp(-d * d / 0.05);
		c = mix(c, blush, 0.20 * knuckle);
		c *= 1.0 - 0.27 * w * w;
		bump.x += 0.55 * above * exp(-d * d / 0.030) * cos(d * 66.0 + 3.0 * sin(round_ * 7.0) + 2.0 * n2);
		if (i > 0) {
			float f = d + 0.02 * sin(round_ * 9.0 + float(i)), g = exp(-f * f / 0.00032) + 0.7 * exp(-(f - 0.075) * (f - 0.075) / 0.00022);
			c = mix(c, c * vec3(0.55, 0.40, 0.36), clamp(g, 0.0, 1.0) * below * 0.75);
			bump.x += below * (f > 0.0 ? 1.0 : -1.0) * exp(-f * f / 0.0011) * 0.9;
			shade *= 1.0 - 0.45 * clamp(g, 0.0, 1.0) * below;
		}
	}
	// the lines of the fingertip
	vec2 pad = vec2(rest.x, s - (marks.w - 0.36));
	float way = ridge_way(pad), wide_ = fwidth(way), seen = smoothstep(0.55, 0.15, wide_) * below * smoothstep(marks.z + 0.02, marks.z + 0.14, s) * (1.0 - palm);
	float line = sin(way * 6.2831853);
	c *= 1.0 - 0.17 * seen * smoothstep(0.1, -0.8, line);
	float slope = cos(way * 6.2831853) * seen * 0.42;
	vec2 across = normalize(vec2(dFdx(way), dFdy(way)) + 1e-6);
	// the nail
	float px = 0.0;
	if (palm < 0.5) {
		vec2 q = vec2(rest.x / 0.185, (s - (marks.w - 0.34)) / 0.300);
		float e = q.y < 0.0 ? 2.2 : 3.2, d = pow(pow(abs(q.x), e) + pow(abs(q.y), e), 1.0 / e), on_ = 0.0;          // round at its root, square at its end
		px = fwidth(d) + 0.006;
		on_ = smoothstep(1.0 + px, 1.0 - px, d) * step(0.0, rest_n.y);
		float fold = exp(-sq((d - 1.05) / 0.055)) * step(0.0, rest_n.y);
		c *= 1.0 - 0.26 * fold;
		c = mix(c, blush, 0.35 * exp(-sq((d - 1.17) / 0.10)) * step(0.0, rest_n.y));
		vec3 tone = mix(vec3(0.60, 0.265, 0.205), vec3(0.72, 0.47, 0.38), smoothstep(-0.50, -0.68, q.y - 0.30 * q.x * q.x));          // the pale moon at the root
		float free_ = smoothstep(0.74, 0.78, q.y + 0.14 * q.x * q.x);
		tone = mix(tone, vec3(0.70, 0.63, 0.52), free_);
		tone = mix(tone, vec3(0.16, 0.13, 0.10), exp(-sq((q.y + 0.14 * q.x * q.x - 0.775) / 0.030)) * (0.5 + 0.3 * n2));          // somebody has been gardening
		tone *= 1.0 + 0.05 * sin(rest.x * 95.0 + n2 * 2.0) + 0.03 * n3;
		c = mix(c, tone, on_);
		rough = mix(rough, 0.27, on_);
		shine = mix(shine, 0.52, on_);
		bump = mix(bump, vec2(0.0, 0.05 * cos(rest.x * 95.0 + n2 * 2.0)), on_);
		shade *= 1.0 - 0.35 * fold;
	}
	vec3 n = normalize(NORMAL + TANGENT * bump.x + BINORMAL * bump.y);
	vec3 r1 = cross(dFdy(VERTEX), NORMAL), r2 = cross(NORMAL, dFdx(VERTEX));
	n = normalize(n - normalize(r1 * across.x + r2 * across.y + 1e-6) * slope);
	NORMAL = n;
	vec3 wp = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz, wn = normalize(mat3(INV_VIEW_MATRIX) * n), look = normalize(wp - CAMERA_POSITION_WORLD);
	ALBEDO = c;
	ROUGHNESS = clamp(rough + 0.10 * seen, 0.05, 1.0);
	SPECULAR = shine;
	AO = shade;
	AO_LIGHT_AFFECT = 0.4;
	vec3 l = cave_light(wp, wn);
	IRRADIANCE = vec4(mix(l, l * vec3(1.14, 0.96, 0.88), 0.6) * shade, 1.0);
	RADIANCE = vec4(cave_mirror(wp, reflect(look, wn), rough) * shade, 1.0);
}

#include "eye_light.gdshaderinc"
