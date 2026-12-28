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
uniform bool fence_oak = false;
uniform float ground = 0.0;         // 1: this is the snow cover itself, with footprints of wind and glitter
uniform vec4 fence_bounds;           // centre and half extents in the snow plane
uniform vec4 fence_counts;           // pickets along x and z, then spans along x and z
uniform vec4 lots[6];               // centre and local x axis of each neighbour
uniform vec4 walls[6];              // main half extents and the offset to the lower wing
uniform vec4 gates[6];              // centre, doorstep x and direction out into the garden
uniform vec3 gate_size;             // half the opening and the run of a rail
uniform vec2 wing_half;
varying vec3 wp;
varying vec3 wn;
#include "res://shaders/house/snow_contact.gdshaderinc"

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

// The snow grid is too coarse to resolve a row of pickets. Match the
// actual spacing between each pair of posts, including the wider bays.
float fence_shade(vec2 p, float pixel) {
	vec2 q = p - fence_bounds.xy;
	vec2 d = abs(q) - fence_bounds.zw;
	float across = abs(max(d.x, d.y));
	if (across > 0.43) return 0.0;
	bool side = d.x > d.y;
	vec2 counts = side ? fence_counts.yw : fence_counts.xz;
	float half_run = side ? fence_bounds.w : fence_bounds.z;
	float span = 2.0 * half_run / counts.y;
	float u = ((side ? q.y : q.x) + half_run) / span;
	float bay = clamp(floor(u), 0.0, counts.y - 1.0);
	float t = u - bay;
	float count = floor((bay + 1.0) * counts.x / counts.y + 0.5) - floor(bay * counts.x / counts.y + 0.5);
	float v = t * (count + 1.0);
	float edge = abs(v - clamp(floor(v + 0.5), 1.0, count)) * span / (count + 1.0);
	float post = length(vec2(min(abs(t), abs(t - 1.0)) * span, across));
	float foot = length(vec2(max(edge - 0.036, 0.0), across));
	float detail = 1.0 - smoothstep(0.025, 0.075, pixel);
	float board = mix(0.23, 0.42 * (1.0 - smoothstep(0.0, 0.10, foot)), detail);
	return 0.19 * (1.0 - smoothstep(0.0, 0.43, across))
		+ max(board * (1.0 - smoothstep(0.0, 0.11, across)), 0.49 * (1.0 - smoothstep(0.05, 0.23, post)));
}

#ifdef FIR_NEEDLES
// Return the exposed fraction of the spray in alpha, negative outside it.
vec4 fir_colour(vec3 leaf, vec2 uv, float variation, float distance_to_eye, out float tilt) {
	tilt = 0.0;
	float flank = sign(uv.x - 0.5);
	float side = abs(uv.x * 2.0 - 1.0);
	float growth = smoothstep(0.08, 0.96, uv.y + side * 0.29);
	// The tint is constant along a shoot. Stagger the rows on either side.
	float offset = leaf.g * 184.0 + flank * 0.63;
	leaf *= mix(vec3(0.76, 0.83, 0.91), vec3(1.45, 1.32, 1.16), growth);
	leaf *= 0.74 + 0.56 * variation;
	// Older needles spread laterally. The fresh tips sweep further forward.
	vec2 rows = uv.y - side * (vec2(0.13, 0.048) + uv.y * vec2(0.15, 0.09) + side * vec2(0.066, 0.031));
	vec2 pixel = fwidth(rows);
	float span = max(pixel.x, pixel.y);
	float nearby = 1.0 - smoothstep(1.5, 6.0, distance_to_eye);
	// Resolve the envelope of a whole tuft before cutting individual gaps.
	float detail = nearby * (1.0 - smoothstep(0.038, 0.145, span));
	float exposure = 0.0;
	if (detail > 0.0) {
		float tuft = noise(vec2(rows.x * 10.5 + offset, side * 1.35 + offset));
		float mid = 1.0 - smoothstep(0.024, 0.077, span);
		float reach = 0.24 + 0.81 * tuft;
		float ridge = 0.0;
		if (mid > 0.0) {
			float curl = tuft - 0.5;
			float spray = noise(vec2(rows.y * 23.0 + 0.83 * curl, offset + side * 1.48));
			reach = mix(reach, 0.18 + 0.36 * tuft + 0.60 * spray, mid);
			ridge = mid * (spray - 0.5);
			// Each row has its own pitch. Shorter, darker needles below
			// show through between the tapered blades of the upper layer.
			vec2 count = vec2(38.0, 25.0) + fract(offset * 0.71) * vec2(11.0, 8.0);
			float fine = 1.0 - smoothstep(0.24, 0.79, span * count.x);
			if (fine > 0.0) {
				vec2 phase = rows * count + offset + vec2(0.92, -0.53) * curl + (spray - 0.5) * vec2(0.21, 0.43);
				vec2 seed = vec2(hash(vec2(floor(phase.x), 1.0)), hash(vec2(floor(phase.y), 2.0)));
				vec2 across = fract(phase) - 0.5 + (seed - 0.5) * 0.24;
				float width = 0.45 - 0.16 * side;
				vec2 blade = 1.0 - smoothstep(vec2(0.22 * width), vec2(width + 0.05), abs(across));
				vec2 tips = blade * (vec2(0.56, 0.49) + seed * 0.44);
				reach = mix(reach, 0.13 + 0.29 * tuft + 0.77 * max(tips.x, tips.y), fine);
				ridge += fine * (0.95 * tips.x + 0.51 * tips.y - 0.51);
				tilt = flank * detail * fine * dot(across, blade * vec2(0.91, 0.48));
			}
		}
		reach *= 1.0 - 0.74 * smoothstep(0.68, 1.0, uv.y);
		if (side > mix(1.0, max(0.08, reach), detail)) return vec4(0.0, 0.0, 0.0, -1.0);
		exposure = detail * smoothstep(0.10, 0.72, side + 0.20 * growth);
		leaf *= max(0.36, 1.0 + detail * (ridge + 0.73 * (tuft - 0.5)));
		float stem = (1.0 - smoothstep(0.008, 0.045, side)) * (1.0 - uv.y);
		leaf = mix(leaf, vec3(0.061, 0.038, 0.02), stem * mid * detail);
	}
	return vec4(leaf, exposure);
}
#endif

