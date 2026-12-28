shader_type spatial;
// The deep snow of the porch. SnowField writes one height for every 2.5 cm, everything finer is made here: ripples of the wind, crumbs where somebody went, blue light in the depth, and glitter.
render_mode specular_disabled, cull_back;
global uniform vec3 sky_up;
global uniform vec3 sky_side;
global uniform vec3 sky_down;
global uniform float night;
uniform sampler2D high : filter_linear, repeat_disable;
uniform sampler2D untouched : filter_linear, repeat_disable;
uniform sampler2D deck_contact : filter_linear, repeat_disable, hint_default_black;
uniform vec2 cells = vec2(200.0);
uniform float cell = 0.025;
uniform bool join_lawn = false;
varying vec3 wp;
varying float lawn;
varying float bank;
varying vec3 lawn_normal;
varying float depth;
varying float deck_shade;

float hash(vec2 p) { uvec2 q = uvec2(ivec2(p) + 65536); uint n = q.x * 1597334677u ^ q.y * 3812015801u; n = n * 1664525u + 1013904223u; n ^= n >> 16u; n *= 1664525u; return float(n ^ (n >> 15u)) / 4294967295.0; }
// Reuse the four values for the height and its exact derivatives. This
// avoids four separate height probes per octave when shading the ripples.
vec3 relief(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	vec2 df = 6.0 * f * (1.0 - f);
	f = f * f * (3.0 - 2.0 * f);
	float a = hash(i), b = hash(i + vec2(1, 0));
	float c = hash(i + vec2(0, 1)), d = hash(i + vec2(1, 1));
	float lo = mix(a, b, f.x), hi = mix(c, d, f.x);
	return vec3(df * vec2(mix(b - a, d - c, f.y), hi - lo), mix(lo, hi, f.y));
}

float noise(vec2 p) { return relief(p).z; }

// Use vertical layers as well as XZ. Looking straight into a cut, grains
// on the steep wall should be as round as those on the floor of the print.
vec4 powder(vec3 p) {
	vec2 layer = vec2(17.0, 83.0);
	vec2 q = p.xz + floor(p.y) * layer;
	vec3 lo = relief(q), hi = relief(q + layer);
	float h = fract(p.y);
	vec3 v = mix(lo, hi, h * h * (3.0 - 2.0 * h));
	return vec4(v.x, (hi.z - lo.z) * (6.0 * h * (1.0 - h)), v.y, v.z - 0.5);
}

// what the wind has drawn into it, metres
float ripple(vec2 p) { return 0.020 * (noise(p * 2.3) - 0.5) + 0.010 * (noise(p * 6.1 + 7.0) - 0.5) + 0.0035 * (noise(p * 17.0 + 3.0) - 0.5); }
float crumbs(vec2 p) { return 0.014 * (noise(p * 38.0) - 0.4) + 0.008 * (noise(p * 83.0 + 5.0) - 0.4); }

// Filter the displacement only, so the untouched sill, bank and heap retain
// their exact shape. Three linear samples at -1.25, 0, +1.25 per axis give
// five weights (1, 3, 4, 3, 1) across the grid.
float dent(vec2 uv) {
	return textureLod(untouched, uv, 0.0).r - textureLod(high, uv, 0.0).r;
}

float settle(vec2 uv, float centre) {
	vec2 e = 1.25 / cells;
	float total = centre;
	float deepest = centre;
	for (int j = -1; j <= 1; j++) {
		for (int i = -1; i <= 1; i++) {
			if (i == 0 && j == 0) continue;
			float d = dent(uv + vec2(float(i), float(j)) * e);
			total += d;
			deepest = max(deepest, d);
		}
	}

	// Let the unsupported lip fall into the cut. The kicked-up rim rises
	// up to 30 mm and can sit one cell beyond the trench. Round its crest
	// even there, but keep the bed under the paws and the taller heaps.
	float cut = smoothstep(0.001, 0.017, deepest);
	float crest = smoothstep(0.002, 0.018, -centre);
	float blend = max(cut, 0.90 * crest) * smoothstep(-0.055, -0.030, centre);
	float fill = 0.003 * (1.0 - smoothstep(0.04, 0.12, centre));
	return centre + blend * clamp(total / 9.0 - centre, -fill, mix(0.014, 0.045, cut));
}

