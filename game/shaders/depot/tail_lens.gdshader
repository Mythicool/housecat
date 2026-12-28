shader_type spatial;
// Moulded prisms behind a continuous hard outer surface. The unlit lenses
// have a reflector but only the red running lights have a live filament.
#include "res://shaders/depot/steel_light.gdshaderinc"

void fragment() {
	vec3 wp = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec3 wn = normalize(mat3(INV_VIEW_MATRIX) * NORMAL);
	vec2 facet = wp.xy * vec2(622.0, 848.0);
	vec2 strength = 1.0 - smoothstep(vec2(0.5), vec2(3.1), fwidth(facet));
	vec2 rib = cos(facet) * strength;
	float glint = (rib.x * 0.17 + rib.y * 0.24 + rib.x * rib.y * 0.29) + 0.83;
	vec3 glass = pow(COLOR.rgb, vec3(2.2));
	ALBEDO = glass * glint;
	ROUGHNESS = 0.19;
	// The clearance markers and the main circuit stay on when the hall stops.
	float running = step(0.85, COLOR.r) * (1.0 - step(0.24, COLOR.g));
	float bright = 1.0 - smoothstep(0.003, 0.039, abs(abs(wp.x - HALL_MID.x + 14.0) - 0.984));
	EMISSION = glass * glint * (0.19 + running * (0.95 + 1.75 * bright * bright));
	IRRADIANCE = vec4(hall_light(wp, wn), 1.0);
	RADIANCE = vec4(hall_mirror(wp, reflect(normalize(mat3(INV_VIEW_MATRIX) * VERTEX), wn), 0.19), 1.0);
}
