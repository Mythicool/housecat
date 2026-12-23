class_name HouseLight
extends Node3D
## Sun, moon, sky, lamps, bounce light, exposure. World.light. Everything follows World.clock.hour for the 21st of December at 45 degrees north.
##   World.light.add_lamp(&"desk", lamp_node, Color(1, 0.8, 0.6), 1.0, 5.0, Vector3(0, 0.4, 0))      energy 1 = a 60 watt bulb
##   World.light.switch(&"desk", true)

const LAT := deg_to_rad(45.0)
const TILT := deg_to_rad(-23.44)
const STRETCH := 0.953           ## a little slower than the real sun: up at 7:30, down at 16:30

var env: Environment
var attr: CameraAttributesPractical
var sun: DirectionalLight3D
var moon: DirectionalLight3D
var sky_mat: ShaderMaterial
var lamps := {}                  ## id -> {node, light, on, color, energy, glow}
var elevation := 0.0             ## of the sun, degrees
var night := 0.0                 ## 0 day .. 1 night
var bounce: Bounce               ## the light that walls and floors throw back
var sky_up := Vector3.ZERO       ## light of the sky: from above, from the horizon, from the snow
var sky_side := Vector3.ZERO
var sky_down := Vector3.ZERO
var _hour := -99.0
var automatic := true            ## lamps follow their hours. The human sets it to false when they take over the switches
var _ray_to := Vector3.UP        ## sun by day, moon by night
var _ray_light := Vector3.ZERO

## When the lamps of the house burn: [on, off, brightness]. Lamps that are not listed wait for switch().
const HOURS := {
	&"ceiling_kitchen": [[6.6, 8.2, 1.0], [16.1, 22.0, 1.0]], &"ceiling_living": [[16.1, 22.6, 1.0]], &"ceiling_hall": [[16.1, 22.6, 1.0], [22.6, 7.4, 0.30]],
	&"ceiling_entry": [[17.0, 21.0, 0.8]], &"ceiling_bedroom": [[6.5, 7.6, 0.8], [21.6, 22.6, 0.8]], &"ceiling_office": [[8.6, 9.6, 0.8], [15.8, 17.2, 1.0]],
	&"ceiling_bath": [[7.7, 8.4, 1.0], [22.0, 22.4, 1.0]], &"street": [[16.0, 8.0, 1.0]],
}

## Colours of the sky for the height of the sun in degrees: [height, above, horizon], linear light.
const SKY := [
	[-12.0, Vector3(0.0040, 0.0068, 0.0170), Vector3(0.0130, 0.0150, 0.0260)],
	[-6.0, Vector3(0.0150, 0.0270, 0.0720), Vector3(0.0700, 0.0620, 0.0950)],
	[-2.0, Vector3(0.0600, 0.1000, 0.2300), Vector3(0.3600, 0.2700, 0.3000)],
	[1.0, Vector3(0.1500, 0.2200, 0.4200), Vector3(0.7600, 0.5400, 0.4600)],
	[5.0, Vector3(0.2800, 0.4100, 0.7200), Vector3(1.1500, 0.9400, 0.7900)],
	[12.0, Vector3(0.4000, 0.6000, 1.0500), Vector3(1.4000, 1.3600, 1.3800)],
	[22.0, Vector3(0.4700, 0.7200, 1.2600), Vector3(1.5000, 1.6200, 1.8000)],
]


func _init() -> void:
	name = "Light"


