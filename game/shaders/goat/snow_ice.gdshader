shader_type spatial;
// A dark bevel keeps the bench ice visible against snow. Light coming
// through the gaps in the rail catches the long flutes of frozen water.
render_mode blend_mix, depth_draw_opaque, cull_back, specular_schlick_ggx, shadows_disabled;
global uniform vec3 sky_up;
global uniform vec3 sky_side;
global uniform vec3 sky_down;
varying vec3 flow;

void vertex() {
	// Each drop runs from 0 to -1 before scaling. Follow the bent mesh
	// through a shake or a fall and wrap the flutes across the UV seam.
	flow = vec3(TANGENT.xz + 0.53 * VERTEX.xz, -VERTEX.y);
}

// A few flecks of air under the broad shoulder. Fade them out as soon
// as the gaps are too small to resolve from the ramp.
float bubbles(vec2 p) {
	vec2 cell = floor(p);
	vec3 h = fract(cell.xyx * vec3(0.1031, 0.1030, 0.0973));
	h += dot(h, h.yzx + 33.33);
	vec3 r = fract((h.xxy + h.yzz) * h.zyx);
	vec2 q = fract(p) - (0.23 + 0.54 * r.xy);
	float px = length(fwidth(p));
	float fleck = 1.0 - smoothstep(0.042, 0.10 + 0.34 * px, length(q));
	return fleck * smoothstep(0.68, 0.98, r.z) * (1.0 - smoothstep(0.12, 0.34, px));
}

void fragment() {
	float drop = flow.z;
	float run = dot(flow.xy, vec2(0.84, -0.54));
	float wave = sin(11.0 * drop + 4.5 * flow.x);
	float phase = 12.5 * run + 0.76 * wave;
	float flute = sin(phase);
	float ridge = sin(32.0 * drop + 4.0 * flow.y + 1.8 * wave);
	float detail = 1.0 - smoothstep(0.7, 2.8, fwidth(phase));
	float air = bubbles(vec2(6.0 * run, 26.0 * drop + wave)) * (1.0 - smoothstep(0.46, 0.80, drop));
	float frost = 1.0 - smoothstep(0.01, 0.17 + 0.08 * wave, drop);
	NORMAL = normalize(NORMAL + detail * (TANGENT * (0.15 * flute) + BINORMAL * (0.105 * ridge)));
	float edge = 1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	float rim = smoothstep(0.10, 0.68, edge);
	vec3 through = mat3(INV_VIEW_MATRIX) * refract(-VIEW, NORMAL, 0.76);
	vec3 sky = mix(sky_side, through.y > 0.0 ? sky_up : sky_down, abs(through.y));
	vec3 ray = mat3(INV_VIEW_MATRIX) * reflect(-VIEW, NORMAL);
	float gap = abs(dot(ray.xz, vec2(0.88, -0.475)));
	float flash = detail * (1.0 - smoothstep(0.025, 0.17, gap)) * (0.74 + 0.26 * ridge);
	ALBEDO = vec3(0.023, 0.047, 0.072) + vec3(0.18 * frost + 0.53 * air);
	ROUGHNESS = 0.075 + 0.16 * frost + 0.11 * air;
	SPECULAR = 0.70;
	IRRADIANCE = vec4(sky_side * 0.4, 1.0);
	RADIANCE = vec4(mix(sky_side, sky_up, 0.4), 1.0);
	vec3 core = sky * (0.37 + 0.11 * flute * detail + 0.14 * frost);
	EMISSION = mix(core, sky * vec3(0.085, 0.21, 0.33), rim) + sky_side * (1.18 * flash + 1.45 * air);
	ALPHA = mix(0.32, 0.93, rim) + (1.0 - rim) * (0.25 * frost + 0.24 * flash + 0.17 * air);
}
