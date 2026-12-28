extends Node3D
## Light and air of the Depot: islands of lamp light in a dark hall, haze in the cones, faint blue through the skylight.
## The bounce light of the house stays switched on, but it is told another sky: sky_up, sky_side and sky_down follow the place of the cat, and its field of solid boxes says "nothing near". So the coat
## and every thing from the house look as good as at home. Everything of the hall works out the same light for each pixel (shaders/depot/steel_light.gdshaderinc). The way of src/under/air.gd.
## on() and off() are called by depot.gd only. off() gives back every value.

const Steel := preload("res://src/depot/steel.gd")
const Depot := preload("res://src/depot/depot.gd")

## x, z in hall numbers, radius, power. The same numbers stand in steel_light.gdshaderinc, the test compares them.
const ISLES: Array[Vector4] = [Vector4(0.0, 3.0, 6.0, 1.0), Vector4(11.2, 0.0, 7.0, 1.0), Vector4(11.0, -13.0, 4.8, 0.95), Vector4(-11.0, 5.5, 5.5, 0.62), Vector4(-12.5, -9.0, 3.8, 0.70),
	Vector4(11.0, 13.2, 3.8, 0.62), Vector4(0.0, -18.7, 2.6, 0.42), Vector4(-14.0, 19.0, 2.4, 0.30), Vector4(-0.5, -15.0, 2.6, 0.22)]
const TINTS: Array[Vector3] = [Vector3(1.0, 0.90, 0.76), Vector3(1.0, 0.96, 0.90), Vector3(1.0, 0.83, 0.62), Vector3(1.0, 0.89, 0.74), Vector3(1.0, 0.87, 0.70),
	Vector3(1.0, 0.79, 0.55), Vector3(1.0, 0.66, 0.36), Vector3(1.0, 0.60, 0.28), Vector3(0.72, 0.94, 1.0)]
const GAIN := 1.0
const EXPOSURE := 1.2
const LAMPS_WITH_SHADOW := 4
const COAT := Vector3(0.87, 0.84, 0.80)        ## how much bounce reaches the cat and things from the house
const COAT_LAMP := 0.21                        ## fur takes the whole light of a lamp

## The lamps of the hall itself: from, to, kelvin, energy, reach, angle, shadow, glow of its cone in the haze
const LAMPS := {
	&"stage": [Vector3(-4.4, 10.4, 7.2), Vector3(0.5, 0.0, 2.6), 4000.0, 62.0, 20.0, 37.0, true, 1.0],
	&"grid": [Vector3(8.0, 10.4, 2.6), Vector3(11.6, 0.0, -0.4), 5000.0, 58.0, 18.0, 41.0, true, 0.8],
	&"packing": [Vector3(9.6, 8.6, -10.6), Vector3(11.0, 0.0, -13.6), 3000.0, 38.0, 15.0, 40.0, true, 1.0],
	&"yard_lamp": [Vector3(-16.9, 5.6, 28.6), Vector3(-13.7, 0.4, 19.0), 2000.0, 46.0, 22.0, 34.0, true, 1.4],
	# A high bay just upstream of the scanner. Keep the name board outside
	# the centre of the cone, and the open flaps inside it for the whole reveal.
	&"infeed": [Vector3(-2.2, 10.3, 14.8), Vector3(0.0, 2.2, 15.95), 4300.0, 31.0, 12.5, 23.0, false, 0.48],
	&"city": [Vector3(-11.0, 10.5, 7.0), Vector3(-11.2, 0.0, 4.6), 3800.0, 34.0, 18.0, 33.0, false, 0.6],
	&"aisle": [Vector3(-5.6, 10.3, 12.0), Vector3(-11.1, 1.1, 9.3), 5200.0, 17.0, 16.4, 27.0, false, 0.35],
	&"pool": [Vector3(-12.2, 9.9, -7.4), Vector3(-12.6, 0.0, -9.4), 3500.0, 34.0, 16.0, 27.0, false, 0.7],
	&"fits": [Vector3(11.0, 6.6, 14.6), Vector3(11.0, 0.0, 12.8), 2700.0, 17.0, 11.0, 40.0, false, 0.8],
}

var env: Environment                           ## ours, a copy of that of the house with other values. null while the cat is in the house

