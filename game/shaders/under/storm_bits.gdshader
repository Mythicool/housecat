shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx, cull_disabled;
// Eight hundred small lost things: coins, buttons, paper clips. They lie in the dust, rise in the column, rattle along the sky, hang still for one breath, and rain. Nothing of it costs the processor anything:
// where each one is follows from the time alone. src/under/storm/bits.gd works out the same places once, to know what each one falls onto.
#include "res://shaders/under/cave.gdshaderinc"
#include "res://shaders/under/storm_way.gdshaderinc"
uniform float now = -10.0;               // seconds since things fall up, slower while they hang still (bits.gd)
uniform float gone = 0.0;                // seconds since they fall down again, below 0: not yet
uniform int kind = 0;                    // 0 coin, 1 button, 2 paper clip
uniform sampler2D close_map : filter_linear_mipmap_anisotropic, repeat_enable;
const float FALLS = 8.0;                 // metres per second²
const float KEEPS = 0.30;                // of its speed after a bounce
varying vec3 dye;
varying vec3 spot;
varying float mine;
varying flat float size_hint;

// Whole numbers, because bits.gd needs the same ones
float dice(uint n) {
	uint x = n * 747796405u + 2891336453u;
	x = ((x >> 16u) ^ x) * 277803737u;
	x = (x >> 16u) ^ x;
	return float(x % 10000u) / 10000.0;
}

mat3 turn(vec3 a, float w) {
	float s = sin(w), c = cos(w), o = 1.0 - c;
	return mat3(vec3(o * a.x * a.x + c, o * a.x * a.y + a.z * s, o * a.z * a.x - a.y * s), vec3(o * a.x * a.y - a.z * s, o * a.y * a.y + c, o * a.y * a.z + a.x * s), vec3(o * a.z * a.x + a.y * s, o * a.y * a.z - a.x * s, o * a.z * a.z + c));
}

void vertex() {
	// the instance: MODEL_MATRIX[3] where it lay, its scale the size. CUSTOM: second in which it is taken, seconds that it follows, height of what it falls onto, its number
	vec3 from = MODEL_MATRIX[3].xyz;
	float size = length(MODEL_MATRIX[1].xyz);
	size_hint = size;
	float taken = INSTANCE_CUSTOM.x, follows = INSTANCE_CUSTOM.y, land = INSTANCE_CUSTOM.z;
	uint no = uint(INSTANCE_CUSTOM.w + 0.5);
	float h1 = dice(no), h2 = dice(no + 3000u), h3 = dice(no + 11000u), h4 = dice(no + 23000u);
	mine = h1;
	dye = COLOR.rgb;
	spot = VERTEX;
	float t = min(now, WAY_LONG + 1.0), age = t - taken;
	vec2 off = from.xz - way_lean(taken, 0.5);
	float along = clamp(age, 0.0, follows);
	float up = smoothstep(0.0, mix(2.4, 5.0, h2), age);
	float y = mix(from.y, way_top(from.x), up);
	float w = along * mix(1.1, 2.4, h3);
	vec2 o = mat2(vec2(cos(w), sin(w)), vec2(-sin(w), cos(w))) * off * mix(1.0, 0.55, sin(min(up, 1.0) * 3.14159));
	vec2 xz = mix(from.xz, way_lean(taken + along, y) + o, smoothstep(0.0, 0.7, age));
	float roof = way_top(xz.x) - h4 * 0.5;
	y = mix(from.y, roof, up * up * (3.0 - 2.0 * up));
	y -= abs(sin(t * mix(5.0, 9.0, h1) + h2 * 30.0)) * 0.30 * up * smoothstep(WAY_LONG + 0.5, WAY_LONG, t);          // it rattles
	vec3 p = vec3(xz.x, y, xz.y);
	float seen = smoothstep(-0.9, -0.2, age);
	// down again. The late ones make it ring for a long time
	float late = h1 < 0.72 ? h3 * 1.3 : (h1 < 0.95 ? 1.0 + h3 * 3.6 : 4.0 + h3 * 4.5);
	float high = max(y - land, 0.01), t1 = sqrt(2.0 * high / FALLS), s = gone - late;
	float spins = mix(3.0, 8.0, h2) * (h4 < 0.5 ? -1.0 : 1.0);
	float ends = WAY_LONG + 1.0 + t1;
	float a = spins * (ends - (now + max(s, 0.0)));
	vec3 axis = normalize(vec3(h1 - 0.5, 0.12, h3 - 0.5) + 1e-3);
	float lean_ = 0.0;
	if (s > 0.0) {
		float v = FALLS * t1, left = s;
		if (left < t1) p.y = y - 0.5 * FALLS * left * left;
		else {
			left -= t1;
			p.y = land;
			a = 0.0;
			lean_ = 0.55 * exp(-left * 1.7);
			for (int i = 0; i < 3; i++) {
				v *= KEEPS;
				float d = 2.0 * v / FALLS;
				if (left < d) {
					p.y = land + v * left - 0.5 * FALLS * left * left;
					a = spins * 1.4 * (d - left);
					break;
				}
				left -= d;
			}
			float w2 = min(s - t1, 1.4);
			p.xz += (vec2(h2, h4) - 0.5) * 0.5 * w2 * (1.4 - 0.5 * w2);
		}
	}
	mat3 r = turn(axis, a);
	// it comes to rest like a coin on a table: the rim runs round, faster and flatter
	if (lean_ > 0.0) {
		float runs = s * mix(9.0, 14.0, h3) + 14.0 * exp(-max(s - t1, 0.0));
		r = turn(vec3(cos(runs), 0.0, sin(runs)), lean_) * r;
	}
	float yaw = h4 * 6.28;
	r = r * turn(vec3(0.0, 1.0, 0.0), yaw);
	vec3 q = r * VERTEX * size * seen;
	q.y += lean_ * size * 0.75;
	// bits.gd::_write only translates and scales uniformly. Work in
	// offsets from that origin to keep the small edges of the clips.
	VERTEX = (p - from + q) / size;
	NORMAL = r * NORMAL;
	if (seen <= 0.0) VERTEX = vec3(0.0 / 0.0);
}

