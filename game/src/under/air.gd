extends Node3D
## Light, air and sky of the Under. One sun comes through four cracks in the boards, stands in the dust as shafts, lies on the floor as strips and goes out again from there as warm light.
## The bounce light of the house stays switched on, but it is told another sky: sky_up, sky_side and sky_down follow the place of the cat, and its field of solid boxes says "nothing near".
## So the coat of the cat and every thing from the house look as good as upstairs. The hall itself and all old things work out the same light for each pixel (shaders/under/cave.gdshaderinc).
## on() and off() are called by under.gd only. off() gives back every value.

const Close := preload("res://src/under/close.gd")
const Motes := preload("res://src/under/air_motes.gd")
const Contact := preload("res://src/under/shell_contact.gd")
const Beams := preload("res://src/under/air_beams.gd")

const FALL := Vector3(-0.35, -1.0, 0.55)       ## the way of the sun for each metre down. The same numbers stand in cave.gdshaderinc
const SKY := 24.0
const FLOOR := 0.5
const LINES: Array[Vector4] = [Vector4(32.0, 47.5, -3.2, 0.62), Vector4(27.6, 44.4, -22.4, 0.62), Vector4(33.6, 50.4, 6.4, 0.62), Vector4(28.7, 32.4, -12.8, 0.56)]          ## x from, x to, z, width. The last one is short: it shines on the overlook
const GOLD := Color(1.0, 0.89, 0.74)           ## a low sun in December, as in the rooms of the house. More yellow, and the whole hall is one brown
const SUN := 7.0
const EXPOSURE := 1.85
const DARK_AT_FIRST := 0.70                    ## the eye comes out of a sleeve
const SEEING := 1.6                            ## seconds until it is used to the dark
const LAMPS_WITH_SHADOW := 4
# Only the four stationary spots use these bits. Keep the normal layer for
# anything free to move through the hall, including props brought from home.
const FIXED := 1 << 12
const SPOTS := {&"overlook": 1 << 14, &"spire": 1 << 16, &"cliffs": 1 << 17, &"vinyl": 1 << 18}
const COAT := Vector3(0.70, 0.66, 0.60)         ## so much of the light from all sides reaches the cat and the things from the house. More, and the gray coat is white, as in no room upstairs
const COAT_LAMP := 0.16                        ## the same for lamps: fur takes the whole light of a lamp, but only a third of a sun
const OUTLINE := 0.9                           ## energy of the light behind the cat, see _outline()
const NO_SUN := 1 << 19                        ## picture layer of boards and beams: the sun is behind them, but in their joints it would still draw bright dots
const LACQUER := AABB(Vector3(26.0, 0.0, 5.0), Vector3(22.0, 9.0, 23.0))          ## only from here one sees what the records mirror: the arm, the dice. Everywhere else mirror images cost 0.5 ms of the card and show nothing
const OUT := 0.002                             ## a lamp below this energy is switched off
const BALLS := {&"under_hips": ["hips", 0.018], &"under_chest": ["chest", 0.014]}          ## the body of the cat as two balls for the shade below it: bone, radius squared

var cracks: Array[Dictionary] = []
var sun: DirectionalLight3D
var outline: SpotLight3D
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
var _has_feet := false
var _mirrors := false                          ## the quality of the game wants mirror images
var _put_out := {}                             ## lamps that we have switched off, because nobody has asked for their light
var _furs: Array[Node3D] = []                  ## who wears a coat: the cat and the sleeper. Only they know the twins of the lamps
var _turn := 0


func _init() -> void:
	for i in LINES.size():
		var l := LINES[i]
		cracks.append({"a": Vector3(l.x, SKY, l.z), "b": Vector3(l.y, SKY, l.z), "wide": l.w, "bright": i < 3})
	set_process(false)