var _lamps := {}                               ## id -> {light, energy, power}
var _beacons := {}                             ## id -> {node, light, glow}
var _alarm := 0.0
var _alarm_to := 0.0
var _dim := 1.0
var _dim_to := 1.0
var _dim_speed := 1.0
var _turned := 0.0
var _far: ImageTexture3D
var _before := {}
var _is_on := false
var _next_sky := 0.0
var _sky := PackedVector3Array([Vector3.ZERO, Vector3.ZERO, Vector3.ZERO])
var _sky_to := PackedVector3Array([Vector3.ZERO, Vector3.ZERO, Vector3.ZERO])


func _init() -> void:
	Steel.need_light()
	set_process(false)


func build(_depot: Node3D) -> void:
	var white := Image.create(1, 1, false, Image.FORMAT_RF)
	white.fill(Color(4.0, 0, 0))
	_far = ImageTexture3D.new()
	_far.create(Image.FORMAT_RF, 1, 1, 1, false, [white])
	for id: StringName in LAMPS:
		var a: Array = LAMPS[id]
		var s := spot(id, Depot.MIDDLE + a[0], Depot.MIDDLE + a[1], kelvin(a[2]), a[3], a[4], a[5], a[6])
		s.light_volumetric_fog_energy = a[7]
	fill(&"den", Depot.at(0.0, 3.5, -18.6), kelvin(1900.0), 1.5, 4.6)
	fill(&"control", Depot.at(-0.3, 6.7, -18.6), Color(0.62, 0.90, 1.0), 1.3, 4.2)
	fill(&"snow_door", Depot.at(14.0, 0.55, 20.3), Color(0.70, 0.82, 1.0), 0.6, 3.4).light_specular = 0.0
	for x: float in [-1.0, 1.0]: beacon(StringName("hall%d" % x), Depot.at(x * 17.4, 5.4, -6.0), Color(1.0, 0.55, 0.05))
	beacon(&"gate", Depot.at(-11.0, 4.1, 20.7), Color(1.0, 0.55, 0.05))


# --- what the parts ask for ---

## A lamp with a direction. The same id again moves it. The four lamps with a shadow are all made here, so ask without one.
func spot(id: StringName, from: Vector3, to: Vector3, color: Color, energy: float, reach: float, angle_degrees: float, shadow := false) -> SpotLight3D:
	var s := _light(id, SpotLight3D) as SpotLight3D
	s.light_color = color
	s.spot_range = reach
	s.spot_angle = angle_degrees
	s.spot_attenuation = 1.3
	s.spot_angle_attenuation = 0.75
	s.light_size = 0.0
	s.light_volumetric_fog_energy = 0.5
	s.shadow_enabled = shadow
	s.shadow_bias = 0.02
	s.shadow_normal_bias = 0.35         # more, and the shadow of a cat below a lamp 10 m high is gone
	s.shadow_blur = 1.2
	s.look_at_from_position(from, to, Vector3.UP if absf((to - from).normalized().y) < 0.99 else Vector3.RIGHT)
	_finish(id, s, energy)
	if shadow and shadows() > LAMPS_WITH_SHADOW: push_warning("The Depot: %s is lamp number %d with a shadow, four are allowed" % [id, shadows()])
	return s


## A soft light without a shadow and without a place that one sees.
func fill(id: StringName, at: Vector3, color: Color, energy: float, reach: float) -> OmniLight3D:
	var o := _light(id, OmniLight3D) as OmniLight3D
	o.position = at
	o.light_color = color
	o.omni_range = reach
	o.omni_attenuation = 1.3
	o.light_specular = 0.25
	o.light_volumetric_fog_energy = 0.15
	_finish(id, o, energy)
	return o


## How bright one lamp is, 1 as it was made. Never write light_energy yourself: dim() and the coat need to know it.
func power(id: StringName, share: float) -> void: if _lamps.has(id): _lamps[id].power = maxf(share, 0.0)


func shadows() -> int: return _lamps.values().filter(func(l: Dictionary) -> bool: return l.light.shadow_enabled).size()


## The colour of a glowing body as a camera sees it that is set to the lamps of the hall, so only half as yellow as it is. 2000 sodium, 2700 a living room, 4000 a hall, 6500 daylight.
static func kelvin(k: float) -> Color:
	var t := clampf(k, 1500.0, 12000.0) / 100.0
	var r := 1.0 if t <= 66.0 else clampf(1.2929 * pow(t - 60.0, -0.1332), 0.0, 1.0)
	var g := clampf(0.3901 * log(t) - 0.6318, 0.0, 1.0) if t <= 66.0 else clampf(1.1299 * pow(t - 60.0, -0.0755), 0.0, 1.0)
	var b := 1.0 if t >= 66.0 else 0.0 if t <= 19.0 else clampf(0.5432 * log(t - 10.0) - 1.1963, 0.0, 1.0)
	return Color(r, g, b).lerp(Color.WHITE, 0.45 if k > 2300.0 else 0.25)


