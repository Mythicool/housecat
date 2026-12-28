class_name HouseLight
extends Node3D
## Sun, moon, sky, lamps, bounce light, exposure. World.light. Everything follows World.clock.hour for the 21st of December at 45 degrees north.
##   World.light.add_lamp(&"desk", lamp_node, Color(1, 0.8, 0.6), 1.0, 5.0, Vector3(0, 0.4, 0))      energy 1 = a 60 watt bulb
##   World.light.switch(&"desk", true)
##   World.light.mood(&"party", Color(1.0, 0.3, 0.8), 0.6, 4.0)      a tint over the whole picture for 4 seconds, the hour and the lamps stay as they are

const LAT := deg_to_rad(45.0)
const TILT := deg_to_rad(-23.44)
const STRETCH := 0.953           ## a little slower than the real sun: up at 7:30, down at 16:30
const EYE := 0.62                ## exposure where the light is 1
const ADAPT := 0.85              ## 1 would make every room equally bright
const DARKEST := 0.055           ## below this the eye gives up
const FADE := 0.6                ## seconds that a mood needs to come and to go

const BENCH_MSAA := {"off": Viewport.MSAA_DISABLED, "2": Viewport.MSAA_2X, "4": Viewport.MSAA_4X, "8": Viewport.MSAA_8X}

var env: Environment
var sun: DirectionalLight3D
var moon: DirectionalLight3D
var sky_mat: ShaderMaterial
var clouds: WinterClouds
var lamps := {}                  ## id -> {node, light, on, color, energy, glow}
var elevation := 0.0             ## of the sun, degrees
var night := 0.0                 ## 0 day .. 1 night
var bounce: Bounce               ## the light that walls and floors throw back
var sky_up := Vector3.ZERO       ## light of the sky: from above, from the horizon, from the snow
var sky_side := Vector3.ZERO
var sky_down := Vector3.ZERO
var _hour := -99.0
var _day := -1
var overcast := 0.0: set = set_overcast      ## 0 clear sky .. 1 thick snow clouds. The garden sets it together with the snowfall
var automatic := true            ## lamps follow their hours. The human sets it to false when they take over the switches
var _kept := {}                  ## who -> the lamps that have to burn for them, see keep_lit()
var _asked := {}                 ## such a lamp -> [on, brightness] that it gets when nobody needs it any more
var _ray_to := Vector3.UP        ## sun by day, moon by night
var _ray_light := Vector3.ZERO
var exposure := 0.0              ## what the eye makes of the brightness of the room

var _moods := {}                 ## id -> {tint, strength, left (INF = until it is ended), now (0 .. strength), shown (its colour on the way to tint)}
var _grade := Gradient.new()     ## black .. the colour that white has under all moods together

## When the lamps of the house burn: [on, off, brightness]. Lamps that are not listed wait for switch().
const HOURS := {
	&"ceiling_kitchen": [[6.6, 8.2, 0.8], [16.1, 22.0, 0.4]], &"ceiling_living": [[16.1, 22.6, 1.0]], &"ceiling_hall": [[16.1, 22.6, 1.0], [22.6, 7.4, 0.08]],
	&"ceiling_entry": [[17.0, 21.0, 0.8]], &"ceiling_bedroom": [[6.5, 7.6, 0.8], [21.6, 22.6, 0.8]], &"ceiling_office": [[8.6, 9.6, 0.8], [15.8, 17.2, 1.0]],
	&"ceiling_bath": [[7.7, 8.4, 1.0], [22.0, 22.4, 1.0]], &"bath_mirror": [[7.7, 8.5, 1.0], [16.1, 22.5, 0.45]], &"desk": [[8.7, 12.4, 0.8], [14.6, 18.0, 1.0]],
	&"ceiling_utility": [[7.0, 22.4, 0.6]],         # no window in there, and the human always forgets this lamp
	&"street": [[16.0, 8.0, 1.0]],
}

