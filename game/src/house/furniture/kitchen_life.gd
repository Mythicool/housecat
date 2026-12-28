class_name KitchenLife
extends Node3D
## What lives in the kitchen: the hours of its lamps, the light in the refrigerator, the clock of the oven, a tap that drips.
## The lamp in the cooker hood is the one that somebody always forgets: it burns all night.

## The same format as HouseLight.HOURS: [on, off, brightness]
const HOURS := {
	&"bar_left": [[16.1, 22.2, 1.0]], &"bar_right": [[16.1, 22.2, 1.0]],
	&"hood": [[6.7, 8.1, 0.25], [16.1, 22.4, 0.25], [22.4, 6.7, 0.045]],
}
const SPOUT := Vector3(KitchenCabinets.SINK, KitchenParts.TOP + 0.212, -4.75)
const SINK_FLOOR := 0.677

var _clock: ShaderMaterial
var _fridge: Leaf
var _drop: MeshInstance3D
var _look := 0.0
var _drip := 1.0


## Everything that needs the light module or the tree. Called once, when the room stands.
static func start(room: Node3D) -> void:
	var l := KitchenLife.new()
	l.name = "Life"
	room.add_child(l)
	if DisplayServer.get_name() != "headless": l._occluders()
	l._oven_clock()
	l._lamps(room)
	l._make_drop()
	l._fridge = room.find_child("FridgeDoor", true, false)
	if l._fridge:
		l._fridge.opened.connect(l._cold_light.bind(true))
		l._fridge.shut.connect(l._cold_light.bind(false))


## The room visibility system owns viewport culling. Add only panels inside fixed
## furniture, leaving the opening over the bar and both moving doors clear.
func _occluders() -> void:
	var v := PackedVector3Array()
	# The bar's single continuous backboard and both sides of the refrigerator.
	_panel(v, KitchenPlaces.BAR * Vector3(-0.50, 0.005, -0.09), Vector3.LEFT * 0.98, Vector3.UP * 1.01)
	for side: float in [-1.0, 1.0]:
		var offset := side * (KitchenMachines.FW - KitchenMachines.WALL) * 0.5
		_panel(v, KitchenMachines.FRIDGE * Vector3(offset, 0.06, 0.04), Vector3.LEFT * (KitchenMachines.FD - 0.05),
				Vector3.UP * (KitchenMachines.FH - 0.13))

	var index := PackedInt32Array()
	for j in range(0, v.size(), 4):
		index.append_array(PackedInt32Array([j, j + 1, j + 2, j, j + 2, j + 3]))
	var mesh := ArrayOccluder3D.new()
	mesh.set_arrays(v, index)
	var screen := OccluderInstance3D.new()
	screen.occluder = mesh
	add_child(screen)


static func _panel(points: PackedVector3Array, a: Vector3, u: Vector3, v: Vector3) -> void:
	points.append_array(PackedVector3Array([a, a + u, a + u + v, a + v]))


func _lamps(room: Node3D) -> void:
	if World.light == null: return
	var light: HouseLight = World.light
	var glow := Fixtures.glow_mat(Color(1.0, 0.84, 0.62))
	glow.set_shader_parameter("power", 4.5)
	# hood: two small lamps behind glass, one light
	var hood := Node3D.new()
	hood.name = "HoodLamp"
	hood.transform = KitchenMachines.STOVE * Kit.put(0, 1.604, 0.20)
	add_child(hood)
	var k := Kit.new()
	for x: float in [-0.235, 0.235]: k.cylinder(0.026, 0.006, Vector3(x, -0.002, 0.0), glow, 0.001)
	k.build(hood, "Glow", Kit.HERE, false)
	light.add_lamp(&"hood", hood, Color(1.0, 0.82, 0.58), 0.40, 4.2, Vector3(0, -0.030, 0.03))
	# The light stands in for two diffuse lenses. A sharp central reflection
	# would put a third lamp right in the middle of the filter.
	var task_light: OmniLight3D = light.lamps[&"hood"].light
	task_light.light_specular = 0.002
	# two lamps of enamel over the bar
	for i in 2:
		var n := Node3D.new()
		n.name = "BarLamp%d" % i
		n.position = Vector3([-4.74, -4.19][i], 2.3, -1.02)
		add_child(n)
		var y := -0.60 + 0.012 * i
		_bar_lamp(n, y, glow)
		light.add_lamp([&"bar_left", &"bar_right"][i], n, Color(1.0, 0.87, 0.68), 0.42, 3.6, Vector3(0, y + 0.050, 0))
	for n: Node3D in room.find_children("FridgeLamp", "", true, false): light.add_lamp(&"fridge", n, Color(0.86, 0.93, 1.0), 0.46, 4.6, Vector3(0, -0.035, 0.03))
	_hours()