## A lamp under an orange dome that turns while the alarm is on. at: the middle of its foot, it stands upright.
func beacon(id: StringName, at: Vector3, color: Color) -> void:
	if _beacons.has(id):
		_beacons[id].node.position = at
		return
	var n := Node3D.new()
	n.name = "Beacon" + String(id).to_pascal_case()
	n.position = at
	add_child(n)
	var k := Kit.new()
	k.cylinder(0.085, 0.05, Vector3.ZERO, Steel.paint(Steel.DARK, 0.4), 0.006)
	var glow := Steel.own("beam_dome").duplicate() as ShaderMaterial
	glow.set_shader_parameter("tint", color)
	k.lathe([[0.070, 0.05], [0.072, 0.13], [0.050, 0.175], [0.0, 0.185]], Vector3.ZERO, glow, 0.004, 20)
	k.build(n, "Dome", Kit.HERE, false)
	var s := SpotLight3D.new()
	s.light_color = color
	s.spot_range = 13.0
	s.spot_angle = 32.0
	s.spot_attenuation = 0.9
	s.light_volumetric_fog_energy = 2.0
	s.position = Vector3(0, 0.12, 0)
	s.visible = false
	n.add_child(s)
	_beacons[id] = {"node": n, "light": s, "glow": glow}


## All of them turn. pulse.gd calls it when the hall is wild.
func alarm(on: bool) -> void: _alarm_to = 1.0 if on else 0.0


## All lamps together: 1 as always, 0 dark. The skylight and the yard stay.
func dim(share: float, seconds: float) -> void:
	_dim_to = clampf(share, 0.0, 1.5)
	_dim_speed = absf(_dim_to - _dim) / maxf(seconds, 0.02)


func _light(id: StringName, kind: Variant) -> Light3D:
	if _lamps.has(id): return _lamps[id].light
	var l: Light3D = kind.new()
	l.name = String(id).to_pascal_case()
	add_child(l)
	return l


## A lamp that is right for concrete burns the coat of the cat white. So it leaves the cat out, and a weak twin shines on the cat alone.
func _finish(id: StringName, l: Light3D, energy: float) -> void:
	l.light_cull_mask = 0xFFFFFFFF & ~World.SEE_CAT
	var twin := l.get_node_or_null(^"Coat") as Light3D
	if twin == null:
		twin = SpotLight3D.new() if l is SpotLight3D else OmniLight3D.new()
		twin.name = "Coat"
		l.add_child(twin)
	for p: String in ["spot_range", "spot_angle", "spot_attenuation", "spot_angle_attenuation", "omni_range", "omni_attenuation", "light_specular"]: if p in l: twin.set(p, l.get(p))
	twin.light_cull_mask = World.SEE_CAT
	twin.light_volumetric_fog_energy = 0.0
	twin.light_color = l.light_color
	# In the incoming carton the head is framed by an almost black interior.
	# Keep a rim on the ears without bleaching the kraft flaps or the sign.
	var coat := 0.49 if id == &"infeed" else COAT_LAMP
	if id == &"van_step" or id == &"van_hold": coat = 0.45
	if id == &"van_bounce": coat = 0.77
	_lamps[id] = {"light": l, "twin": twin, "coat": coat, "energy": energy, "power": _lamps[id].power if _lamps.has(id) else 1.0, "outside": id == &"yard_lamp"}
	_shine(_lamps[id])


func _shine(l: Dictionary) -> void:
	var e: float = l.energy * l.power * (1.0 if l.outside else _dim)
	l.light.light_energy = e
	l.twin.light_energy = e * l.coat


# --- coming and going ---

