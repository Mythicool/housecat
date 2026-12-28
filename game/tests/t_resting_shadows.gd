extends Bench
## BLIND=1 TAG=resting bash tools/gd.sh 90 -- --auto=t_resting_shadows --mods=core

class CountedProp extends Prop:
	var checks := 0

	func rests() -> bool:
		checks += 1
		return super.rests()


func go() -> void:
	# Real rigid bodies and shadow slots, without building the house. Keep the first slot out of the sweep during the transitions.
	var things: Array[Prop] = []
	var shape := BoxShape3D.new()
	shape.size = Vector3.ONE * 0.1
	var mesh := BoxMesh.new()
	mesh.size = shape.size
	var look_data := PropLooks.Look.new()
	look_data.box = mesh.get_aabb()
	look_data.dark_v = PackedVector3Array([Vector3.ZERO, Vector3.RIGHT * 0.05, Vector3.UP * 0.05])
	look_data.dark_tri = PackedVector3Array([Vector3(0, 1, 2)])
	for i in 64:
		var body := CountedProp.new()
		body.look = look_data
		body._mesh(mesh)
		var collider := CollisionShape3D.new()
		collider.shape = shape
		body.add_child(collider)
		body.room = &"living"
		body.position = Vector3(-4.0 + (i % 8) * 0.25, 1.0, 1.0 + (i / 8) * 0.25)
		body.gravity_scale = 0.0
		add_child(body)
		things.append(body)
	# Match Props.calm and RoomShadows.gather_loose. Creating the shapes can wake newly added bodies.
	await wait(3)
	for body in things: body.sleeping = true
	await wait(2)
	expect(things.all(func(body: Prop) -> bool: return body.sleeping), "all test bodies are sleeping before gathering")
	var shadows := RestingShadows.of(&"living", things, RoomShadows.BIT[&"living"])
	add_child(shadows)
	await wait(3)
	for body: CountedProp in things: body.checks = 0
	await wait(5)
	var checks := 0
	for body: CountedProp in things: checks += body.checks
	expect(checks == 5 and shadows._awake.is_empty(), "%d rest checks in five idle frames with 64 sleepers, %d watched" % [checks, shadows._awake.size()])

	var slot := shadows._slots[0]
	var p: Prop = slot.prop
	p.freeze = true
	expect(p.claim(&"mouth"), "a frozen sleeper can be claimed")
	await wait()
	expect(not slot.full and p._throws_now, "a claim alone vacates the shared slot on the next picture")
	p.unclaim(&"mouth")
	await wait()
	expect(slot.full and not p._throws_now, "an unmoved frozen release returns promptly")
	p.carried = true
	await wait()
	expect(not slot.full and p._throws_now, "a hand can lift the same sleeper without claiming it")
	p.global_position.x += 0.03
	p.carried = false
	p.freeze = false
	p.touch(&"human")
	await wait()
	expect(not slot.full and p._throws_now, "dropping a moving prop does not put it back in the mesh")
	p.sleeping = true
	await wait()
	expect(slot.full and not p._throws_now and p.global_transform.is_equal_approx(slot.at), "manual sleep writes the new position")

	p.sleeping = false
	p.global_position.x += 0.000002
	await wait(2)
	expect(slot.full and not p._throws_now, "a trembling glass keeps its slot")
	p.global_position.x += 0.02
	await wait()
	expect(not slot.full and p._throws_now, "a real move after the tremble leaves at once")
	p.sleeping = true
	await wait()
	p.sleeping = false
	p.global_position.x -= 0.02
	await wait(2)
	expect(not slot.full and p._throws_now, "a silent wake and move is caught before the sweep")
	await wait()
	slot.since = Time.get_ticks_msec() - RestingShadows.CALM - 1
	await wait()
	expect(slot.full and not p.sleeping and not p._throws_now, "a calm but awake prop shares its shadow again")
	p.sleeping = true
	await wait()
	p.apply_central_impulse(Vector3.RIGHT)
	await wait(4)
	expect(shadows._awake.has(p) and not slot.full and p._throws_now, "physics wakes the sleeper and its shadow follows")
	p.linear_velocity = Vector3.ZERO
	p.sleeping = true
	p.room = &"hall"
	await wait()
	expect(not slot.full and p._throws_now, "a prop settling elsewhere stays out of its old room")
	p.room = &"living"
	await wait(shadows._slots.size())
	expect(slot.full and not p._throws_now, "the sweep recovers a silent room change")

	p.is_broken = true
	Bus.prop_broke.emit(p, p.global_position, false)
	expect(not slot.full and shadows._slots.size() == 63, "a broken prop leaves before its delayed free")
	p.free()
	var removed := shadows._slots[0]
	var other: Prop = removed.prop
	other.carried = true
	remove_child(other)
	other.carried = false
	expect(not removed.full and other._throws_now and not shadows._awake.has(other), "removal cancels a pending pickup and disconnects later changes")
	other.free()
	var freed := shadows._slots[0]
	var last: Prop = freed.prop
	last.carried = true
	last.queue_free()
	await wait(2)
	expect(not is_instance_valid(last) and not freed.full and shadows._slots.size() == 61 and shadows._awake.is_empty(), "a queued free leaves no slot or pending work")
