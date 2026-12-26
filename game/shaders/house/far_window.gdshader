shader_type spatial;
// Separate layers behind the glass give the neighbours some depth without
// extra geometry, textures, lamps or a second pass through the windows.
render_mode unshaded, fog_disabled;
uniform float lights = 0.0;
global uniform vec3 sky_side;
global uniform float night;
varying flat float id;
varying flat float lantern;
varying flat float pressed;
varying flat float bay;
varying vec2 frontage;

void vertex() {
	id = fract(sin(dot(vec3(COLOR.r * 91.0, COLOR.g * 47.0, COLOR.b * 13.0), vec3(12.9898, 78.233, 37.719))) * 43758.5453);
	lantern = step(dot(COLOR.rgb, COLOR.rgb), 0.00001);
	pressed = 1.0 - step(0.75, COLOR.a);
	vec3 point = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	frontage = vec2(dot(point, mat3(MODEL_MATRIX) * TANGENT), point.y);
	// Each casement spans 1.08 by 1.40 m. Recover its centre at all
	// four corners. Group the facades into 2.5 m bays, offset so all
	// four windows on each street face land in different bays.
	vec2 centre = frontage - (UV - 0.5) * vec2(1.08, -1.40);
	bay = mod(floor((centre.x + 2.0) / 2.5) + 2.0 * step(2.6, centre.y), 4.0);
}

float cover(float d, float aa) {
	return 1.0 - smoothstep(-aa, aa, d);
}

float panel(vec2 p, vec2 half_size, float aa) {
	vec2 d = abs(p) - half_size;
	return cover(max(d.x, d.y), aa);
}

// Reflect a row of frosted firs nine metres out from the facade. The ray
// is in 1.08 x 1.40 m casement units, with v pointing down. The same
// crown slides across successive windows as the cat moves along the fence.
float winter_sky(vec2 ray, float aa) {
	vec2 p = frontage + ray * vec2(9.72, -12.60);
	float cell = p.x / 2.8;
	float tree = fract(floor(cell) * 0.618034);
	float span = abs(fract(cell) - 0.5) * 2.0;
	float tier = sin(9.8 * p.y + tree * 31.0 + span * 2.0);
	float crown = (2.4 + 1.34 * tree) * (1.0 - span) * (1.0 + 0.22 * span * tier);
	float above = p.y - 3.55 - crown;
	float blur = 0.105 + 4.0 * aa;
	float open_sky = smoothstep(-blur, blur, above);
	float snow = smoothstep(-0.5 - blur, 0.0, above) * (0.5 + 0.5 * tier);
	return mix(0.20 + 0.35 * snow, 1.0, open_sky);
}

