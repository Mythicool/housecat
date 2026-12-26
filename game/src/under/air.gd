extends Node3D
## Light, air and sky of the Under. One sun comes through four cracks in the boards, stands in the dust as shafts, lies on the floor as strips and goes out again from there as warm light.
## The bounce light of the house stays switched on, but it is told another sky: sky_up, sky_side and sky_down follow the place of the cat, and its field of solid boxes says "nothing near".
## So the coat of the cat and every thing from the house look as good as upstairs. The hall itself and all old things work out the same light for each pixel (shaders/under/cave.gdshaderinc).
## on() and off() are called by under.gd only. off() gives back every value.

const Close := preload("res://src/under/close.gd")
const Motes := preload("res://src/under/air_motes.gd")

const FALL := Vector3(-0.35, -1.0, 0.55)       ## the way of the sun for each metre down. The same numbers stand in cave.gdshaderinc
const SKY := 24.0
const FLOOR := 0.5
const LINES: Array[Vector4] = [Vector4(32.0, 47.5, -3.2, 0.62), Vector4(27.6, 44.4, -22.4, 0.62), Vector4(33.6, 50.4, 6.4, 0.62), Vector4(28.7, 32.4, -12.8, 0.56)]          ## x from, x to, z, width. The last one is short: it shines on the overlook
const GOLD := Color(1.0, 0.80, 0.54)
const SUN := 8.0
const EXPOSURE := 1.55
const DARK_AT_FIRST := 0.70                    ## the eye comes out of a sleeve
const SEEING := 1.6                            ## seconds until it is used to the dark
const LAMPS_WITH_SHADOW := 4
const COAT := Vector3(0.70, 0.66, 0.60)         ## so much of the light from all sides reaches the cat and the things from the house. More, and the gray coat is white, as in no room upstairs
const COAT_LAMP := 0.16                        ## the same for lamps: fur takes the whole light of a lamp, but only a third of a sun
const NO_SUN := 1 << 19                        ## picture layer of boards and beams: the sun is behind them, but in their joints it would still draw bright dots

var cracks: Array[Dictionary] = []
var sun: DirectionalLight3D
var env: Environment                           ## ours, a copy of that of the house with other values. null while the cat is in the house

var _lamps := {}
var _shade := PackedFloat32Array([0, 0, 0, 0])         ## asked for
var _dark := PackedFloat32Array([0, 0, 0, 0])          ## reached
var _soles: Array[MeshInstance3D] = []
var _boost := 1.0
var _boost_left := 0.0
var _boost_now := 1.0
var _since := 0.0
var _far: ImageTexture3D
var _before := {}
var _is_on := false


func _init() -> void:
	for i in LINES.size():
		var l := LINES[i]
		cracks.append({"a": Vector3(l.x, SKY, l.z), "b": Vector3(l.y, SKY, l.z), "wide": l.w, "bright": i < 3})
	set_process(false)


func build(under: Node3D) -> void:
	Close.need_cracks()
	sun = DirectionalLight3D.new()
	sun.name = "Sun"
	sun.light_color = GOLD
	sun.light_energy = SUN
	sun.light_angular_distance = 0.0               # a real size makes Godot look for the sky far beyond its shadow picture, and then the sun shines through the boards
	sun.shadow_blur = 2.2
	sun.light_volumetric_fog_energy = 2.6
	sun.light_cull_mask = 0xFFFFFFFF & ~NO_SUN
	sun.shadow_enabled = true
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	sun.directional_shadow_split_1 = 0.14
	sun.directional_shadow_max_distance = 78.0
	sun.directional_shadow_fade_start = 1.0
	sun.directional_shadow_blend_splits = true
	sun.directional_shadow_pancake_size = 60.0
	sun.shadow_bias = 0.04
	sun.shadow_normal_bias = 1.0
	add_child(sun)
	sun.look_at_from_position(Vector3(36, 12, 0) - FALL * 20.0, Vector3(36, 12, 0))
	var white := Image.create(1, 1, false, Image.FORMAT_RF)
	white.fill(Color(4.0, 0, 0))
	_far = ImageTexture3D.new()
	_far.create(Image.FORMAT_RF, 1, 1, 1, false, [white])
	_make_cracks()
	await under.call(&"breath")
	var made: Array[ArrayMesh] = []
	await under.call(&"aside", func() -> void: made.append(Motes.mesh(LINES, FALL)))
	add_child(Motes.make(made[0]))


