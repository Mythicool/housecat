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
var _hour := -99.0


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
	sun.light_volumetric_fog_energy = 1.0
	add_child(sun)
	moon = DirectionalLight3D.new()
	moon.name = "Moon"
	moon.shadow_enabled = true
	moon.light_angular_distance = 0.8
	moon.directional_shadow_max_distance = 22.0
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
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 1.0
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
	attr = CameraAttributesPractical.new()
	attr.auto_exposure_enabled = false
	var w := WorldEnvironment.new()
	w.environment = env
	w.camera_attributes = attr
	add_child(w)
	_follow_clock(true)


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


func _follow_clock(force: bool) -> void:
	var hour := World.clock.hour if World.clock else 9.0
	if not force and absf(hour - _hour) < 0.004: return
	_hour = hour
	var d := sun_at(hour)
	elevation = rad_to_deg(asin(d.y))
	night = 1.0 - smoothstep(-7.0, 1.0, elevation)
	var low := clampf(elevation / 21.0, 0.0, 1.0)
	var c := Color(1.0, 0.42, 0.16).lerp(Color(1.0, 0.74, 0.48), smoothstep(0.0, 0.32, low)).lerp(Color(1.0, 0.90, 0.76), smoothstep(0.25, 1.0, low))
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
	sky_mat.set_shader_parameter("sun", d)
	sky_mat.set_shader_parameter("sun_light", Vector3(c.r, c.g, c.b))
	sky_mat.set_shader_parameter("moon", m)
	sky_mat.set_shader_parameter("dark", night)
	RenderingServer.global_shader_parameter_set(&"sun_dir", d)
	RenderingServer.global_shader_parameter_set(&"sun_color", Vector3(c.r, c.g, c.b) * sun.light_energy)
	RenderingServer.global_shader_parameter_set(&"night", night)


# =====================================================================  lamps
## Registers a lamp. node: the thing that is a lamp (its glowing parts use the glow shader). energy 1 is a 60 watt bulb. reach in metres. at: place of the bulb inside the node.
func add_lamp(id: StringName, node: Node3D, color := Color(1.0, 0.8, 0.58), energy := 1.0, reach := 6.0, at := Vector3.ZERO) -> void:
	var l := OmniLight3D.new()
	l.light_color = color
	l.light_energy = energy * 2.0
	l.omni_range = reach
	l.omni_attenuation = 1.4
	l.light_size = 0.06
	l.shadow_enabled = true
	l.shadow_bias = 0.03
	l.position = at
	l.visible = false
	node.add_child(l)
	lamps[id] = {"node": node, "light": l, "on": false, "energy": energy}


func switch(id: StringName, on: bool) -> void:
	if not lamps.has(id): return
	var l: Dictionary = lamps[id]
	l.on = on
	l.light.visible = on
	for g: Node in (l.node as Node).find_children("*", "GeometryInstance3D", true, false): (g as GeometryInstance3D).set_instance_shader_parameter(&"on", 1.0 if on else 0.0)


func is_on(id: StringName) -> bool:
	return lamps.has(id) and lamps[id].on
