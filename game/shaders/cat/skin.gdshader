shader_type spatial;
render_mode cull_back;
// The skin: hidden under the coat nearly everywhere, bare at lids, lips, pads and inside the ears.
#include "res://src/gen/sdf_mesher_lib.gdshaderinc"
#include "life.gdshaderinc"
#include "marks.gdshaderinc"
#include "coat.gdshaderinc"
#include "room.gdshaderinc"
uniform vec3 skin_dark : source_color = vec3(0.17, 0.155, 0.165);
uniform vec3 skin_ear : source_color = vec3(0.435, 0.375, 0.375);
uniform float mouth_open = 0.0;          // behind closed lips it is dark
uniform vec3 skin_mouth : source_color = vec3(0.54, 0.315, 0.32);
varying vec3 rest;
varying vec4 mask;
varying vec4 part;

void vertex() {
	rest = CUSTOM0.xyz;
	mask = COLOR;
	part = CUSTOM1;
	vec3 v = VERTEX, n = NORMAL, t = TANGENT;
	float turn = live(rest, CUSTOM1.x, v, n, t);
	flow(rest, CUSTOM1, v, n, t);
	// The skin lies a little deeper than the coat begins, or it would show through where a joint or a lid bends the coarser coat.
	v -= n * (0.0004 + 0.0012 * min(turn, 0.8)) * smoothstep(0.015, 0.04, mask.r) * CUSTOM1.x;
	v -= n * min(mask.r * 0.009, 0.0014) * smoothstep(0.03, 0.08, mask.r) * (1.0 - CUSTOM1.x);
	// With the jaw at rest, compress the soft rim into the seam.
	if (CUSTOM1.x > 0.5 && jaw_open < 0.08 && rest.z < -0.246 && rest.y < 0.273) {
		vec3 h = vec3(abs(rest.x), rest.yz) * 1000.0 - vec3(0.0, EYE_AT.yz);
		float d = h.y - mouth_line(h);
		float rim = smoothstep(2.15, 0.42, abs(d)) * smoothstep(-12.0, -18.0, h.z) * smoothstep(15.0, 8.0, h.x);
		v -= head_now[1].xyz * (0.00085 * (d + 0.14) * rim * smoothstep(0.08, 0.0, jaw_open));
	}
	VERTEX = v;
	NORMAL = n;
	room = room_light((MODEL_MATRIX * vec4(CUSTOM0.xyz, 1.0)).xyz, normalize(mat3(MODEL_MATRIX) * n));
}