## The bright room above, seen through the crack, and the sole of whoever stands on it.
func _make_cracks() -> void:
	for i in LINES.size():
		var l := LINES[i]
		var glow := MeshInstance3D.new()
		glow.name = "Crack%d" % i
		var q := QuadMesh.new()
		q.size = Vector2(l.y - l.x, 3.4)
		q.orientation = PlaneMesh.FACE_Y
		q.flip_faces = true
		var m := ShaderMaterial.new()
		m.shader = load("res://shaders/under/crack.gdshader")
		m.set_shader_parameter("number", i)
		q.material = m
		glow.mesh = q
		glow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		glow.position = Vector3((l.x + l.y) * 0.5, SKY + 1.9, l.z - 1.0)
		add_child(glow)
		var sole := MeshInstance3D.new()
		sole.name = "Sole%d" % i
		var b := BoxMesh.new()
		b.size = Vector3(1.0, 0.5, 2.6)
		b.material = Mats.plain(Color(0.03, 0.025, 0.02), 0.9)
		sole.mesh = b
		sole.position = Vector3((l.x + l.y) * 0.5, SKY + 1.35, l.z)
		sole.visible = false
		add_child(sole)
		_soles.append(sole)


# --- what the parts ask for ---

## A lamp with a direction. The same id again moves it. At most four in the whole place have a shadow.
func spot(id: StringName, from: Vector3, to: Vector3, color: Color, energy: float, reach: float, angle_degrees: float, shadow := false) -> SpotLight3D:
	var s := _lamps.get(id) as SpotLight3D
	if s == null:
		s = SpotLight3D.new()
		s.name = String(id).to_pascal_case()
		_lamps[id] = s
		add_child(s)
	s.light_color = color
	s.light_energy = energy
	s.spot_range = reach
	s.spot_angle = angle_degrees
	s.spot_attenuation = 1.4
	s.spot_angle_attenuation = 1.6
	s.light_volumetric_fog_energy = 0.35
	s.shadow_enabled = shadow
	s.shadow_bias = 0.04
	s.shadow_blur = 1.6
	s.look_at_from_position(from, to, Vector3.UP if absf((to - from).normalized().y) < 0.99 else Vector3.RIGHT)
	_for_the_coat(s)
	if shadow and shadows() > LAMPS_WITH_SHADOW: push_warning("The Under: %s is lamp number %d with a shadow, four are allowed" % [id, shadows()])
	return s


## A soft light without a shadow and without a place that one sees.
func fill(id: StringName, at: Vector3, color: Color, energy: float, reach: float) -> OmniLight3D:
	var o := _lamps.get(id) as OmniLight3D
	if o == null:
		o = OmniLight3D.new()
		o.name = String(id).to_pascal_case()
		_lamps[id] = o
		add_child(o)
	o.position = at
	o.light_color = color
	o.light_energy = energy
	o.omni_range = reach
	o.omni_attenuation = 1.3
	o.light_specular = 0.25
	o.light_volumetric_fog_energy = 0.2
	_for_the_coat(o)
	return o


## A lamp that is right for bricks burns the coat of the cat white. So it leaves the cat out, and a weak twin shines on the cat alone. The twin follows whatever somebody does to the lamp.
func _for_the_coat(l: Light3D) -> void:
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
	twin.light_energy = l.light_energy * COAT_LAMP


func shadows() -> int:
	return _lamps.values().filter(func(l: Light3D) -> bool: return l.shadow_enabled).size()


## Somebody stands on a crack: 0 bright .. 1 dark. It gets there within a fifth of a second.
func shade(crack: int, share: float) -> void:
	if crack >= 0 and crack < _shade.size(): _shade[crack] = clampf(share, 0.0, 1.0)


## All cracks brighter for a while.
func shine(boost: float, seconds: float) -> void:
	_boost = maxf(boost, 0.0)
	_boost_left = seconds


# --- coming and going ---

func on() -> void:
	if _is_on: return
	_is_on = true
	_since = 0.0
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
	set_process(true)
	_process(0.0)


func off() -> void:
	if not _is_on: return
	_is_on = false
	set_process(false)
	_shade.fill(0.0)
	_dark.fill(0.0)
	_boost_left = 0.0
	_boost_now = 1.0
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


## Our own Environment: a copy, so that nothing of the house has to be written back.
func _lay_air(light: Node) -> void:
	for n in light.get_children(): if n is WorldEnvironment: _before.world = n
	env = (light.env as Environment).duplicate()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.03, 0.024, 0.018)
	env.sky = null
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.36, 0.32, 0.28)
	env.ambient_light_energy = 0.4
	env.ssao_radius = 0.75
	env.ssao_intensity = 2.6
	env.ssao_power = 1.7
	env.glow_intensity = 0.55
	env.glow_hdr_threshold = 1.1
	env.volumetric_fog_density = 0.010
	env.volumetric_fog_albedo = Color(1.0, 0.93, 0.82)
	env.volumetric_fog_emission = Color(0.36, 0.27, 0.19)
	env.volumetric_fog_emission_energy = 0.028
	env.volumetric_fog_anisotropy = 0.55
	env.volumetric_fog_length = 60.0
	env.volumetric_fog_detail_spread = 1.6
	env.volumetric_fog_ambient_inject = 0.0
	env.volumetric_fog_gi_inject = 0.0
	if env.volumetric_fog_enabled: RenderingServer.environment_set_volumetric_fog_volume_size(192, 128)
	(_before.world as WorldEnvironment).environment = env
	RenderingServer.global_shader_parameter_set(&"gi_far", _far)
	RenderingServer.global_shader_parameter_set(&"gi_on", 1.0)
	RenderingServer.global_shader_parameter_set(&"night", 0.0)
	RenderingServer.global_shader_parameter_set(&"sun_dir", -FALL.normalized())


