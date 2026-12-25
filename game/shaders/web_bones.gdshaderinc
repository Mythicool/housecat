// BROWSER VERSION. The bodies of cat and Robin are bent by their bones here, in the shader that draws them, and not by the engine.
// Why: the engine writes all bent points into a buffer first (transform feedback) and draws from that. Chrome on Windows needed 52 ms of every picture for it, 44 of them for the coat (25 Dec 2026, web/draws.js).
// "bones" holds three points for each bone, the rows of (pose of the bone x bind), filled by src/core/web_bones.gd once per picture. Use: #include this, and WEB_BONES as the first line of vertex().
uniform sampler2D bones : filter_nearest, repeat_disable;
uniform float own_bones = 0.0;          // 0: the engine bends the mesh (Windows renderer, which also bakes the pack)

void bend_bones(ivec4 b, vec4 w, inout vec3 v, inout vec3 n, inout vec3 t, inout vec3 s) {
	vec4 x = texelFetch(bones, ivec2(b.x * 3, 0), 0) * w.x + texelFetch(bones, ivec2(b.y * 3, 0), 0) * w.y + texelFetch(bones, ivec2(b.z * 3, 0), 0) * w.z + texelFetch(bones, ivec2(b.w * 3, 0), 0) * w.w;
	vec4 y = texelFetch(bones, ivec2(b.x * 3 + 1, 0), 0) * w.x + texelFetch(bones, ivec2(b.y * 3 + 1, 0), 0) * w.y + texelFetch(bones, ivec2(b.z * 3 + 1, 0), 0) * w.z + texelFetch(bones, ivec2(b.w * 3 + 1, 0), 0) * w.w;
	vec4 z = texelFetch(bones, ivec2(b.x * 3 + 2, 0), 0) * w.x + texelFetch(bones, ivec2(b.y * 3 + 2, 0), 0) * w.y + texelFetch(bones, ivec2(b.z * 3 + 2, 0), 0) * w.z + texelFetch(bones, ivec2(b.w * 3 + 2, 0), 0) * w.w;
	v = vec3(dot(x, vec4(v, 1.0)), dot(y, vec4(v, 1.0)), dot(z, vec4(v, 1.0)));
	n = normalize(vec3(dot(x.xyz, n), dot(y.xyz, n), dot(z.xyz, n)));
	t = vec3(dot(x.xyz, t), dot(y.xyz, t), dot(z.xyz, t));
	s = vec3(dot(x.xyz, s), dot(y.xyz, s), dot(z.xyz, s));
}

#define WEB_BONES if (own_bones > 0.5) { vec3 wb_v = VERTEX, wb_n = NORMAL, wb_t = TANGENT, wb_s = BINORMAL; bend_bones(ivec4(BONE_INDICES), BONE_WEIGHTS, wb_v, wb_n, wb_t, wb_s); VERTEX = wb_v; NORMAL = wb_n; TANGENT = wb_t; BINORMAL = wb_s; }
