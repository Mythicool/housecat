shader_type spatial;
// Everything in the garden: light from the sky, snow on all upper sides, haze with distance. Cheap, because it is only seen through glass.
render_mode diffuse_lambert, specular_schlick_ggx;
global uniform vec3 sky_up;
global uniform vec3 sky_side;
global uniform vec3 sky_down;
global uniform float night;
uniform vec4 tint : source_color = vec4(1.0);
uniform sampler2D tex_col : source_color, filter_linear_mipmap, repeat_enable, hint_default_white;
uniform sampler2D tex_relief : filter_linear_mipmap, repeat_enable;
uniform vec2 tile = vec2(1.0);
uniform float gain = 0.0;
uniform float snow = 1.0;           // how much snow lies on it
uniform float boards = 0.0;         // height of the wall boards in metres, 0 = none
uniform bool tree_bark = false;
uniform float ground = 0.0;         // 1: this is the snow cover itself, with footprints of wind and glitter
uniform vec4 lots[6];               // centre and local x axis of each neighbour
uniform vec4 walls[6];              // main half extents and the offset to the lower wing
uniform vec4 gates[6];              // centre, doorstep x and direction out into the garden
uniform vec3 gate_size;             // half the opening and the run of a rail
uniform vec2 wing_half;
varying vec3 wp;
varying vec3 wn;

float hash(vec2 p) { uvec2 q = uvec2(ivec2(p) + 65536); uint n = q.x * 1597334677u ^ q.y * 3812015801u; n = n * 1664525u + 1013904223u; n ^= n >> 16u; n *= 1664525u; return float(n ^ (n >> 15u)) / 4294967295.0; }
float noise(vec2 p) { vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f); return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y); }

// Snow close to a wall sees less of the sky, even when the sun is behind
// clouds. Use the actual two footprints so the shade turns both corners.
float shelter(vec2 p) {
	for (int i = 0; i < lots.length(); i++) {
		vec4 lot = lots[i];
		vec2 d = p - lot.xy;
		if (dot(d, d) > 196.0) continue;
		vec2 q = vec2(dot(d, lot.zw), dot(d, vec2(-lot.w, lot.z)));
		vec4 wall = walls[i];
		vec2 a = max(abs(q) - wall.xy, vec2(0.0));
		vec2 b = max(abs(q - wall.zw) - wing_half, vec2(0.0));
		vec4 g = gates[i];
		vec2 step_edge = max(abs(vec2(q.x - g.z, q.y * g.w - wall.y - 0.60)) - vec2(0.90, 0.60), vec2(0.0));
		float gap = sqrt(min(min(dot(a, a), dot(b, b)), dot(step_edge, step_edge)));
		float wall_shade = exp2(-2.2 * gap) * (1.0 - smoothstep(1.1, 2.4, gap));
		// A low picket fence only shades a narrow strip. The solid posts
		// at either end cast a deeper patch right against their feet.
		vec2 rail = gate_size.yz;
		vec2 r = vec2(abs(q.x - g.x) - gate_size.x, (q.y - g.y) * g.w);
		float t = clamp(dot(r, rail) / dot(rail, rail), 0.0, 1.0);
		float post = min(length(r), length(r - rail));
		float fence = 0.46 * (1.0 - smoothstep(0.0, 0.48, length(r - t * rail)));
		return max(wall_shade, fence + 0.5 * (1.0 - smoothstep(0.06, 0.36, post)));
	}
	return 0.0;
}

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wn = normalize(mat3(MODEL_MATRIX) * NORMAL);
	COLOR.rgb = mix(COLOR.rgb / 12.92, pow((COLOR.rgb + 0.055) / 1.055, vec3(2.4)), step(vec3(0.04045), COLOR.rgb));
}

void fragment() {
	vec3 a = tint.rgb * COLOR.rgb;
	float rough = 0.9;
	float glint = 0.0;
	if (gain > 0.0) {
		vec2 uv = UV / tile;
		float mottling = 0.0;
		if (tree_bark) {
			// Break up the repeating rows of plates without opening a UV seam.
			// The first coordinate follows the stem, the second circles it.
			vec2 p = wp.xz * 5.5 + wp.y * vec2(2.3, -1.7);
			mottling = noise(p);
			uv += vec2(0.19 * mottling, 0.105 * mottling + 0.03 * noise(p * 4.5));
		}
		vec4 texel = texture(tex_col, uv);
		if (tree_bark) {
			// Fine flakes interrupt the dark furrows. An integer number of
			// repeats around each ring keeps even the smaller scales joined.
			vec3 flakes = texture(tex_col, uv * vec2(2.7, 2.0) + vec2(0.48, 0.27)).rgb;
			vec3 ash = mix(vec3(0.10, 0.071, 0.051), vec3(0.22, 0.20, 0.16), mottling);
			texel.rgb = mix(ash, texel.rgb * 0.52 + flakes * 0.70, 0.62);
		}
		a *= texel.rgb;
		vec4 r = texture(tex_relief, uv);
		vec2 s = (r.xy * 2.0 - 1.0) / gain * (1.0 - 0.7 * ground);
		NORMAL = normalize(NORMAL + TANGENT * s.x + BINORMAL * s.y);
		rough = r.z;
		if (ground > 0.5) {
			// Only resolved crystals catch a sharp highlight. Fade their mask
			// into the snow's satin finish before the specks become subpixel.
			glint = smoothstep(0.12, 0.72, texel.a) * (1.0 - smoothstep(0.002, 0.008, fwidth(wp.x) + fwidth(wp.z)));
		}
	}
	if (boards > 0.0) {
		float b = fract(wp.y / boards), w = fwidth(wp.y) / boards;
		a *= mix(1.0, 0.62 + 0.38 * smoothstep(0.0, 0.10 + w, b) - 0.06 * b, clamp(0.35 / max(w, 1e-4) - 0.4, 0.0, 1.0));
	}
	float n = noise(wp.xz * 9.0 + wp.y * 3.0) * 0.6 + noise(wp.xz * 31.0 + wp.y * 11.0) * 0.4;
	float cover = max(smoothstep(0.42, 0.62, wn.y + (n - 0.5) * 0.5) * snow, ground);
	a = mix(a, vec3(0.80, 0.84, 0.90), cover);
	if (ground > 0.5) {
		// Wind scours shallow, broken ridges across the open snow.
		vec2 p = wp.xz * vec2(0.72, 4.6);
		p.y += 1.8 * noise(wp.xz * 0.69);
		float drift = noise(p) - 0.5;
		// Vertex tint retains the soft occlusion in the hollows around trunks.
		a *= COLOR.rgb * (1.0 + 0.095 * drift + 0.025 * (n - 0.5));
		if (dot(wp.xz, wp.xz) > 256.0) {
			a *= 1.0 - vec3(0.55, 0.49, 0.42) * shelter(wp.xz);
		}
	}
	if (!FRONT_FACING) NORMAL = -NORMAL;
	ALBEDO = a;
	ROUGHNESS = mix(mix(rough, 0.75, cover), 0.30, glint);
	SPECULAR = 0.25 + 0.35 * glint;
	vec3 w = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
	vec3 l = mix(sky_side, w.y > 0.0 ? sky_up * 1.15 : sky_down * 0.8, abs(w.y));
	IRRADIANCE = vec4(l * 0.75 + sky_side * 0.15, 1.0);
	RADIANCE = vec4(l * 0.5, 1.0);
	float d = length(VERTEX);
	FOG = vec4(sky_side * (0.72 - 0.30 * night), 1.0 - exp(-max(d - 12.0, 0.0) * 0.0045));
}
