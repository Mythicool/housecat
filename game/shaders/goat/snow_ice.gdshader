shader_type spatial;
// Icicles that hang at the height of a cat, before white snow. So they live from their dark blue edges and from one hard light on them, not from what shines through.
render_mode blend_mix, depth_draw_opaque, cull_back, specular_schlick_ggx, shadows_disabled;
global uniform vec3 sky_up;
global uniform vec3 sky_side;
global uniform vec3 sky_down;
varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec3 n = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
	n = normalize(n + vec3(0.0, 0.26 * sin(wp.y * 190.0 + wp.z * 40.0) + 0.12 * sin(wp.y * 470.0), 0.0));
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
	float edge = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 1.3);
	vec3 look = normalize(wp - CAMERA_POSITION_WORLD);
	vec3 through = refract(look, n, 0.76);
	vec3 sky = mix(sky_side, through.y > 0.0 ? sky_up : sky_down, abs(through.y));
	ALBEDO = vec3(0.05, 0.08, 0.10);
	ROUGHNESS = 0.05;
	SPECULAR = 0.8;
	IRRADIANCE = vec4(sky_side * 0.4, 1.0);
	RADIANCE = vec4(mix(sky_side, sky_up, 0.4), 1.0);
	vec3 deep = sky * vec3(0.20, 0.36, 0.50);
	EMISSION = mix(sky * 0.55, deep, smoothstep(0.15, 0.75, edge));
	ALPHA = mix(0.35, 0.95, smoothstep(0.05, 0.6, edge));
}
