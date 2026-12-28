shader_type spatial;
render_mode diffuse_lambert_wrap, specular_disabled, cull_back;
// The fluff over all wool: single fibres that stand off the threads by a centimetre. The second pass of wool.gdshader, only near the eye.
#include "res://shaders/under/cave.gdshaderinc"
#include "res://shaders/under/wool_wear.gdshaderinc"
uniform vec4 thump = vec4(0.0);
const float WIDE = 0.08;
varying vec3 place;

vec3 number(vec2 c) { return fract(sin(vec3(dot(c, vec2(127.1, 311.7)), dot(c, vec2(269.5, 183.3)), dot(c, vec2(419.2, 371.9)))) * 43758.5453); }

// One bent fibre in each square of a net. Returns how much of it this pixel sees. p in squares, px: the size of a pixel in squares
float fibre(vec2 p, float px) {
	float best = 0.0;
	for (int i = 0; i < 4; i++) {
		vec2 c = floor(p - 0.5) + vec2(float(i % 2), float(i / 2));
		vec3 r = number(c);
		if (fract(r.x * 37.0 + r.y * 11.0) > 0.50) continue;          // not everywhere
		float a = r.x * 6.2831853;
		vec2 q = p - c - 0.5 - (r.yz - 0.5) * 0.4;
		q = vec2(cos(a) * q.x + sin(a) * q.y, cos(a) * q.y - sin(a) * q.x);
		q.y += (r.y - 0.5) * 1.6 * q.x * q.x;
		float thin = 0.010, wide = max(thin, px * 0.75);
		best = max(best, smoothstep(wide, wide * 0.4, abs(q.y)) * smoothstep(0.62, 0.25, abs(q.x) / mix(0.55, 1.0, r.z)) * min(thin / wide * 1.6, 1.0));
	}
	return best;
}

void vertex() {
	place = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec3 far = place - thump.xyz;
	VERTEX.y -= thump.w * exp(-dot(far, far) * 3.2);
	float dist = distance(CAMERA_POSITION_WORLD, place);
	VERTEX += NORMAL * (dist < 3.3 ? 0.009 : -0.05);          // far away it hides below the wool
}

void fragment() {
	vec2 p = UV * WIDE;
	float px = length(fwidth(p)) * 0.7;
	float hair = max(fibre(p / 0.045, px / 0.045), fibre(p.yx / 0.031 + 7.3, px / 0.031)) * smoothstep(2.6, 0.8, -VERTEX.z);
	if (UV2.x > 6.5 || hair < 0.30) discard;
	if (UV2.x > 5.5 && (wool_hole(UV, 0.5) < 0.0 || wool_ladder(UV))) discard;
	vec3 wn = normalize(mat3(INV_VIEW_MATRIX) * NORMAL);
	// Fibres on the shaded side of a dune receive the blanket's shadow too.
	// Keep their tips fine and let only the grazed edges catch the light.
	float rim = 1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	ALBEDO = COLOR.rgb * (0.38 + 0.26 * hair + 0.19 * rim);
	ROUGHNESS = 1.0;
	BACKLIGHT = COLOR.rgb * (0.012 + 0.055 * rim * rim);
	IRRADIANCE = vec4(cave_light(place, wn) * 0.8, 1.0);
}
