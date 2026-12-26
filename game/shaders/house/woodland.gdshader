shader_type spatial;
// Two forest rings and a closer line of trees. Only crowns get notched edges.
render_mode cull_disabled, diffuse_lambert, specular_disabled;
global uniform vec3 sky_up;
global uniform vec3 sky_side;
global uniform float night;
uniform float far_rank = 0.0;
uniform bool near_rank = false;

varying vec3 grove;
varying float light_side;
varying vec2 rim;

void vertex() {
	grove = VERTEX;
	light_side = clamp(NORMAL.y + 0.26 * NORMAL.x, 0.0, 0.9);
	// The lower skirts join side vertices. The leader joins two upward
	// facing tips instead. Each weight falls towards the central spine.
	rim = vec2(step(0.001, abs(UV.x - 0.5)) * step(0.05, NORMAL.y), step(0.28, NORMAL.y));
	if (near_rank) {
		// Each closer crown is a stack of conical sheets. V runs from
		// the trunk to the outer edge of one skirt. Preserve the ridge
		// and the bare trees that use this same material.
		rim = vec2(UV.y, 0.0);
		UV = vec2(COLOR.a < 0.90 ? 0.5 + UV.y * 0.5 : -1.0, 0.0);
	}
	if (UV.x >= 0.0) {
		vec3 front = normalize(vec3(-grove.x, 0.0, -grove.z));
		NORMAL = normalize(mix(NORMAL, front, 0.44));
	}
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
	// A bough slopes down from the stem. Mix metres and crown height so
	// the whorls on adjacent trees don't line up across a hillside.
	float span = abs(UV.x - 0.5);
	float tier = 0.94 * grove.y + 2.8 * UV.y + 3.45 * span;
	float resolved = 1.0 - smoothstep(0.14, 0.48, fwidth(tier));
	float fine = 1.0 - smoothstep(0.055, 0.23, px);
	float bank = field(grove.xz * 0.15 + grove.y * 0.031);
	float tuft = field(grove.xz * 2.1 + vec2(0.59, -0.83) * grove.y);
	vec3 pine = COLOR.rgb * (0.64 + 0.48 * tuft + 0.23 * light_side);
	float snow = 0.0;
	if (UV.x >= 0.0) {
		float fringe = fine * (field(grove.xz * 5.2 + vec2(1.6, -2.9) * tier) - 0.5);
		float wave = sin(TAU * (tier + 0.75 * bank + 0.76 * tuft + 0.37 * fringe));
		float branch = mix(0.50, smoothstep(-0.69, 0.40, wave), resolved);
		// Cut into the long straight edges between sprays. Pull the cuts
		// back before individual sprays become smaller than a pixel.
		float edge = max(rim.x, rim.y) * smoothstep(0.004, 0.042, span);
		// Small, deep cuts can isolate the last few pixels of a tip.
		// Follow the larger spray for the outline and keep the fine
		// variation in the snow on its surface.
		float notch = 0.235 * (1.0 - branch) + 0.11 * (0.5 - tuft) - 0.10 * fringe;
		if (edge + resolved * notch > 1.018) discard;
		// Snow lies along the raised faces, overhanging darker needles.
		// Even a sheltered tree with little vertex snow gets a dusting.
		float cap = mix(0.34, smoothstep(0.03, 0.91, wave + 0.66 * fringe), resolved);
		float load = 0.26 + 0.25 * bank + 0.56 * COLOR.a;
		snow = load * (0.08 + 0.95 * cap) * clamp(0.21 + tuft + 0.81 * fringe, 0.0, 1.0);
		pine *= (0.71 + 0.34 * smoothstep(0.01, 0.19, span)) * (0.66 + 0.47 * branch);
		NORMAL = normalize(NORMAL + VIEW_MATRIX[1].xyz * (0.38 * cap - 0.10));
	}
	float mist = 1.0 - smoothstep(-0.5, 2.8 + bank * 2.1, grove.y);
	vec3 branches = mix(pine, vec3(0.51, 0.60, 0.68), clamp(snow, 0.0, 1.0) * (0.73 - 0.29 * far_rank));
	ALBEDO = near_rank && UV.x < 0.0 ? COLOR.rgb * (0.95 + 0.10 * tuft) : branches;
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
	IRRADIANCE = vec4(mix(sky_side, sky_up, 0.26 + light_side * 0.55), 1.0);
	RADIANCE = vec4(0.0, 0.0, 0.0, 1.0);
	float fog = 1.0 - exp(-max(0.0, d - 12.0) * 0.0032);
	FOG = vec4(sky_side * (0.65 - 0.28 * night), min(0.77, fog + 0.047 * far_rank + 0.12 * mist));
}