// A lamp, potted greenery or books on a narrow table just behind the
// drapes. Leave the fourth bay open to the room beyond.
vec3 still_life(vec3 wall, vec2 uv, vec2 ray, vec3 light, float aa, float seed, float lit) {
	if (bay > 2.5) return wall;
	vec2 p = uv + ray * 0.26;
	p.x -= mix(0.32, 0.68, step(0.5, fract(seed * 9.3))) + 0.11 * (seed - 0.5);
	p.y -= 0.825 + 0.11 * fract(seed * 22.8);
	vec3 dark = light * 0.053;
	vec3 col = mix(wall, dark * 1.35, panel(p - vec2(0.0, 0.24), vec2(0.21, 0.24), aa));
	col = mix(col, dark, panel(p - vec2(0.0, 0.01), vec2(0.232, 0.016), aa));
	if (bay < 0.5) {
		p.y *= 0.85 + 0.34 * fract(seed * 12.5);
		float stem = panel(p + vec2(0.0, 0.17), vec2(0.008, 0.17), aa);
		float foot = cover(length((p + vec2(0.0, 0.052)) * vec2(1.0, 0.77)) - 0.047, aa);
		foot = max(foot, panel(p + vec2(0.0, 0.006), vec2(0.074, 0.009), aa));
		col = mix(col, dark * (1.1 + 1.8 * smoothstep(0.01, 0.04, -p.x)), max(foot, stem));
		vec2 q = p + vec2(0.0, 0.274);
		float rim = abs(q.y) - 0.085;
		float cone = cover(max(rim, abs(q.x) - 0.112 - q.y * 0.43), aa);
		float weave = cos(143.0 * q.x / (1.0 + q.y * 3.25));
		float bulb = 0.65 / (0.31 + 54.0 * dot(q, q));
		float lace = 1.0 - 0.48 * cover(abs(rim + 0.009) - 0.004, aa);
		col = mix(col, light * (0.50 + lit * bulb) * lace * (1.0 + weave * 0.06), cone);
	} else if (bay < 1.5) {
		vec2 sprig = p + vec2(0.0, 0.105);
		sprig.y *= 0.79 + 0.60 * fract(seed * 8.0);
		for (int i = -2; i <= 2; i++) {
			float a = float(i) * (0.33 + 0.22 * seed) + (seed - 0.5) * 0.51;
			vec2 axis = vec2(sin(a), -cos(a));
			vec2 q = vec2(dot(sprig, vec2(-axis.y, axis.x)), dot(sprig, axis));
			float tip = 0.18 - 0.019 * abs(float(i)) + 0.02 * sin(a * 19.0);
			float stalk = panel(q - vec2(0.0, tip * 0.45), vec2(0.003, tip * 0.45), aa);
			float v = (q.y - tip) / (0.076 + 0.016 * sin(a * 23.0));
			float u = q.x - 0.014 * v * v * sin(29.0 * a);
			float leaf = cover(max(abs(u) - 0.027 * (1.0 - v * v), 0.04 * (abs(v) - 1.0)), aa);
			float vein = cover(abs(u) - 0.0016, aa);
			vec3 olive = vec3(0.65, 1.13, 0.76) * (0.43 + 0.56 * smoothstep(-aa, aa, u) + 0.64 * vein);
			col = mix(col, dark * olive, max(stalk, leaf));
		}
		float clay = cover(max(abs(p.y + 0.061) - 0.058, abs(p.x) - 0.066 + 0.18 * p.y), aa);
		float lip = panel(p + vec2(0.0, 0.115), vec2(0.093, 0.014), aa);
		float rings = cover(abs(abs(p.y + 0.081) - 0.009) - 0.003, aa);
		vec3 glazeware = mix(vec3(0.26, 0.085, 0.036), vec3(0.55, 0.34, 0.21), rings);
		float shine = 1.0 - 52.0 * p.x * p.x - p.x * 3.5;
		col = mix(col, light * glazeware * shine * (0.47 + 0.47 * smoothstep(-0.11, -0.063, p.y)), clay);
		col = mix(col, light * vec3(0.19, 0.057, 0.023) * shine, lip);
	} else {
		// Worn cloth spines and a pair of gilt rules on each volume.
		for (int i = 0; i < 5; i++) {
			float wear = fract(seed * 7.8 + 0.618 * float(i));
			float h = 0.083 + 0.059 * wear;
			vec2 q = p - vec2((float(i) - 2.0) * 0.065, -h);
			float spine = panel(q, vec2(0.031, h), aa);
			float band = cover(abs(abs(q.y) - h + 0.028) - 0.005, aa);
			vec3 cloth = mix(vec3(0.30, 0.073, 0.035), vec3(0.036, 0.15, 0.17), step(0.48, wear));
			cloth *= 0.58 + 0.42 * cover(abs(q.x) - 0.019, aa);
			col = mix(col, light * mix(cloth, vec3(0.66, 0.37, 0.09), band), spine);
		}
	}
	return col;
}

