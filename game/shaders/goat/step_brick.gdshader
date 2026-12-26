shader_type spatial;
render_mode diffuse_lambert, specular_schlick_ggx;

// Brick and lime under the two flagstones. Both risers share one material.
global uniform vec3 sky_up;
global uniform vec3 sky_side;
global uniform vec3 sky_down;
global uniform float night;

float kiln(vec2 cell) {
	vec3 p = fract(cell.xyx * vec3(0.1031, 0.1030, 0.0973));
	p += dot(p, p.yzx + 33.33);
	return fract((p.x + p.y) * p.z);
}

float grain(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f *= f * (3.0 - 2.0 * f);
	return mix(mix(kiln(i), kiln(i + vec2(1, 0)), f.x),
			mix(kiln(i + vec2(0, 1)), kiln(i + vec2(1.0)), f.x), f.y) - 0.5;
}

void fragment() {
	// A stretcher on the front shows its short end on the return.
	// Skip the joint at the bend and continue with the same fired colour.
	float count = 7.0 + COLOR.a;
	float row = step(1.0, UV.y);
	float corner = abs(UV.x) - 0.5 * count;
	float u = UV.x + 0.5 * (count + row - sign(UV.x) * smoothstep(-0.38, 0.38, corner));
	float fired = kiln(vec2(floor(u), row + 3.0 * COLOR.a) + 17.0);
	vec2 pitch = vec2(0.206, 0.070 + 0.006 * COLOR.a);
	vec2 p = pitch * UV;
	float pixel = max(0.0006, 0.55 * length(fwidth(p)));
	float stain = grain(p * vec2(12, 26));
	float drag = grain(p * vec2(48, 143)) * (1.0 - smoothstep(0.003, 0.012, pixel));
	float grit = grain(p * 462.0) * (1.0 - smoothstep(0.001, 0.004, pixel));

	// Rounded edges and slightly uneven pointing, about 8 mm wide.
	vec2 local = (vec2(fract(u), UV.y - row) - 0.5) * pitch;
	vec2 gap = pitch * 0.5 - abs(local);
	float joint = 0.004 + 0.0022 * stain + 0.0015 * drag + 0.001 * grit;
	vec2 bevel = max(vec2(joint + 0.005) - gap, vec2(0.0));
	float edge = 0.005 - length(bevel);
	float clay = smoothstep(-pixel, pixel, edge);
	float lip = smoothstep(-0.003, 0.001, edge) * (1.0 - smoothstep(0.001, 0.005, edge));
	vec2 tilt = sign(local) * bevel * (65.0 * lip / (1.0 + pixel * 320.0));
	vec3 up = VIEW_MATRIX[1].xyz;
	NORMAL = normalize(NORMAL + tilt.x * cross(up, NORMAL) - tilt.y * up);

	// Splashback along the bottom and a narrow shadow under the cap.
	float wet = smoothstep(1.38, 2.0, UV.y + 0.26 * stain + 0.10 * drag);
	vec3 earth = mix(vec3(0.075, 0.015, 0.009), vec3(0.145, 0.042, 0.022), fired);
	vec3 lime = vec3(0.157, 0.139, 0.115) * (1.0 + 0.27 * grit);
	vec3 base = mix(lime, earth, clay) * (1.0 + 0.28 * stain + 0.19 * drag + 0.17 * grit);
	ALBEDO = base * (1.0 - 0.20 * wet - 0.09 * lip) * mix(0.66, 1.0, smoothstep(0.0, 0.27, UV.y));
	ROUGHNESS = 0.91 - 0.22 * wet;
	SPECULAR = 0.21;
	vec3 w = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
	vec3 sky = mix(sky_side, w.y > 0.0 ? sky_up * 1.15 : sky_down * 0.8, abs(w.y));
	IRRADIANCE = vec4(sky * 0.75 + sky_side * 0.15, 1.0);
	RADIANCE = vec4(sky * 0.5, 1.0);
	FOG = vec4(sky_side * (0.72 - 0.30 * night), 1.0 - exp(-max(length(VERTEX) - 12.0, 0.0) * 0.0045));
}
