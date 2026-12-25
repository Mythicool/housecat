shader_type canvas_item;
render_mode unshaded, blend_disabled;
// Browser: the light of all lamps in cells of 15 cm, with soft shadows of walls and furniture (rays through the rough copy of the house). One quad for four heights (768 x 91).
// Left half: colour. Right half: xyz the side it comes from, w brightness; both are sums over the lamps, so length(xyz) / w says how much it comes from one side.
#define GI_WEB
#define GI_COMPUTE
uniform sampler3D gi_far : filter_linear, repeat_disable;
uniform sampler2D gi_sum : filter_linear, repeat_disable;
uniform vec3 sky_up;
uniform vec3 sky_side;
uniform vec3 sky_down;
uniform vec4 lamp_at[24];           // w: reach
uniform vec3 lamp_light[24];
uniform int lamps = 0;
uniform int row = 0;
#include "res://shaders/house/gi_core.gdshaderinc"

float seen(vec3 p, vec3 to, float d) {
	float t = 0.06, s = 1.0;
	for (int i = 0; i < 14; i++) {
		if (t > d - 0.22) break;
		float h = gi_dist(p + to * t);
		s = min(s, 0.5 + 0.5 * h / (0.02 + 0.13 * t / d));
		if (s <= 0.0) return 0.0;
		t += max(h * 0.9, 0.05);
	}
	return s * s * (3.0 - 2.0 * s);
}

void fragment() {
	vec2 px = floor(UV * vec2(768.0, 91.0));
	bool side = px.x >= 384.0;
	px.x = mod(px.x, 384.0);
	float level = float(row) * 4.0 + floor(px.x / 96.0);
	vec3 p = vec3(GI_FROM.x + (mod(px.x, 96.0) + 0.5) * 0.15, 0.05 + level * 0.17, GI_FROM.z + (px.y + 0.5) * 0.15);
	for (int i = 0; i < 5; i++) {         // a place inside of a wall or a sofa takes the light before it
		float f = gi_dist(p);
		if (f > 0.05) break;
		p += gi_normal(p) * (0.07 - f);
	}
	vec4 sum = vec4(0.0);
	for (int i = 0; i < 24; i++) {
		if (i >= lamps) break;
		vec3 v = lamp_at[i].xyz - p;
		float d = max(length(v), 0.14), far = d / lamp_at[i].w;
		v /= d;
		far *= far;
		float reach = max(1.0 - far * far, 0.0);
		vec3 give = lamp_light[i] * reach * reach / (d * d);
		if (give.r + give.g < 0.003) continue;
		give = min(give * seen(p, v, d), vec3(30.0));
		float much = dot(give, vec3(0.2126, 0.7152, 0.0722));
		sum += side ? vec4(v * much, much) : vec4(give, 0.0);
	}
	COLOR = sum;
}
