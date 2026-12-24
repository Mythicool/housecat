shader_type canvas_item;
// Two soft dark lids that meet a little below the middle. shut 0 = open, 1 = closed
uniform float shut = 0.0;
void fragment() {
	float bow = 1.0 - pow(abs(UV.x - 0.5) * 2.0, 2.0) * 0.55;
	float gap = (1.0 - shut) * 0.95 * bow - 0.12 * shut;
	float off = UV.y - 0.54;
	float d = gap - abs(off) * (off < 0.0 ? 1.0 : 1.15);
	float dark = 1.0 - smoothstep(-0.02, 0.10 + 0.10 * shut, d);
	COLOR = vec4(0.03, 0.018, 0.018, max(dark, shut * shut * 0.35) * smoothstep(0.0, 0.08, shut));
}
