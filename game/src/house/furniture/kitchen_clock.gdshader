shader_type spatial;
// Glowing digits of the oven clock on its black glass. minutes: time of day in minutes.
render_mode unshaded, blend_add, shadows_disabled, depth_draw_never;

uniform int minutes = 454;
uniform vec4 color : source_color = vec4(0.42, 1.0, 0.80, 1.0);
uniform float strength = 0.55;

// distance to a bar with pointed ends, from a to b
float bar(vec2 p, vec2 a, vec2 b) {
	vec2 d = b - a;
	float t = clamp(dot(p - a, d) / dot(d, d), 0.0, 1.0);
	vec2 q = abs(p - a - d * t);
	return max(q.x, q.y) * 0.75 + (q.x + q.y) * 0.25;
}

// p: 0..1 wide, 0..2 high, y up
float digit(vec2 p, int n) {
	const int LIT[10] = { 119, 36, 93, 109, 46, 107, 123, 37, 127, 111 };      // bits: top, left up, right up, middle, left down, right down, bottom
	int m = LIT[n];
	float d = 9.0;
	const float g = 0.13;
	if ((m & 1) != 0) d = min(d, bar(p, vec2(g, 2.0), vec2(1.0 - g, 2.0)));
	if ((m & 2) != 0) d = min(d, bar(p, vec2(0.0, 2.0 - g), vec2(0.0, 1.0 + g)));
	if ((m & 4) != 0) d = min(d, bar(p, vec2(1.0, 2.0 - g), vec2(1.0, 1.0 + g)));
	if ((m & 8) != 0) d = min(d, bar(p, vec2(g, 1.0), vec2(1.0 - g, 1.0)));
	if ((m & 16) != 0) d = min(d, bar(p, vec2(0.0, 1.0 - g), vec2(0.0, g)));
	if ((m & 32) != 0) d = min(d, bar(p, vec2(1.0, 1.0 - g), vec2(1.0, g)));
	if ((m & 64) != 0) d = min(d, bar(p, vec2(g, 0.0), vec2(1.0 - g, 0.0)));
	return d;
}

void fragment() {
	vec2 p = vec2(UV.x * 9.2 - 0.9, (1.0 - UV.y) * 3.4 - 0.7);
	p.x -= p.y * 0.12;
	int h = minutes / 60, m = minutes % 60;
	float d = 9.0;
	if (h > 9) d = min(d, digit(p, h / 10));
	d = min(d, digit(p - vec2(1.75, 0.0), h % 10));
	d = min(d, digit(p - vec2(4.35, 0.0), m / 10));
	d = min(d, digit(p - vec2(6.10, 0.0), m % 10));
	vec2 c = p - vec2(3.55, 0.0);
	d = min(d, min(length(c - vec2(0.0, 0.6)), length(c - vec2(0.0, 1.4))) - 0.04);
	float w = fwidth(d);
	float on = 1.0 - smoothstep(0.10 - w, 0.10 + w, d);
	ALBEDO = color.rgb * strength * (on + 0.10 * exp(-max(d, 0.0) * 3.0));
}
