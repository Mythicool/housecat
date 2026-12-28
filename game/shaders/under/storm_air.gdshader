shader_type fog;
// The column of wind in the air itself: dust that turns and rises, thick at its foot and below the nozzle, thin in the middle. The light of the cracks falls into it by itself.
#include "res://shaders/under/storm_way.gdshaderinc"
uniform float now = 0.0;
uniform float rise = 0.0;
uniform float thick = 0.0;               // 0 .. 1
uniform sampler3D rough : repeat_enable, filter_linear;

void fog() {
	float y = clamp(WORLD_POSITION.y, 0.5, 24.0), h = y / 24.0;
	vec2 d = WORLD_POSITION.xz - way_lean(now, y);
	float r = length(d);
	float wide = mix(4.6, 2.7, smoothstep(0.0, 0.85, h)) + 2.6 * exp(-(y - 0.5) * 0.9);
	// Even black noise can only pull the edge out by 0.5 * 2.8 m.
	// Most of the box around the upper column is empty.
	float edge = 0.0;
	float density = 0.0;
	if (r < wide + 1.4) {
		float a = now * 1.7 - y * 0.30;
		vec2 curl = mat2(vec2(cos(a), sin(a)), vec2(-sin(a), cos(a))) * d;
		vec3 p = vec3(curl.x, y - rise * 5.5, curl.y) * 0.115;
		float n = texture(rough, p).r * 0.65 + texture(rough, p * 2.7 + 0.3).r * 0.35;
		edge = smoothstep(wide, wide * 0.55, r + (n - 0.5) * 2.8);
		float hollow = mix(0.45, 1.0, smoothstep(0.0, wide * 0.6, r));
		density = thick * edge * hollow * smoothstep(0.30, 0.75, n) * mix(0.55, 0.30, h);
	}
	DENSITY = density;
	ALBEDO = vec3(0.86, 0.76, 0.62);
	EMISSION = vec3(0.012, 0.009, 0.006) * thick * edge;
}
