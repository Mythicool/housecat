shader_type spatial;
render_mode specular_disabled;
// Velvet for a cat, seen from the height of its nose: a dense pile that lies in a direction. Who looks into it sees it dark, who sees the flanks of the fibres sees it bright, and whatever slides over it leaves a stroke.
// top: the tufted upper side, lifted by velvet_form(). Without it the mesh is as it is: sides, slide, buttons.
// It asks cave_sun() itself in its light(), so close.gd leaves it alone (it looks for the word cave_here).
// strokes (written by welcome/velvet.gd): red and green say where the tips point to (x and z of the world, 0.5 = upright), blue how freshly somebody has gone over it.
#include "res://shaders/under/cave.gdshaderinc"
#include "res://shaders/under/velvet_shape.gdshaderinc"
// No uniform or varying may have the name of a local variable in an include (deep, high, out_): Godot would write the uniform there.
uniform bool top = false;
uniform sampler2D strokes : filter_linear, repeat_disable, hint_default_black;
uniform sampler2D pile_map : filter_linear_mipmap_anisotropic, repeat_enable;          // velvet_pile.gdshaderinc
uniform sampler2D close_map : filter_linear_mipmap_anisotropic, repeat_enable;          // lint, see close.gd
uniform vec4 cloth_deep : source_color = vec4(0.050, 0.078, 0.058, 1.0);          // between the fibres
uniform vec4 cloth_tint : source_color = vec4(0.235, 0.345, 0.190, 1.0);
uniform vec4 cloth_pale : source_color = vec4(0.560, 0.610, 0.440, 1.0);          // their flanks against the light
uniform float cloth_high = 0.010;             // how long the pile is, metres
uniform float cloth_dust = 0.5;
const float PILE_TILE = 0.20;
varying vec3 place;
varying vec3 face;
varying vec3 pile;                      // where the fibres point, view space
varying float sun_here;
varying float open;                     // 0 in a fold .. 1

void vertex() {
	place = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	face = normalize(mat3(MODEL_MATRIX) * NORMAL);
	if (top) {
		const float e = 0.012;
		float y = velvet_cut(place.xz, 0.07).x, x = velvet_cut(place.xz + vec2(e, 0.0), 0.07).x, z = velvet_cut(place.xz + vec2(0.0, e), 0.07).x;
		VERTEX.y += y;
		place.y += y;
		face = normalize(vec3(y - x, e, y - z));
		NORMAL = normalize(face * mat3(MODEL_MATRIX));
	}
}

