class_name HallLife
extends Node3D
## Register the lamp after threading finishes; its evening hours respect manual light control.

var _next := 0.0


static func start(room: Node3D) -> void:
	var life := HallLife.new()
	life.name = "Life"
	room.add_child(life)
	life._lamp()
	life._hours()


func _lamp() -> void:
	var lamp := Node3D.new()
	lamp.name = "EntryTableLamp"
	lamp.transform = HallParts.CONSOLE * Kit.put(-0.34, HallParts.TOP, 0.14)
	add_child(lamp)
	var k := Kit.new()
	k.lathe([[0, 0], [0.066, 0], [0.068, 0.008], [0.054, 0.017], [0.014, 0.026], [0.008, 0.22], [0, 0.22]], Kit.HERE, HallParts.m(k, &"brass"), 0.002, 28)
	# Double-sided linen has a rolled binding and enough thickness to catch the bulb's light.
	k.lathe([[0.105, 0.18], [0.069, 0.345], [0.066, 0.345], [0.102, 0.18], [0.105, 0.18]], Kit.HERE, HallParts.m(k, &"linen", HallParts.CREAM), 0.0005, 40)
	for y: float in [0.18, 0.345]:
		var r := 0.104 if y < 0.2 else 0.068
		var ring: Array = []
		for i in 41:
			var a := TAU * i / 40.0
			ring.append(Vector3(cos(a) * r, y, sin(a) * r))
		k.tube(ring, 0.0022, Kit.HERE, HallParts.m(k, &"cotton", HallParts.CREAM.darkened(0.13)), false, 0, 6)
	k.sphere(Vector3(0.024, 0.032, 0.024), Vector3(0, 0.255, 0), HallParts.m(k, &"painted_wood", Color("fff3cf")), 14)
	k.sphere(0.007, Vector3(0, 0.357, 0), HallParts.m(k, &"brass"), 10)
	k.tube([Vector3(0, 0.008, -0.04), Vector3(0.02, 0.004, -0.09), Vector3(0.06, 0.002, -0.12), Vector3(0.07, -0.23, -0.122), Vector3(0.07, -0.48, -0.122), Vector3(-0.04, -0.51, -0.122)], 0.0024, Kit.HERE, HallParts.m(k, &"rubber", Color("37332b")), true, 0, 6)
	k.build(lamp, "BrassAndLinen")
	Kit.solid(lamp, Vector3(0.13, 0.017, 0.13), Kit.put(0, 0.0085, 0), &"metal", Mats.color("brass"))
	Kit.solid(lamp, Vector3(0.21, 0.165, 0.21), Kit.put(0, 0.2625, 0), &"fabric", Mats.color("linen", HallParts.CREAM))
	if World.light != null:
		World.light.add_lamp(&"entry_table", lamp, Color(1.0, 0.84, 0.61), 0.38, 3.8, Vector3(0, 0.245, 0))


func _process(delta: float) -> void:
	_next -= delta
	if _next > 0:
		return
	_next = 1.0
	_hours()


func _hours() -> void:
	if World.light == null or World.clock == null or not World.light.automatic:
		return
	var hour: float = World.clock.hour
	World.light.switch(&"entry_table", hour >= 16.0 and hour < 22.8 or hour >= 6.5 and hour < 7.6)