func _ready() -> void:
	sun = DirectionalLight3D.new()
	sun.name = "Sun"
	sun.shadow_enabled = true
	sun.light_angular_distance = 0.6
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
	sun.directional_shadow_max_distance = 22.0
	sun.directional_shadow_split_1 = 0.07
	sun.directional_shadow_split_2 = 0.2
	sun.directional_shadow_split_3 = 0.5
	sun.directional_shadow_blend_splits = true
	sun.shadow_bias = 0.02
	sun.shadow_normal_bias = 0.6
	sun.directional_shadow_pancake_size = 80.0        # must reach past every tree on the sunny side. Things in front of it get endless soft edges, and sun leaks through walls
	add_child(sun)
	moon = DirectionalLight3D.new()
	moon.name = "Moon"
	moon.shadow_enabled = true
	moon.light_angular_distance = 0.8
	moon.directional_shadow_max_distance = 22.0
	moon.directional_shadow_pancake_size = 80.0
	moon.shadow_bias = 0.02
	moon.shadow_normal_bias = 0.6
	add_child(moon)
	env = Environment.new()
	sky_mat = ShaderMaterial.new()
	sky_mat.shader = load("res://shaders/house/sky.gdshader")
	var sky := Sky.new()
	sky.sky_material = sky_mat
	sky.radiance_size = Sky.RADIANCE_SIZE_128
	sky.process_mode = Sky.PROCESS_MODE_INCREMENTAL
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR      # only for things whose material does not know the bounce light
	env.ambient_light_color = Color(0.5, 0.48, 0.45)
	env.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	env.tonemap_mode = Environment.TONE_MAPPER_AGX
	env.tonemap_exposure = 1.0
	env.ssao_enabled = true
	env.ssao_radius = 0.35
	env.ssao_intensity = 2.2
	env.ssao_power = 1.4
	env.ssao_light_affect = 0.06
	env.ssr_enabled = true
	env.ssr_max_steps = 64
	env.ssr_fade_in = 0.12
	env.ssr_fade_out = 1.5
	env.ssr_depth_tolerance = 0.15
	env.glow_enabled = true
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_SOFTLIGHT
	env.glow_intensity = 0.5
	env.volumetric_fog_enabled = true
	env.volumetric_fog_density = 0.012
	env.volumetric_fog_albedo = Color(1, 1, 1)
	env.volumetric_fog_anisotropy = 0.55
	env.volumetric_fog_length = 14.0
	env.volumetric_fog_ambient_inject = 0.0
	env.volumetric_fog_gi_inject = 0.0
	env.tonemap_agx_contrast = 1.32
	# The eye gets used to dark rooms, but only up to a point: night stays night
	attr = CameraAttributesPractical.new()
	attr.auto_exposure_enabled = true
	attr.auto_exposure_scale = 0.17                    # brightness of the finished picture on average
	attr.auto_exposure_min_sensitivity = 44.0          # these two are limits for the measured brightness, times 800
	attr.auto_exposure_max_sensitivity = 400.0
	attr.auto_exposure_speed = 1.2 if not World.is_test else 12.0
	var w := WorldEnvironment.new()
	w.environment = env
	w.camera_attributes = attr
	add_child(w)
	bounce = Bounce.new()
	_follow_clock(true)


## Reads the solid boxes again. Call it after furniture was built or taken away.
func refresh() -> void:
	bounce.gather()


## Waits until light and exposure have settled, for tests that jump to another hour.
func settle(frames := 50) -> void:
	_follow_clock(true)
	bounce.hurry(frames - 6)
	for i in frames: await get_tree().process_frame


# =====================================================================  the sun
## Direction to the sun for an hour of the day.
static func sun_at(hour: float) -> Vector3:
	var h := deg_to_rad(15.0 * (hour - 12.0) * STRETCH)
	var up := sin(LAT) * sin(TILT) + cos(LAT) * cos(TILT) * cos(h)
	var south := sin(LAT) * cos(TILT) * cos(h) - cos(LAT) * sin(TILT)
	var west := cos(TILT) * sin(h)
	return Vector3(-west, up, south).normalized()


func _process(_delta: float) -> void:
	_follow_clock(false)
	var list := []
	for id: StringName in lamps:
		var l: Dictionary = lamps[id]
		if not l.on: continue
		var o: Light3D = l.light
		var c := o.light_color.srgb_to_linear() * o.light_energy
		list.append([o.global_position, Vector3(c.r, c.g, c.b), l.reach])
	bounce.step(_ray_to, _ray_light, sky_up, sky_side, sky_down, list)


func _follow_clock(force: bool) -> void:
	var hour := World.clock.hour if World.clock else 9.0
	if not force and absf(hour - _hour) < 0.004: return
	_hour = hour
	var d := sun_at(hour)
	elevation = rad_to_deg(asin(d.y))
	night = 1.0 - smoothstep(-7.0, 1.0, elevation)
	var low := clampf(elevation / 21.0, 0.0, 1.0)
	var c := Color(1.0, 0.60, 0.33).lerp(Color(1.0, 0.82, 0.62), smoothstep(0.0, 0.30, low)).lerp(Color(1.0, 0.935, 0.86), smoothstep(0.22, 1.0, low))
	sun.look_at_from_position(d * 50.0, Vector3.ZERO, Vector3.UP)
	sun.light_color = c
	sun.light_energy = 9.0 * smoothstep(-0.6, 9.0, elevation) if elevation > -0.6 else 0.0
	sun.visible = elevation > -0.6
	# the moon stands high in the south at midnight in winter
	var m := sun_at(fposmod(hour + 12.0, 24.0))
	m.y = absf(m.y) + 0.35
	m = Vector3(m.x, maxf(m.y, 0.3), absf(m.z) + 0.2).normalized()
	moon.look_at_from_position(m * 50.0, Vector3.ZERO, Vector3.UP)
	moon.light_color = Color(0.60, 0.72, 1.0)
	moon.light_energy = 0.16 * smoothstep(0.55, 1.0, night)
	moon.visible = moon.light_energy > 0.001
	_sky_colors(d, c)
	if elevation > -0.6:
		var cl := c.srgb_to_linear() * sun.light_energy
		_ray_to = d
		_ray_light = Vector3(cl.r, cl.g, cl.b)
	else:
		var cl := moon.light_color.srgb_to_linear() * moon.light_energy
		_ray_to = m
		_ray_light = Vector3(cl.r, cl.g, cl.b)
	sky_mat.set_shader_parameter("sun", d)
	sky_mat.set_shader_parameter("sun_light", Vector3(c.r, c.g, c.b))
	sky_mat.set_shader_parameter("moon", m)
	sky_mat.set_shader_parameter("dark", night)
	RenderingServer.global_shader_parameter_set(&"sun_dir", _ray_to)
	RenderingServer.global_shader_parameter_set(&"sun_color", _ray_light)
	RenderingServer.global_shader_parameter_set(&"night", night)
	RenderingServer.global_shader_parameter_set(&"sky_up", sky_up)
	RenderingServer.global_shader_parameter_set(&"sky_side", sky_side)
	RenderingServer.global_shader_parameter_set(&"sky_down", sky_down)
	_lamp_hours()


