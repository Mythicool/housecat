shader_type spatial;
// Dust in the shafts of the Under, after the pattern of shaders/house/dust.gdshader: every mote is a small square that looks at the eye. It is larger here, sinks slowly, and turns so that it glints.
render_mode blend_add, depth_draw_never, cull_disabled, ambient_light_disabled, specular_disabled;
global uniform float game_time;
global uniform vec4 cat_pos;
varying float thin;
varying float glint;

void vertex() {
	// COLOR: three random numbers of the mote and its size, VERTEX: where it lives, UV: corner of the square
	vec3 r = COLOR.rgb * 6.2831853;
	float t = game_time;
	vec3 p = VERTEX;
	p.y += 0.5 - fract(t * (0.004 + 0.010 * COLOR.g) + COLOR.r);          // it sinks one metre and begins again, too slowly to see it
	p += 0.26 * vec3(sin(t * 0.13 + r.x) + 0.45 * sin(t * 0.37 + r.y), 0.7 * sin(t * 0.11 + r.z) + 0.35 * sin(t * 0.29 + r.x * 2.0), sin(t * 0.12 + r.y) + 0.45 * sin(t * 0.33 + r.z));
	vec3 away = p - cat_pos.xyz - vec3(0.0, 0.12, 0.0);
	p += normalize(away + 1e-4) * 0.16 * exp(-dot(away, away) * 9.0) * cat_pos.w;
	vec4 v = VIEW_MATRIX * vec4(p, 1.0);
	float size = mix(0.0016, 0.0062, COLOR.a * COLOR.a * COLOR.a);
	float px = -v.z * 2.0 / (abs(PROJECTION_MATRIX[1][1]) * VIEWPORT_SIZE.y);          // upside down on this card, so it is negative
	float want = max(size, px * 1.5);
	thin = pow(size / want, 2.0) * smoothstep(0.15, 1.9, -v.z) * min(px * 3.0 / want, 1.0) * 0.8 * smoothstep(15.0, 4.0, -v.z);          // right before the lens a mote is a blur and not a white ball, and far away nobody sees a single one: there they are the shaft
	glint = 0.35 + 1.3 * pow(0.5 + 0.5 * sin(t * (0.6 + 1.7 * COLOR.r) + r.y * 3.0), 3.0);
	v.xy += (UV - 0.5) * want * 2.0;
	VERTEX = (inverse(MODELVIEW_MATRIX) * v).xyz;
	NORMAL = vec3(0.0, 0.0, 1.0);
}

void fragment() {
	ALBEDO = vec3(1.0);
	ALPHA = smoothstep(1.0, 0.1, length(UV - 0.5) * 2.0) * thin * glint;
}

void light() {
	float c = dot(-VIEW, LIGHT);
	float g = 0.72;
	float phase = 0.10 + 0.55 * (1.0 - g * g) / pow(1.0 + g * g - 2.0 * g * c, 1.5);
	DIFFUSE_LIGHT += LIGHT_COLOR / PI * ATTENUATION * phase * (LIGHT_IS_DIRECTIONAL ? 1.3 : 0.12);
}