func _process(delta: float) -> void:
	_since += delta
	_boost_left -= delta
	_boost_now = lerpf(_boost_now, _boost if _boost_left > 0.0 else 1.0, 1.0 - exp(-delta * 3.0))
	var c := Vector4.ZERO
	for i in 4:
		_dark[i] = move_toward(_dark[i], _shade[i], delta * 5.0)
		c[i] = (1.0 - _dark[i]) * _boost_now
		var sole := _soles[i]
		sole.visible = _dark[i] > 0.02
		if sole.visible: sole.scale.x = (LINES[i].y - LINES[i].x + 0.8) * _dark[i]
	RenderingServer.global_shader_parameter_set(&"under_cracks", c)
	sun.light_energy = SUN * _boost_now
	for l: Light3D in _lamps.values():
		var twin := l.get_node(^"Coat") as Light3D
		twin.light_energy = l.light_energy * COAT_LAMP
		twin.light_color = l.light_color
	var light: Node = World.light
	if light == null or env == null: return
	var seen := EXPOSURE * lerpf(DARK_AT_FIRST, 1.0, smoothstep(0.0, SEEING, _since))
	env.tonemap_exposure = seen
	light.exposure = seen                          # the paw reads it for the glow of what it could touch
	if not light._moods.is_empty(): light._fade_moods(delta)
	env.adjustment_enabled = light.env.adjustment_enabled
	var at: Vector3 = World.cat.global_position + Vector3(0, 0.15, 0) if World.cat else Vector3(23, 2.6, 0)
	RenderingServer.global_shader_parameter_set(&"sky_up", light_at(at, Vector3.UP, c) * COAT / 0.8)
	RenderingServer.global_shader_parameter_set(&"sky_side", (light_at(at, Vector3.RIGHT, c) + light_at(at, Vector3.LEFT, c) + light_at(at, Vector3.BACK, c) + light_at(at, Vector3.FORWARD, c)) * COAT / 3.2)
	RenderingServer.global_shader_parameter_set(&"sky_down", light_at(at, Vector3.DOWN, c) * COAT / 0.8)
	var g := GOLD.srgb_to_linear() * sun.light_energy
	RenderingServer.global_shader_parameter_set(&"sun_color", Vector3(g.r, g.g, g.b))


## The same as cave_light() in cave.gdshaderinc: how much light comes from all sides onto n at p.
static func light_at(p: Vector3, n: Vector3, open := Vector4.ONE) -> Vector3:
	var high := clampf((p.y - FLOOR) / 23.5, 0.0, 1.0)
	var below := Vector3(0.150, 0.105, 0.066).lerp(Vector3(0.090, 0.066, 0.046), high)
	var above := Vector3(0.086, 0.097, 0.118).lerp(Vector3(0.120, 0.104, 0.086), high)
	var all := Vector3(0.084, 0.086, 0.094).lerp(Vector3(0.092, 0.078, 0.062), high).lerp(above if n.y > 0.0 else below, n.y * n.y)
	var deep := smoothstep(17.0, 24.0, p.x) * (1.0 - smoothstep(44.0, 58.0, p.x)) * (1.0 - smoothstep(17.0, 30.0, absf(p.z)))
	all *= lerpf(0.42, 1.0, deep)
	for i in LINES.size():
		var c := LINES[i]
		var share := open[i] * (c.y - c.x) * 0.075
		var q := Vector3(clampf(p.x, c.x - 8.2, c.y - 8.2), FLOOR, c.z + 12.9) - p
		var r2 := q.length_squared()
		var f := 0.5 + 0.5 * q.dot(n) / sqrt(r2 + 0.01)
		all += Vector3(1.0, 0.70, 0.38) * share * f * f * 3.4 / (r2 + 7.0)
		q = Vector3(clampf(p.x, c.x, c.y), SKY, c.z) - p
		r2 = q.length_squared()
		f = maxf(q.dot(n) / sqrt(r2 + 0.01), 0.0)
		all += Vector3(0.80, 0.86, 1.0) * share * f * 2.6 / (r2 + 12.0)
	return all * 2.5
