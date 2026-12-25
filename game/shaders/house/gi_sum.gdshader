shader_type canvas_item;
render_mode unshaded, blend_disabled;
// Browser: adds up the light of all probes. One layer of "answers" is what the house makes of one lamp, of the sun from one side or of one part of the sky, worked out on Windows by bounce.gd.
// red: brightness (fourth root), green blue alpha: where it comes from, as a share of the brightness. See bounce_web.gd.
uniform sampler2DArray answers : filter_nearest, repeat_disable;
uniform vec4 weight[96];
uniform int count = 0;

void fragment() {
	ivec2 p = ivec2(UV * vec2(246.0, 105.0));
	int c = p.x / 82;
	vec4 sum = vec4(0.0);
	for (int i = 0; i < 96; i++) {
		if (i >= count) break;
		float w = weight[i][c];
		vec4 t = texelFetch(answers, ivec3(p, int(weight[i].w)), 0);
		t.x *= t.x;
		sum += w * t.x * t.x * vec4(1.0, t.yzw * 2.0 - 254.0 / 255.0);
	}
	COLOR = sum;
}
