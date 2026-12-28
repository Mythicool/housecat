extends Bench
## BLIND=1 TAG=movers bash tools/gd.sh 90 -- --auto=t_mover_lamps --mods=none --fresh
## A dock, a visitor on the same layer and a door between the dock and the third bulb.

class Lights extends Node:
	var lamps := {}
	var bounce := self
	func brightness(_at: Vector3, _ahead: Vector3) -> float: return 0.0

class Counted extends MoverLamps:
	var choices := 0
	var checks := 0
	func _choose(m: Dictionary, delta: float) -> void:
		choices += 1
		super(m, delta)
	func _peer(m: Dictionary, id: StringName, at: Vector3, lamp: Vector3) -> void:
		checks += 1
		super(m, id, at, lamp)


func _lamp(id: StringName, at: Vector3) -> OmniLight3D:
	var light := OmniLight3D.new()
	light.position = at
	light.omni_range = 6.0
	light.shadow_enabled = true
	add_child(light)
	World.light.lamps[id] = {"light": light, "reach": 6.0}
	return light


func _owns(light: Light3D, yes: bool) -> bool:
	return bool(light.light_cull_mask & World.SEE_CAT) == yes and bool(light.shadow_caster_mask & World.SEE_CAT) == yes


func go() -> void:
	World.house = House.new()
	add_child(World.house)
	World.light = Lights.new()
	add_child(World.light)
	var lamps := Counted.new()
	World.light.add_child(lamps)
	var a := _lamp(&"a", Vector3(0, 1, 1))
	var b := _lamp(&"b", Vector3(1, 1, 0))
	var c := _lamp(&"c", Vector3(3, 1, 0))
	var fire := _lamp(&"fire", Vector3(20, 1, 0))
	var door := Door.new()
	door.sync_to_physics = false
	door.set_physics_process(false)
	door.position = Vector3(2, 1, 4)
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(0.1, 3, 2)
	shape.shape = box
	door.add_child(shape)
	World.house.add_child(door)
	World.house.doors[&"test"] = door
	var dock := Node3D.new()
	var body := Node3D.new()
	add_child(dock)
	dock.add_child(body)
	dock.hide()
	MoverLamps.add(body, World.SEE_CAT, 1.0)
	await wait(3)
	expect(lamps.choices == 0 and _owns(a, false), "hidden at registration")
	dock.show()
	await wait(2)
	var m := lamps.movers[0]
	expect(_owns(a, true) and _owns(b, true) and _owns(c, false) and m.twins.c.light.visible, "initial lamps and twin")
	var count := lamps.choices
	for i in 15:
		fire.light_energy += 0.01
		await wait()
	expect(lamps.choices == count, "no choices at rest despite a distant flicker")
	await wait(105)
	expect(lamps.choices - count in [3, 4], "only %d slow refreshes in 120 idle frames" % (lamps.choices - count))
	var checks := lamps.checks
	c.light_energy *= 1.2
	c.light_color = Color.CORAL
	await wait()
	expect(lamps.checks == checks and m.twins.c.light.light_color == c.light_color and is_equal_approx(m.twins.c.light.light_energy, c.light_energy), "nearby twin follows colour and power without new rays")
	await get_tree().physics_frame
	door.position = Vector3(0.5, 1, 0)
	await wait(2)
	expect(_owns(b, false) and not m.twins.b.light.visible, "a newly blocked shadow lamp cannot flash through the door")
	await get_tree().physics_frame
	door.position = Vector3(2, 1, 4)
	await wait(2)
	c.position.x = 0.3
	await wait()
	expect(_owns(c, true), "a lamp moves closer while the body stays put")
	c.position.x = 3.0
	await wait()
	checks = lamps.checks
	await get_tree().physics_frame
	door.position.z = 0.0
	await wait(2)
	expect(m.sight.c <= 0.0 and lamps.checks > checks, "shutting the door blocks the ray at rest")
	await wait(21)
	expect(not m.twins.c.light.visible, "the twin finishes fading")
	await get_tree().physics_frame
	door.position.z = 4.0
	await wait(2)
	expect(m.twins.c.light.visible, "opening the door restores the twin")
	a.hide()
	await wait()
	expect(_owns(a, false) and _owns(c, true) and not m.twins.c.light.visible, "switch off at rest")
	a.show()
	await wait()
	var guest := Node3D.new()
	guest.position.x = 3.0
	add_child(guest)
	MoverLamps.add(guest, World.SEE_CAT, 1.0)
	await wait()
	expect(_owns(a, true) and _owns(c, true) and not m.twins.c.light.visible, "shared layer takes both choices, never the twin too")
	guest.hide()
	await wait()
	expect(_owns(a, true) and _owns(c, false) and m.twins.c.light.visible, "hiding gives the neighbour its twin back")
	guest.show()
	await wait()
	guest.free()
	await wait()
	expect(lamps.movers.size() == 1 and _owns(c, false) and m.twins.c.light.visible, "removal also restores the neighbour")
	World.light.lamps.erase(&"c")
	c.free()
	await wait()
	expect(not m.twins.has(&"c"), "a removed lamp leaves no twin")
	c = _lamp(&"c", Vector3(3, 1, 0))
	await wait()
	expect(_owns(c, false) and m.twins.c.light.visible, "registration under the same name refreshes both masks")
	dock.hide()
	await wait()
	count = lamps.choices
	dock.position.x = 3.0
	b.hide()
	await wait(35)
	expect(lamps.choices == count and m.own.is_empty() and not m.twins.c.light.visible, "hidden movers release lamps and stay asleep through changes")
	dock.show()
	await wait()
	expect(_owns(c, true) and _owns(b, false), "return at the new pose with the new lamps")
	b.show()
	await wait()
	dock.position.x = 0.0
	await wait()
	expect(_owns(a, true) and _owns(b, true) and _owns(c, false), "both masks follow the first move away from the dock")
	await wait(3)
	checks = lamps.checks
	body.rotate_y(0.2)
	await wait()
	expect(lamps.checks > checks, "a turn in place wakes the mover")
	lamps._forget(0)
	expect(_owns(a, false) and _owns(b, false) and bool(a.shadow_caster_mask & World.SEE_HUMAN), "explicit removal releases just its layer")