void vertex() {
	vec2 p = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
	float base = textureLod(untouched, UV, 0.0).r;
	depth = settle(UV, base - textureLod(high, UV, 0.0).r);
	float w = smoothstep(0.004, 0.05, abs(depth));
	float top = base - depth + mix(ripple(p), crumbs(p) * 0.6, w);
	lawn = 0.0;
	bank = 0.0;
	lawn_normal = NORMAL;
	if (join_lawn) {
		// The outer three sides of the field run 65 cm past the rail.
		// Ease the last few cm down into the lawn, below the walkable deck.
		vec2 edge = (min(vec2(UV.x, 1.0), 1.0 - UV) * cells - 0.5) * cell;
		float inset = min(edge.x, edge.y);
		// Wind reaches over the lip of the bank, then dies away inside the rail.
		bank = 1.0 - smoothstep(0.55, 0.78, inset);
		float apron = 1.0 - smoothstep(0.19, 0.34, inset);
		float above = top - VERTEX.y;
		lawn = apron * (1.0 - smoothstep(0.025, 0.145, above));
		top -= apron * max(above + 0.005, 0.0) * (1.0 - smoothstep(-0.012, 0.14, above));
		// Even the highest ripple or kicked-up lip must end under the crust.
		top = mix(min(top, VERTEX.y - 0.014), top, smoothstep(0.025, 0.10, inset));
	}
	// The map has exactly one sample at each snow vertex. Let the shade
	// fall away as the outer edge joins the lawn or the cat digs down.
	deck_shade = textureLod(deck_contact, UV, 0.0).r * (1.0 - lawn)
		* (1.0 - smoothstep(0.025, 0.105, depth));
	VERTEX.y = top;
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	NORMAL = vec3(0.0, 1.0, 0.0);
}

