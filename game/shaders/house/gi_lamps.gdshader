shader_type canvas_item;
render_mode unshaded, blend_premul_alpha;
// Browser: the light of ONE lamp in cells of 15 cm, with soft shadows of walls and furniture (rays through the rough copy of the house). One quad for four heights (768 x 91); the quads of all lamps
// lie on each other and are added (alpha 0 in this blend mode). Left half: colour. Right half: brightness times the direction it comes from.
// One plain loop without a way out: Direct3D needs a minute for the translation of a loop in a loop with breaks.
#define GI_WEB
#define GI_COMPUTE
uniform sampler3D gi_far : filter_linear, repeat_disable;
uniform sampler2D gi_sum : filter_linear, repeat_disable;
uniform vec3 sky_up;
uniform vec3 sky_side;
uniform vec3 sky_down;
uniform vec4 lamp_at;           // w: reach
uniform vec3 lamp_light;
uniform float row = 0.0;
#include "res://shaders/house/gi_core.gdshaderinc"

void fragment() {
	vec2 px = floor(UV * vec2(768.0, 91.0));
	float side = step(384.0, px.x);
	px.x -= side * 384.0;
	float block = floor(px.x / 96.0);
	vec3 p = vec3(GI_FROM.x + (px.x - block * 96.0 + 0.5) * 0.15, 0.05 + (row * 4.0 + block) * 0.17, GI_FROM.z + (px.y + 0.5) * 0.15);
	// a place inside of a wall or a sofa takes the light before it
	p += gi_normal(p) * clamp(0.07 - gi_dist(p), 0.0, 0.2);
	p += gi_normal(p) * clamp(0.07 - gi_dist(p), 0.0, 0.2);
	vec3 v = lamp_at.xyz - p;
	float d = max(length(v), 0.14), far = d / lamp_at.w;
	v /= d;
	far *= far;
	float reach = max(1.0 - far * far, 0.0), end = max(d - 0.22, 0.06), t = 0.06, s = 1.0;
	for (int i = 0; i < 16; i++) {
		float h = gi_dist(p + v * t);
		s = min(s, 0.5 + 0.5 * h / (0.02 + 0.13 * t / d));
		t = min(t + max(h * 0.9, 0.05), end);
	}
	s = clamp(s, 0.0, 1.0);
	vec3 give = min(lamp_light * reach * reach / (d * d) * s * s * (3.0 - 2.0 * s), vec3(30.0));
	COLOR = vec4(mix(give, v * dot(give, vec3(0.2126, 0.7152, 0.0722)), side), 0.0);
}
