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

float check(vec2 p, vec2 dir, float pixel, float chip) {
	float d = dot(p, dir);
	float v = dot(p, vec2(dir.y, -dir.x));
	float w = max(0.0, d + 0.1) * 0.027;
	float crack = 1.0 - smoothstep(0.0, w + pixel, abs(v + chip * 0.053 + 0.024 * sin(9.0 * d)));
	return smoothstep(0.06, 0.39, d) * crack * min(1.0, 0.022 / pixel);
}

vec3 end_grain(vec3 base, vec2 uv, float pixel, float id) {
	vec2 p = uv * vec2(1.0, 1.05) + 0.05 * (id - 0.5);
	float chip = noise_at(p * 8.0 + id * 16.0) - 0.5;
	float r = length(p) + 0.036 * sin(p.x * 4.2 + id * 6.0) + chip * 0.024;
	float age = r * (8.0 + id * 6.0) + 0.28 * sin(15.0 * r);
	float rings = smoothstep(0.26, 0.97, cos(TAU * age)) * (1.0 - smoothstep(0.018, 0.077, pixel));
	float rough_cut = noise_at(p * vec2(19.0, 96.0) + id) - 0.5;
	float fibre = rough_cut * (1.0 - smoothstep(0.008, 0.045, pixel));
	vec2 dir = vec2(cos(TAU * id), sin(TAU * id));
	float cracks = max(check(p, dir, pixel, chip), 0.74 * check(p, -dir.yx, pixel, chip));
	base *= (0.81 + 0.22 * smoothstep(0.35, 0.72, r) + 0.20 * chip + 0.35 * fibre);
	base *= 1.0 - 0.38 * rings - 0.15 * exp(-r * r * 128.0);
	float rind = smoothstep(0.927 - pixel, 0.976 + pixel, length(uv) + chip * 0.036);
	return base * (1.0 - 0.94 * cracks) * mix(vec3(1.0), vec3(0.22, 0.18, 0.15), rind);
}

void fragment() {
	vec3 base = pow(COLOR.rgb, vec3(2.2));
	float pixel = max(0.0001, length(fwidth(UV)));
	if (UV.x > 2.0) {
		vec2 fibre = UV * vec2(11.0, 290.0) + COLOR.a * 10.0;
		float streak = noise_at(fibre) - 0.5;
		base *= 1.07 + streak * 0.65 * (1.0 - smoothstep(0.001, 0.006, pixel));
	} else {
		base = end_grain(base, UV, pixel, COLOR.a);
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
