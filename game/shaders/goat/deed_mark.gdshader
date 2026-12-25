shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;
// Where a cheek has been, as a nose sees it: a warm line along the edge, and the scent that rises from it. UV.x: metres along the way, UV.y: 0 below .. 1 above, UV2: x metres of the whole way.
instance uniform float glow = 0.0;       // 0 .. 1.5
varying float along;
float hash(float n) { return fract(sin(n * 91.345) * 47453.5453); }
float soft(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float n = i.x + i.y * 57.0;
	return mix(mix(hash(n), hash(n + 1.0), f.x), mix(hash(n + 57.0), hash(n + 58.0), f.x), f.y);
}
void vertex() {
	along = UV.x;
	float up = UV.y * UV.y;
	VERTEX += NORMAL * up * 0.035 * (0.6 + 0.4 * sin(TIME * 1.7 + along * 21.0));
}
void fragment() {
	float ends = smoothstep(0.0, 0.05, along) * smoothstep(0.0, 0.05, UV2.x - along);
	float y = UV.y;
	float line = exp(-pow((y - 0.20) / 0.075, 2.0)) * (0.75 + 0.45 * soft(vec2(along * 60.0, 3.0)));                 // the smear itself, thicker where the fur pressed
	float wave = along * 26.0 + 1.4 * sin(y * 7.0 - TIME * 1.9 + along * 9.0);
	float wisp = smoothstep(0.62, 0.95, soft(vec2(wave, y * 2.4 - TIME * 0.75))) * smoothstep(0.16, 0.34, y) * smoothstep(1.0, 0.45, y);
	float a = (line + 0.55 * wisp) * ends * glow;
	ALBEDO = mix(vec3(1.0, 0.56, 0.16), vec3(1.0, 0.83, 0.45), line) * 1.5;
	ALPHA = clamp(a, 0.0, 1.0);
}