// Small change from the vacuum bag. The holes in the buttons are open.
// Sample fine wear once, in the object's own coordinates as it tumbles.
float line_dist(vec2 p, vec2 a, vec2 b) {
	vec2 d = b - a;
	return length(p - a - d * clamp(dot(p - a, d) / dot(d, d), 0.0, 1.0));
}

float stamp(vec2 p, float die) {
	vec2 q = vec2(abs(p.x), p.y);
	if (die < 0.36) {
		// The cat's eyes and whiskers are cut into the raised face.
		float face = length((q - vec2(0.0, 0.055)) * vec2(0.87, 1.06)) - 0.42;
		float ear = max(max(0.053 - q.x - 0.86 * (q.y + 0.19), q.x - 0.44 - 0.13 * q.y), -q.y - 0.98 * q.x - 0.072);
		face = min(face, max(ear, q.y + 0.06));
		float eye = length((q - vec2(0.194, 0.016)) * vec2(0.90, 1.42)) - 0.078;
		float nose = max(abs(q.y - 0.16) - 0.043, q.x + q.y - 0.21);
		float whisker = min(line_dist(q, vec2(0.20, 0.16), vec2(0.54, 0.11)), line_dist(q, vec2(0.19, 0.23), vec2(0.49, 0.31)));
		return max(face, -min(min(eye, nose), whisker - 0.021));
	}
	if (die < 0.72) {
		// Broad cushion and four toes.
		float pad = length((q - vec2(0.105, 0.235)) * vec2(0.88, 1.10)) - 0.217;
		pad = min(pad, length(p - vec2(0.0, 0.122)) - 0.185);
		float toe = length((q - vec2(0.155, -0.284)) * vec2(1.25, 0.91)) - 0.15;
		float outer = length((q - vec2(0.411, -0.050)) * vec2(1.22, 0.91)) - 0.131;
		return min(pad, min(toe, outer));
	}
	float moon = max(length(p) - 0.505, 0.44 - length(p - vec2(0.177, -0.108)));
	vec2 star = abs(p - vec2(0.28, -0.18));
	return min(moon, max(star.x, star.y) * 0.34 + min(star.x, star.y) - 0.087);
}

