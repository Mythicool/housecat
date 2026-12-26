shader_type spatial;
render_mode diffuse_lambert, specular_schlick_ggx;

// Both halves of one log share the same grain seed in COLOR.a.
// Saw cuts use radii about the pith. Cleft faces use metres along the grain.
global uniform vec3 sky_side;
global uniform vec3 sky_up;
global uniform vec3 sky_down;
global uniform float night;

float noise_at(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	vec4 h = dot(i, vec2(1.0, 131.0)) + vec4(0.0, 1.0, 131.0, 132.0);
	h = fract(sin(h * 1.34) * 4037.0);
	return mix(mix(h.x, h.y, f.x), mix(h.z, h.w, f.x), f.y);
}

// Drying checks open from the bark, following a ray towards the pith.
// The split narrows to a hairline and ends at a different ring on each cut.
float check(vec2 p, vec2 dir, float pixel, float chip, float stop) {
	float d = dot(p, dir);
	float cross_ray = dot(p, vec2(dir.y, -dir.x));
	float spread = smoothstep(stop, stop + 0.32, d);
	float width = 0.003 + 0.015 * spread * max(d, 0.0);
	float split = abs(cross_ray + chip * 0.044 + 0.012 * sin(12.0 * d + stop * 16.0));
	return spread * (1.0 - smoothstep(0.0, width + pixel, split)) * width / (width + pixel);
}

// UV runs in units of each billet's radius, so a wedge uses the same pith,
// annual growth and weathering as its neighbours on the original round.
vec3 end_grain(vec3 base, vec2 uv, float pixel, float id, out float relief) {
	vec3 seed = fract(vec3(13.31, 51.71, 7.61) * id + vec3(0.13, 0.41, 0.71));
	vec2 pith = (seed.xy - 0.5) * 0.32;
	float edge = length(uv);
	vec2 p = uv - pith;
	vec2 dir = vec2(cos(TAU * id), sin(TAU * id));
	float chip = noise_at(uv * 8.0 + id * 16.0) - 0.5;

	// The first years are eccentric. Older rings approach the outline
	// of the bark. Growth slows at uneven intervals on the way out.
	vec2 core = p + pith * (0.68 * edge * edge);
	float r = length(core);
	float side = dot(core, dir);
	r += (0.055 * side * side + 0.031 * sin(5.0 * side)) * (1.0 - smoothstep(0.5, 1.07, edge));
	r += chip * 0.025 * smoothstep(0.0, 0.25, r);
	float cycles = 8.0 + 6.0 * seed.z;
	float age = r * cycles + 0.33 * sin(11.0 * r + 17.0 * id) + 0.075 * sin(30.0 * r + 25.0 * id);
	float resolved = 1.0 - smoothstep(0.18, 0.78, pixel * cycles);
	float wave = cos(TAU * age);
	float late = smoothstep(0.48, 0.99, wave);
	float ring = (late + 0.32 * wave - 0.23) * resolved;
	float sap = smoothstep(0.52 + 0.20 * seed.y, 0.71 + 0.20 * seed.y, r + 0.06 * chip);
	base *= mix(vec3(0.85, 0.76, 0.70), vec3(1.06, 1.12, 1.18), sap);
	base *= 1.0 - ring * (0.24 + 0.11 * chip - 0.08 * sap) - 0.27 * (1.0 - smoothstep(0.014, 0.067, r));

	// Thin saw marks cross the annual rings. Fade them before the
	// distance makes consecutive teeth fall in the same pixel.
	float grain = 1.0 - smoothstep(0.006, 0.028, pixel);
	float saw = 0.0;
	if (grain > 0.0) {
		vec2 cut = vec2(side, dot(p, vec2(-dir.y, dir.x)));
		saw = grain * (noise_at(cut * vec2(18.0, 89.0) + id) - 0.5);
	}
	float cracks = check(p, dir, pixel, chip, 0.04 + 0.69 * seed.x);
	vec2 other = normalize(vec2(dir.y, -dir.x) - dir * (0.35 + 1.8 * seed.y));
	cracks = max(cracks, 0.85 * check(p, other, pixel, chip, 0.26 + 0.66 * seed.z));
	float rind = smoothstep(0.932 - pixel, 0.984 + pixel, edge + chip * 0.061);
	relief = (0.00085 * ring + 0.0013 * saw - 0.0024 * cracks - 0.0018 * rind) * resolved;
	base *= 1.0 + 0.26 * chip + 0.41 * saw;
	return base * (1.0 - 0.91 * cracks) * mix(vec3(1.0), vec3(0.21, 0.16, 0.14), rind);
}

void fragment() {
	vec3 base = pow(COLOR.rgb, vec3(2.2));
	float pixel = max(0.0001, length(fwidth(UV)));
	if (UV.x > 2.0) {
		vec2 fibre = UV * vec2(11.0, 290.0) + COLOR.a * 10.0;
		float streak = noise_at(fibre) - 0.5;
		base *= 1.07 + streak * 0.65 * (1.0 - smoothstep(0.001, 0.006, pixel));
	} else {
		float height;
		base = end_grain(base, UV, pixel, COLOR.a, height);
		// Convert the surface slope back to the cut plane so the relief
		// follows the wood as the camera moves around the stack.
		vec2 dx = dFdx(UV), dy = dFdy(UV);
		float det = dx.x * dy.y - dx.y * dy.x;
		vec2 slope = dFdx(height) * vec2(dy.y, -dy.x) + dFdy(height) * vec2(-dx.y, dx.x);
		slope = clamp(slope * (sign(det) / max(abs(det), 1e-10)), vec2(-0.14), vec2(0.14));
		NORMAL = normalize(NORMAL - slope.x * TANGENT - slope.y * BINORMAL);
	}
	ALBEDO = base;
	ROUGHNESS = 0.86;
	SPECULAR = 0.16;
	vec3 w = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
	vec3 sky = mix(sky_side, w.y > 0.0 ? sky_up : sky_down, abs(w.y));
	IRRADIANCE = vec4(sky * 0.74, 1.0);
	RADIANCE = vec4(sky * 0.36, 1.0);
	FOG = vec4(sky_side * (0.72 - 0.30 * night), 1.0 - exp(-max(length(VERTEX) - 12.0, 0.0) * 0.0045));
}
