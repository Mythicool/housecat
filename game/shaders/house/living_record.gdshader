shader_type spatial;
// The disc turns in player space. Its grooves stay fixed to the pressing,
// even when a paw sends it backwards. All radii below are in metres.
render_mode diffuse_burley, specular_schlick_ggx;
#include "res://shaders/house/gi.gdshaderinc"

varying vec2 disc;
varying vec3 radial;
varying float face;

void vertex() {
	disc = VERTEX.xz;
	radial = (MODELVIEW_MATRIX * vec4(VERTEX.x, 0.0, VERTEX.z, 0.0)).xyz;
	face = max(NORMAL.y, 0.0);
}

// Taper subpixel detail away before the rings can beat against the pixel grid.
float turn(float r, float px, float pitch) {
	return sin(TAU * r / pitch) * (1.0 - smoothstep(0.20, 0.53, px / pitch));
}

void fragment() {
	float r = length(disc);
	float px = max(fwidth(r), 0.000001);
	float edge = min(px, 0.0025);
	float run = min(abs(r - 0.079), min(abs(r - 0.104), abs(r - 0.131)));
	float band = smoothstep(0.00032 - edge, 0.00073 + edge, run);
	band *= smoothstep(0.060 - edge, 0.062 + edge, r);
	band *= 1.0 - smoothstep(0.146 - edge, 0.147 + edge, r);
	band *= face;
	// The space between cuts is smooth. Broad changes in packing survive
	// across the room, while the fine bands are visible over the spindle.
	float wave = turn(r, px, 0.00121) * 0.62 + turn(r, px, 0.00044) * 0.38;
	float density = turn(r, px, 0.0046) * turn(r, px, 0.0072);
	float lands = turn(r, px, 0.0028);
	vec3 outward = radial / max(r, 0.000001);
	vec3 face_n = NORMAL;
	vec3 n = normalize(face_n + outward * (0.032 * wave * band + 0.006 * lands * face));
	float ro = mix(0.19, 0.345 + 0.045 * density + 0.07 * wave, band);
	vec2 axes = vec2(dot(TANGENT, outward), dot(BINORMAL, outward));
	ANISOTROPY_FLOW = axes / max(length(axes), 0.00001);
	ANISOTROPY = 0.73 * band;
	ALBEDO = vec3(0.0024, 0.0029, 0.0038) * (0.72 + band * (0.86 + 0.28 * density + 0.4 * wave));
	ROUGHNESS = ro;
	SPECULAR = 0.54;
	NORMAL = n;
	if (gi_on > 0.5) {
		vec3 wp = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
		vec3 wn = normalize((INV_VIEW_MATRIX * vec4(n, 0.0)).xyz);
		vec3 wv = normalize((INV_VIEW_MATRIX * vec4(VERTEX, 0.0)).xyz);
		vec4 irr, rad;
		gi_all(wp, wn, normalize((INV_VIEW_MATRIX * vec4(face_n, 0.0)).xyz), wv, ro, irr, rad);
		IRRADIANCE = irr;
		RADIANCE = rad;
	}
}