vec3 parlor(vec2 uv, vec2 ray, float seed, float lit, vec3 light, float aa) {
	vec2 back = uv + ray * 0.60;
	vec2 glow = back - vec2(0.23 + 0.51 * fract(seed * 3.9), 0.46);
	float pool = 0.32 / (0.40 + dot(glow, glow) * 2.9);
	float high = cover(back.y - 0.049, aa);
	float rail = cover(abs(back.y - 0.72) - 0.022, aa);
	float wainscot = smoothstep(0.72 - aa, 0.72 + aa, back.y);
	vec3 wall = light * (0.25 + pool) * (1.0 - 0.59 * high - 0.3 * rail - 0.46 * wainscot);
	// Keep the walls bare behind the lamp and the plant. The books sit
	// below a brass mirror. The open bay frames a wide mountain print.
	vec2 at = back - vec2(0.30 + 0.40 * fract(seed * 18.0), 0.315);
	if (bay > 2.5) {
		float frame = panel(at, vec2(0.244, 0.129), aa);
		float mount = panel(at, vec2(0.224, 0.113), aa);
		float print_mask = panel(at, vec2(0.195, 0.087), aa);
		float ridge = min(abs(at.x + 0.082) * 0.68 - 0.051, abs(at.x - 0.091) * 0.51 - 0.018);
		vec3 ink = mix(vec3(0.46, 0.62, 0.70), vec3(0.14, 0.26, 0.25), cover(ridge - at.y, aa));
		wall *= 1.0 - 0.83 * frame + 0.67 * mount;
		wall *= mix(vec3(1.0), ink, print_mask);
	} else if (bay > 1.5) {
		float r = length(at * vec2(0.772, 1.0));
		float gleam = cover(abs(at.x + at.y * 0.55 + 0.037) - 0.019, aa + 0.01);
		vec3 brass = vec3(0.43, 0.22, 0.073) * (0.92 + 2.8 * at.y);
		vec3 glass = vec3(0.24, 0.32, 0.41) * (1.0 + gleam * 0.60 - 1.8 * at.y);
		wall = mix(wall, light * mix(brass, glass, cover(r - 0.105, aa)), cover(r - 0.128, aa));
	}
	vec3 room = still_life(wall, uv, ray, light, aa, seed, lit);

	// The two hems draw in around a tie.
	vec2 drape = uv + ray * 0.076;
	float hem = 0.055 + 0.079 * fract(seed * 17.0);
	float drop = 0.54 + 0.13 * seed;
	float hang = drape.y - drop;
	float tied = 1.0 - step(1.5, bay);
	float border = hem + mix(0.071, 0.29 * abs(hang) + 0.054 * smoothstep(0.0, 0.25, abs(hang)), tied);
	border *= 1.0 + (drape.x - 0.5) * (fract(seed * 15.3) - 0.5);
	float side = min(drape.x, 1.0 - drape.x);
	float cloth = cover(side - border, aa);
	float fold = (side + 0.057) / (border + 0.057);
	float ripple = sin(fold * 18.85 + 0.68 * sin(fold * 18.85));
	ripple *= 1.0 - smoothstep(0.08, 0.18, aa / (border + 0.057));
	float edge = cover(abs(side - border + 0.014) - 0.006, aa);
	float tie = tied * cover(abs(hang + 0.027 * (fold - 0.5)) - 0.014, aa);
	vec3 dye = mix(vec3(0.34, 0.115, 0.07), vec3(0.20, 0.355, 0.36), step(0.47, fract(seed * 7.1)));
	if (bay > 1.5) dye = mix(vec3(0.12, 0.19, 0.26), vec3(0.53, 0.39, 0.24), seed);
	vec3 velvet = light * dye * (1.0 + 0.43 * ripple) * (1.0 - 0.42 * edge);
	return mix(room, mix(velvet, light * vec3(0.38, 0.21, 0.092) * (1.0 + 0.18 * ripple), tie), cloth);
}

// Keep the broad roller shade even when the folds and furniture are
// smaller than a pixel. The bottom rail casts a soft line on the drapes.
vec3 roller_shade(vec3 room, vec3 light, float y, float aa, float seed) {
	float drawn = fract(seed * 19.7) * (bay > 1.5 ? 0.52 : 1.0);
	float hem = y - (0.036 + 0.46 * drawn * drawn);
	float rail = cover(abs(hem + 0.016) - 0.012, aa);
	float slats = cos(y * 90.0) * (1.0 - smoothstep(0.015, 0.036, aa));
	float linen = 0.24 + 0.16 * fract(seed * 11.4) + 0.065 * slats - 0.13 * rail;
	float shade = 0.73 + 0.27 * smoothstep(-aa, 0.06 + aa, hem);
	return mix(room * shade, light * linen, cover(hem, aa));
}

vec3 pressed_glass(vec2 uv, float aa, vec3 light) {
	vec2 q = uv - 0.5;
	vec2 bevel = abs(q);
	float rim = max(bevel.x, bevel.y);
	float diamond = dot(bevel, vec2(0.85, 0.72));
	float lead = min(abs(rim - 0.416), min(abs(diamond - 0.275), abs(diamond - 0.251)));
	float jewel = length(vec2(bevel.x - 0.325, q.y));
	jewel = min(jewel, length(vec2(q.x, bevel.y - 0.38)));
	vec3 tint = mix(vec3(0.45, 0.61, 0.66), vec3(1.0), cover(rim - 0.416, aa));
	tint *= mix(vec3(1.0), vec3(1.0, 0.54, 0.14), cover(abs(diamond - 0.263) - 0.012, aa));
	tint = mix(tint, vec3(0.51, 0.085, 0.036), cover(jewel - 0.032, aa));
	float edge = cover(min(max(lead, 0.033 - jewel), abs(jewel - 0.033)) - 0.004, aa);
	float reed = sin(q.x * 216.0) * (1.0 - smoothstep(0.003, 0.013, aa));
	float bulge = 0.72 / (1.0 + 3.2 * dot(q, q));
	return light * tint * (0.13 + bulge + 0.081 * reed) * (1.0 - 0.86 * edge);
}