# Enamel shades suspended from the arch. Keep the bulb and its socket
# together on the axis even on the slightly shorter right-hand pendant.
static func _bar_lamp(n: Node3D, y: float, glow: Material) -> void:
	var k := Kit.new()
	k.lathe([[0, -0.041], [0.008, -0.041], [0.009, -0.039], [0.009, -0.031],
			[0.013, -0.029], [0.013, -0.024], [0.023, -0.018], [0.037, -0.016],
			[0.041, -0.012], [0.039, -0.009], [0.043, -0.006], [0.043, 0.002]],
			Kit.HERE, KitchenParts.brass(k), 0.0008, 24)
	for x: float in [-0.029, 0.029]:
		k.sphere(Vector3(0.0032, 0.0018, 0.0032), Vector3(x, -0.017, 0), KitchenParts.brass(k), 10)
		k.box(Vector3(0.0046, 0.0006, 0.0007), Kit.put(x, -0.01855, 0, x * 700), KitchenParts.dark(k), 0)
	k.lathe([[0.003, -0.046], [0.006, -0.045], [0.006, -0.040]], Kit.HERE, KitchenParts.dark(k), 0, 12)
	k.tube([Vector3(0, -0.043, 0), Vector3(0, y + 0.209, 0)], 0.0032, Kit.HERE, KitchenParts.dark(k), false, 0, 8)
	var at := Vector3(0, y, 0)
	k.lathe([[0.013, 0.144], [0.027, 0.147], [0.027, 0.151], [0.023, 0.154],
			[0.021, 0.158], [0.021, 0.185], [0.022, 0.186], [0.022, 0.192],
			[0.019, 0.196], [0.011, 0.199], [0.010, 0.205], [0, 0.205]],
			at, KitchenParts.brass(k), 0.0008, 24)
	k.lathe([[0.009, 0.203], [0.009, 0.211], [0.007, 0.213], [0, 0.213]], at, KitchenParts.brass(k), 0.0, 6)
	for h: float in [0.160, 0.182]:
		k.lathe([[0.020, -0.0016], [0.022, -0.001], [0.022, 0.001], [0.020, 0.0016]],
				at + Vector3.UP * h, KitchenParts.brass(k), 0.0, 24)
	for j in 3:
		var stud := Kit.put(0, y + 0.171, 0, j * 120.0) * Kit.put(0, 0, 0.020, 0, 90)
		k.lathe([[0.002, 0], [0.002, 0.005], [0.004, 0.005], [0.004, 0.009], [0, 0.009]], stud, KitchenParts.brass(k), 0.0004, 10)

	# The two colours meet in a rolled lip. The width of the mouth,
	# painted steel wall and off-white underside follow the same profile.
	var sage := Color("6b7d61")
	k.lathe([[0.128, 0.0], [0.126, 0.022], [0.118, 0.050], [0.104, 0.080],
			[0.087, 0.104], [0.064, 0.126], [0.030, 0.146], [0.016, 0.150]], at,
			KitchenParts.m(k, &"gloss", sage), 0.0015, 44)
	var lining: ShaderMaterial = Fixtures.glow_mat(Color(1.0, 0.86, 0.68))
	lining.set_shader_parameter("body", Color("f0e7d4"))
	lining.set_shader_parameter("power", 2.0)
	lining.set_shader_parameter("lit_diffuse", 0.0)
	lining.set_shader_parameter("reflector_radius", 0.126)
	k.tint = Color.WHITE
	k.lathe([[0.0, 0.146], [0.030, 0.140], [0.061, 0.121], [0.084, 0.101],
			[0.101, 0.078], [0.115, 0.048], [0.123, 0.021], [0.126, 0.0]], at, lining, 0.0015, 44)
	k.lathe([[0.125, 0.005], [0.125, -0.0005], [0.127, -0.003], [0.130, -0.0025],
			[0.131, 0.0005], [0.130, 0.003], [0.127, 0.005]], at, KitchenParts.m(k, &"gloss", Color("384838")), 0.0, 44)
	# Screw shell, porcelain socket and the neck of the bulb.
	k.lathe([[0.0, 0.108], [0.016, 0.108], [0.018, 0.110], [0.018, 0.115],
			[0.016, 0.117], [0.016, 0.137], [0.020, 0.139], [0.020, 0.148]], at,
			KitchenParts.m(k, &"gloss", Color("e2d4ba")), 0.0007, 20)
	k.lathe([[0.009, 0.101], [0.013, 0.102], [0.013, 0.110]], at, KitchenParts.brass(k), 0.0, 20)
	k.tint = Color.WHITE
	k.lathe([[0, 0.038], [0.012, 0.041], [0.022, 0.048], [0.028, 0.059],
			[0.029, 0.070], [0.027, 0.079], [0.017, 0.091], [0.012, 0.099],
			[0.012, 0.105]], at, glow, 0.002, 24)
	var lamp := k.build(n, "Lamp")
	# The light is inside the shade. Its double-sided lining and bulb block upward
	# rays that the outer shell alone would let through. Merge all five surfaces.
	RoomShadows._one_shadow(lamp)


