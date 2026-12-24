shader_type spatial;
// The duvet of the bed, the same cloth as in cloth.gdshader, with a cat under it: a long bump with a round head and two ears.
render_mode diffuse_lambert_wrap, specular_schlick_ggx;
#define CLOTH
#define MORE_VERTEX lift_cloth(VERTEX, NORMAL);
uniform vec4 cat_under = vec4(0.0);     // x, z: middle of the cat in the space of the duvet, yaw, how high it lifts the cloth (0 = nobody there)
uniform vec4 cat_moves = vec4(0.0);     // step cycle 0..1, how much it walks, breath 0..1, pull of the cloth

float hill(vec2 p, vec2 wide) { vec2 q = p / wide; float d = dot(q, q); return exp(-d * 0.55 - d * d * 0.38); }

float bump(vec2 at) {
	vec2 p = at - cat_under.xy;
	float s = sin(cat_under.z), c = cos(cat_under.z);
	p = vec2(p.x * c - p.y * s, p.x * s + p.y * c);         // -y is ahead
	float w = cat_moves.x * 6.28318, go = cat_moves.y;
	p.x += go * 0.012 * sin(w + p.y * 9.0);
	float back = hill(p - vec2(0.0, 0.03), vec2(0.125, 0.215)) * (0.150 + 0.006 * cat_moves.z + go * 0.006 * sin(w * 2.0));
	float hips = hill(p - vec2(go * 0.018 * sin(w), 0.13), vec2(0.115, 0.10)) * 0.045;
	float head = hill(p - vec2(go * -0.008 * sin(w), -0.235), vec2(0.078, 0.085)) * 0.135;
	float ears = (hill(p - vec2(0.036, -0.215), vec2(0.020)) + hill(p - vec2(-0.036, -0.215), vec2(0.020))) * 0.030;
	float h = back + hips + head * (1.0 - 0.35 * smoothstep(0.03, 0.12, back)) + ears;
	float a = atan(p.x, p.y * 0.6);                          // folds that run away from it, as if from a tent pole
	float far = length(p / vec2(0.8, 1.25));
	h += 0.0110 * sin(a * 9.0 + cat_under.x * 14.0 + cat_under.y * 11.0) * smoothstep(0.08, 0.18, far) * smoothstep(0.40, 0.20, far);
	return h * cat_under.w;
}

void lift_cloth(inout vec3 v, inout vec3 n) {
	if (cat_under.w <= 0.001) return;
	const float STEP = 0.008;
	float h = bump(v.xz);
	vec2 slope = vec2(bump(v.xz + vec2(STEP, 0.0)) - h, bump(v.xz + vec2(0.0, STEP)) - h) / STEP;
	v.y += h;
	n = normalize(n - vec3(slope.x, 0.0, slope.y) * n.y);
}
#include "res://shaders/house/surface.gdshaderinc"
