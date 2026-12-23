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
	l._oven_clock()
	l._lamps(room)
	l._make_drop()
	l._fridge = room.find_child("FridgeDoor", true, false)
	if l._fridge:
		l._fridge.opened.connect(l._cold_light.bind(true))
		l._fridge.shut.connect(l._cold_light.bind(false))


func _lamps(room: Node3D) -> void:
	if World.light == null: return
	var light: HouseLight = World.light
	var glow := Fixtures.glow_mat(Color(1.0, 0.84, 0.62))
	# hood: two small lamps behind glass, one light
	var hood := Node3D.new()
	hood.name = "HoodLamp"
	hood.transform = KitchenMachines.STOVE * Kit.put(0, 1.604, 0.20)
	add_child(hood)
	var k := Kit.new()
	for x: float in [-0.235, 0.235]: k.cylinder(0.026, 0.006, Vector3(x, -0.002, 0.0), glow, 0.001)
	k.build(hood, "Glow", Kit.HERE, false)
	light.add_lamp(&"hood", hood, Color(1.0, 0.82, 0.58), 0.40, 4.2, Vector3(0, -0.030, 0.03))
	# two lamps of enamel over the bar
	for i in 2:
		var n := Node3D.new()
		n.name = "BarLamp%d" % i
		n.position = Vector3([-4.74, -4.19][i], 2.3, -1.02)
		add_child(n)
		k = Kit.new()
		var y := -0.60 + 0.012 * i
		k.lathe([[0.0, -0.022], [0.036, -0.022], [0.042, -0.012], [0.042, 0.0], [0.0, 0.0]], Kit.HERE, KitchenParts.brass(k), 0.002)
		k.rod(Vector3(0, -0.02, 0), Vector3(0, y + 0.19, 0), 0.0032, KitchenParts.dark(k), 0)
		k.lathe([[0.0, 0.150], [0.021, 0.150], [0.021, 0.195], [0.012, 0.205], [0.0, 0.205]], Vector3(0, y, 0), KitchenParts.brass(k), 0.002)
		k.lathe([[0.128, 0.0], [0.1255, 0.022], [0.104, 0.080], [0.064, 0.126], [0.030, 0.146], [0.0, 0.152]], Vector3(0, y, 0), KitchenParts.m(k, &"gloss", Color(0.42, 0.49, 0.38)), 0.001, 44)
		k.lathe([[0.0, 0.146], [0.030, 0.140], [0.061, 0.121], [0.100, 0.077], [0.1215, 0.021], [0.1262, 0.0], [0.128, 0.0]], Vector3(0, y, 0), KitchenParts.m(k, &"gloss"), 0.0, 44)
		k.sphere(Vector3(0.029, 0.034, 0.029), Vector3(0, y + 0.072, 0), glow, 14)
		k.build(n, "Lamp")
		light.add_lamp([&"bar_left", &"bar_right"][i], n, Color(1.0, 0.87, 0.68), 0.42, 3.6, Vector3(0, y + 0.050, 0))
	for n: Node3D in room.find_children("FridgeLamp", "", true, false): light.add_lamp(&"fridge", n, Color(0.86, 0.93, 1.0), 0.46, 4.6, Vector3(0, -0.035, 0.03))
	_hours()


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