func build(under: Node3D) -> void:
	await Close.teach(under)
	sun = DirectionalLight3D.new()
	sun.name = "Sun"
	sun.light_color = GOLD
	sun.light_energy = SUN
	sun.light_angular_distance = 0.0               # a real size makes Godot look for the sky far beyond its shadow picture, and then the sun shines through the boards
	sun.shadow_blur = 1.0                          # the soft rim of the cracks is worked out in cave_sun(). This one is only for the shade of things: a wider filter is a raster of dots
	sun.light_volumetric_fog_energy = 1.0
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
	var veils: Array[Array] = []
	await under.call(&"aside", func() -> void: veils.append(Beams.clouds()))
	var beams := Beams.new()
	add_child(beams)
	beams.build(LINES, FALL, SKY, veils[0])
	outline = SpotLight3D.new()
	outline.name = "Outline"
	outline.light_color = Color(0.86, 0.92, 1.0)
	outline.light_energy = OUTLINE
	outline.light_specular = 0.4
	outline.light_volumetric_fog_energy = 0.0
	outline.light_cull_mask = World.SEE_CAT
	outline.spot_range = 3.2
	outline.spot_angle = 48.0
	outline.spot_attenuation = 0.6
	add_child(outline)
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
	# From the far end of the hall nobody sees what the shade of a lamp hides, but every point of the picture has to ask for it
	s.distance_fade_enabled = shadow
	s.distance_fade_begin = 200.0                  # the light itself never fades
	s.distance_fade_shadow = 14.0
	s.distance_fade_length = 8.0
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
	_furs.assign([World.cat])
	_furs.append_array(get_parent().find_children("*", "CatBody", true, false))
	(get_node(^"Shafts") as Beams).wake()
	set_process(true)
	_process(0.0)
	if not _has_feet:
		_light_bounds()
		_look_for_feet()


## The renderer can submit a whole district to several shadow maps when
## their bounding boxes overlap. Reject only boxes entirely beyond range
## or outside a supporting plane of the light cone. A grazing box stays.
static func reaches(lamp: SpotLight3D, box: AABB) -> bool:
	var origin := lamp.global_position
	if origin.distance_squared_to(origin.clamp(box.position, box.end)) > lamp.spot_range * lamp.spot_range:
		return false
	var axes := lamp.global_basis
	var slope := tan(deg_to_rad(lamp.spot_angle))
	for side: Vector3 in [axes.x, -axes.x, axes.y, -axes.y]:
		var inward := side - axes.z * slope
		if inward.dot(box.get_center() - origin) + 0.5 * inward.abs().dot(box.size) < 0.0: return false
	return true


func _light_bounds() -> void:
	var reserved := FIXED
	for bit: int in SPOTS.values(): reserved |= bit
	var spots := {}
	for id: StringName in SPOTS:
		var lamp := _lamps.get(id) as SpotLight3D
		if lamp == null or not lamp.shadow_enabled: continue
		lamp.shadow_caster_mask = (lamp.shadow_caster_mask & ~reserved) | SPOTS[id]
		spots[lamp] = SPOTS[id]
	if spots.is_empty(): return
	# Only permanent fittings and mechanisms with a bounded sweep. The
	# margin covers displacement, interpolation and the shadow filter.
	var place := get_parent()
	for path: String in [
		"Overlook/Velvet/ClothShade", "Overlook/Velvet/Buttons", "Overlook/Overlook", "Overlook/Sleeve",
		"Spire/HeapShade", "Spire/Bridge/Nails", "Spire/Metronome/Case",
		"Dunes/Hills", "Dunes/Clothes", "Dunes/Bobble", "Dunes/Pillow", "Dunes/Organ/Copper",
		"Dunes/SunPlace/Cushion", "Cliffs/Case", "Cliffs/Books", "Cliffs/Marble/Ruler",
		"WayOut/Bellows/Foot", "Lost/LostHeap/TheCatch"]:
		var item := place.get_node_or_null(NodePath(path)) as GeometryInstance3D
		if item: _assign_spots(item, spots, 0.35)
	# The pans travel 0.75 m vertically. The cords and pegs swing at
	# most 0.63 m from rest. The keys can swing around the ceiling nail.
	for path: String in ["Cliffs/Scale", "Spire/Bridge", "Storm/Keys"]:
		var root := place.get_node_or_null(NodePath(path))
		if not root: continue
		for item: GeometryInstance3D in root.find_children("*", "GeometryInstance3D", true, false):
			_assign_spots(item, spots, 4.0 if path == "Storm/Keys" else 1.5)


