shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
// The floor of the Under: very old, very wide planks along z, and over them the dust. COLOR.r: how deep it lies here (1 = 40 cm), COLOR.g: how much it has been walked on.
#include "res://shaders/under/cave.gdshaderinc"
uniform sampler2D oak_col : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D oak_relief : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D felt_col : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D felt_relief : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D close_map : filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec2 plank = vec2(1.75, 9.0);
varying vec3 place;

float number(vec2 c) { return fract(sin(dot(c, vec2(127.1, 311.7))) * 43758.5453); }

void vertex() { place = VERTEX; }

void fragment() {
	vec2 p = place.xz;
	float col = floor(p.x / plank.x);
	float along = p.y / plank.y + number(vec2(col, 7.0)) * 5.0;
	float nr = floor(along);
	float id = number(vec2(col, nr));
	vec2 edge = vec2((0.5 - abs(fract(p.x / plank.x) - 0.5)) * plank.x, (0.5 - abs(fract(along) - 0.5)) * plank.y);
	float gap = min(edge.x, edge.y);
	float aa = fwidth(p.x) + fwidth(p.y);
	vec2 q = vec2(p.y + id * 31.0, p.x + id * 17.0) / vec2(11.0, 4.1);          // the grain runs along the plank
	vec3 wood = texture(oak_col, q).rgb * mix(0.62, 1.05, id) * vec3(0.80, 0.76, 0.71);
	vec2 ws = texture(oak_relief, q).xy - 0.5;
	vec4 near = texture(close_map, p / 0.55);
	vec4 wide = texture(close_map, p / 5.3 + 0.37);
	wood *= mix(0.74, 1.10, wide.g) * mix(0.90, 1.10, near.a);
	wood = mix(wood, wood * 1.3 + 0.02, near.b * 0.5);
	wood = mix(wood, vec3(dot(wood, vec3(0.3, 0.5, 0.2))) * vec3(1.06, 1.0, 0.92), 0.30);          // old and gray
	wood *= mix(0.55, 1.0, smoothstep(0.30, 0.52, texture(close_map, p / 2.1 + 0.6).g));          // stains
	float seam = 1.0 - smoothstep(0.012, 0.034 + aa, gap);
	wood *= 1.0 - 0.85 * seam;

	vec2 f = p / 1.5;
	vec4 felt = texture(felt_col, f);
	vec4 felt2 = texture(felt_col, mat2(vec2(0.31, 0.12), vec2(-0.12, 0.31)) * f + 0.4);          // the same dust four times as wide hides that it repeats
	vec2 fs = texture(felt_relief, f).xy - 0.5;
	float deep = COLOR.r, trod = COLOR.g;
	float lies = deep * 9.0 + (felt.a - 0.5) * 0.9 + (felt2.a - 0.5) * 0.9 + (wide.g - 0.5) * 1.7 - trod * 0.95 + seam * 0.5;
	float cover = smoothstep(0.02, 0.62, lies);
	float thin = 0.34 * smoothstep(-0.9, 0.2, lies) + 0.14;          // where it is trodden a film stays
	vec3 dust = felt.rgb * mix(0.72, 1.22, felt2.a) * mix(vec3(1.0), vec3(0.80, 0.78, 0.76), trod * 0.6);
	vec3 a = mix(wood, dust, max(cover, thin));

	vec3 bump = vec3(ws.y, 0.0, ws.x) * 0.5 * (1.0 - cover) + vec3(fs.x, 0.0, fs.y) * mix(0.10, mix(1.7, 0.7, smoothstep(0.004, 0.02, aa)), cover) * (1.0 - 0.5 * trod);
	bump.x += (1.0 - smoothstep(0.0, 0.05, edge.x)) * sign(fract(p.x / plank.x) - 0.5) * -0.45 * (1.0 - cover);
	vec3 n = normalize(NORMAL - mat3(VIEW_MATRIX) * bump);
	float ro = mix(mix(0.40, 0.66, wide.g) + near.b * 0.12, 1.0, clamp(max(cover, thin * 1.5), 0.0, 1.0));
	ALBEDO = a;
	NORMAL = n;
	ROUGHNESS = ro;
	SPECULAR = mix(0.5, 0.12, cover);
	vec3 w = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz, wn = normalize(mat3(INV_VIEW_MATRIX) * n);
	float shade = mix(1.0, mix(0.78, 1.06, felt.a), cover) * (1.0 - 0.6 * seam * (1.0 - cover));
	IRRADIANCE = vec4(cave_light(w, wn) * shade, 1.0);
	RADIANCE = vec4(cave_mirror(w, reflect(normalize(mat3(INV_VIEW_MATRIX) * VERTEX), wn), ro) * shade, 1.0);
}
