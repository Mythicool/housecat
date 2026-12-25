shader_type spatial;
// A floor of single oak planks. The texture holds eight different boards side by side. Every plank of the floor cuts its own piece out of one of them,
// with its own shade, shine and a tiny tilt, so the pattern never repeats and the light breaks from plank to plank as on a real floor. UV is in metres, planks run along u.
render_mode diffuse_burley, specular_schlick_ggx;
#include "res://shaders/house/gi.gdshaderinc"

uniform sampler2D tex_col : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D tex_relief : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D wear_col : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D wear_relief : filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec4 tint : source_color = vec4(1.0);
uniform vec2 tile = vec2(1.6, 1.2);
uniform float gain = 6.0;
uniform vec2 plank = vec2(1.9, 0.14);     // length and width in metres
uniform float gap = 0.0009;               // open joint between planks
uniform float edge = 0.0026;              // how wide the rounded edge is
uniform float shine = 1.0;                // 1 fresh varnish, more = duller

vec3 hash3(vec2 p) {
	uvec3 v = uvec3(ivec3(ivec2(p), 7) + 65536);
	v = v * 1664525u + 1013904223u;
	v.x += v.y * v.z; v.y += v.z * v.x; v.z += v.x * v.y;
	v ^= v >> 16u;
	v.x += v.y * v.z; v.y += v.z * v.x; v.z += v.x * v.y;
	return vec3(v) / 4294967295.0;
}

// Fraction of the pixel on either side of a joint. Integrating the line
// keeps its width steady even when the cat looks almost along the floor.
float joint_coverage(float dist, float width, float footprint) {
	float overlap = 0.5 * (width + footprint) - dist;
	return clamp(overlap / footprint, 0.0, min(width / footprint, 1.0));
}

void fragment() {
	vec2 p = UV;
	vec2 dx = dFdx(UV), dy = dFdy(UV);
	float row = floor(p.y / plank.y);
	float across = p.y - (row + 0.5) * plank.y;
	// planks of one row start at a random place and have different lengths
	float x = p.x / plank.x + hash3(vec2(row, 3.0)).x * 7.0;
	float n = floor(x);
	float cut0 = n + (hash3(vec2(row, n)).x - 0.5) * 0.5;
	float cut1 = n + 1.0 + (hash3(vec2(row, n + 1.0)).x - 0.5) * 0.5;
	if (x < cut0) { cut1 = cut0; n -= 1.0; cut0 = n + (hash3(vec2(row, n)).x - 0.5) * 0.5; }
	else if (x > cut1) { cut0 = cut1; n += 1.0; cut1 = n + 1.0 + (hash3(vec2(row, n + 1.0)).x - 0.5) * 0.5; }
	vec3 h = hash3(vec2(row * 3.0 + 1.0, n + 50.0)), g = hash3(vec2(row * 3.0 + 2.0, n + 90.0));

	// the piece of wood
	vec2 flip = vec2(h.x < 0.5 ? 1.0 : -1.0, h.y < 0.5 ? 1.0 : -1.0);
	float board = floor(h.z * 8.0);
	vec2 sc = flip * vec2(mix(0.86, 1.12, g.z), mix(0.89, 1.0, g.x)) / tile;
	vec2 q = vec2(p.x, across) * sc + vec2(g.x, (board + 0.5) / 8.0);
	vec4 c = textureGrad(tex_col, q, dx * sc, dy * sc);
	vec4 r = textureGrad(tex_relief, q, dx * sc, dy * sc);
	vec2 slope = (r.xy * 2.0 - 1.0) / gain * flip;

	// wear lies over all planks
	vec4 w = texture(wear_relief, p * 0.93);
	vec4 wc = texture(wear_col, p * 0.93);
	vec4 wide = texture(wear_col, p.yx * 0.217 + 0.37);
	slope += (w.xy * 2.0 - 1.0) / 6.0;

	// distance to the edges, softened by the size of a pixel
	float px = max(length(vec2(dx.y, dy.y)), 1e-5), pl = max(length(vec2(dx.x, dy.x)), 1e-5);
	float ey = plank.y * 0.5 - abs(across);
	float e0 = (x - cut0) * plank.x, e1 = (cut1 - x) * plank.x;
	float ex = min(e0, e1);
	// Finish thins over the shoulders and flakes in tiny patches along the cut.
	float chip = smoothstep(0.58, 0.78, wc.g + wc.b * 0.52);
	float seam = gap * (1.0 + chip * 0.85);
	float open_y = joint_coverage(ey, seam, px);
	float open_x = joint_coverage(ex, seam, pl);
	float open = max(open_y, open_x);
	float ry = clamp(1.0 - ey / max(edge, px), 0.0, 1.0) * min(edge / px, 1.0);
	float rx = clamp(1.0 - ex / max(edge, pl), 0.0, 1.0) * min(edge / pl, 1.0);
	float shoulder = max(rx, ry);
	vec2 lean = vec2(rx * rx * (e0 < e1 ? -1.0 : 1.0), -ry * ry * sign(across)) * (0.40 + 0.16 * chip);
	// planks never lie perfectly flat
	lean += (vec2(h.x, g.y) - 0.5) * vec2(0.004, 0.010) + vec2(0.0, across / plank.y * 0.012 * (g.z - 0.3));
	slope = slope * (1.0 - open) + lean;

	vec3 col = c.rgb * tint.rgb;
	float l = dot(col, vec3(0.2126, 0.7152, 0.0722));
	col = mix(vec3(l), col, 0.60 + 0.20 * g.x) * (0.95 + 0.42 * g.y) * mix(vec3(1.0), vec3(1.05, 0.97, 0.88), g.z);
	col *= (0.92 + 0.16 * wide.r) * (0.95 + 0.10 * wc.r);
	vec3 exposed = vec3(0.78, 0.54, 0.31);
	col = mix(col, exposed, min(0.45, 0.18 * wc.b + 0.34 * chip * shoulder));
	col *= 1.0 - 0.24 * shoulder;
	col = mix(col, vec3(0.040, 0.027, 0.018), open * 0.90);
	ALBEDO = col;
	float rough = r.z * shine * (0.86 + 0.24 * h.z) + (w.z - 0.4) * 0.55 + (wide.g - 0.5) * 0.18;
	rough += 0.12 * shoulder + 0.09 * wc.b;
	ROUGHNESS = clamp(mix(rough, 0.95, open), 0.12, 1.0);
	SPECULAR = mix(0.5, 0.05, open);
	AO = r.w * (1.0 - 0.8 * open);
	AO_LIGHT_AFFECT = 0.6;
	vec3 flat_n = NORMAL;
	NORMAL = normalize(NORMAL + TANGENT * slope.x + BINORMAL * slope.y);
	if (gi_on > 0.5) {
		vec3 wp = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
		vec4 irr, rad;
		gi_all(wp, normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz), normalize((INV_VIEW_MATRIX * vec4(flat_n, 0.0)).xyz), normalize((INV_VIEW_MATRIX * vec4(VERTEX, 0.0)).xyz), ROUGHNESS, irr, rad);
		IRRADIANCE = irr;
		RADIANCE = rad;
	}
}