void fragment() {
	if (lens_eats(FRAGCOORD.xy, lens_line(CAMERA_POSITION_WORLD, lens_a, lens_b), 0.46, 0.22, 0.10)) discard;
	vec3 mm = rest * 1000.0, h = mm - vec3(0.0, EYE_AT.yz);
	vec2 open_ = part.x > 0.5 ? bare_at(h) : vec2(0.0);
	// the skin between the lips stretches to a wide pink band when the mouth opens
	vec3 half_ = vec3(abs(h.x), h.yz);
	float lip = part.x > 0.5 && h.y < -8.0 && h.z < 8.0 ? mouth_open * smoothstep(2.0, 0.8, abs(h.y - mouth_line(half_))) * smoothstep(1.0, -0.5, mouth_back(half_)) : 0.0;
	float bald = max(max(open_.x, mask.b), lip);
	float wall = lip * smoothstep(4.0, 11.0, half_.x) * smoothstep(0.02, 0.27, jaw_open);
	// under short hair the skin is hardly darker than the coat, under long hair it is in the shade
	vec3 below, c = coat_color(mm, part, mask.g, mask.a, below);
	c = hair_tone(c, below, part, mask.g, 0.45, 0.5) * mix(0.72, 0.42, smoothstep(0.12, 0.40, mask.r));
	vec3 bare = skin_dark;
	float waterline = 0.0;
	float contact = 0.0;
	float occlusion = 1.0;
	float crease = 0.0;
	float pinna = 0.0;
	if (part.x > 0.5) {
		vec3 eye = half_ - vec3(EYE_AT.x, 0.0, 0.0);
		if (open_.x > 0.0 && h.z < -3.0 && dot(eye, eye) < 225.0) {
			// The dark lid turns into a narrow wet margin next to the cornea.
			vec3 k = eye_space(eye);
			vec2 u = k.xy / max(k.z, 2.0) * 10.5;
			float lower = lid_down(u.x) - u.y;
			float upper = u.y - lid_up(u.x);
			waterline = smoothstep(0.26, 0.02, abs(max(lower, upper) + 0.02)) * open_.x;
			float tear = smoothstep(-4.5, -9.5, u.x);
			bare *= mix(vec3(0.18), vec3(0.91, 0.61, 0.58), waterline);
			bare += vec3(0.018, 0.003, 0.002) * tear;
			occlusion = mix(1.0, 0.63, open_.x);
		}
		if (h.z < -14.0 && half_.x < 9.0 && h.y < -3.0 && h.y > -19.0) {
			contact = smoothstep(1.27, 0.06, nose_border(half_));
			c *= 1.0 - 0.60 * contact;
			bare = mix(bare, vec3(0.045, 0.024, 0.027), smoothstep(0.8, 0.0, nose_solid(h)));
			bare = mix(bare, vec3(0.02, 0.015, 0.015), smoothstep(0.6, 0.1, nostril(half_)));
		}
		// The groove below the nose meets the lip. The upper pad shades
		// a wider strip on the chin when the mouth is closed.
		if (h.z < -11.0 && half_.x < 16.0 && h.y < -10.0 && h.y > -24.0) {
			float seam = h.y - mouth_line(half_);
			float philtrum = smoothstep(1.65, 0.12, half_.x) * smoothstep(-0.4, 0.6, seam);
			float lower = smoothstep(0.4, -0.3, seam);
			float lip_edge = smoothstep(1.8 + lower, 0.36, abs(seam)) * smoothstep(16.0, 8.0, half_.x);
			crease = max(0.90 * philtrum, lip_edge * mix(1.0, 0.42, mouth_open)) * smoothstep(-11.0, -18.0, h.z);
			c *= 1.0 - 0.73 * crease;
			c *= 1.0 - 0.40 * lower * crease;
			bare = mix(bare, mix(skin_dark, c, 0.28), crease * (1.0 - philtrum));
			occlusion *= 1.0 - 0.21 * crease;
		}
		float inside = max(smoothstep(0.3, 0.7, mask.b), lip);
		if (inside > 0.0) {
			float depth = smoothstep(-2.0, -19.0, h.z);
			float side_shade = mix(1.0, 0.22, smoothstep(4.0, 12.0, half_.x));
			vec3 gum = skin_mouth * mix(0.022, 0.48, depth) * side_shade * (0.94 + 0.12 * noise(mm * 0.7));
			gum *= 1.0 - 0.28 * smoothstep(-19.0, -15.0, h.y) * smoothstep(0.2, 0.9, sin(h.z * 2.4 + 0.05 * h.x * h.x)) * smoothstep(8.0, 5.0, abs(h.x));      // ridges of the palate
			gum = mix(gum, skin_dark, max(smoothstep(-19.5, -23.5, h.z), smoothstep(10.0, 16.0, half_.x)) * 0.90);
			// The dark lip rim gives way to warmer skin inside the cheek.
			vec3 lining = skin_mouth * mix(0.035, 0.140, depth) * (0.94 + 0.12 * noise(mm * 1.35));
			gum = mix(gum, mix(skin_dark * 0.38, lining, smoothstep(0.36, 0.90, mask.b)), wall);
			bare = mix(bare, gum * mix(0.07, 1.0, smoothstep(0.0, 0.72, jaw_open)), inside);
		}
		vec3 e = to_ear(vec3(abs(h.x), h.yz));
		// The short nap on the rolled rim scatters the grazing highlight.
		pinna = smoothstep(3.0, 13.0, e.y) * smoothstep(3.0, 0.0, e.z);
		if (open_.y > 0.0) {
			vec2 folds = ear_folds(e.xy);
			// The recess between the folds stays darker than the rim above it.
			float hollow = smoothstep(-2.0, -11.5, e.z);
			float ridge = max(folds.x, folds.y);
			float deep = smoothstep(35.0, 2.0, e.y) * (0.55 + 0.45 * hollow) * (1.0 - 0.56 * ridge);
			float edge = smoothstep(-4.9, -0.75, ear_leaf(e).y + 0.65 * noise(mm * 1.9));
			vec3 ear = skin_ear * mix(vec3(1.11, 0.94, 0.90), vec3(0.23, 0.15, 0.17), deep);
			ear *= 0.92 + 0.09 * ridge + 0.16 * noise(mm * 0.55) + 0.10 * noise(mm * 3.1);
			// Thin skin over cartilage. The vessels fade as they branch towards the tip.
			float path = e.x - 0.15 * e.y - 0.95 * sin(e.y * 0.36) + 0.48 * noise(mm * 0.37);
			float vein = min(abs(path), abs(path + 0.58 * (e.y - 20.0)));
			ear *= 1.0 - vec3(0.04, 0.24, 0.23) * smoothstep(0.60, 0.06, vein) * smoothstep(38.0, 14.0, e.y);
			ear = mix(ear, fur_color * 0.60, edge * 0.92);
			bare = mix(bare, ear, open_.y);
			occlusion = mix(1.0, 0.27, deep * open_.y);
			AO_LIGHT_AFFECT = 0.68;
			BACKLIGHT = vec3(0.19, 0.046, 0.031) * smoothstep(5.0, 19.0, e.y) * (1.0 - edge);
		}
	}
	float naked = max(bald, open_.y);
	ALBEDO = mix(c, bare, naked);
	float oral = max(part.x * smoothstep(0.3, 0.7, mask.b), 0.6 * lip);
	ROUGHNESS = mix(mix(mix(0.95, 0.52, naked), 0.52, oral), 0.90, contact) - 0.24 * waterline;
	SPECULAR = mix(0.35, 0.09, oral) * (1.0 - smoothstep(0.1, 0.6, contact)) + 0.12 * waterline;
	SPECULAR *= 1.0 - 0.95 * crease;
	ROUGHNESS = mix(ROUGHNESS, 0.80, open_.y);
	SPECULAR *= 1.0 - 0.92 * max(pinna, open_.y);
	AO = occlusion * (1.0 - 0.43 * contact);
	if (mm.y < 8.0 && mask.b > 0.0) {
		// Slightly russet skin with fine irregular grain, worn smoother
		// where the pads bear weight. Keep the fur between them matte.
		float grain = noise(mm * 4.7);
		float worn = smoothstep(2.3, 0.4, mm.y + 0.14 * grain);
		vec3 leather = skin_dark + vec3(0.055, 0.028, 0.034);
		leather *= 0.93 + 0.19 * worn + 0.16 * grain + 0.09 * noise(mm * 0.73);
		ALBEDO = mix(c, leather, mask.b);
		ROUGHNESS = mix(0.95, 0.67 - 0.14 * worn + 0.08 * grain, mask.b);
		SPECULAR = mix(0.35, 0.23, mask.b);
	}
	IRRADIANCE = room;
	RADIANCE = room;
	// Blend across the rim where compression makes the normals turn sharply.
	if (crease > 0.0) {
		vec3 snout = mat3(VIEW_MATRIX) * mat3(MODEL_MATRIX) * mat3(head_now) * vec3(h.x * 0.04, -0.36, -1.0);
		NORMAL = normalize(mix(NORMAL, normalize(snout), 0.56 * crease));
	}
	if (wall > 0.0) {
		// The lip seam stretches over a long arc. Shade its lining in head
		// space so that individual triangles don't catch the light.
		vec3 inner = normalize(mat3(VIEW_MATRIX) * mat3(MODEL_MATRIX) * mat3(head_now) * vec3(-h.x, 2.0, -3.3));
		NORMAL = normalize(mix(NORMAL, inner, 0.86 * wall));
		SPECULAR = mix(SPECULAR, 0.05, wall);
	}
}