func _cold_light(on: bool) -> void:
	if World.light: World.light.switch(&"fridge", on)


func _oven_clock() -> void:
	_clock = ShaderMaterial.new()
	_clock.shader = load("res://src/house/furniture/kitchen_clock.gdshader")
	var m := MeshInstance3D.new()
	m.name = "OvenClock"
	var q := QuadMesh.new()
	q.size = Vector2(0.074, 0.027)
	q.material = _clock
	m.mesh = q
	m.transform = KitchenMachines.STOVE * Kit.put(-0.030, 0.842, 0.6032)
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(m)


func _make_drop() -> void:
	var k := Kit.new()
	k.sphere(Vector3(0.0030, 0.0042, 0.0030), Kit.HERE, "glass", 10)
	_drop = k.build(self, "Drop", Transform3D(Basis.IDENTITY, SPOUT), false)
	_drop.visible = false


func _process(delta: float) -> void:
	_look -= delta
	if _look < 0.0:
		_look = 0.5
		_hours()
	_drip -= delta
	if _drip > 0.45: return
	# it swells for a third of a second, then falls 45 cm
	_drop.visible = true
	var grow := clampf((0.45 - _drip) / 0.42, 0.0, 1.0)
	var t := maxf(-_drip, 0.0)
	var y := SPOUT.y - 0.003 * grow - 4.9 * t * t
	_drop.scale = Vector3.ONE * grow
	_drop.position.y = y
	if y > SINK_FLOOR: return
	_drop.visible = false
	_drip = randf_range(2.2, 4.8)
	Sfx.play(&"drip", Vector3(SPOUT.x, SINK_FLOOR, SPOUT.z), -14.0, randf_range(0.92, 1.1))


func _hours() -> void:
	if World.clock == null: return
	var h: float = World.clock.hour
	_clock.set_shader_parameter("minutes", int(h * 60.0))
	if World.light == null or not World.light.automatic: return
	for id: StringName in HOURS:
		var on := 0.0
		for r: Array in HOURS[id]:
			if (h >= r[0] and h < r[1]) or (r[0] > r[1] and (h >= r[0] or h < r[1])): on = r[2]
		World.light.switch(id, on > 0.0, on if on > 0.0 else 1.0)