func on() -> void:
	if _is_on: return
	_is_on = true
	_next_sky = 0.0
	var light: Node = World.light
	if light:
		_before = {"process": light.is_processing(), "sun": light.sun.visible, "moon": light.moon.visible, "exposure": light.exposure, "paused": light.bounce.paused, "hidden": []}
		light.set_process(false)
		light.sun.visible = false
		light.moon.visible = false
		light.bounce.paused = true
		for n: String in ["Dust", "MoverLamps"]:
			var o := light.get_node_or_null(NodePath(n))
			if o == null: continue
			_before.hidden.append([o, o.get("visible"), o.process_mode])
			if o is Node3D: (o as Node3D).visible = false
			o.process_mode = Node.PROCESS_MODE_DISABLED
		_lay_air(light)
	_shade_of_the_cat(true)
	# the house has 32 small places of one size for its lamps. Four lamps that shine 12 m far need larger ones
	var vp := get_viewport()
	_before.places = [vp.get_positional_shadow_atlas_quadrant_subdiv(0), vp.get_positional_shadow_atlas_quadrant_subdiv(1)]
	for q in 2: vp.set_positional_shadow_atlas_quadrant_subdiv(q, Viewport.SHADOW_ATLAS_QUADRANT_SUBDIV_1 if q == 0 else Viewport.SHADOW_ATLAS_QUADRANT_SUBDIV_4)
	set_process(true)
	_process(0.0)
	for i in 3: _sky[i] = _sky_to[i]


func off() -> void:
	if not _is_on: return
	_is_on = false
	set_process(false)
	_dim = 1.0
	_dim_to = 1.0
	_alarm = 0.0
	_alarm_to = 0.0
	_shade_of_the_cat(false)
	for q in (_before.get("places", []) as Array).size(): get_viewport().set_positional_shadow_atlas_quadrant_subdiv(q, _before.places[q])
	for l: Dictionary in _lamps.values(): _shine(l)
	RenderingServer.global_shader_parameter_set(&"depot_light", Vector4(1, 0, 0, 0))
	var light: Node = World.light
	if light == null: return
	(_before.world as WorldEnvironment).environment = light.env
	env = null
	RenderingServer.environment_set_volumetric_fog_volume_size(ProjectSettings.get_setting("rendering/environment/volumetric_fog/volume_size", 64), ProjectSettings.get_setting("rendering/environment/volumetric_fog/volume_depth", 64))
	light.sun.visible = _before.sun
	light.moon.visible = _before.moon
	light.exposure = _before.exposure
	light.bounce.paused = _before.paused
	for h: Array in _before.hidden:
		if h[0] is Node3D: (h[0] as Node3D).visible = h[1]
		(h[0] as Node).process_mode = h[2]
	var shown: Dictionary = light.bounce._shown
	if shown.has("far"): RenderingServer.global_shader_parameter_set(&"gi_far", shown.far)
	RenderingServer.global_shader_parameter_set(&"gi_on", 1.0 if shown.has("far") else 0.0)
	light.set_process(_before.process)
	light._follow_clock(true)                      # writes the sky, the sun and the night of the house again
	light.bounce.hurry()
	_before = {}


## The lamps leave the coat out, and with it the mesh that only throws the shadow of the cat. Here that one mesh is also on the layer of the room, or the cat would float.
func _shade_of_the_cat(here: bool) -> void:
	if World.cat == null: return
	var m := World.cat.find_child("Shadow", true, false) as VisualInstance3D
	if not m: return
	# Detach from the current lamps before changing which ones can see it.
	# Otherwise Forward+ keeps stale light pairs even after the hall sleeps.
	if here: _before.shadow_layers = m.layers
	RoomShadows.to_layer(m, m.layers | 1 if here else _before.get("shadow_layers", World.SEE_CAT))


## Our own Environment: a copy, so that nothing of the house has to be written back.
func _lay_air(light: Node) -> void:
	for n in light.get_children(): if n is WorldEnvironment: _before.world = n
	env = (light.env as Environment).duplicate()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.016, 0.017, 0.024)
	env.sky = null
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.34, 0.35, 0.40)
	env.ambient_light_energy = 0.12
	env.ssao_radius = 0.55
	env.ssao_intensity = 2.6
	env.ssao_power = 1.6
	env.glow_intensity = 0.55
	env.glow_hdr_threshold = 1.1
	env.volumetric_fog_density = 0.0055            # paper dust and the breath of machines: the cones of the lamps show, the far trusses vanish
	env.volumetric_fog_albedo = Color(0.95, 0.96, 1.0)
	env.volumetric_fog_emission = Color(0.20, 0.24, 0.34)
	env.volumetric_fog_emission_energy = 0.02
	env.volumetric_fog_anisotropy = 0.35
	env.volumetric_fog_length = 48.0
	env.volumetric_fog_detail_spread = 1.6
	env.volumetric_fog_ambient_inject = 0.0
	env.volumetric_fog_gi_inject = 0.0
	if env.volumetric_fog_enabled: RenderingServer.environment_set_volumetric_fog_volume_size(160, 96)
	(_before.world as WorldEnvironment).environment = env
	RenderingServer.global_shader_parameter_set(&"gi_far", _far)
	RenderingServer.global_shader_parameter_set(&"gi_on", 1.0)
	RenderingServer.global_shader_parameter_set(&"night", 0.0)
	RenderingServer.global_shader_parameter_set(&"sun_dir", Vector3.UP)
	RenderingServer.global_shader_parameter_set(&"sun_color", Vector3.ZERO)