func _sky_colors(d: Vector3, c: Color) -> void:
	var i := 0
	while i < SKY.size() - 2 and elevation > SKY[i + 1][0]: i += 1
	var f := clampf((elevation - SKY[i][0]) / (SKY[i + 1][0] - SKY[i][0]), 0.0, 1.0)
	sky_up = (SKY[i][1] as Vector3).lerp(SKY[i + 1][1], f)
	sky_side = (SKY[i][2] as Vector3).lerp(SKY[i + 1][2], f)
	var l := c.srgb_to_linear() * sun.light_energy * maxf(d.y, 0.0)
	sky_down = (Vector3(l.r, l.g, l.b) + sky_up * 0.55 + sky_side * 0.45) * 0.82


# =====================================================================  lamps
## Registers a lamp. node: the thing that is a lamp (its glowing parts use the glow shader). energy 1 is a 60 watt bulb. reach in metres. at: place of the bulb inside the node.
func add_lamp(id: StringName, node: Node3D, color := Color(1.0, 0.86, 0.68), energy := 1.0, reach := 6.0, at := Vector3.ZERO) -> void:
	var l := OmniLight3D.new()
	l.light_color = color
	l.light_energy = energy * 2.0
	l.omni_range = reach
	l.omni_attenuation = 2.0        # like real light, and like the probes count it
	l.light_size = 0.06
	l.shadow_enabled = true
	l.shadow_bias = 0.03
	l.position = at
	l.visible = false
	node.add_child(l)
	lamps[id] = {"node": node, "light": l, "on": false, "full": l.light_energy, "bright": 1.0, "reach": reach}
	_lamp_hours()


## The lamp in the street. It shines through the big windows at night.
func add_street(id: StringName, node: Node3D, at: Vector3) -> void:
	var l := SpotLight3D.new()
	l.light_color = Color(1.0, 0.66, 0.36)
	l.light_energy = 26.0
	l.spot_range = 26.0
	l.spot_angle = 62.0
	l.spot_attenuation = 2.0
	l.light_size = 0.08
	l.shadow_enabled = true
	l.shadow_bias = 0.04
	l.light_volumetric_fog_energy = 0.6
	node.add_child(l)
	l.look_at_from_position(at, Vector3(-2.6, 0.0, 3.0), Vector3.UP)
	l.visible = false
	lamps[id] = {"node": node, "light": l, "on": false, "full": l.light_energy, "bright": 1.0, "reach": 26.0, "street": true}
	_lamp_hours()


func switch(id: StringName, on: bool, brightness := 1.0) -> void:
	if not lamps.has(id): return
	var l: Dictionary = lamps[id]
	if l.on == on and l.bright == brightness: return
	l.on = on
	l.bright = brightness
	l.light.visible = on
	l.light.light_energy = l.full * brightness
	bounce.hurry()
	for g: Node in (l.node as Node).find_children("*", "GeometryInstance3D", true, false): (g as GeometryInstance3D).set_instance_shader_parameter(&"on", brightness if on else 0.0)


func _lamp_hours() -> void:
	for id: StringName in HOURS:
		if not lamps.has(id) or not (automatic or lamps[id].has("street")): continue
		var on := 0.0
		for h: Array in HOURS[id]:
			if (_hour >= h[0] and _hour < h[1]) or (h[0] > h[1] and (_hour >= h[0] or _hour < h[1])): on = h[2]
		switch(id, on > 0.0, on if on > 0.0 else 1.0)


func is_on(id: StringName) -> bool:
	return lamps.has(id) and lamps[id].on