## Colour of the sun for its height in degrees, linear light. A camera sets its white between sun and sky, so the sun at noon is only a little warm.
const SUN := [
	[0.0, Vector3(1.0, 0.36, 0.11)], [3.0, Vector3(1.0, 0.56, 0.28)], [7.0, Vector3(1.0, 0.75, 0.51)], [13.0, Vector3(1.0, 0.87, 0.72)], [21.0, Vector3(1.0, 0.94, 0.84)],
]

## Colours of the sky for the height of the sun in degrees: [height, above, horizon], linear light.
const SKY := [
	[-12.0, Vector3(0.0085, 0.0170, 0.0460), Vector3(0.0190, 0.0310, 0.0640)],
	[-6.0, Vector3(0.0150, 0.0270, 0.0720), Vector3(0.0700, 0.0620, 0.0950)],
	[-2.0, Vector3(0.0600, 0.1000, 0.2300), Vector3(0.3600, 0.2700, 0.3000)],
	[1.0, Vector3(0.1500, 0.2200, 0.4200), Vector3(0.7600, 0.5400, 0.4600)],
	[5.0, Vector3(0.2800, 0.4100, 0.7200), Vector3(1.1500, 0.9400, 0.7900)],
	[12.0, Vector3(0.3700, 0.5900, 1.0800), Vector3(1.2000, 1.3200, 1.5200)],
	[22.0, Vector3(0.4300, 0.7100, 1.3000), Vector3(1.2200, 1.4600, 1.8400)],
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
	moon.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL          # its shadows are soft and dim. Two parts would draw the house twice in every picture
	moon.directional_shadow_max_distance = 22.0
	moon.directional_shadow_pancake_size = 80.0
	moon.shadow_bias = 0.02
	moon.shadow_normal_bias = 0.6
	add_child(moon)
	env = Environment.new()
	sky_mat = ShaderMaterial.new()
	sky_mat.shader = load("res://shaders/house/sky.gdshader")
	clouds = WinterClouds.new(sky_mat)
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
	env.ssao_intensity = 2.0
	env.ssao_power = 1.8
	env.ssao_light_affect = 0.06
	env.ssr_max_steps = 64
	env.ssr_fade_in = 0.12
	env.ssr_fade_out = 1.5
	env.ssr_depth_tolerance = 0.15
	env.glow_enabled = true
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_SOFTLIGHT
	env.glow_intensity = 0.35
	env.volumetric_fog_density = 0.0045            # more than that lays a milky veil over dark furniture near a sunny window
	env.volumetric_fog_albedo = Color(1, 1, 1)
	env.volumetric_fog_anisotropy = 0.62
	env.volumetric_fog_length = 14.0
	env.volumetric_fog_ambient_inject = 0.0
	env.volumetric_fog_gi_inject = 0.0
	env.tonemap_agx_contrast = 1.58
	_grade.set_color(0, Color.BLACK)
	_grade.set_color(1, Color.WHITE)
	var paint := GradientTexture1D.new()
	paint.gradient = _grade
	env.adjustment_color_correction = paint
	env.adjustment_enabled = true                  # until the game is ready, so that the first mood finds its shader
	World.booted.connect(func() -> void: env.adjustment_enabled = not _moods.is_empty())
	Bus.spells_end.connect(func(_why: StringName) -> void:
		_moods.clear()
		_show_moods())
	var w := WorldEnvironment.new()
	w.environment = env
	add_child(w)
	add_child(Dust.make())
	# Boot only. Both quality and render scale can change MSAA and invalidate pipelines.
	var vp := get_viewport()
	Quality.apply(vp, env)
	if World.is_test and World.arg("auto") in ["t_cost", "t_stutter"]:
		# Finalize the benchmark override in this same boot step, before drawing the house.
		if World.args.has("msaa"):
			var mode := World.arg("msaa")
			if BENCH_MSAA.has(mode):
				vp.msaa_3d = BENCH_MSAA[mode] as Viewport.MSAA
			else:
				print("RESULT BAD, use --msaa=off, 2, 4 or 8 in separate runs")
				get_tree().quit(2)
		print("  Fixed MSAA %s, quality %s, scale %.2f. Compare --msaa=off, 2, 4 or 8 in separate runs." % [BENCH_MSAA.find_key(vp.msaa_3d), Cfg.v("video/quality"), vp.scaling_3d_scale])
	bounce = Bounce.new(clouds)
	_follow_clock(true)


func _exit_tree() -> void:
	bounce.close()


## Reads the solid boxes again. Call it after furniture was built or taken away.
func refresh() -> void:
	bounce.gather()


## Waits until light and exposure have settled, for tests that jump to another hour.
func settle(frames := 90) -> void:
	_follow_clock(true)
	bounce.hurry()
	for i in frames: await get_tree().process_frame


# =====================================================================  the sun
## Direction to the sun for an hour of the day.
static func sun_at(hour: float) -> Vector3:
	var h := deg_to_rad(15.0 * (hour - 12.0) * STRETCH)
	var up := sin(LAT) * sin(TILT) + cos(LAT) * cos(TILT) * cos(h)
	var south := sin(LAT) * cos(TILT) * cos(h) - cos(LAT) * sin(TILT)
	var west := cos(TILT) * sin(h)
	return Vector3(-west, up, south).normalized()


func _process(delta: float) -> void:
	_follow_clock(false)
	if not _moods.is_empty(): _fade_moods(delta)
	var list := []
	for id: StringName in lamps:
		var l: Dictionary = lamps[id]
		if not l.on: continue
		var o: Light3D = l.light
		var c := o.light_color.srgb_to_linear() * o.light_energy
		list.append([o.global_position, Vector3(c.r, c.g, c.b), l.reach])
	bounce.step(_ray_to, _ray_light, sky_up, sky_side, sky_down, list)
	_adapt(delta)


## Automatic exposure. It follows the light of the room and of the side one looks at, not the picture itself, so a black cat close to the camera does not turn the room white.
## The eye never makes up for everything: a dark room stays darker than a bright one.
func _adapt(delta: float) -> void:
	var cam := get_viewport().get_camera_3d()
	if cam == null: return
	var p := cam.global_position
	if World.cat and Plan.room_at(p) == &"outside" and Plan.room_at(World.cat.global_position) != &"outside": p = p.move_toward(World.cat.global_position, 0.45)          # in the niche of a window it still looks into the room
	var l := bounce.brightness(p, -cam.global_basis.z)
	if l == 0.0: return
	if l < 0.0: l = sky_side.y
	var want := EYE * pow(maxf(l, DARKEST), -ADAPT)
	var speed := 1.3 if not World.is_test else 20.0
	exposure = want if exposure == 0.0 else exp(lerpf(log(exposure), log(want), 1.0 - exp(-delta * speed)))
	env.tonemap_exposure = exposure


func _follow_clock(force: bool) -> void:
	var hour := World.clock.hour if World.clock else 9.0
	var day := World.clock.day if World.clock else 1
	# Follow bright cloud edges in small steps. A stopped clock holds the picture still.
	if not force and day == _day and absf(hour - _hour) < 0.0005: return
	_hour = hour
	_day = day
	var d := sun_at(hour)
	elevation = rad_to_deg(asin(d.y))
	night = 1.0 - smoothstep(-7.0, 1.0, elevation)
	# The moon stands high in the south at midnight in winter.
	var m := sun_at(fposmod(hour + 12.0, 24.0))
	m.y = absf(m.y) + 0.35
	m = Vector3(m.x, maxf(m.y, 0.3), absf(m.z) + 0.2).normalized()
	_ray_to = d if elevation > -0.6 else m
	var daylight := 9.0 * smoothstep(-0.6, 9.0, elevation) * pow(1.0 - overcast, 1.5)
	var cv: Vector3 = _between(SUN, elevation)[0]
	var shade := clouds.follow(_ray_to, WinterClouds.drift(day, hour), overcast, cv * daylight, night)
	var c := Color(cv.x, cv.y, cv.z).linear_to_srgb()
	sun.look_at_from_position(d * 50.0, Vector3.ZERO, Vector3.UP)
	# Thin cloud scatters light around the solar disc. Keep low sun shadows narrow
	# so the penumbra of a distant tree doesn't turn to noise at sunrise.
	sun.light_angular_distance = lerpf(0.22, 0.60 + 0.26 * shade, smoothstep(2.0, 9.0, elevation))
	sun.light_color = c
	sun.light_energy = daylight * (1.0 - 0.81 * shade)
	sun.visible = elevation > -0.6
	moon.look_at_from_position(m * 50.0, Vector3.ZERO, Vector3.UP)
	moon.light_color = Color(0.66, 0.79, 1.0)
	var moon_beam := lerpf(1.0 - 0.67 * shade, 0.10, overcast)
	moon.light_energy = 0.19 * smoothstep(0.55, 1.0, night) * moon_beam
	moon.visible = moon.light_energy > 0.001
	_sky_colors(d, cv, daylight)
	var source := sun if elevation > -0.6 else moon
	var cl := source.light_color.srgb_to_linear() * source.light_energy
	_ray_light = Vector3(cl.r, cl.g, cl.b)
	sky_mat.set_shader_parameter("sun", d)
	sky_mat.set_shader_parameter("moon", m)
	RenderingServer.global_shader_parameter_set(&"sun_dir", _ray_to)
	RenderingServer.global_shader_parameter_set(&"sun_color", _ray_light)
	RenderingServer.global_shader_parameter_set(&"night", night)
	RenderingServer.global_shader_parameter_set(&"sky_up", sky_up)
	RenderingServer.global_shader_parameter_set(&"sky_side", sky_side)
	RenderingServer.global_shader_parameter_set(&"sky_down", sky_down)
	_lamp_hours()


func set_overcast(v: float) -> void:
	overcast = clampf(v, 0.0, 1.0)
	if env: _follow_clock(true)


## The values of a table for a height of the sun.
static func _between(table: Array, height: float) -> Array:
	var i := 0
	while i < table.size() - 2 and height > table[i + 1][0]: i += 1
	var f := clampf((height - table[i][0]) / (table[i + 1][0] - table[i][0]), 0.0, 1.0)
	var r := []
	for k in range(1, table[i].size()): r.append((table[i][k] as Vector3).lerp(table[i + 1][k], f))
	return r


func _sky_colors(d: Vector3, color: Vector3, daylight: float) -> void:
	var s := _between(SKY, elevation)
	var gray: float = (s[0].y + s[1].y) * 0.5            # clouds spread the light evenly
	sky_up = s[0].lerp(Vector3(0.94, 1.0, 1.08) * gray * 1.10, overcast)
	sky_side = s[1].lerp(Vector3(0.95, 1.0, 1.06) * gray * 0.85, overcast)
	# A fraction of the intercepted beam returns as diffuse skylight. Snow reflects
	# both the attenuated beam and the sky back through windows into the rooms.
	var up := maxf(d.y, 0.0)
	var scatter := (daylight - sun.light_energy) * up * 0.16
	sky_up += color * scatter
	sky_side += color * scatter * 0.45
	sky_down = (color * sun.light_energy * up + sky_up * 0.55 + sky_side * 0.45) * 0.82


# =====================================================================  moods
## Lays a colour over everything that the light shows: white becomes tint, dark tints make it dark (the eye does not get used to it). It fades in, stays for so many seconds (0 = until somebody ends it) and fades out.
## Several at once multiply. The same id again changes the colour softly. strength 0 ends it with a fade, Bus.spells_end ends all of them at once.
func mood(id: StringName, tint: Color, strength: float, seconds: float) -> void:
	if strength <= 0.0:
		if _moods.has(id): _moods[id].strength = 0.0
		return
	if not _moods.has(id): _moods[id] = {"now": 0.0, "shown": tint}
	_moods[id].merge({"tint": tint, "strength": minf(strength, 1.0), "left": seconds if seconds > 0.0 else INF}, true)


func has_mood(id: StringName) -> bool: return _moods.has(id)


func _fade_moods(dt: float) -> void:
	for id: StringName in _moods.keys():
		var m: Dictionary = _moods[id]
		if m.now >= m.strength: m.left -= dt
		if m.left <= 0.0: m.strength = 0.0
		m.now = move_toward(m.now, m.strength, dt / FADE)
		m.shown = (m.shown as Color).lerp(m.tint, 1.0 - exp(-dt * 12.0))
		if m.now <= 0.0 and m.strength <= 0.0: _moods.erase(id)
	_show_moods()


func _show_moods() -> void:
	var c := Color.WHITE
	for m: Dictionary in _moods.values(): c *= Color.WHITE.lerp(m.shown, m.now)
	c.a = 1.0
	if not c.is_equal_approx(_grade.get_color(1)): _grade.set_color(1, c)
	env.adjustment_enabled = not _moods.is_empty()


# =====================================================================  lamps
## Registers a lamp. node: the thing that is a lamp (its glowing parts use the glow shader). energy 1 is a 60 watt bulb. reach in metres. at: place of the bulb inside the node.
func add_lamp(id: StringName, node: Node3D, color := Color(1.0, 0.905, 0.775), energy := 1.0, reach := 6.0, at := Vector3.ZERO) -> void:
	var l := OmniLight3D.new()
	l.light_color = color
	l.light_energy = energy * 2.0
	l.omni_range = reach
	l.omni_attenuation = 2.0        # like real light, and like the probes count it
	l.light_size = 0.0              # a real size gives nicer shadows, but costs 3.4 ms for all lamps together at 2560 x 1440
	l.shadow_blur = 1.4
	l.shadow_enabled = true
	l.shadow_bias = 0.03
	l.position = at
	l.visible = false
	node.add_child(l)
	lamps[id] = {"node": node, "light": l, "on": false, "near": true, "full": l.light_energy, "bright": 1.0, "reach": reach}       # near: see VisibleRooms
	_lamp_hours()


## The lamp in the street. It shines through the big windows at night.
func add_street(id: StringName, node: Node3D, at: Vector3) -> void:
	var l := SpotLight3D.new()
	l.light_color = Color(1.0, 0.66, 0.36)
	l.light_energy = 5.0
	l.spot_range = 26.0
	l.spot_angle = 62.0
	l.spot_attenuation = 2.0
	l.shadow_blur = 1.4
	l.shadow_enabled = true
	l.shadow_bias = 0.04
	l.light_volumetric_fog_energy = 0.6
	node.add_child(l)
	l.look_at_from_position(at, Vector3(-2.6, 0.0, 3.0), Vector3.UP)
	l.visible = false
	lamps[id] = {"node": node, "light": l, "on": false, "near": true, "full": l.light_energy, "bright": 1.0, "reach": 26.0, "street": true}
	_lamp_hours()


func switch(id: StringName, on: bool, brightness := 1.0) -> void:
	if not lamps.has(id): return
	var l: Dictionary = lamps[id]
	if automatic and is_kept(id):
		_asked[id] = [on, brightness]
		if not on: brightness = 1.0
		on = true
	if l.on == on and l.bright == brightness: return
	l.on = on
	l.bright = brightness
	l.light.visible = on and l.near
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


## Somebody (who) wants these lamps to burn, whatever the hour is. Again with more lamps: those too. Without lamps: they are done, and every lamp does what was asked of it meanwhile.
## A power cut and a house that has to be dark (automatic = false) are stronger. Only for lamps that something switches by the clock.
func keep_lit(who: StringName, ids: Array = []) -> void:
	var before: Array = _kept.get(who, [])
	if ids.is_empty(): _kept.erase(who)
	else: _kept[who] = ids
	for id: StringName in ids:
		if not lamps.has(id) or before.has(id): continue
		if not _asked.has(id): _asked[id] = [lamps[id].on, lamps[id].bright]
		if automatic: switch(id, _asked[id][0], _asked[id][1])
	for id: StringName in _asked.keys():
		if is_kept(id): continue
		var was: Array = _asked[id]
		_asked.erase(id)
		if automatic: switch(id, was[0], was[1])


func is_kept(id: StringName) -> bool: return _kept.values().any(func(ids: Array) -> bool: return ids.has(id))
