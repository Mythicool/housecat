shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled, unshaded, shadows_disabled;
// Golden lint in the warm columns: small squares that rise, circle and glint. COLOR: which column / 8, then three random numbers. UV: corner. All of them are one mesh.
#include "res://shaders/under/steam.gdshaderinc"
uniform float highs[4];
uniform float swell = 0.0;
varying float thin;
varying float lit;
varying vec2 corner;

void vertex() {
	int i = int(COLOR.r * 8.0 + 0.5);
	float tall = highs[i];
	float pace = 0.55 + 0.9 * COLOR.g;                                     // metres per second
	float y = fract(now * pace / 16.0 + COLOR.b * 7.13) * 16.0;
	float a = COLOR.a * 6.2831853 + now * (0.35 + 0.5 * COLOR.b) + y * 0.35;
	float out_ = mix(0.12, 0.95, sqrt(fract(COLOR.a * 17.0))) * (0.75 + 0.25 * y / 16.0);
	vec3 p = VERTEX + vec3(cos(a) * out_, y, sin(a) * out_);
	vec4 v = VIEW_MATRIX * vec4(p, 1.0);
	float size = mix(0.010, 0.034, COLOR.g * COLOR.g * COLOR.a);
	float px = -v.z * 2.0 / (abs(PROJECTION_MATRIX[1][1]) * VIEWPORT_SIZE.y);
	float want = max(size, px * 1.4);
	thin = (size / want) * (size / want) * smoothstep(0.1, 0.4, -v.z) * smoothstep(tall, tall - 0.8, y) * smoothstep(0.0, 0.3, y) * step(0.05, tall);
	lit = (0.8 + 1.4 * pow(0.5 + 0.5 * sin(now * (1.0 + 2.0 * COLOR.b) + a * 3.0), 3.0)) * (1.0 + swell) + 3.0 * steam_sun(p);
	corner = UV * 2.0 - 1.0;
	float turn = a * 2.0;
	vec2 c = mat2(vec2(cos(turn), sin(turn)), vec2(-sin(turn), cos(turn))) * corner * vec2(1.0, 0.35 + 0.65 * COLOR.b);
	v.xy += c * want * (thin > 0.0 ? 1.0 : 0.0);
	VERTEX = (inverse(MODELVIEW_MATRIX) * v).xyz;
}

void fragment() {
	ALBEDO = vec3(1.0, 0.74, 0.40) * lit;
	ALPHA = smoothstep(1.0, 0.3, length(corner)) * thin * 0.85;
}
