shader_type fog;
// The dust that stands in the sun. Only there is it thick enough to see: everywhere else the air is clear, and the walls behind it keep their contrast.
// It drifts, so a shaft is never an even sheet, and near the floor it thins out, where feet and paws have stirred it for years.
#include "res://shaders/under/cave.gdshaderinc"
global uniform float game_time;
uniform float thick = 0.030;

float grain(vec3 c) { return fract(sin(dot(c, vec3(127.1, 311.7, 74.7))) * 43758.5453); }

float cloud(vec3 p) {
	vec3 c = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	vec4 a = vec4(grain(c), grain(c + vec3(1.0, 0.0, 0.0)), grain(c + vec3(0.0, 1.0, 0.0)), grain(c + vec3(1.0, 1.0, 0.0)));
	vec4 b = vec4(grain(c + vec3(0.0, 0.0, 1.0)), grain(c + vec3(1.0, 0.0, 1.0)), grain(c + vec3(0.0, 1.0, 1.0)), grain(c + vec3(1.0, 1.0, 1.0)));
	vec4 z = mix(a, b, f.z);
	vec2 x = mix(z.xz, z.yw, f.x);
	return mix(x.x, x.y, f.y);
}

void fog() {
	vec3 p = WORLD_POSITION;
	float sun = cave_sun(p, 0.09);
	float dust = 0.0;
	if (sun > 0.002) {
		float down = CAVE_SKY - p.y, t = game_time;
		vec3 q = vec3(p.xz - CAVE_FALL.xz * down, down);          // along the ray the dust hangs in long veils
		float slow = cloud(vec3(q.x * 0.55 + t * 0.021, q.y * 1.1, q.z * 0.16 - t * 0.017)), quick = cloud(vec3(q.x * 1.9 - t * 0.043, q.y * 2.3 + t * 0.02, q.z * 0.42 + t * 0.03));
		dust = smoothstep(0.18, 0.95, slow * 0.68 + quick * 0.42);
		dust = mix(0.22, 1.35, dust) * smoothstep(0.4, 6.5, p.y - CAVE_FLOOR) * mix(1.0, 0.72, smoothstep(12.0, 23.0, p.y));
	}
	DENSITY = thick * sun * dust;
	ALBEDO = vec3(1.0, 0.95, 0.88);
}
