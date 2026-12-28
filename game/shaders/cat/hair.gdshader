shader_type spatial;
render_mode cull_disabled;
// Single longer hairs that stand out of the coat and make its edge soft. Every hair is a ribbon that turns to the camera.
// All corners of a ribbon carry the data of its root (like the coat). VERTEX_ID tells which corner it is.
#include "res://src/gen/sdf_mesher_lib.gdshaderinc"
#include "life.gdshaderinc"
#include "marks.gdshaderinc"
#include "coat.gdshaderinc"
#include "room.gdshaderinc"
#include "fur_light.gdshaderinc"
uniform sampler3D tufts : filter_linear, repeat_enable;
uniform int points = 1;                   // number of hairs
uniform int rows = 5;                     // cross lines of one ribbon
uniform float tuft_tile = 0.045;
uniform float clump = 0.55;
uniform float lock_round = 0.68;
uniform float thick = 0.000075;           // metres
uniform float amount = 1.0;
const float THIN = 0.33;                  // no ribbon is thinner than this many pixels
varying vec3 tone;
varying vec3 round_n;                     // normal of the lock, view space. NORMAL is turned round on the back of a ribbon
varying vec3 flat_n;                      // normal of the body, view space

void vertex() {
	int corner = VERTEX_ID / points;
	float s = float(corner / 2) / float(rows - 1), side = float(corner % 2) * 2.0 - 1.0;
	vec3 r2 = hash3(CUSTOM0.xyz * 3001.0 + 9.0), mm = CUSTOM0.xyz * 1000.0;
	mat3 m = mat3(MODELVIEW_MATRIX);
	// Hairs thinner than a pixel become fewer, not dimmer, so nothing flickers. This is asked first, because in play most hairs are left out.
	vec3 root = (MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float root_pixel = 2.0 * -root.z / (abs(PROJECTION_MATRIX[1][1]) * VIEWPORT_SIZE.y);
	float fine = thick / (root_pixel * THIN), distant = smoothstep(0.9, 0.3, fine);       // distant: single hairs melt into the coat
	float share = clamp(fine * 1.25, 0.0, 1.0), long_ = COLOR.r * 0.030 * pressed(CUSTOM0.xyz);
	float facing = dot(normalize(m * NORMAL), normalize(-root));
	bool free_ = CUSTOM0.w > 1.5;                                 // tufts and fringe of the ears
	share *= mix(1.0 - 0.75 * smoothstep(0.35, 0.80, facing) * (1.0 - distant), 1.0, free_ ? 1.0 : CUSTOM1.x);      // from near they are needed at the edge only, inside it the coat shows its own
	bool gone = r2.y > amount * share || facing < (free_ ? -0.94 + 0.38 * r2.z : -0.45) || long_ < 0.0006;
	if (!free_ && CUSTOM1.x > 0.5 && !gone) {
		vec3 h = mm - vec3(0.0, EYE_AT.yz);
		vec2 bare = bare_at(h);
		if (max(bare.x, bare.y) > 0.2 || nose_border(h) < 0.9) gone = true;
	}
	if (gone) {
		VERTEX = vec3(0.0 / 0.0);
	} else {
		vec3 r = hash3(CUSTOM0.xyz * 4111.0), v = VERTEX, n = NORMAL, t = TANGENT;
		live(CUSTOM0.xyz, CUSTOM1.x, v, n, t);
		long_ *= flow(CUSTOM0.xyz, CUSTOM1, v, n, t);
		float gap_ = CUSTOM1.y > 0.5 && mm.y < 26.0 ? toe_gap(mm) : 0.0;
		long_ *= free_ ? 0.7 + 0.5 * r.x : (0.86 + 0.24 * r.x) * (1.0 - 0.5 * gap_);
		vec2 a = free_ ? vec2(-0.1, 0.34 + (r.x - 0.5) * 0.44) : rise_of(CUSTOM0.w, CUSTOM1.x) + (r.y - 0.5) * 0.18;
		t = normalize(t + normalize(cross(n, t)) * (r.z - 0.5) * (free_ ? 0.34 : 0.45));
		float h = free_ ? s : mix(mix(0.30, 0.08, CUSTOM1.x), 1.0, s);
		float bend = mix(a.x, a.y, h * 0.5), now = mix(a.x, a.y, h);
		vec3 p = v + (n * sin(bend) + t * cos(bend)) * h * long_;
		vec4 lock_ = vec4(0.0, 0.0, 0.0, 0.5);
		float open_ = 0.0;
		if (free_) {
			// Bend the wisp in the plane of the ear as it leaves the rim.
			// Mirrored ears need opposite signs for the cross product.
			vec3 sweep = cross(n, t) * (COLOR.g - 0.5) * sign(CUSTOM0.x);
			p += sweep * h * h * long_;
			t = normalize(t + sweep * (2.0 * h));
		} else {
			lock_ = lock_at(tufts, CUSTOM0.xyz, normalize(TANGENT), 0.0);
			open_ = parting(lock_, CUSTOM1);
			long_ *= 1.0 - 0.30 * open_;
			p = v + (n * sin(bend) + t * cos(bend)) * h * long_;
			vec3 way = (textureLod(tufts, CUSTOM0.xyz / tuft_tile, 0.0).xyz * 2.0 - 1.0) * 1.6 * tuft_tile / 16.0;
			way -= n * dot(way, n);
			p -= way * clump * h * h * 0.6;
			vec3 to_mid = lock_.xyz - n * dot(lock_.xyz, n);
			p += to_mid * lock_tile / 16.0 * 0.35 * h * h * (1.0 - CUSTOM1.x);       // the tips of a lock come together
		}
		vec4 at = MODELVIEW_MATRIX * vec4(p, 1.0);
		hair = normalize(m * (n * sin(now) + t * cos(now)));
		float pixel = 2.0 * -at.z / (abs(PROJECTION_MATRIX[1][1]) * VIEWPORT_SIZE.y);
		float want = thick * mix(1.0, 0.85, CUSTOM1.x) * (1.0 - 0.75 * s * s);
		float wide = max(want, pixel * (free_ && CUSTOM0.w < 2.5 ? mix(0.79, 0.37, s) : THIN));
		at.xyz += normalize(cross(hair, normalize(-at.xyz))) * side * wide * 0.5;
		VERTEX = (inverse(MODELVIEW_MATRIX) * at).xyz;
		NORMAL = normalize(n - lock_.xyz * lock_round * (1.0 - 0.8 * CUSTOM1.x));
		flat_n = m * n;
		round_n = m * NORMAL;
		cover_ = mix((1.0 - h) * long_ * 1000.0 * 0.7, 3.6, 0.9 * distant * smoothstep(0.15, 0.65, facing));      // as much shade as the coat has there, see "melt" in fur.gdshader
		if (free_) {
			float inner = 1.0 - step(2.5, CUSTOM0.w);
			tone = mix(fur_color, fur_pale, mix(0.25, 0.53, inner)) * (0.61 + 0.56 * r2.x) * mix(0.72, 1.06, s);
			tone *= mix(vec3(1.0), vec3(1.19, 1.02, 0.88), inner);
		} else {
			vec3 below, c = coat_color(mm, CUSTOM1, COLOR.g, COLOR.a, below);
			tone = hair_tone(c, below, CUSTOM1, COLOR.g, 0.35 + 0.65 * h, r2.x);
			tone *= mix(1.0, (0.70 + 0.55 * r2.z) * mix(0.72, 1.12, h), CUSTOM1.x);          // on the face every hair counts
			tone *= mix(0.55, 1.0, CUSTOM1.w) * (1.0 - 0.6 * gap_);
			tone = mix(tone, hair_tone(c, below, CUSTOM1, COLOR.g, 0.8, 0.5) * (0.74 + 0.30 * r2.z), 0.9 * distant);
			tone = lock_tone(tone, below, lock_, open_, CUSTOM1);      // the mean tone of the coat, a little uneven
		}
		tone *= mix(1.0, 0.45, wet);
		if (powder > 0.01 && !free_) tone = mix(tone, SNOW, snow_on(CUSTOM0.xyz, CUSTOM1.x, h, vec2(textureLod(tufts, CUSTOM0.xyz / (tuft_tile * 1.3) + 0.21, 0.0).a, r2.x)));
		room = room_light((MODEL_MATRIX * vec4(CUSTOM0.xyz, 1.0)).xyz, normalize(mat3(MODEL_MATRIX) * n));
	}
}

void fragment() {
	if (lens_eats(FRAGCOORD.xy, lens_line(CAMERA_POSITION_WORLD, lens_a, lens_b), 0.46, 0.22, 0.10)) discard;
	ALBEDO = tone;
	AO = exp(-cover_ * 0.08);
	AO_LIGHT_AFFECT = 0.0;
	IRRADIANCE = soft_light(room, normalize(round_n), normalize(flat_n), VIEW, mat3(VIEW_MATRIX) * vec3(0.0, 1.0, 0.0));
	RADIANCE = room;
	ROUGHNESS = 0.8;
	SPECULAR = 0.25;
	LIGHT_VERTEX = VERTEX + normalize(flat_n) * 0.006;
	if (!FRONT_FACING) NORMAL = -NORMAL;
}