void fragment() {
	vec3 v = normalize(CAMERA_POSITION_WORLD - place);
	float far = distance(CAMERA_POSITION_WORLD, place);
	vec3 n = normalize(face);
	vec4 form = vec4(0.0, 1.0, 1.0, 1.0);
	if (top) {
		// the mesh knows the pillows, the pixel knows the folds and the gathers
		float e = clamp(far * 0.0011, 0.003, 0.03);
		form = velvet_form(place.xz);
		n = normalize(vec3(form.x - velvet_form(place.xz + vec2(e, 0.0)).x, e, form.x - velvet_form(place.xz + vec2(0.0, e)).x));
	}
	vec4 slow = texture(pile_map, place.xz * 0.61 + 0.3), wide = texture(pile_map, place.zx * 0.19 + 0.1);
	vec4 s = texture(strokes, (place.xz - VELVET_MID) / (VELVET_HALF * 2.0) + 0.5);
	float level = smoothstep(0.35, 0.75, n.y);          // on the sides nobody walks, there it hangs down
	vec2 lay = (s.rg * 2.0 - 1.0) * level;
	lay += (vec2(slow.g, wide.g) - 0.5) * 0.36 * (1.0 - 0.6 * s.b);
	vec3 way = vec3(lay.x, -0.34 * (1.0 - level), lay.y);
	vec3 p = normalize(n + way * 0.95);

	// From near one follows the line of sight down between the fibres until it meets one of them
	float near = smoothstep(2.6, 0.8, far) * level;
	float h = 0.80, tone = 0.62;
	if (near > 0.01) {
		vec3 d = -v;
		float down = max(dot(v, n), 0.16);
		vec2 slide = (d.xz + n.xz * dot(v, n)) / down * cloth_high;
		float px = far * 2.0 / (abs(PROJECTION_MATRIX[1][1]) * VIEWPORT_SIZE.y);
		float lod = max(log2(px / sqrt(down) / PILE_TILE * 1024.0) - 0.5, 0.0);
		int steps = int(mix(11.0, 6.0, clamp(down * 1.4 + lod * 0.2, 0.0, 1.0)));
		float was_h = 1.0, was_t = 0.0;
		vec2 q = place.xz;
		for (int i = 0; i < steps; i++) {
			h = 1.0 - (float(i) + 0.4) / float(steps);
			q = place.xz + slide * (1.0 - h) - lay * h * h * cloth_high * 0.9;
			float tall = textureLod(pile_map, q / PILE_TILE, lod).a;
			if (tall >= h) {
				float f = clamp((was_h - was_t) / max((was_h - was_t) + (tall - h), 1e-4), 0.0, 1.0);
				h = mix(was_h, h, f);
				break;
			}
			was_h = h;
			was_t = tall;
		}
		q = place.xz + slide * (1.0 - h) - lay * h * h * cloth_high * 0.9;
		tone = textureLod(pile_map, q / PILE_TILE, lod).r;
	}
	float tip = mix(0.80, h, near);          // 0 at the root, 1 at the tip
	tone = mix(0.62, tone, near);

	// into the pile, or against its flanks
	float into = clamp(dot(v, p), 0.0, 1.0);
	float flank = 1.0 - into * into;
	float graze = pow(1.0 - clamp(dot(v, n), 0.0, 1.0), 4.0);
	vec3 a = mix(cloth_deep.rgb, cloth_tint.rgb, smoothstep(0.02, 0.85, flank));
	a = mix(a, cloth_pale.rgb, 0.60 * pow(flank, 5.0) * (0.45 + 0.55 * graze) + 0.16 * s.b * flank * flank);
	a *= mix(0.55, 1.16, smoothstep(0.30, 0.95, tip)) * mix(0.80, 1.16, tone) * mix(0.90, 1.08, wide.g);
	// where nobody has gone for years dust lies on the tips, and lint
	vec4 lint = texture(close_map, place.xz / 0.55 + place.y * 0.3), veil = texture(close_map, place.zx / 3.1);
	float lies = cloth_dust * (1.0 - 0.85 * s.b) * smoothstep(0.2, 0.9, n.y) * (0.20 + 0.55 * smoothstep(0.35, 0.8, veil.g) + 0.55 * smoothstep(0.55, 0.9, lint.r));
	lies = max(lies, 0.8 * smoothstep(0.72, 0.95, lint.r) * cloth_dust * level);
	a = mix(a, vec3(0.215, 0.195, 0.160) * mix(0.6, 1.1, lint.r), clamp(lies, 0.0, 0.62));
	open = smoothstep(0.0, 0.075, form.y) * smoothstep(0.045, 0.135, form.z);
	a *= mix(0.42, 1.0, open);
	float below = dents[7].z > 0.0 ? smoothstep(0.02, 0.62, distance(place.xz, dents[7].xy)) : 1.0;          // the great ball of yarn keeps the light away from where it stands
	open *= mix(0.15, 1.0, below);
	a *= mix(0.45, 1.0, below);

	ALBEDO = a;
	NORMAL = normalize(mat3(VIEW_MATRIX) * n);
	pile = normalize(mat3(VIEW_MATRIX) * p);
	ROUGHNESS = 1.0;
#ifdef CAVE_KNOWN
	sun_here = cave_sun(place, 0.0);
#else
	sun_here = 1.0;
#endif
	// light that comes from beyond brushes through the tips towards the eye
	vec3 beyond = normalize(vec3(-v.x, 0.35, -v.z));
	vec3 all = cave_light(place + n * 0.05, normalize(mix(n, p, 0.5)));
	all = mix(all, cave_light(place + n * 0.05, beyond) * 1.35, 0.65 * pow(flank, 2.0) * smoothstep(0.75, 0.15, dot(v, n)));
	IRRADIANCE = vec4(all * mix(0.30, 1.0, open), 1.0);
	RADIANCE = vec4(0.0, 0.0, 0.0, 1.0);
}

void light() {
	float here = ATTENUATION * (LIGHT_IS_DIRECTIONAL ? sun_here : 1.0);
	float nl = clamp((dot(NORMAL, LIGHT) + 0.10) / 1.10, 0.0, 1.0) * here;
	if (nl > 0.0) {
		float lp = dot(LIGHT, pile), vp = dot(VIEW, pile);
		float across = sqrt(max(1.0 - lp * lp, 0.0));
		DIFFUSE_LIGHT += nl * (0.40 + 0.75 * across) * mix(0.55, 1.0, open) * LIGHT_COLOR / PI;
		// tips glow where neither the light nor the eye looks along them
		vec3 h = normalize(VIEW + LIGHT);
		float hp = dot(h, pile), s = sqrt(max(1.0 - hp * hp, 0.0));
		float nv = clamp(vp, 0.05, 1.0), l2 = clamp(lp, 0.05, 1.0);
		SPECULAR_LIGHT += (ALBEDO * 0.8 + cloth_pale.rgb * 0.10) * 4.9 * pow(s, 2.9) / TAU / (4.0 * (l2 + nv - l2 * nv)) * nl * LIGHT_COLOR / PI;
	}
}
