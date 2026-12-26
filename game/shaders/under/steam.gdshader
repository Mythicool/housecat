shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled, unshaded, shadows_disabled;
// The warm columns: one strip for each that always looks at the eye. Four sheets in all, so it costs little. VERTEX: the middle of the nozzle, COLOR.r: which column, UV: across, along.
#include "res://shaders/under/steam.gdshaderinc"
uniform float highs[4];          // metres above the nozzle, 0 = closed
uniform float swell = 0.0;       // the chord sounds
varying float share;
varying float tall;
varying float seed;
varying vec3 place;

void vertex() {
	int i = int(COLOR.r * 8.0 + 0.5);
	tall = highs[i];
	seed = float(i) * 3.7;
	float y = UV.y * tall;
	vec3 p = VERTEX + vec3(0.0, y, 0.0);
	p.xz += vec2(sin(y * 0.55 - now * 0.8 + seed), cos(y * 0.43 - now * 0.6 + seed)) * 0.16 * smoothstep(0.0, 4.0, y);
	vec3 to_eye = CAMERA_POSITION_WORLD - p;
	vec3 side = normalize(cross(vec3(0.0, 1.0, 0.0), vec3(to_eye.x, 0.0, to_eye.z)) + vec3(1e-4, 0.0, 0.0));
	share = (UV.x - 0.5) * 2.0;
	p += side * share * mix(0.62, 1.15, smoothstep(0.0, 1.0, UV.y));
	place = p;
	VERTEX = p;
}

void fragment() {
	float y = UV.y * tall;
	// two layers of cloud rise with different speed, so it never looks like a pulled picture
	vec2 p = vec2(share * 0.16 + seed, y * 0.055);
	float a = texture(close_map, p + vec2(0.02 * sin(y * 0.8 + now * 0.4), -now * 0.050)).g;
	float b = texture(close_map, p * vec2(1.9, 2.3) + vec2(0.4, -now * 0.085)).g;
	float c = smoothstep(0.34, 0.86, a * 0.62 + b * 0.55);
	float edge = 1.0 - smoothstep(0.15, 1.0, abs(share) + (a - 0.5) * 0.5);
	float ends = smoothstep(0.0, 0.35, y) * smoothstep(1.0, 0.72, UV.y);
	float soft = smoothstep(0.0, 0.7, steam_room(SCREEN_UV, VERTEX, INV_PROJECTION_MATRIX));
	float near = smoothstep(0.25, 1.5, -VERTEX.z);
	float sun = steam_sun(place);
	ALBEDO = mix(vec3(0.62, 0.36, 0.13), vec3(1.0, 0.66, 0.28), smoothstep(6.0, 0.0, y) * 0.5) * (0.62 + 0.40 * swell) + vec3(0.62, 0.40, 0.17) * sun;
	ALPHA = clamp(c * edge * ends * soft * near * (0.62 + 0.15 * swell + 0.10 * sun), 0.0, 0.75) * step(0.05, tall);
}
