shader_type spatial;
// Nose leather: tiny bumps and a wet shine.
#include "res://src/gen/sdf_mesher_lib.gdshaderinc"
#include "eye_shape.gdshaderinc"
#include "marks.gdshaderinc"
#include "room.gdshaderinc"
#include "flow.gdshaderinc"
uniform vec3 color : source_color = vec3(0.455, 0.375, 0.385);
uniform vec3 rim : source_color = vec3(0.27, 0.22, 0.235);
uniform float moist = 0.6;
varying vec3 rest;

float bumps(vec3 p) {
	vec3 c = floor(p), f = fract(p);
	float d = 9.0;
	for (int z = -1; z <= 1; z++) for (int y = -1; y <= 1; y++) for (int x = -1; x <= 1; x++) {
		vec3 k = vec3(float(x), float(y), float(z));
		d = min(d, length(k + hash3(c + k) - f));
	}
	return d;
}

void vertex() {
	rest = CUSTOM0.xyz * 1000.0;
	vec3 v = VERTEX, n = NORMAL, t = vec3(0.0, 0.0, 1.0);
	flow(CUSTOM0.xyz, vec4(1.0, 0.0, 0.0, 0.0), v, n, t);
	VERTEX = v;
	NORMAL = n;
}

void fragment() {
	if (lens_eats(FRAGCOORD.xy, lens_line(CAMERA_POSITION_WORLD, lens_a, lens_b), 0.46, 0.22, 0.10)) discard;
	vec3 h = rest - vec3(0.0, 288.0, -234.0);
	float hole = smoothstep(0.55, -0.05, nostril(vec3(abs(h.x), h.yz)));
	float b = bumps(rest * 1.7), near_ = smoothstep(0.35, 0.10, length(fwidth(rest)));
	vec3 px = dFdx(VERTEX), py = dFdy(VERTEX), n = normalize(NORMAL);
	float bx = dFdx(b), by = dFdy(b);
	vec3 g = (cross(py, n) * bx + cross(n, px) * by) / max(abs(dot(px, cross(py, n))), 1e-12);
	NORMAL = normalize(n + g * 0.00009 * near_);
	float edge = smoothstep(4.2, 6.6, length(vec2(h.x, (h.y + 7.8) * 1.35)));
	vec3 c = mix(color, rim, edge * 0.8);
	c *= mix(1.0, 0.62, smoothstep(-11.5, -14.0, h.y));
	c *= mix(0.86, 1.05, smoothstep(0.75, 0.25, b) * near_ + (1.0 - near_) * 0.5);
	ALBEDO = mix(c, vec3(0.012, 0.009, 0.009), hole);
	ROUGHNESS = mix(0.66, 0.44, moist);
	SPECULAR = 0.42;
	AO = 1.0 - 0.8 * hole;
	AO_LIGHT_AFFECT = 0.8;
	IRRADIANCE = room_here(VERTEX, NORMAL, INV_VIEW_MATRIX);
	RADIANCE = room_mirror(VERTEX, NORMAL, ROUGHNESS, INV_VIEW_MATRIX);
}