void fragment() {
	vec2 e = 1.0 / cells;
	// a wide filter for the big shape, so that no cell can be seen
	float a = textureLod(high, UV + e * vec2(-1.0, -1.0), 0.0).r, b = textureLod(high, UV + e * vec2(0.0, -1.0), 0.0).r, c = textureLod(high, UV + e * vec2(1.0, -1.0), 0.0).r;
	float d = textureLod(high, UV + e * vec2(-1.0, 0.0), 0.0).r, f = textureLod(high, UV + e * vec2(1.0, 0.0), 0.0).r;
	float g = textureLod(high, UV + e * vec2(-1.0, 1.0), 0.0).r, h = textureLod(high, UV + e * vec2(0.0, 1.0), 0.0).r, i = textureLod(high, UV + e * vec2(1.0, 1.0), 0.0).r;
	vec2 slope = vec2((c + 2.0 * f + i) - (a + 2.0 * d + g), (g + 2.0 * h + i) - (a + 2.0 * b + c)) / (8.0 * cell);
	float here = textureLod(high, UV, 0.0).r;
	float w = smoothstep(0.004, 0.05, abs(depth));
	// Both rings measure the lost skylight. Reuse the inner ring to
	// soften the change in slope between successive paw strikes.
	float round_ = 0.0;
	vec2 broad = vec2(0.0);
	for (int k = 0; k < 8; k++) {
		float t = float(k) * 0.7853982;
		vec2 dir = vec2(cos(t), sin(t));
		float rise = textureLod(high, UV + e * dir * 3.2, 0.0).r - here;
		broad += dir * rise;
		round_ += max(rise, 0.0) + max(textureLod(high, UV + e * dir * 7.0, 0.0).r - here, 0.0) * 0.6;
	}
	float pit = clamp(round_ / 8.0 / 0.16, 0.0, 1.0) * (1.0 - lawn);
	float cut = smoothstep(0.002, 0.024, depth) * (1.0 - lawn);
	float wall = smoothstep(0.32, 1.75, length(slope)) * cut;
	slope = mix(slope, broad / (4.0 * 3.2 * cell), 0.40 * wall);

	vec3 footprint = fwidth(wp);
	float pixel = length(footprint);
	vec2 p = wp.xz;
	vec2 wind = relief(p * 2.3).xy * (0.020 * 2.3)
		+ relief(p * 6.1 + 7.0).xy * (0.010 * 6.1)
		+ relief(p * 17.0 + 3.0).xy * (0.0035 * 17.0);
	slope += wind * (1.0 - w);
	vec3 n = normalize(vec3(-slope.x, 1.0, -slope.y));
	float close = 1.0 - smoothstep(0.8, 5.0, length(VERTEX));
	float loose = 0.0;
	if (close > 0.0) {
		float fine = 1.0 - smoothstep(0.001, 0.004, pixel);
		vec3 grit = powder(wp * 420.0).xyz * (0.14 * fine);
		float disturbed = smoothstep(0.002, 0.024, abs(depth));
		if (disturbed > 0.0) {
			// Break up the walls with loose clumps. The cat has pressed
			// the same snow down into a smoother, denser bed underfoot.
			vec4 clump = powder(wp * 36.0) * (1.0 - smoothstep(0.014, 0.043, pixel));
			vec4 flake = powder(wp * 125.0 + 4.7) * (1.0 - smoothstep(0.003, 0.012, pixel));
			float strength = disturbed * (0.56 + 0.44 * wall);
			grit += strength * (0.23 * clump.xyz + 0.18 * flake.xyz);
			loose = strength * (0.20 * clump.w + 0.15 * flake.w);
		}
		n = normalize(n - close * (grit - dot(n, grit) * n));
	}
	n = normalize(mix(n, lawn_normal, lawn));
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
	ALBEDO = mix(vec3(0.80, 0.84, 0.90), vec3(0.70, 0.79, 0.92), pit * 0.8);
	ALBEDO *= 1.0 - vec3(1.0, 0.90, 0.74) * deck_shade;
	ALBEDO *= 1.0 + loose * close * (1.0 - lawn) - vec3(0.085, 0.057, 0.026) * (cut - wall);
	if (bank > 0.0) {
		// Continue outdoor.gdshader's wind pattern up the bank, yielding to tracks.
		float face = (bank - lawn) * (1.0 - w);
		vec2 q = vec2(0.79 * wp.x + 0.18 * wp.z, 4.6 * wp.z - 1.03 * wp.x);
		q.y += 1.8 * noise(wp.xz * 0.69);
		float flecks = noise(wp.xz * 9.0 + wp.y * 3.0) * 0.6 + noise(wp.xz * 31.0 + wp.y * 11.0) * 0.4;
		float drift = noise(q) - 0.5;
		ALBEDO *= 1.0 + (lawn + face) * (0.095 * drift + 0.025 * (flecks - 0.5));
		// Shallow scoops follow the fall of the snow. Filter out narrow
		// ridges at grazing angles before they can break into dots.
		float detail = 1.0 - smoothstep(0.35, 0.95, dot(footprint, vec3(4.0, 8.0, 14.0)));
		float ridge = noise(vec2(wp.x * 3.4, q.y * 2.7 - wp.y * 8.0)) - 0.5;
		// Cool the steeper face below the rail, keeping the crest light.
		float scoop = 0.16 + 0.12 * (1.0 - n.y) - 0.17 * drift - 0.22 * detail * ridge;
		ALBEDO *= 1.0 - vec3(1.0, 0.84, 0.63) * face * scoop;
	}
	vec3 l = mix(sky_side, n.y > 0.0 ? sky_up * 1.15 : sky_down * 0.8, abs(n.y)) * 0.75 + sky_side * 0.15;
	IRRADIANCE = vec4(l * mix(vec3(1.0), vec3(0.42, 0.52, 0.66), pit), 1.0);
	RADIANCE = vec4(0.0);
	ROUGHNESS = 0.9;
}

// light goes a little way into the snow, so there is no hard edge between day and shadow. Some crystals happen to face the eye.
void light() {
	float nl = dot(NORMAL, LIGHT);
	float soft = clamp((nl + 0.22) / 1.22, 0.0, 1.0);
	float wrapped = 0.90 * soft * soft * mix(1.0, 1.0 / max(soft, 0.05), 0.75);
	DIFFUSE_LIGHT += mix(wrapped, max(nl, 0.0), lawn) * ATTENUATION * LIGHT_COLOR / PI;
	vec3 at = floor(wp * 260.0);
	float one = hash(at.xz + at.y * 17.0);
	if (one > 0.985) {
		vec3 way = normalize(vec3(hash(at.xz * 1.7 + 3.0), hash(at.xz * 2.3 + 9.0), hash(at.zx * 1.3 + 5.0)) * 2.0 - 1.0 + NORMAL * 1.2);
		float hit = max(dot(way, normalize(LIGHT + VIEW)), 0.0);
		SPECULAR_LIGHT += pow(hit, 90.0) * 3.0 * ATTENUATION * LIGHT_COLOR * max(nl, 0.0);
	}
}
