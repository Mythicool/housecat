// What all warm air of the dunes has in common: the sun of the great crack that falls through it, and an edge that nobody sees where it meets the wool.
global uniform vec4 under_cracks;
uniform sampler2D close_map : filter_linear_mipmap, repeat_enable;           // tex_close.gdshaderinc: red = lint, green = clouds
uniform sampler2D deep : hint_depth_texture, filter_nearest;
uniform float now = 0.0;          // seconds. It runs slower while the cat rests in the sun

// 1 where the light of crack number 1 passes (cave.gdshaderinc: x 27.6 to 44.4, z -22.4, y 24)
float steam_sun(vec3 p) {
	float down = 24.0 - p.y;
	vec2 q = vec2(p.x + 0.35 * down, p.z - 0.55 * down);
	return smoothstep(0.55, 0.22, abs(q.y + 22.4)) * smoothstep(27.2, 28.2, q.x) * smoothstep(44.8, 43.8, q.x) * under_cracks.y;
}

// How far the thing behind is away from this point, in metres of depth.
float steam_room(vec2 screen, vec3 vertex, mat4 back) {
	vec4 b = back * vec4(screen * 2.0 - 1.0, texture(deep, screen).r, 1.0);
	return max(vertex.z - b.z / b.w, 0.0);
}
