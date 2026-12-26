shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled, unshaded, shadows_disabled;
// A ring or a cloud that comes out of the horn: at most three sheets. COLOR.r: number of the sheet / 8, UV: corner. age 0..1.
#include "res://shaders/under/steam.gdshaderinc"
uniform vec3 from;
uniform vec3 way = vec3(0.0, 0.0, 1.0);
uniform float age = 1.0;
uniform float cloud = 0.0;       // 0 = a ring of steam, 1 = a cloud of lint
varying vec2 corner;

void vertex() {
	float i = COLOR.r * 8.0;
	float u = clamp(age * 1.15 - i * 0.07, 0.0, 1.0);
	float far = (1.0 - pow(1.0 - u, 2.6)) * mix(3.4, 2.2, cloud) * (1.0 - i * 0.10);
	float wide = mix(0.45, mix(1.5, 2.3, cloud), pow(u, 0.6));
	vec3 p = from + way * far + vec3(0.0, u * u * 0.8, 0.0);
	vec3 n = cloud > 0.5 ? normalize(CAMERA_POSITION_WORLD - p) : way;
	vec3 x = normalize(cross(vec3(0.0, 1.0, 0.0), n) + vec3(1e-4, 0.0, 0.0));
	corner = UV * 2.0 - 1.0;
	VERTEX = p + (x * corner.x + cross(n, x) * corner.y) * wide;
}

void fragment() {
	float r = length(corner), a = atan(corner.y, corner.x);
	float n = texture(close_map, vec2(a * 0.32 + age * 0.2, r * 0.35 - age * 0.3)).g;
	float n2 = texture(close_map, corner * 0.42 + age * 0.12).g;
	float ring = smoothstep(0.30, 0.0, abs(r - 0.72 + (n - 0.5) * 0.30));
	float ball = smoothstep(1.0, 0.25, r + (n2 - 0.5) * 0.7) * smoothstep(0.25, 0.75, n2);
	float soft = smoothstep(0.0, 0.4, steam_room(SCREEN_UV, VERTEX, INV_PROJECTION_MATRIX));
	ALBEDO = mix(vec3(0.80, 0.66, 0.50), vec3(0.40, 0.35, 0.30) * (0.6 + 0.8 * n2), cloud) * 0.75;
	ALPHA = mix(ring * 0.42, ball * 0.70, cloud) * (1.0 - smoothstep(0.35, 1.0, age)) * smoothstep(0.0, 0.06, age) * soft;
}