func _assign_spots(item: GeometryInstance3D, spots: Dictionary, margin: float) -> void:
	if item.layers != 1 or item.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF: return
	var bounds := item.custom_aabb if item.custom_aabb.has_volume() else item.get_aabb()
	if not bounds.has_surface(): return
	var box := (item.global_transform * bounds).grow(margin + item.extra_cull_margin)
	var mask := FIXED
	for lamp: SpotLight3D in spots:
		if reaches(lamp, box): mask |= spots[lamp]
	item.layers = mask


## The first time that somebody is here everything stands in its place: now the floor learns what stands on it.
func _look_for_feet() -> void:
	var ground := get_parent().find_child("Ground", true, false) as MeshInstance3D
	if ground == null: return
	_has_feet = true
	await Contact.lay(get_parent(), ground.mesh.surface_get_material(0))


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
	# Occlusion is sampled at paw height. A room-sized kernel on the half-size
	# buffer stamped a grid into the concertina folds and the sleeve lining.
	env.ssao_radius = 0.9
	env.ssao_intensity = 3.2
	env.ssao_power = 1.45
	env.ssao_sharpness = 0.5
	env.ssao_light_affect = 0.5                    # most lamps here are soft light without a shadow of their own: what lies on something has to darken it in their light too
	env.glow_intensity = 0.55
	env.glow_hdr_threshold = 1.1
	_mirrors = env.ssr_enabled
	# A breath of haze, so that the far wall stands far away, and the air for the storm. The shafts are drawn without the fog (air_beams.gd), so the coarse grid of the house is enough: the fine one cost 1.4 ms of the card.
	env.volumetric_fog_density = 0.0016
	env.volumetric_fog_albedo = Color(0.94, 0.96, 1.0)
	env.volumetric_fog_emission = Color(0.30, 0.33, 0.38)
	env.volumetric_fog_emission_energy = 0.03
	env.volumetric_fog_anisotropy = 0.55
	env.volumetric_fog_length = 60.0
	env.volumetric_fog_detail_spread = 1.6
	env.volumetric_fog_ambient_inject = 0.0
	env.volumetric_fog_gi_inject = 0.0
	(get_node(^"Shafts") as Beams).visible = env.volumetric_fog_enabled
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
	_tend_the_lamps()
	_outline()
	if World.cat: _tell_where_the_cat_is(World.cat)
	var light: Node = World.light
	if light == null or env == null: return
	var seen := EXPOSURE * lerpf(DARK_AT_FIRST, 1.0, smoothstep(0.0, SEEING, _since))
	env.tonemap_exposure = seen
	var eye := get_viewport().get_camera_3d()
	env.ssr_enabled = _mirrors and eye != null and LACQUER.has_point(eye.global_position)
	light.exposure = seen                          # the paw reads it for the glow of what it could touch
	if not light._moods.is_empty(): light._fade_moods(delta)
	env.adjustment_enabled = light.env.adjustment_enabled
	var at: Vector3 = World.cat.global_position + Vector3(0, 0.15, 0) if World.cat else Vector3(23, 2.6, 0)
	RenderingServer.global_shader_parameter_set(&"sky_up", light_at(at, Vector3.UP, c) * COAT / 0.8)
	RenderingServer.global_shader_parameter_set(&"sky_side", (light_at(at, Vector3.RIGHT, c) + light_at(at, Vector3.LEFT, c) + light_at(at, Vector3.BACK, c) + light_at(at, Vector3.FORWARD, c)) * COAT / 3.2)
	RenderingServer.global_shader_parameter_set(&"sky_down", light_at(at, Vector3.DOWN, c) * COAT / 0.8)
	var g := GOLD.srgb_to_linear() * sun.light_energy
	RenderingServer.global_shader_parameter_set(&"sun_color", Vector3(g.r, g.g, g.b))


