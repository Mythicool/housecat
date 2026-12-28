shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
// The floor of the Under: very old planks 1.75 m wide along z, each with its end, its nails and a gap to the next one, and over them the dust. COLOR.r: how deep it lies here (1 = 40 cm), COLOR.g: how much it has been walked on.
#include "res://shaders/under/cave.gdshaderinc"
uniform sampler2D plank_col : source_color, filter_linear_mipmap_anisotropic, repeat_enable;          // floor_tex.gdshaderinc: four planks, 9 x 7 m
uniform sampler2D plank_relief : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D felt_col : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D felt_relief : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D close_map : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D feet : filter_linear, repeat_disable, hint_default_white;                             // where big things stand, see shell_contact.gd
uniform float feet_on = 0.0;
const vec2 PLANK = vec2(1.75, 9.0);
const float JOIST = 3.0;                          // under the planks lies a beam every 3 m, there they are nailed
varying vec3 place;

float number(vec2 c) { return fract(sin(dot(c, vec2(127.1, 311.7))) * 43758.5453); }

void vertex() { place = VERTEX; }

void fragment() {
	vec2 p = place.xz;
	float col = floor(p.x / PLANK.x);
	float along = p.y / PLANK.y + floor(number(vec2(col, 7.0)) * 3.0) / 3.0;          // the ends meet on a joist
	float nr = floor(along), id = number(vec2(col, nr)), id2 = number(vec2(nr + 3.0, col));
	vec2 in_ = vec2(fract(p.x / PLANK.x) - 0.5, fract(along)) * PLANK;                 // metres from the middle of the plank, and from its end
	float to_side = 0.5 * PLANK.x - abs(in_.x), to_end = min(in_.y, PLANK.y - in_.y);
	vec2 pixel = fwidth(p);
	float aa = pixel.x + pixel.y;
	vec4 near = texture(close_map, p / 0.55), wide = texture(close_map, p / 5.3 + 0.37), mild = texture(close_map, p / 2.1 + 0.6);
	// the plank
	vec2 uv = vec2(in_.y / 9.0 * (id2 < 0.5 ? 1.0 : -1.0) + id * 7.0, (floor(id * 4.0) + 0.5 + in_.x / PLANK.x * 0.992) / 4.0);
	vec4 wood_ = texture(plank_col, uv);
	vec4 ws = texture(plank_relief, uv);
	vec3 wood = wood_.rgb * mix(0.62, 1.12, id2) * mix(vec3(1.0, 0.96, 0.90), vec3(0.94, 0.98, 1.0), id);
	wood *= mix(0.72, 1.12, wide.g) * mix(0.92, 1.08, near.a);
	wood = mix(wood, wood * 1.25 + 0.015, near.b * 0.45);
	wood *= mix(0.52, 1.0, smoothstep(0.28, 0.52, mild.g));          // stains
	// The ends have one width across the whole plank. Filter across the
	// joint only: grazing views used to spread a black stripe along the floor.
	float ragged = 0.012 * (near.r - 0.5) + 0.018 * (mild.r - 0.5);
	float side_width = mix(0.018, 0.046, number(vec2(col + step(0.0, in_.x), 3.0))) + ragged;
	float end_width = 0.021 + 0.65 * ragged;
	bool side_edge = to_side - side_width < to_end - end_width;
	float half_ = side_edge ? side_width : end_width;
	float across = side_edge ? to_side : to_end;
	float blur = 0.004 + 0.5 * (side_edge ? pixel.x : pixel.y);
	float gap = (1.0 - smoothstep(-blur, blur, across - half_)) * min(1.0, half_ / blur);
	vec2 edge_dir = side_edge ? vec2(sign(in_.x), 0.0) : vec2(0.0, sign(in_.y - PLANK.y * 0.5));
	float rim = (1.0 - smoothstep(0.0, 0.050, across - half_)) * (1.0 - gap);
	wood *= 1.0 + (0.12 + 0.30 * near.a) * rim;
	// Look down the far wall of the crack. From paw height a sliver of
	// unpolished wood is visible before it disappears into shadow.
	vec3 sight = CAMERA_POSITION_WORLD - place;
	float facing = dot(edge_dir, sight.xz);
	float depth_cm = max(0.0, half_ - sign(facing) * across) * abs(sight.y) * 100.0 / max(0.001, abs(facing));
	float wall = (1.0 - smoothstep(0.0, 3.8, depth_cm)) * mix(0.45, 0.81, near.a);
	// nails, two at each joist: a square head that has sunk in, with rust around it
	float joist = floor(in_.y / JOIST + 0.5);
	vec2 to_nail = vec2(in_.x - (in_.x < 0.0 ? -0.52 : 0.52), in_.y - clamp(joist * JOIST, 0.18, PLANK.y - 0.18));
	float skew = number(vec2(col + 0.29 * sign(in_.x), joist + nr * 9.0)) - 0.5;
	to_nail += 0.05 * vec2(skew, number(vec2(nr * 5.0 + col, 11.0)) - 0.5);
	vec2 face = to_nail + vec2(-to_nail.y, to_nail.x) * skew * 0.63;
	vec2 corner = abs(face) - 0.049;
	float head = length(max(corner, vec2(0.0))) + min(max(corner.x, corner.y), 0.0) + 0.049;
	float cut = clamp(aa * 0.32, 0.002, 0.07);
	float nail = (1.0 - smoothstep(0.071 - cut, 0.071 + cut, head)) * (1.0 - smoothstep(0.09, 0.35, aa));
	float pit = 1.0 - smoothstep(0.074, 0.115, head);
	wood = mix(wood, wood * vec3(0.42, 0.33, 0.28), (1.0 - smoothstep(0.06, 0.42, length(to_nail * vec2(1.0, 0.55)) + (mild.g - 0.5) * 0.25)) * 0.75);
	float oxide = smoothstep(0.36, 0.60, near.g + 0.22 * smoothstep(0.04, 0.07, head));
	vec3 iron = mix(vec3(0.17, 0.162, 0.15), vec3(0.075, 0.035, 0.013), oxide);
	wood = mix(wood, iron * mix(0.76, 1.35, near.a), nail);
	wood *= 1.0 - 0.6 * pit * (1.0 - nail);

	// the dust
	vec4 foot = mix(vec4(1.0, 0.0, 0.0, 0.0), texture(feet, (p - vec2(18.0, -28.0)) / vec2(36.0, 56.0)), feet_on);
	vec2 f = p / 1.5;
	vec4 felt = texture(felt_col, f);
	vec4 felt2 = texture(felt_col, mat2(vec2(0.31, 0.12), vec2(-0.12, 0.31)) * f + 0.4);          // the same dust four times as wide hides that it repeats
	vec2 fs = texture(felt_relief, f).xy - 0.5;
	float deep = COLOR.r, trod = COLOR.g;
	float lies = deep * 9.0 + (felt.a - 0.5) * 0.9 + (felt2.a - 0.5) * 0.9 + (wide.g - 0.5) * 1.7 - trod * 1.05 + gap * 0.35 + foot.g * 0.55 + pit * 0.25 - wood_.a * 0.12;
	float cover = smoothstep(0.02, 0.62, lies);
	float thin = 0.26 * smoothstep(-0.9, 0.2, lies) + 0.07;          // where it is trodden a film stays
	vec3 dust = felt.rgb * mix(0.72, 1.22, felt2.a) * mix(vec3(1.0), vec3(0.80, 0.78, 0.76), trod * 0.6);
	float hole = gap * (1.0 - smoothstep(0.25, 0.75, lies));          // only deep dust fills a gap
	vec3 a = mix(wood, dust, max(cover, thin)) * mix(vec3(1.0), vec3(0.18, 0.15, 0.14) + vec3(0.82, 0.64, 0.50) * wall, hole);

	float solid = 1.0 - cover;
	vec2 grain = (ws.xy * 2.0 - 1.0) / 1.4 * vec2(id2 < 0.5 ? -1.0 : 1.0, 1.0);
	vec3 bump = vec3(grain.y, 0.0, grain.x) * 1.1 * solid * (1.0 - nail) + vec3(fs.x, 0.0, fs.y) * mix(0.10, mix(1.7, 0.7, smoothstep(0.004, 0.02, aa)), cover) * (1.0 - 0.5 * trod);
	bump -= vec3(edge_dir.x, 0.0, edge_dir.y) * rim * 0.74 * solid;
	// Bevel the battered iron above its dark socket, then dip the wood towards it.
	vec2 bevel = sign(face) * smoothstep(vec2(0.046), vec2(0.070), abs(face));
	bevel = vec2(bevel.x + bevel.y * skew * 0.63, bevel.y - bevel.x * skew * 0.63);
	vec2 dent = to_nail * (pit * (1.0 - nail) * 6.0) - bevel * (0.57 * nail);
	bump += vec3(dent.x, 0.0, dent.y) * solid;
	vec3 n = normalize(NORMAL - mat3(VIEW_MATRIX) * bump);
	float ro = mix(mix(ws.b * 0.62, ws.b, wide.g) + near.b * 0.12, 1.0, clamp(max(cover, thin * 1.6), 0.0, 1.0));
	ALBEDO = a;
	NORMAL = n;
	ro = mix(ro, mix(0.35, 0.71, oxide), nail * solid);
	ROUGHNESS = ro;
	METALLIC = nail * solid * mix(0.78, 0.16, oxide);
	SPECULAR = mix(0.5, 0.12, cover) * (1.0 - hole);
	vec3 w = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz, wn = normalize(mat3(INV_VIEW_MATRIX) * n);
	float shade = mix(mix(ws.a, 0.96, nail), mix(0.78, 1.06, felt.a), cover) * (1.0 - (0.75 - 0.53 * wall) * hole) * foot.r;
	IRRADIANCE = vec4(cave_light(w, wn) * shade, 1.0);
	RADIANCE = vec4(cave_mirror(w, reflect(normalize(mat3(INV_VIEW_MATRIX) * VERTEX), wn), ro) * shade, 1.0);
}
