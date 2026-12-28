// A cat's eye: clear glass with three coloured blades that turn around its middle, and a few bubbles. Behind them one sees the hall upside down, as through every glass ball.
#include "res://shaders/under/cave.gdshaderinc"
uniform sampler2D close_map : filter_linear_mipmap_anisotropic, repeat_enable;
#ifdef NEAR_GLASS
uniform sampler2D hall_behind : hint_screen_texture, filter_linear, repeat_disable;
#endif
uniform float radius = 0.27;
uniform vec3 inner : source_color = vec3(0.99, 0.74, 0.12);
uniform vec3 outer : source_color = vec3(0.80, 0.16, 0.03);
varying vec3 place;

const int STEPS = 22;

void vertex() { place = VERTEX / radius; }

// Trapped air follows the glass as it rolls. Intersect the refracted
// ray with real beads, so a given bead keeps its depth as the eye moves.
const vec4 AIR_POCKETS[8] = {
	vec4(0.22, 0.56, 0.43, 0.031), vec4(0.243, 0.505, 0.495, 0.012),
	vec4(-0.55, -0.18, 0.485, 0.038), vec4(-0.485, -0.11, 0.59, 0.016),
	vec4(-0.43, -0.078, 0.62, 0.009), vec4(0.37, -0.64, -0.13, 0.023),
	vec4(0.50, 0.14, -0.52, 0.020), vec4(-0.19, 0.36, -0.69, 0.033)
};