## The card works out every lamp in the picture, also one without any light. So a lamp that is out is put away, and so is the twin of a lamp that reaches no coat.
func _tend_the_lamps() -> void:
	var all := _lamps.values()
	for l: Light3D in all:
		var is_out := l.light_energy < OUT
		if is_out and l.visible:
			l.visible = false
			_put_out[l] = true
		elif not is_out and _put_out.erase(l): l.visible = true
		var twin := l.get_node(^"Coat") as Light3D
		twin.light_energy = l.light_energy * COAT_LAMP
		twin.light_color = l.light_color
	if all.is_empty(): return
	_turn = (_turn + 1) % all.size()          # where the light falls is asked for one lamp in each picture
	var one: Light3D = all[_turn]
	(one.get_node(^"Coat") as Light3D).visible = _furs.any(func(f: Node3D) -> bool: return is_instance_valid(f) and _shines_on(one, f.global_position))


static func _shines_on(l: Light3D, at: Vector3) -> bool:
	if l is SpotLight3D: return reaches(l as SpotLight3D, AABB(at - Vector3.ONE * 0.7, Vector3.ONE * 1.4))
	return l.global_position.distance_to(at) < (l as OmniLight3D).omni_range + 0.7


## Close to the cat it gets darker: cave_cat() in cave.gdshaderinc wants to know where its body is.
func _tell_where_the_cat_is(cat: Node3D) -> void:
	var body := cat.get_meta(&"body") as CatBody if cat.has_meta(&"body") else null
	for ball: StringName in BALLS:
		var at := cat.global_position + Vector3(0.0, 0.14, 0.0)
		if body and body.skel: at = body.skel.global_transform * body.skel.get_bone_global_pose(body.skel.find_bone(BALLS[ball][0])).origin
		RenderingServer.global_shader_parameter_set(ball, Vector4(at.x, at.y, at.z, BALLS[ball][1]))


## A gray cat in a dark hall is a black hole. A photographer puts a weak cool light behind it: here it stands where the light of the cracks would come from, always on the other side of the cat than the eye, and only the cat knows it.
func _outline() -> void:
	var cat: Node3D = World.cat
	var eye: Camera3D = get_viewport().get_camera_3d()
	if cat == null or eye == null: return
	var way := (cat.global_position - eye.global_position) * Vector3(1, 0, 1)
	way = way.normalized() if way.length() > 0.05 else Vector3.RIGHT
	var at := cat.global_position + way * 1.15 + Vector3(0, 1.25, 0)
	outline.look_at_from_position(at, cat.global_position + Vector3(0, 0.12, 0))


## The same as cave_light() in cave.gdshaderinc: how much light comes from all sides onto n at p.
static func light_at(p: Vector3, n: Vector3, open := Vector4.ONE) -> Vector3:
	var mid := Vector3(clampf(p.x, 27.0, 45.0), 13.0, clampf(p.z, -15.0, 15.0)) - p
	var to_mid := n.dot(mid) / sqrt(mid.length_squared() + 9.0)
	var all := Vector3(0.034, 0.040, 0.052).lerp(Vector3(0.128, 0.122, 0.116), 0.5 + 0.5 * to_mid)
	all += Vector3(0.020, 0.026, 0.036) * maxf(n.y, 0.0) + Vector3(0.040, 0.027, 0.016) * maxf(-n.y, 0.0)
	var deep := smoothstep(16.0, 25.0, p.x) * (1.0 - smoothstep(44.0, 60.0, p.x)) * (1.0 - smoothstep(17.0, 32.0, absf(p.z)))
	all *= lerpf(0.60, 1.0, deep)
	for i in LINES.size():
		var c := LINES[i]
		var share := open[i] * (c.y - c.x) * 0.075
		var q := Vector3(clampf(p.x, c.x - 8.2, c.y - 8.2), FLOOR, c.z + 12.9) - p
		var r2 := q.length_squared()
		all += Vector3(1.0, 0.74, 0.46) * share * maxf(0.22 + 0.78 * q.dot(n) / sqrt(r2 + 0.01), 0.0) * 3.6 / (r2 + 7.0)
		q = Vector3(clampf(p.x, c.x, c.y), SKY, c.z) - p
		r2 = q.length_squared()
		all += Vector3(0.74, 0.86, 1.0) * share * maxf(q.dot(n) / sqrt(r2 + 0.01), 0.0) * 5.2 / (r2 + 12.0)
	return all * 2.5
