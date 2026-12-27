shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx, cull_disabled;
// Eight hundred small lost things: coins, buttons, paper clips. They lie in the dust, rise in the column, rattle along the sky, hang still for one breath, and rain. Nothing of it costs the processor anything:
// where each one is follows from the time alone. src/under/storm/bits.gd works out the same places once, to know what each one falls onto.
#include "res://shaders/under/cave.gdshaderinc"
#include "res://shaders/under/storm_way.gdshaderinc"
uniform float now = -10.0;               // seconds since things fall up, slower while they hang still (bits.gd)
uniform float gone = 0.0;                // seconds since they fall down again, below 0: not yet
uniform int kind = 0;                    // 0 coin, 1 button, 2 paper clip
const float FALLS = 8.0;                 // metres per second²
const float KEEPS = 0.30;                // of its speed after a bounce
varying vec3 dye;
varying vec3 spot;
varying float mine;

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
	float runs = s * mix(9.0, 14.0, h3) + 14.0 * exp(-max(s - t1, 0.0));
	r = turn(vec3(cos(runs), 0.0, sin(runs)), lean_) * r;
	float yaw = h4 * 6.28;
	r = r * turn(vec3(0.0, 1.0, 0.0), yaw);
	vec3 q = r * VERTEX * size * seen;
	q.y += lean_ * size * 0.75;
	VERTEX = (inverse(MODEL_MATRIX) * vec4(p + q, 1.0)).xyz;
	NORMAL = normalize(inverse(mat3(MODEL_MATRIX)) * (r * NORMAL));
	if (seen <= 0.0) VERTEX = vec3(0.0 / 0.0);
}

void fragment() {
	vec3 a = dye;
	float metal = 1.0, rough = 0.32, far = length(spot.xz);
	vec3 n = NORMAL;
	if (!FRONT_FACING) n = -n;
	if (kind == 0) {          // a worn head, and dots around the rim
		float th = atan(spot.z, spot.x);
		float dots = smoothstep(0.35, 0.75, sin(th * 40.0)) * smoothstep(0.80, 0.83, far) * smoothstep(0.91, 0.88, far);
		vec2 f = spot.xz * vec2(1.0, sign(spot.y + 0.0001));
		float head = smoothstep(0.03, 0.0, max(length((f - vec2(0.02, 0.10)) * vec2(1.15, 0.92)) - 0.34, -1.0)) + smoothstep(0.03, 0.0, length((f - vec2(0.0, -0.46)) * vec2(0.8, 1.5)) - 0.30);
		a *= mix(0.74, 1.0, clamp(head + dots, 0.0, 1.0));
		rough = mix(0.44, 0.26, clamp(head + dots, 0.0, 1.0));
	}
	else if (kind == 1) {          // four holes
		vec2 c = abs(spot.xz) - vec2(0.21);
		float hole = smoothstep(0.125, 0.105, length(c));
		a = mix(a, a * 0.05, hole);
		a *= mix(0.80, 1.0, smoothstep(0.60, 0.72, far));
		metal = 0.0;
		rough = 0.30 + 0.5 * hole;
	}
	a *= mix(0.8, 1.1, mine);
	ALBEDO = a;
	METALLIC = metal;
	ROUGHNESS = rough;
	SPECULAR = 0.5;
	NORMAL = n;
	vec3 w = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz, wn = normalize(mat3(INV_VIEW_MATRIX) * n);
	IRRADIANCE = vec4(cave_light(w, wn), 1.0);
	RADIANCE = vec4(cave_mirror(w, reflect(normalize(mat3(INV_VIEW_MATRIX) * VERTEX), wn), rough), 1.0);
}
