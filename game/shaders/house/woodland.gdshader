shader_type spatial;
// Two distant rings. The tips, skirts and gaps are geometry. Trunk shade
// and spindrift sit on the crowns, so neither layer needs alpha testing.
render_mode cull_disabled, diffuse_lambert, specular_disabled;
global uniform vec3 sky_up;
global uniform vec3 sky_side;
global uniform float night;
uniform float far_rank = 0.0;

varying vec3 grove;
varying float light_side;

void vertex() {
	grove = VERTEX;
	light_side = clamp(NORMAL.y + 0.26 * NORMAL.x, 0.0, 0.9);
	COLOR.rgb = pow((COLOR.rgb + 0.055) / 1.055, vec3(2.4));
}

float random_cell(vec2 p) {
	vec3 a = fract(p.xyx * vec3(0.1031, 0.1030, 0.0973));
	a += dot(a, a.yzx + 33.33);
	return fract((a.x + a.y) * a.z);
}

float field(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f *= f * (3.0 - 2.0 * f);
	return mix(mix(random_cell(i), random_cell(i + vec2(1.0, 0.0)), f.x),
			mix(random_cell(i + vec2(0.0, 1.0)), random_cell(i + vec2(1.0)), f.x), f.y);
}

void fragment() {
	float d = length(VERTEX);
	float px = length(fwidth(grove));
	// Warp long streaks of shade with a much softer drift near the ground.
	float bank = field(grove.xz * 0.15 + grove.y * 0.031);
	float streaks = field(grove.xz * 2.8 + vec2(0.22, -0.18) * grove.y);
	float fringe = field(grove.xz * 5.2 + vec2(1.7, -3.2) * grove.y);
	float visible_detail = 1.0 - smoothstep(0.08, 0.37, px);
	vec3 pine = COLOR.rgb * (0.67 + 0.49 * streaks + 0.21 * light_side);
	float clump = clamp(0.28 + 1.13 * fringe + 0.33 * bank, 0.0, 1.0);
	float snow = COLOR.a * mix(0.70, clump, visible_detail);
	if (UV.x >= 0.0) {
		float span = abs(UV.x - 0.5);
		float shelf = 0.5 + 0.5 * sin(27.0 * (UV.y + 0.86 * span) + 3.1 * fringe);
		float branch = smoothstep(0.48, 0.95, shelf) * visible_detail;
		float tips = smoothstep(0.06, 0.38, span) + smoothstep(0.62, 1.0, UV.y);
		snow = (snow + 0.31 * branch * tips * bank) * (0.38 + 0.95 * branch + 0.37 * light_side);
		pine *= (0.72 + 0.31 * smoothstep(0.01, 0.2, span)) * (0.88 + 0.22 * shelf);
	}
	float mist = 1.0 - smoothstep(-0.5, 2.8 + bank * 2.1, grove.y);
	vec3 branches = mix(pine, vec3(0.51, 0.60, 0.68), clamp(snow, 0.0, 1.0) * (0.73 - 0.29 * far_rank));
	ALBEDO = branches;
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
	IRRADIANCE = vec4(mix(sky_side, sky_up, 0.26 + light_side * 0.55), 1.0);
	RADIANCE = vec4(0.0, 0.0, 0.0, 1.0);
	float fog = 1.0 - exp(-max(0.0, d - 12.0) * 0.0032);
	FOG = vec4(sky_side * (0.65 - 0.28 * night), min(0.77, fog + 0.047 * far_rank + 0.12 * mist));
}