#ifdef SHRUB_LEAVES
// In the spaces between the large folded leaves, show layers of smaller
// leaves on the dark core. Vary their inclination and spacing in each row.
float undergrowth(vec2 p) {
	vec2 id = floor(p);
	vec2 q = fract(p) - 0.5;
	float turn = hash(id);
	q.x += (turn - 0.5) * (q.y + 0.3);
	float radius = abs(q.x) + q.y * q.y * 1.75;
	float face = 1.0 - smoothstep(0.30, 0.53, radius);
	float centre = 1.0 - smoothstep(0.0, 0.045, abs(q.x));
	return face * (0.22 + 0.7 * turn + 0.24 * q.y + 0.19 * centre);
}

// A folded leaf has a cooler heel and a lightly burnished tip. The
// fourth component controls the sheen, and tilt rolls the light across it.
vec4 shrub_colour(vec3 base, vec2 uv, float variation, bool front, out float tilt) {
	vec2 pixel = fwidth(uv);
	float footprint = max(pixel.x, pixel.y);
	tilt = 0.0;
	if (uv.x < 0.0) {
		vec2 p = uv * vec2(14.0, 10.0);
		float fade = 1.0 - smoothstep(0.013, 0.045, footprint);
		p += (variation - 0.5) * vec2(0.68, 0.44);
		float layer = max(undergrowth(p), undergrowth(p + vec2(0.5, 0.52)) * 0.86);
		vec3 core = base * mix(0.68, 0.41 + 0.66 * layer, fade) * (0.80 + 0.40 * variation);
		return vec4(core + vec3(0.002, 0.004, 0.004), 0.0);
	}
	float tip = smoothstep(0.0, 0.92, uv.y);
	vec3 green = base * mix(vec3(0.71, 0.81, 1.03), vec3(1.16, 1.13, 1.23), tip);
	green *= 1.0 + vec3(0.52, 0.19, -0.24) * (variation - 0.5);
	// Pale undersides pick up the blue of the snow.
	if (!front) green = green * vec3(1.17, 1.13, 1.27) + vec3(0.006, 0.011, 0.010);
	float fine = 1.0 - smoothstep(0.014, 0.090, footprint);
	float wax = 0.0;
	if (fine > 0.0) {
		// Stay on the rib at both ends. The broad fold remains visible
		// after the hairline veins have narrowed below a pixel.
		float bow = uv.y * (1.0 - uv.y);
		float x = uv.x - 0.5 + bow * (0.14 * variation - 0.048);
		float across = abs(x);
		float width = mix(0.020, 0.006, tip) + 0.42 * pixel.x;
		float vein = 1.0 - smoothstep(0.0, width, across);
		float row = uv.y - across * (0.43 + 0.30 * uv.y + 0.28 * across);
		float phase = row * (4.25 + row) + 0.15 * sign(x) + 0.46 * variation;
		float rib = 1.0 - smoothstep(0.0, 0.085 + 1.8 * pixel.y, abs(fract(phase + 0.5) - 0.5));
		rib *= smoothstep(0.03, 0.13, row) * (1.0 - smoothstep(0.09, 0.45, across));
		green *= 1.0 + vec3(0.66, 0.41, 0.22) * fine * (vein + 0.28 * rib);
		float fold = 2.0 * smoothstep(-0.075, 0.075, x) - 1.0;
		tilt = fine * fold * (0.085 + 0.28 * across - 0.045 * vein) * (front ? 1.0 : -0.55);
		if (front) wax = fine * (0.57 + 0.29 * variation + 0.54 * bow - 0.28 * vein);
	}
	return vec4(green, wax);
}
#endif

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wn = normalize(mat3(MODEL_MATRIX) * NORMAL);
	// The garden shares one picket mesh. Start a different cut of oak
	// on every board without changing either its grain direction or seed.
	if (fence_oak && COLOR.a > 0.75) UV += tile * fract(vec2(0.75487767, 0.56984029) * float(INSTANCE_ID));
	COLOR.rgb = mix(COLOR.rgb / 12.92, pow((COLOR.rgb + 0.055) / 1.055, vec3(2.4)), step(vec3(0.04045), COLOR.rgb));
}

