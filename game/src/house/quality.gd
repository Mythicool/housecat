class_name Quality
extends RefCounted
## Picture quality of the whole game. It follows Cfg "video/quality" (0 low, 1 medium, 2 high, 3 ultra) and "video/render_scale" (0 = from the quality).
## FSR 1 avoids the extra shader variants of temporal upscaling. For any reduced scale, 2x MSAA smooths edges before enlargement.

# The MSAA setting in each row applies at full size.
const LEVELS := [
	{"scale": 0.59, "msaa": Viewport.MSAA_DISABLED, "shadow": 2048, "lamp": 2048, "soft": 1, "ssr": false, "fog": false, "ssao": 0},
	{"scale": 0.77, "msaa": Viewport.MSAA_DISABLED, "shadow": 4096, "lamp": 2048, "soft": 2, "ssr": false, "fog": true, "ssao": 1},
	{"scale": 1.0, "msaa": Viewport.MSAA_2X, "shadow": 4096, "lamp": 4096, "soft": 2, "ssr": true, "fog": true, "ssao": 2},
	{"scale": 1.0, "msaa": 3, "shadow": 8192, "lamp": 8192, "soft": 3, "ssr": true, "fog": true, "ssao": 3},
]


static func apply(vp: Viewport, env: Environment) -> void:
	var l: Dictionary = LEVELS[clampi(int(Cfg.v("video/quality")), 0, 3)]
	var scale: float = Cfg.v("video/render_scale")
	if scale <= 0.0: scale = l.scale
	var small := scale < 0.99
	vp.scaling_3d_mode = Viewport.SCALING_3D_MODE_FSR if small else Viewport.SCALING_3D_MODE_BILINEAR
	vp.scaling_3d_scale = scale
	vp.msaa_3d = (Viewport.MSAA_2X if small else l.msaa) as Viewport.MSAA
	vp.positional_shadow_atlas_size = l.lamp
	for q in 4: vp.set_positional_shadow_atlas_quadrant_subdiv(q, Viewport.SHADOW_ATLAS_QUADRANT_SUBDIV_16)      # places of one size for 32 lamps. With the usual mix every lamp that finds no big place is drawn again in every frame (1400 draws, 0.5 ms at 19:00)
	vp.use_debanding = true
	RenderingServer.directional_shadow_atlas_set_size(l.shadow, true)
	RenderingServer.directional_soft_shadow_filter_set_quality(l.soft)
	RenderingServer.positional_soft_shadow_filter_set_quality(l.soft)
	RenderingServer.environment_set_ssao_quality(l.ssao, l.ssao < 3, 0.5, 2, 50.0, 300.0)
	env.ssr_enabled = l.ssr
	env.volumetric_fog_enabled = l.fog
