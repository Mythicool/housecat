shader_type spatial;
// The cat as its shadow sees it: one coarse layer in the middle of the fur. The fine skin and the many layers cast no shadow themselves.
#include "res://src/gen/sdf_mesher_lib.gdshaderinc"
#include "life.gdshaderinc"

void vertex() {
	float long_ = COLOR.r * 0.030 * pressed(CUSTOM0.xyz);
	vec3 v = VERTEX, n = NORMAL, t = TANGENT;
	live(CUSTOM0.xyz, CUSTOM1.x, v, n, t);
	long_ *= flow(CUSTOM0.xyz, CUSTOM1, v, n, t);
	vec2 a = rise_of(CUSTOM0.w, CUSTOM1.x);
	float bend = mix(a.x, a.y, 0.3);
	VERTEX = v + (n * sin(bend) + t * cos(bend)) * 0.6 * long_;
	NORMAL = n;
}