void fragment() {
	vec3 a = dye;
	float metal = 0.96, rough = 0.32, radius = length(spot.xz);
	vec3 n = normalize(NORMAL);
	if (!FRONT_FACING) n = -n;
	float aa = max(0.002, 0.55 * length(fwidth(spot)));
	float fine = 1.0 - smoothstep(0.035, 0.145, aa);
	float height = 0.0;
	vec2 wear = texture(close_map, spot.xz * 0.68 + vec2(mine * 7.0, mine)).rg - 0.5;
	if (kind == 0) {
		float angle = atan(spot.z, spot.x + 0.000001);
		float high = 0.45;
		if (fine > 0.0) {
			if (radius > 0.962) {
				float teeth = 0.5 + 0.5 * cos(angle * 74.0);
				high = mix(0.67, 0.27 + teeth * 0.73, 1.0 - smoothstep(0.012, 0.042, aa));
				height = high * 0.014;
			} else {
				vec2 cell = vec2(radius - 0.815, (fract(angle * 40.0 / TAU) - 0.5) * 0.128);
				float d = min(abs(radius - 0.708) - 0.014, length(cell) - 0.037);
				if (radius < 0.66) d = min(d, stamp(spot.xz, mine));
				high = max(1.0 - smoothstep(-aa, aa, d), smoothstep(0.862, 0.906, radius));
				height = 0.019 * (1.0 - smoothstep(-0.023 - aa, 0.023 + aa, d));
			}
		}
		float polish = clamp(mix(0.48, high, fine) + wear.x * 0.69 + 0.13 * mine, 0.0, 1.0);
		a *= mix(0.35, 1.08, polish);
		rough = 0.54 - 0.26 * polish;
		metal = 0.75 + 0.21 * polish;
	} else if (kind == 1) {
		float aperture = length(abs(spot.xz) - vec2(0.21));
		float rolled = 1.0 - smoothstep(0.008, 0.028 + aa, abs(aperture - 0.132));
		float inlay = 1.0 - smoothstep(0.007, 0.016 + aa, abs(radius - 0.867));
		float inner = smoothstep(0.101, 0.139 + aa, aperture);
		float ripple = sin(spot.x * 7.0 + spot.z * 4.0 + wear.x * 2.2 + mine * 9.0);
		float pearl = smoothstep(0.37, 0.97, ripple) * fine;
		a *= mix(0.32, 0.86 + 0.17 * pearl, inner);
		a += vec3(0.048, 0.033, 0.018) * (pearl + rolled * 0.7) * inner;
		a *= 1.0 - 0.38 * inlay * fine;
		height = rolled * 0.012 - 0.008 * inlay;
		metal = 0.0;
		rough = 0.26 + 0.28 * (1.0 - inner) + 0.07 * pearl;
	}
	if (kind != 2) {
		vec3 dx = dFdx(VERTEX), dy = dFdy(VERTEX);
		vec3 tx = cross(dy, n), ty = cross(n, dx);
		float det = dot(dx, tx);
		float h = height * size_hint * fine;
		vec3 g = (dFdx(h) * tx + dFdy(h) * ty) * sign(det) / max(abs(det), 1e-10);
		n = normalize(n - g / max(1.0, length(g) / 1.25));
	}
	a *= mix(0.86, 1.06, mine);
	rough = clamp(rough + 0.16 * wear.y, 0.18, 0.86);
	ALBEDO = a;
	METALLIC = metal;
	ROUGHNESS = rough;
	SPECULAR = 0.5;
	NORMAL = n;
	vec3 w = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz, wn = normalize(mat3(INV_VIEW_MATRIX) * n);
	IRRADIANCE = vec4(cave_light(w, wn), 1.0);
	RADIANCE = vec4(cave_mirror(w, reflect(normalize(mat3(INV_VIEW_MATRIX) * VERTEX), wn), rough), 1.0);
}
