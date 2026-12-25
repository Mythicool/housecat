shader_type spatial;
// Something that nobody can see: it only bends the picture behind it, like hot air that runs along the wall. WallSigns moves it. MODEL_MATRIX: its place, x is the way it runs, times half its length, y half its height.
// INSTANCE_CUSTOM: x how strong, y a number of its own, z 0 = it runs, 1 = a ring of pressed air, w age of the ring 0 .. 1
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled, skip_vertex_transform;
uniform sampler2D screen : hint_screen_texture, repeat_disable, filter_linear;
uniform float sense = 0.0;                // the cat listens: a pale edge
global uniform float game_time;
varying flat vec4 it;
varying flat float high;                  // half its height on the screen, 1 = the whole picture

void vertex() {
	it = INSTANCE_CUSTOM;
	vec3 eye = (VIEW_MATRIX * vec4(MODEL_MATRIX[3].xyz, 1.0)).xyz;
	vec3 run = mat3(VIEW_MATRIX) * MODEL_MATRIX[0].xyz;
	float tall = length(MODEL_MATRIX[1].xyz);
	float flat_part = length(run.xy);
	vec2 along = flat_part > 0.0001 ? run.xy / flat_part : vec2(1.0, 0.0);
	vec2 c = (UV - 0.5) * 2.0;
	eye.xy += along * c.x * max(flat_part, tall) + vec2(-along.y, along.x) * c.y * tall;
	high = tall * PROJECTION_MATRIX[1][1] / max(-eye.z, 0.05) * 0.5;
	VERTEX = eye;
	NORMAL = vec3(0.0, 0.0, 1.0);
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float t = game_time;
	vec2 bend;
	float shine;
	float edge = 1.0 - smoothstep(0.55, 1.0, r);
	if (it.z < 0.5) {
		float legs = sin(p.x * 15.0 - t * 41.0 + it.y * 9.0);
		float back = sin(p.x * 5.0 + p.y * 7.0 + t * 19.0 + it.y * 5.0);
		bend = vec2(legs * 0.55 + back * 0.45, back * 0.8 - legs * 0.5) * 0.50 * edge * it.x;
		shine = (legs * 0.05 + back * 0.05) * edge * it.x + sense * it.x * smoothstep(0.45, 0.62, r) * edge * 0.16;
	} else {
		float d = (r - mix(0.15, 0.92, it.w)) / 0.13;
		float ring = exp(-d * d) * (1.0 - it.w);
		bend = (r > 0.001 ? p / r : vec2(0.0)) * -d * ring * 0.42 * it.x;          // more, and the skirting board looks like wax
		shine = -d * ring * 0.12 * it.x;
	}
	bend *= high * vec2(VIEWPORT_SIZE.y / VIEWPORT_SIZE.x, 1.0);
	ALBEDO = textureLod(screen, clamp(SCREEN_UV + bend, vec2(0.002), vec2(0.998)), 0.0).rgb * (1.0 + shine);
	ALPHA = smoothstep(1.0, 0.9, r) * clamp(it.x * 4.0, 0.0, 1.0);
}