void fragment() {
	mat3 own = mat3(MODEL_MATRIX);
	vec3 world = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec3 look = normalize(mat3(INV_VIEW_MATRIX) * VERTEX);
	vec3 n = normalize(mat3(INV_VIEW_MATRIX) * NORMAL);
	vec3 p = normalize(place);
	vec3 d = normalize(refract(look, n, 0.667) * own);          // into the glass, in the space of the ball
	float far = max(-2.0 * dot(p, d), 0.0);
	vec3 light = cave_light(world, vec3(0.0, 1.0, 0.0)) * 0.65 + cave_light(world, vec3(-1.0, 0.0, 0.0)) * 0.35;
	vec3 seen = vec3(0.0);
	float left = 1.0;
	// The ribbons are contained by an ellipsoid. Spend the same 22
	// segments inside it, with endpoints exactly on its curved skin.
	vec3 scale = vec3(1.0 / 0.66, inversesqrt(0.72), 1.0 / 0.66);
	vec3 origin = p * scale, axis = d * scale;
	float inv_len = 1.0 / dot(axis, axis);
	float mid = -dot(origin, axis) * inv_len;
	float span = sqrt(max(mid * mid - (dot(origin, origin) - 1.0) * inv_len, 0.0));
	float part = 2.0 * span / float(STEPS);
	float ribbon_depth = 0.0;
	for (int i = 0; i < STEPS; i++) {
		if (span <= 0.0) break;
		float t = mid - span + part * (float(i) + 0.5);
		vec3 q = p + d * t;
		float r = length(q.xz);
		float wide = 0.66 * sqrt(max(1.0 - q.y * q.y / 0.72, 0.0));          // the blades end in a point above and below

		float turn = mod(atan(q.z, q.x) + q.y * 1.7 + 0.35 * r, TAU / 3.0) - TAU / 6.0;
		float off = r * sin(turn);
		float thick = mix(0.085, 0.030, r / max(wide, 0.01));
		// Integrate the width swept by this ray segment across a ribbon.
		// A fragment-sized random offset used to speckle the clear edges.
		float radial = dot(q.xz, d.xz) / max(r, 0.001);
		float across = (q.x * d.z - q.z * d.x) / max(r, 0.001);
		float speed = radial * sin(turn) + cos(turn) * (across + r * (1.7 * d.y + 0.35 * radial));
		float half_span = max(0.006, 0.5 * part * abs(speed));
		float lo = max(off - half_span, -thick);
		float hi = min(off + half_span, thick);
		float chord = hi - lo;
		if (chord <= 0.0) continue;
		// Sample the centre of the portion that actually crossed the
		// blade. Using the whole segment's centre scallops the cream edge.
		float dt = (0.5 * (lo + hi) - off) * sign(speed) * part / (2.0 * half_span);
		q += d * dt;
		t += dt;
		turn += dt * (across / max(r, 0.001) + 1.7 * d.y + 0.35 * radial);
		float rim = length(q.xz) / max(0.66 * sqrt(max(1.0 - q.y * q.y / 0.72, 0.0)), 0.01);
		float covered = (chord / (2.0 * half_span)) * (1.0 - smoothstep(0.93, 1.0, rim));
		float much = 1.0 - exp(-part * 27.0 * covered);
		float vein = rim + 0.06 * sin(q.y * 17.0 + turn * 5.0);
		vec3 c = mix(inner, outer, smoothstep(0.31, 0.78, vein));
		c = mix(c, inner, 0.42 * (1.0 - smoothstep(0.012, 0.06, abs(vein - 0.754))));
		c = mix(c, vec3(0.96, 0.87, 0.65), smoothstep(0.865, 0.94, rim) * 0.86);
		seen += left * much * c * light * (1.04 - 0.52 * t / max(far, 0.001));
		ribbon_depth += left * much * t;
		left *= 1.0 - much;
	}
	float first_band = ribbon_depth / max(1.0 - left, 0.001);
	vec3 glint = normalize(vec3(-0.42, 0.86, 0.30) * own);
	for (int i = 0; i < AIR_POCKETS.length(); i++) {
		vec3 to_bead = AIR_POCKETS[i].xyz - p;
		float along = dot(to_bead, d);
		vec3 miss = d * along - to_bead;
		float size = AIR_POCKETS[i].w;
		float rr = dot(miss, miss) / (size * size);
		if (rr >= 1.0 || along < 0.0 || along > far) continue;
		vec3 bead_n = miss / size - d * sqrt(1.0 - rr);
		float rim_light = smoothstep(0.38, 0.90, rr) * (1.0 - smoothstep(0.90, 1.0, rr));
		float gleam = pow(max(dot(reflect(d, bead_n), glint), 0.0), 9.0);
		float visible = mix(1.0, left, smoothstep(first_band - 0.03, first_band + 0.03, along));
		seen *= 1.0 - 0.48 * visible * smoothstep(0.43, 0.73, rr);
		seen += visible * light * (0.65 * rim_light + 2.8 * gleam);
	}
	vec3 e = normalize(p + d * far);
	vec3 out_ = refract(d, -e, 1.5);
	if (dot(out_, out_) < 0.01) out_ = reflect(d, -e);
	vec3 exit_point = world + own * (e - p) * radius;
	vec3 ray = normalize(own * out_);
	vec3 hall = cave_mirror(exit_point, ray, 0.065) * 0.40;
#ifdef NEAR_GLASS
	// Project a short distance beyond the rear surface. A ball lens
	// inverts the shelf. Use the hall probe for rays that leave the frame.
	vec4 screen = PROJECTION_MATRIX * (VIEW_MATRIX * vec4(exit_point + ray * radius * 3.6, 1.0));
	vec2 uv = screen.xy * (0.5 / max(screen.w, 0.001)) + 0.5;
	vec2 border = min(uv, 1.0 - uv);
	float valid = smoothstep(0.0, 0.09, min(border.x, border.y)) * smoothstep(0.01, 0.18, screen.w);
	valid *= 1.0 - smoothstep(8.0, 12.0, length(VERTEX));
	hall = mix(hall, textureLod(hall_behind, clamp(uv, vec2(0.0), vec2(1.0)), 0.0).rgb, 0.92 * valid);
#endif
	// A faint green tint accumulates over the longer paths through soda glass.
	hall *= exp(-far * vec3(0.127, 0.040, 0.070));
	float mirror = 0.04 + 0.96 * pow(1.0 - clamp(dot(-look, n), 0.0, 1.0), 5.0);
	// forty years on a shelf: dust on its back, and small chips where it has met others
	vec4 lint = texture(close_map, place.xz * 0.9 + place.y * 0.4), fine = texture(close_map, place.xy * 2.6);
	float dust = smoothstep(0.42, 0.78, lint.r * 0.6 + lint.g * 0.4) * 0.16 + 0.035;
	float chip = smoothstep(0.74, 0.80, fine.r) * 0.35;
	ALBEDO = mix(vec3(0.21, 0.18, 0.15), vec3(0.6), chip) * (dust + chip);
	EMISSION = (hall * left + seen) * (1.0 - mirror) * (1.0 - dust - chip);
	ROUGHNESS = clamp(0.06 + dust * 0.9 + chip, 0.05, 0.8);
	SPECULAR = 0.5;
	IRRADIANCE = vec4(cave_light(world, n), 1.0);
	RADIANCE = vec4(cave_mirror(world, reflect(look, n), 0.08), 1.0);
}
