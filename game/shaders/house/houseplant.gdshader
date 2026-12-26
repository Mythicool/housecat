shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
#include "res://shaders/house/gi.gdshaderinc"

// The leaf mesh stores its species in the tint's alpha byte. UV.y runs
// along the main vein, UV.x spans the blade on both sides of a fold.
varying vec3 mm;

void vertex() {
	COLOR.rgb = pow((COLOR.rgb + 0.055) / 1.055, vec3(2.4));
	mm = VERTEX * 1000.0;
}

float random_cell(vec2 p) {
	vec3 a = fract(p.xyx * vec3(0.1031, 0.1030, 0.0973));
	a += dot(a, a.yzx + 33.33);
	return fract((a.x + a.y) * a.z);
}

float field(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f *= f * (3.0 - 2.0 * f);
	return mix(mix(random_cell(i), random_cell(i + vec2(1.0, 0.0)), f.x),
			mix(random_cell(i + vec2(0.0, 1.0)), random_cell(i + vec2(1.0)), f.x), f.y);
}

// Scattered oval markings on the plump lower part of the aloe blade.
float freckles(vec2 q, float aa) {
	vec2 cell = floor(q);
	vec2 centre = vec2(random_cell(cell), random_cell(cell + vec2(1.3, 7.0)));
	float radius = 0.10 + centre.y * 0.12;
	vec2 a = (fract(q) - 0.26 - 0.48 * centre) * vec2(0.86, 1.53);
	return (1.0 - smoothstep(radius - aa, radius + aa, length(a))) * step(0.23, centre.x);
}

void fragment() {
	if (!FRONT_FACING) NORMAL = -NORMAL;
	vec3 flat_n = NORMAL;
	vec3 leaf = COLOR.rgb;
	vec2 uv = UV;
	float id = COLOR.a;
	float u = abs(uv.x - 0.5) * 2.0;
	float t = uv.y;
	float fine = 1.0 - smoothstep(0.28, 1.85, length(fwidth(mm)));
	float aa = max(0.0001, length(fwidth(uv)));
	float vein_focus = 1.0 - smoothstep(0.013, 0.088, aa);
	float wax = 0.48;
	float thin = 0.11;
	vec2 grain = mm.xy + vec2(0.53, -0.65) * mm.z;
	float bloom = field(0.25 * grain) - 0.5;
	float pores = (field(1.78 * grain) - 0.5) * fine;
	vec2 relief = vec2(pores, bloom) * 0.084;
	if (id > 0.70) {
		// The rosettes have a dusty blue coating rubbed away near the tips.
		thin = 0.044;
		if (id > 0.90) {
			float marks = freckles(uv * vec2(4.0, 20.0), clamp(aa * 5.0, 0.015, 0.31));
			marks *= 1.0 - smoothstep(0.4, 0.93, t);
			leaf = mix(leaf, vec3(0.56, 0.64, 0.31), 0.46 * marks * vein_focus);
			float seam = smoothstep(0.89, 1.0, u);
			leaf = mix(leaf, vec3(0.45, 0.53, 0.17), seam * 0.46);
			leaf *= 0.68 + 0.40 * t + 0.17 * u;
			wax = 0.35;
		} else {
			float edge = max(smoothstep(0.84, 1.0, u) * t, smoothstep(0.84, 1.0, t));
			float chalk = (1.0 - edge) * (0.19 + 0.13 * bloom) * smoothstep(0.12, 0.75, t);
			leaf = mix(leaf, vec3(0.38, 0.52, 0.54), chalk);
			leaf = mix(leaf, vec3(0.50, 0.132, 0.092), edge * 0.56);
			leaf *= 0.58 + 0.56 * t;
			wax = 0.61;
		}
	} else if (id > 0.1) {
		float mid = 1.0 - smoothstep(0.0, 0.023 + 0.078 * (1.0 - t) + aa, u);
		float ribs = 0.0;
		if (id > 0.5) {
			float fork = fract(5.5 * t - 0.85 * u + 0.5);
			ribs = (1.0 - smoothstep(0.0, 0.10 + aa, abs(fork - 0.5))) * 0.60;
			leaf *= 0.79 + 0.26 * t + 0.13 * u;
			thin = 0.21;
		} else if (id > 0.30) {
			// A palmate fork for ivy, with finer branches parallel to the margins.
			float fork = abs(u - 2.15 * t + 0.045 * bloom);
			float twig = abs(fract((t - 0.18 * u) * 4.7 + 0.5) - 0.5);
			ribs = max(1.0 - smoothstep(0.0, 0.068 + aa, fork),
					0.40 * (1.0 - smoothstep(0.0, 0.085 + aa, twig)));
			leaf = mix(leaf, vec3(0.55, 0.60, 0.29), 0.34 * smoothstep(0.86, 1.01, u + 0.10 * bloom));
		} else {
			// Pothos variegation bends with the side veins.
			float arc = t - 0.27 * u - 0.13 * u * u;
			float fleck = field(vec2(uv.x * 8.0, arc * 13.0)) + 0.19 * bloom;
			float gold = smoothstep(0.63, 0.89, fleck);
			leaf = mix(leaf, vec3(0.46, 0.56, 0.094), 0.65 * gold);
			ribs = 0.58 * (1.0 - smoothstep(0.0, 0.084 + aa, abs(fract(arc * 6.0 + 0.5) - 0.5)));
			wax = 0.37;
		}
		float visible = max(mid, ribs * (1.0 - u * u)) * vein_focus;
		leaf = mix(leaf, vec3(0.39, 0.52, 0.14), visible * 0.47);
		relief.x += (uv.x - 0.5) * 0.17 * visible;
	} else {
		leaf *= 0.85 + 0.19 * t;
	}
	ALBEDO = leaf * (1.0 + bloom * 0.18 + pores * 0.13);
	NORMAL = normalize(NORMAL + relief.x * TANGENT + relief.y * BINORMAL);
	BACKLIGHT = ALBEDO * thin;
	SPECULAR = 0.26;
	ROUGHNESS = wax;
	if (gi_on > 0.5) {
		vec3 wp = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
		vec3 wn = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
		vec3 wv = normalize((INV_VIEW_MATRIX * vec4(VERTEX, 0.0)).xyz);
		vec4 irr, rad;
		gi_all(wp, wn, normalize((INV_VIEW_MATRIX * vec4(flat_n, 0.0)).xyz), wv, ROUGHNESS, irr, rad);
		IRRADIANCE = irr;
		RADIANCE = rad;
	}
}
