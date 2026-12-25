class_name Quality
extends RefCounted
## Picture quality of the whole game. It follows Cfg "video/quality" (0 low, 1 medium, 2 high, 3 ultra) and "video/render_scale" (0 = from the quality).
## Below full size the picture is enlarged by FSR 2, which also smooths edges. At full size MSAA does that: thin branches stay whole and moving fur leaves no trail.

const LEVELS := [
	{"scale": 0.59, "msaa": 0, "shadow": 2048, "lamp": 2048, "soft": 1, "ssr": false, "fog": false, "ssao": 0},
	{"scale": 0.77, "msaa": 0, "shadow": 4096, "lamp": 2048, "soft": 2, "ssr": false, "fog": true, "ssao": 1},
	{"scale": 1.0, "msaa": 2, "shadow": 4096, "lamp": 4096, "soft": 3, "ssr": true, "fog": true, "ssao": 2},
	{"scale": 1.0, "msaa": 3, "shadow": 8192, "lamp": 8192, "soft": 4, "ssr": true, "fog": true, "ssao": 3},
]
## The browser (World.web): no FSR, no mirror images of the screen, no fog with volume. Every lamp with a shadow draws all things in its light once more there, so the scale does most of the work.
const WEB := [
	{"scale": 0.60, "msaa": 0, "shadow": 1024, "lamp": 1024, "soft": 1, "ssao": false, "glow": false},
	{"scale": 0.80, "msaa": 0, "shadow": 2048, "lamp": 2048, "soft": 1, "ssao": false, "glow": true},
	{"scale": 1.0, "msaa": 1, "shadow": 2048, "lamp": 2048, "soft": 2, "ssao": false, "glow": true},
	{"scale": 1.0, "msaa": 2, "shadow": 4096, "lamp": 4096, "soft": 3, "ssao": true, "glow": true},
]


static func apply(vp: Viewport, env: Environment) -> void:
	if World.web:
		_apply_web(vp, env)
		return
	var l: Dictionary = LEVELS[clampi(int(Cfg.v("video/quality")), 0, 3)]
	var scale: float = Cfg.v("video/render_scale")
	if scale <= 0.0: scale = l.scale
	var small := scale < 0.99
	vp.scaling_3d_mode = Viewport.SCALING_3D_MODE_FSR2 if small else Viewport.SCALING_3D_MODE_BILINEAR
	vp.scaling_3d_scale = scale
	vp.msaa_3d = (l.msaa if not small else 0) as Viewport.MSAA
	vp.positional_shadow_atlas_size = l.lamp
	for q in 4: vp.set_positional_shadow_atlas_quadrant_subdiv(q, Viewport.SHADOW_ATLAS_QUADRANT_SUBDIV_16)      # places of one size for 32 lamps. With the usual mix every lamp that finds no big place is drawn again in every frame (1400 draws, 0.5 ms at 19:00)
	vp.use_debanding = true
	RenderingServer.directional_shadow_atlas_set_size(l.shadow, true)
	RenderingServer.directional_soft_shadow_filter_set_quality(l.soft)
	RenderingServer.positional_soft_shadow_filter_set_quality(l.soft)
	RenderingServer.environment_set_ssao_quality(l.ssao, l.ssao < 3, 0.5, 2, 50.0, 300.0)
	env.ssr_enabled = l.ssr
	env.volumetric_fog_enabled = l.fog


static func _apply_web(vp: Viewport, env: Environment) -> void:
	var l: Dictionary = WEB[clampi(int(Cfg.v("video/quality")), 0, 3)]
	var scale: float = Cfg.v("video/render_scale")
	vp.use_hdr_2d = true              # half floats. Without it this renderer keeps linear light in 10 bits (dark corners get steps), or it brings the light of every lamp to the screen on its own and adds that up, which is far too bright
	vp.scaling_3d_mode = Viewport.SCALING_3D_MODE_BILINEAR
	vp.scaling_3d_scale = scale if scale > 0.0 else l.scale
	vp.msaa_3d = l.msaa as Viewport.MSAA
	vp.positional_shadow_atlas_size = l.lamp
	for q in 4: vp.set_positional_shadow_atlas_quadrant_subdiv(q, Viewport.SHADOW_ATLAS_QUADRANT_SUBDIV_4)
	RenderingServer.directional_shadow_atlas_set_size(l.shadow, true)
	RenderingServer.directional_soft_shadow_filter_set_quality(l.soft)
	RenderingServer.positional_soft_shadow_filter_set_quality(l.soft)
	env.ssao_enabled = l.ssao
	env.glow_enabled = l.glow
	env.ssr_enabled = false
	env.volumetric_fog_enabled = false
	env.adjustment_enabled = true     # keeps the way over half floats also when glow is off