void fragment() {
	vec3 a = tint.rgb * COLOR.rgb;
	float rough = 0.9;
	float glint = 0.0;
	// Alpha on this opaque oak mesh distinguishes forged metal from wood.
	// The cut nail heads occupy a 10 mm square in the quad's own UVs.
	bool iron = fence_oak && COLOR.a < 0.75;
	if (iron) {
		float patina = noise(vec2(wp.x + wp.z, wp.y) * 110.0);
		a = COLOR.rgb * vec3(0.43, 0.48, 0.54) * (0.76 + 0.48 * patina);
		rough = 0.47 + 0.16 * patina;
		METALLIC = 0.42;
		if (COLOR.a < 0.20) {
			vec2 q = (UV - vec2(0.0047, 0.0051)) * 192.0;
			float w = max(fwidth(q.x), fwidth(q.y));
			float d = max(abs(q.x), abs(q.y));
			float bevel = smoothstep(0.46 - w, 0.92 + w, d);
			float fine = (1.0 - smoothstep(0.45, 1.05, w));
			vec2 side = mix(vec2(q.x, 0.0), vec2(0.0, q.y), smoothstep(-0.14, 0.14, abs(q.y) - abs(q.x)));
			NORMAL = normalize(NORMAL + (TANGENT * side.x + BINORMAL * side.y) * (fine * bevel * 1.3));
			a = mix(vec3(0.101, 0.103, 0.121), vec3(0.041, 0.029, 0.021), bevel) * (0.81 + patina * 0.45);
			rough = 0.38 + bevel * 0.27;
		}
	} else if (abs(COLOR.a - 0.36) < 0.016) {
		// Galvanised guttering. Water leaves long, pale tracks across the
		// much smaller angular crystals. Anchor both to the whole pipe.
		float px = length(fwidth(wp));
		float detail = 1.0 - smoothstep(0.002, 0.019, px);
		float wear = 0.0;
		if (detail > 0.0) {
			vec2 q = vec2(wp.x + 0.82 * wp.z, wp.y + wp.z * 0.39);
			float run = noise(q * vec2(38.0, 2.2));
			vec2 p = vec2(q.x + 0.35 * q.y, q.y - 0.72 * q.x) * 113.0;
			// Irregular islands of zinc instead of a repeating cut pattern.
			float seed = noise(p * 0.59);
			p += vec2(1.75 * seed, 1.1 * noise(p.yx * 0.35));
			float facets = mix(seed, hash(floor(p)), 0.52);
			float crystal = (facets - 0.5) * (1.0 - smoothstep(0.001, 0.006, px));
			wear = detail * (0.14 * (run - 0.5) + 0.15 * crystal);
		}
		float rim = pow(1.0 - clamp(abs(dot(VIEW, NORMAL)), 0.0, 1.0), 3.0);
		a = a * vec3(0.85, 0.98, 1.09) * (0.96 + wear) + 0.038 * rim;
		rough = 0.46 - wear * 0.51;
		METALLIC = 0.49;
	} else if (abs(COLOR.a - 0.28) < 0.016) {
		// The clay profile's unwrapped distance starts at the chimney cap.
		// Soot gathers on the return, and streaks down from the rolled lip.
		float px = length(fwidth(wp));
		float close = 1.0 - smoothstep(0.004, 0.040, px);
		float fire = noise(vec2(wp.x + wp.z, wp.y) * vec2(15.0, 33.0));
		float marks = noise(vec2(wp.x - wp.z * 0.43, wp.y * 0.13) * 56.0);
		float ash = smoothstep(0.35, 0.53, -UV.y + 0.066 * (marks - 0.5));
		float ridges = sin(UV.y * 721.0 + 3.0 * fire) * (1.0 - smoothstep(0.001, 0.005, px));
		a *= (1.0 + close * (0.35 * (fire - 0.5) + 0.085 * (marks - 0.5) + 0.023 * ridges));
		a = mix(a, vec3(0.025, 0.016, 0.014), ash * 0.77);
		rough = 0.84;
	} else if (gain > 0.0) {
		vec2 uv = UV / tile;
		float mottling = 0.0;
		if (tree_bark) {
			// Stretch the plates along the stem. Bend the splits in world
			// space so the bark joins across the back of every ring.
			vec2 p = wp.xz * 5.5 + wp.y * vec2(2.3, -1.7);
			mottling = noise(p);
			uv.x = 0.72 * uv.x + 0.15 * mottling;
			uv.y += 0.095 * mottling + 0.035 * noise(p * 4.5);
		}
		vec4 texel = texture(tex_col, uv);
		vec4 r = texture(tex_relief, uv);
		vec2 s = (r.xy * 2.0 - 1.0) / gain * (1.0 - 0.7 * ground);
		if (tree_bark) {
			// Three repeats around each tile keep the finer splits joined too.
			// Fade the sharp lips into the mipmapped colour on narrow branches.
			vec3 flakes = texture(tex_col, uv * vec2(2.7, 3.0) + vec2(0.48, 0.27)).rgb;
			vec3 ash = mix(vec3(0.10, 0.071, 0.051), vec3(0.22, 0.20, 0.16), mottling);
			vec3 bark = mix(ash, texel.rgb * 0.52 + flakes * 0.70, 0.62);
			vec2 pixel = fwidth(UV);
			float detail = 1.0 - smoothstep(0.0013, 0.007, max(pixel.x, pixel.y));
			if (detail > 0.0) {
				// Relief alpha measures sky exposure. Chips break into the
				// sheltered furrows and leave a pale lip on one raised edge.
				float chip = smoothstep(0.034, 0.14, flakes.r);
				float exposure = r.a + 0.18 * (chip - 0.5);
				float plate = smoothstep(0.24, 0.56, exposure);
				float lip = plate * (1.0 - smoothstep(0.46, 0.69, exposure)) * clamp(0.42 + 2.8 * s.y, 0.0, 1.0);
				float silver = clamp(mottling + 0.65 * texel.a + 0.32 * (chip - 0.5), 0.0, 1.0);
				vec3 face = mix(vec3(0.17, 0.098, 0.058), vec3(0.25, 0.224, 0.19), silver);
				vec3 layer = mix(vec3(0.077, 0.055, 0.039), face, plate);
				layer *= 0.76 + 0.48 * chip;
				bark = mix(bark, layer + texel.rgb * 0.34 + vec3(0.064, 0.058, 0.047) * lip, 0.60 * detail);
				s *= mix(vec2(1.0), vec2(0.92, 1.18), detail);
			}
			texel.rgb = bark;
		}
		a *= texel.rgb;
		NORMAL = normalize(NORMAL + TANGENT * s.x + BINORMAL * s.y);
		rough = r.z;
		if (fence_oak) {
			// Sun-bleached fibres follow the long axis of the cut. The
			// smaller streaks disappear before they can alias in the distance.
			float value = dot(a, vec3(0.299, 0.587, 0.114));
			float detail = 1.0 - smoothstep(0.001, 0.009, fwidth(UV.y));
			float wear = 0.28;
			if (detail > 0.0) {
				float fibres = noise(UV * vec2(3.6, 171.0));
				float wash = noise(UV * vec2(2.4, 19.0));
				wear += detail * (0.32 * (fibres - 0.5) + 0.42 * (wash - 0.5));
			}
			a = mix(a, vec3(0.94, 0.99, 1.04) * (value * 1.16 + 0.013), clamp(wear, 0.0, 0.74));
			rough = mix(rough, 0.86, 0.58);
		}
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
#ifdef FIR_NEEDLES
	float tilt;
	vec4 fir = fir_colour(a, UV, n, length(VERTEX), tilt);
	if (fir.a < 0.0) discard;
	a = fir.rgb;
	NORMAL = normalize(NORMAL + TANGENT * tilt);
	// The pale undersides catch reflected light above the snow. Direct
	// sunlight also passes through the thinner edges of each tuft.
	float underside = 1.0 - smoothstep(-0.65, 0.25, FRONT_FACING ? wn.y : -wn.y);
	a += (a * vec3(0.46, 0.56, 0.73) + vec3(0.004, 0.007, 0.007)) * fir.a * underside;
	BACKLIGHT = a * (0.35 * fir.a);
	cover *= smoothstep(0.47, 0.88, n);
#endif
	a = mix(a, vec3(0.80, 0.84, 0.90), cover);
	if (ground > 0.5) {
		// Wind scours shallow ridges obliquely across the lawn. Break up
		// their crests with the same two scales of grain as the snow cover.
		vec2 p = vec2(0.79 * wp.x + 0.18 * wp.z, 4.6 * wp.z - 1.03 * wp.x);
		p.y += 1.8 * noise(wp.xz * 0.69);
		float drift = noise(p) - 0.5;
		float ridge = smoothstep(-0.22, 0.32, drift);
		vec2 relief = vec2(0.008 * ridge, 0.0014 * (1.0 + ridge) * (n - 0.5));

		// Fade each scale as it becomes unresolved. Convert screen derivatives
		// to slopes in world XZ so the light catches the same side as we turn.
		vec2 dx = dFdx(wp.xz);
		vec2 dy = dFdy(wp.xz);
		float pixel = dot(abs(dx) + abs(dy), vec2(1.0));
		vec2 weight = 1.0 - smoothstep(vec2(0.028, 0.006), vec2(0.13, 0.024), vec2(pixel));
		vec2 dh = vec2(dot(dFdx(relief), weight), dot(dFdy(relief), weight));
		float det = dx.x * dy.y - dx.y * dy.x;
		vec2 slope = dh.x * vec2(dy.y, -dy.x) + dh.y * vec2(-dx.y, dx.x);
		slope = clamp(slope * (sign(det) / max(abs(det), 1e-10)), vec2(-0.12), vec2(0.12));
		NORMAL = normalize(NORMAL - mat3(VIEW_MATRIX) * vec3(slope.x, 0.0, slope.y));

		// Vertex tint retains the soft occlusion in the hollows around trunks.
		a *= COLOR.rgb * (1.0 + 0.095 * drift + 0.025 * (n - 0.5));
		a *= 1.0 - vec3(0.96, 0.88, 0.79) * fence_shade(wp.xz, pixel);
		a *= 1.0 - vec3(1.0, 0.90, 0.74) * max(fir_shade(wp.xz), shrub_shade(wp.xz));
		a *= 1.0 - vec3(1.0, 0.92, 0.80) * paw_shade(wp);
		if (dot(wp.xz, wp.xz) > 256.0) {
			a *= 1.0 - vec3(0.55, 0.49, 0.42) * shelter(wp.xz);
		}
	}
	if (!FRONT_FACING) NORMAL = -NORMAL;
	ALBEDO = a;
	ROUGHNESS = mix(mix(rough, 0.75, cover), 0.30, glint);
	SPECULAR = 0.25 + 0.35 * glint;
#ifdef SHRUB_LEAVES
	float roll;
	vec4 blade = shrub_colour(a, UV, n, FRONT_FACING, roll);
	NORMAL = normalize(NORMAL + TANGENT * roll);
	ALBEDO = blade.rgb;
	SPECULAR = mix(0.11, 0.27, blade.w);
	ROUGHNESS = mix(0.85, 0.46, blade.w);
#endif
	vec3 w = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
	vec3 l = mix(sky_side, w.y > 0.0 ? sky_up * 1.15 : sky_down * 0.8, abs(w.y));
	IRRADIANCE = vec4(l * 0.75 + sky_side * 0.15, 1.0);
	RADIANCE = vec4(l * 0.5, 1.0);
	float d = length(VERTEX);
	FOG = vec4(sky_side * (0.72 - 0.30 * night), 1.0 - exp(-max(d - 12.0, 0.0) * 0.0045));
}