func _process(delta: float) -> void:
	_dim = move_toward(_dim, _dim_to, _dim_speed * delta)
	_alarm = move_toward(_alarm, _alarm_to, delta * 1.5)
	for l: Dictionary in _lamps.values(): _shine(l)
	_turn_beacons(delta)
	RenderingServer.global_shader_parameter_set(&"depot_light", Vector4(_dim, _alarm * (0.5 + 0.5 * sin(_turned * 2.0)), 0, 0))
	_next_sky -= delta
	if _next_sky <= 0.0:
		_next_sky = 0.1
		_look_at_the_sky()
	var soft := 1.0 - exp(-delta * 9.0)
	for i in 3: _sky[i] = _sky[i].lerp(_sky_to[i], soft)
	RenderingServer.global_shader_parameter_set(&"sky_up", _sky[0])
	RenderingServer.global_shader_parameter_set(&"sky_side", _sky[1])
	RenderingServer.global_shader_parameter_set(&"sky_down", _sky[2])
	var light: Node = World.light
	if light == null or env == null: return
	env.tonemap_exposure = EXPOSURE
	light.exposure = EXPOSURE                      # the paw reads it for the glow of what it could touch
	if not light._moods.is_empty(): light._fade_moods(delta)
	env.adjustment_enabled = light.env.adjustment_enabled


func _turn_beacons(delta: float) -> void:
	var pulse: Node = Depot.now.pulse if Depot.now else null
	_turned += delta * 5.2 * clampf(absf(float(pulse.get("speed"))) if pulse else 1.0, 0.0, 1.6)
	for b: Dictionary in _beacons.values():
		b.light.visible = _alarm > 0.01
		b.light.light_energy = 9.0 * _alarm
		b.light.rotation = Vector3(-0.12, _turned, 0.0)
		b.glow.set_shader_parameter("power", _alarm)
		b.glow.set_shader_parameter("turned", _turned)


## Ten times a second: what the cat and the things of the house get from all sides at the place of the cat.
func _look_at_the_sky() -> void:
	var at: Vector3 = World.cat.global_position + Vector3(0, 0.15, 0) if World.cat else Depot.at(0, 0.3, 5)
	_sky_to[0] = light_at(at, Vector3.UP, _dim) * COAT / 0.8
	_sky_to[1] = (light_at(at, Vector3.RIGHT, _dim) + light_at(at, Vector3.LEFT, _dim) + light_at(at, Vector3.BACK, _dim) + light_at(at, Vector3.FORWARD, _dim)) * COAT / 3.2
	_sky_to[2] = light_at(at, Vector3.DOWN, _dim) * COAT / 0.8


## The same as hall_light() in steel_light.gdshaderinc: how much light comes from all sides onto n at p.
static func light_at(p: Vector3, n: Vector3, lamps_on := 1.0) -> Vector3:
	var q := p - Depot.MIDDLE
	var lamps := Vector3.ZERO
	for i in ISLES.size():
		var c := ISLES[i]
		var d := Vector3(c.x, 0.0, c.y) - q
		var r2 := d.length_squared()
		var f := maxf(0.30 + 0.70 * d.dot(n) / sqrt(r2 + 0.6), 0.0)
		lamps += TINTS[i] * (c.w * f * c.z * c.z * 0.34 / (r2 + c.z * c.z * 0.55))
	lamps += Vector3(0.030, 0.029, 0.027) * (0.60 + 0.40 * n.y)
	lamps *= lerpf(1.0, 0.26, smoothstep(2.5, 11.0, q.y))
	var s := Vector3(clampf(q.x, -1.5, 1.5), 12.5, clampf(q.z, -14.0, 6.0)) - q
	var s2 := s.length_squared()
	# The long roof light wraps round vertical faces. The far side of a
	# carton or of the cat still picks up a little blue from the sheet walls.
	var sky := Vector3(0.34, 0.51, 0.82) * ((0.27 + 0.73 * maxf(s.dot(n) / sqrt(s2 + 0.01), 0.0)) * 15.0 / (s2 + 88.0))
	return (lamps * lamps_on + sky + Vector3(0.007, 0.009, 0.013)) * GAIN
