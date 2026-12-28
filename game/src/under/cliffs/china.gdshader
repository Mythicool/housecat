shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

#include "res://shaders/house/gi.gdshaderinc"
#include "res://shaders/house/package_ink.gdshaderinc"

// Two matching transfers below the original slip bands. Millimetres
// before the cup grows, so the print stays on the glaze during a fall.
uniform sampler2D tex_col : source_color, filter_linear_mipmap_anisotropic, repeat_enable, hint_default_white;
uniform sampler2D tex_relief : filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec2 tile = vec2(1.0);
uniform float gain = 0.0;
varying vec3 cup;

const vec3 cream = vec3(0.91, 0.79, 0.54);
const vec3 blue = vec3(0.020, 0.066, 0.110);
const vec3 gold = vec3(0.81, 0.434, 0.107);
const vec3 green = vec3(0.023, 0.167, 0.128);

void vertex() {
	cup = VERTEX * 1000.0;
	COLOR.rgb = mix(COLOR.rgb / 12.92, pow((COLOR.rgb + 0.055) / 1.055, vec3(2.4)), step(vec3(0.04045), COLOR.rgb));
}

float glint(vec2 p, float s) {
	p = abs(p);
	return min(p.x, p.y) + 0.33 * max(p.x, p.y) - s;
}

// Pointed ears, smiling eyes, a small ochre nose and six whiskers.
vec3 kitten(vec2 p, float aa) {
	vec2 q = vec2(abs(p.x), p.y);
	float face = length((q - vec2(0.0, 1.5)) * vec2(0.90, 1.07)) - 10.5;
	float ear = max(max(q.x - 9.7 - 0.10 * q.y, -q.y - q.x - 4.3), q.y * 0.91 - q.x + 7.5);
	vec3 col = mix(cream, blue, pk_ink(min(face, max(ear, q.y + 1.0)), aa));
	float eye = abs(length(q - vec2(5.0, 1.75)) - 2.6) - 0.58;
	col = mix(col, cream, pk_ink(max(eye, q.y - 1.2), aa));
	float nose = max(q.x + (q.y - 2.0) * 0.88 - 2.1, abs(q.y - 3.0) - 1.17);
	col = mix(col, gold, pk_ink(nose, aa));
	float line = pk_line(q, vec2(5.0, 3.0), vec2(14.5, 1.3));
	line = min(line, pk_line(q, vec2(5.4, 4.5), vec2(14.4, 4.7)));
	line = min(line, pk_line(q, vec2(5.0, 5.8), vec2(12.9, 8.0)));
	return mix(col, gold, pk_ink(line - 0.39, aa));
}

vec3 transfer(vec2 p, vec3 body, float aa) {
	bool pale = body.r > 0.7;
	float r = length(p);
	vec3 border = pale ? green : cream;
	vec3 dye;
	if (pale) {
		// A russet fish in the green cup's roundel.
		float fish = max(length(p - vec2(1.5, -8.0)), length(p - vec2(1.5, 8.0))) - 13.3;
		fish = min(fish, max(abs(p.y) + 0.92 * (p.x + 7.0), -p.x - 13.1));
		dye = mix(green, gold, pk_ink(fish, aa));
		float eye = length(p - vec2(7.0, -0.75)) - 1.06;
		float gill = abs(length(p - vec2(9.6, 0.0)) - 6.0) - 0.48;
		dye = mix(dye, green, pk_ink(min(eye, gill), aa));
		float bubbles = min(abs(length(p - vec2(10.0, -7.2)) - 1.45), abs(length(p - vec2(6.2, -10.8)) - 1.1));
		dye = mix(dye, cream, pk_ink(bubbles - 0.42, aa));
	} else if (body.r > body.b) {
		dye = kitten(p, aa);
	} else {
		float moon = max(length(p) - 12.5, 10.9 - length(p - vec2(4.6, -2.7)));
		dye = mix(blue, cream, pk_ink(moon, aa));
		float stars = min(glint(p - vec2(6.8, -4.4), 1.74), glint(p - vec2(1.3, 2.6), 0.90));
		dye = mix(dye, gold, pk_ink(stars, aa));
	}
	vec3 c = mix(body, dye, pk_ink(r - 16.6, aa));
	c = mix(c, border, pk_ink(abs(r - 18.5) - 0.61, aa));
	float a = atan(p.y, p.x + 0.0001);
	float bead = length(vec2(r - 21.0, (fract(a * 32.0 / TAU + 0.5) - 0.5) * 4.12)) - 0.87;
	float spark = glint(vec2(abs(p.x) - 28.0, p.y), 1.58);
	return mix(c, gold, pk_ink(min(bead, spark), aa));
}

void fragment() {
	vec3 n = NORMAL;
	vec3 c = COLOR.rgb;
	float ro = 0.30;
	float aa = max(0.075, 0.55 * length(fwidth(cup)));
	if (abs(cup.y - 36.5) < 25.0 && abs(cup.z) > 25.0 && length(cup.xz) > 38.5 && aa < 4.0) {
		vec2 p = vec2(-atan(cup.x, abs(cup.z)) * 40.4, 36.5 - cup.y);
		c = mix(c, transfer(p, c, aa), 1.0 - smoothstep(1.3, 4.0, aa));
	}
	if (gain > 0.0) {
		vec2 uv = UV / tile;
		vec4 surface = texture(tex_relief, uv);
		vec2 s = (surface.xy * 2.0 - 1.0) / gain;
		n = normalize(n + TANGENT * s.x + BINORMAL * s.y);
		c *= texture(tex_col, uv).rgb;
		ro = clamp(surface.z, 0.13, 0.65);
		AO = surface.w;
	}
	ALBEDO = c;
	ROUGHNESS = ro;
	SPECULAR = 0.5;
	if (gi_on > 0.5) {
		vec3 w = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
		vec3 wn = normalize(mat3(INV_VIEW_MATRIX) * n);
		vec4 irr, rad;
		gi_all(w, wn, normalize(mat3(INV_VIEW_MATRIX) * NORMAL), normalize(mat3(INV_VIEW_MATRIX) * VERTEX), ro, irr, rad);
		IRRADIANCE = irr;
		RADIANCE = rad;
	}
	NORMAL = n;
}