void fragment() {
	float on = lights > 0.0 ? step(id, lights) : 0.0;
	vec3 warm = mix(vec3(1.0, 0.54, 0.21), vec3(1.0, 0.77, 0.48), id);
	vec2 px = max(fwidth(UV), vec2(0.0001));
	float aa = max(px.x, px.y);
	vec2 edge = min(UV, 1.0 - UV);
	vec2 bar = min(abs(UV - vec2(0.50, 0.44)), edge);
	vec2 area = min(clamp((vec2(0.020, 0.016) - bar) / px + 0.5, 0.0, 1.0), vec2(0.040, 0.032) / px);
	float sash = (1.0 - (1.0 - area.x) * (1.0 - area.y)) * (1.0 - pressed);
	float facing = max(dot(NORMAL, VIEW), 0.22);
	vec2 ray = vec2(-dot(VIEW, TANGENT), dot(VIEW, BINORMAL)) / facing * vec2(0.926, 0.714);
	float reflection = smoothstep(-0.19, 0.34, -ray.y + 0.27 - UV.y * 0.54);
	vec3 sky = sky_side * vec3(0.84, 0.93, 1.06);
	// Match the brighter outdoor exposure at twilight, keeping detail in
	// the glass once the eye has adjusted to the night sky.
	vec3 light = mix(sky * 0.24, warm * (0.22 + 0.51 * smoothstep(0.01, 0.31, sky.g)), on);
	vec3 room = light * (0.71 - 0.32 * UV.y);
	if (lantern > 0.5) {
		vec2 q = UV - 0.5;
		float radial = 1.0 / (0.62 + 5.6 * dot(q, q));
		ALBEDO = (1.0 + 0.14 * cos(q.x * 50.0)) * light * (0.10 + 0.81 * radial);
	} else {
		float detail = 1.0 - smoothstep(0.017, 0.049, aa);
		if (detail > 0.0) {
			vec3 inside;
			if (pressed > 0.5) {
				inside = pressed_glass(UV, aa, light);
			} else {
				inside = parlor(UV, ray, id, on, light, aa);
			}
			room = mix(room, inside, detail);
		}
		float reflectance = 0.055 + reflection * 0.18 + 0.16 * (1.0 - facing);
		if (pressed < 0.5) {
			room = roller_shade(room, light, UV.y + ray.y * 0.045, px.y, id);
			// The raised meeting rail shades the glass immediately below it.
			float shadow = cover(abs(UV.y - 0.461) - 0.019, 0.016 + px.y);
			shadow = max(shadow, cover(abs(UV.x - 0.50) - 0.027, 0.013 + px.x));
			room *= 1.0 - 0.32 * shadow;
			float trees = winter_sky(ray, aa);
			reflectance *= mix(1.0, 0.18 + 1.20 * trees, 1.0 - smoothstep(0.042, 0.095, aa));
		}
		float seal = min(edge.x, edge.y);
		// A thin, ragged bloom around the cold putty, heaviest at the sill.
		vec2 ice = UV * vec2(33.0, 39.0) + id * 31.0;
		float crystal = sin(ice.x + 0.7 * sin(ice.y * 2.32)) * sin(ice.y - 1.1 * cos(ice.x * 3.1));
		float frost = 1.0 - smoothstep(0.0, 0.036 + 0.021 * crystal + 0.034 * pow(UV.y, 16.0) + aa, seal);
		// Even a lit room catches some cold sky along the top of the glass.
		vec3 pane = room * (1.0 - on * (0.075 + 0.19 * reflection));
		pane += sky * reflectance * (1.0 - 0.37 * on);
		pane *= 0.66 + 0.34 * smoothstep(0.0, 0.118, seal);
		pane += (sky * 0.16 + light * 0.076) * frost * detail;
		float lip = cover(abs(UV.y - 0.431) - 0.004, px.y);
		vec3 wood = (sky_side * 0.22 + on * warm * 0.062) * (1.0 + 0.62 * lip);
		ALBEDO = mix(pane, wood, sash);
	}
	// Match the facade's distance haze. Volumetric sun shafts on unshaded
	// glass can otherwise turn the whole opening white on the shaded wall.
	float haze = clamp((length(VERTEX) - 12.0) * 0.0045, 0.0, 0.18);
	ALBEDO = mix(ALBEDO, sky_side * (0.72 - 0.30 * night), haze);
}
