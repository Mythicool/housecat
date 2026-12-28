shader_type spatial;
// Falling snow, one draw. Each flake is a small square that always looks at the eye. INSTANCE_CUSTOM = place in the box 0..1, own number. box_from, box_size: world places. blow: metres a second.
render_mode blend_mix, depth_draw_never, cull_disabled, shadows_disabled;
#include "res://shaders/depot/yard.gdshaderinc"
global uniform float game_time;
uniform vec3 box_from;
uniform vec3 box_size;
uniform vec3 blow = vec3(0.25, -0.9, -0.15);
uniform float big = 0.011;
uniform float brakes = 0.0;          // 1: snow that is blown in below a door and settles
uniform vec3 shelter;
uniform vec3 half_size;
varying float seen;
varying vec3 lit;

void vertex() {
	vec4 c = INSTANCE_CUSTOM;
	float t = game_time * (0.75 + 0.5 * c.w);
	vec3 u = fract(c.xyz + blow * t / box_size);
	if (brakes > 0.0) {
		// it shoots in low, slows down, sinks and lies
		float go = fract(c.z + t * 0.16), far = 1.0 - pow(1.0 - go, 2.4);
		u = vec3(fract(c.x + 0.04 * sin(t + c.w * 40.0)), c.y * (1.0 - go) * (0.4 + 0.6 * far), 1.0 - far);
		seen = smoothstep(0.0, 0.08, go) * smoothstep(1.0, 0.7, go);
	} else seen = smoothstep(0.0, 0.10, u.y) * smoothstep(1.0, 0.92, u.y);
	vec3 sway = vec3(sin(t * 1.7 + c.w * 60.0), 0.0, cos(t * 1.3 + c.w * 90.0)) * 0.07;
	vec3 p = box_from + u * box_size + sway, eye = INV_VIEW_MATRIX[3].xyz;
	// Allow drift around the corners of the van but none inside the cargo hold.
	vec3 gap = abs(p - shelter) - half_size;
	seen *= smoothstep(0.0, 0.10, max(gap.x, max(gap.y, gap.z)));
	float s = big * (0.5 + 0.9 * fract(c.w * 7.0));
	VERTEX = p + (INV_VIEW_MATRIX[0].xyz * VERTEX.x + INV_VIEW_MATRIX[1].xyz * VERTEX.y) * s;
	seen *= smoothstep(0.15, 0.5, distance(p, eye));
	lit = yard_light(p, normalize(eye - p)) * 5.0;
}

void fragment() {
	float r = length(UV - 0.5) * 2.0;
	ALBEDO = vec3(0.85);
	EMISSION = lit * 0.8;
	ALPHA = seen * smoothstep(1.0, 0.45, r) * 0.85;
	IRRADIANCE = vec4(lit, 1.0);
	RADIANCE = vec4(0.0, 0.0, 0.0, 1.0);
}
