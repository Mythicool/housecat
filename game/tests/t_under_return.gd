extends "res://tests/under_bench.gd"
## Isolated gameplay with a simulated late noise and controlled props.
func go() -> void:
	var sim := World.sim as Sim
	sim.begin_life()
	sim.wake_up()
	await there()
	var cat := World.cat as Cat
	await secs(0.6)
	print("state ",World.state, " cat ",cat.global_position," parts ",under._order)
	if World.ui and World.ui.hud:
		var h: Node = World.ui.hud
		for i in 2:
			hold("sense")
			await secs(0.45)
			print("sense #",i+1," amount=",h.scents.amount," cooldown=",h.scents._again," marks=",h.scents.marks.size())
			expect(h.scents.marks.is_empty(),"no house marks on use %d" % (i+1))
			release("sense")
			await secs(0.45)
	var can := Hours.me.can
	var f := FoodCan.on_counter()
	print("can input ",can.is_processing_input()," physics ",can.is_physics_processing()," tin ",f)
	if f:
		var tin := f.prop
		tin.touch(&"cat")
		World.noise(tin.global_position,0.5,&"fall",tin)
		print("house can left ",can.left," jump available ",can.takes(&"jump")," valid destination ",can.place_by(tin)!=null)
		expect(can.left <= 0.0, "late house can offers no warp")
		await press("meow",0.05)
		await press("jump",0.05)
		await secs(0.6)
		print("warp ",can.going," ticking ",cat.is_physics_processing()," body visible ",cat.get_meta("body").visible," state ", World.state)
		expect(cat.is_physics_processing() and can.going < 0.0,"a late house can does not take control")
		can.stop()
		await secs(0.4)
	cat.teleport(Under.HERE,Under.EAST)
	await secs(0.35)
	var p := Props.make(&"button", Transform3D(Basis.IDENTITY,cat.global_transform * Vector3(0.14,0.02,-0.21)), {},false)
	await wait(6)
	var charm: Node = Charms.me.all[&"static"]
	charm.use()
	await secs(0.45)
	print("claimed ",p.claimed_by," prop ",p.global_position, " home ",p.home.origin)
	expect(p.claimed_by == &"static","Static Fur picked up the Under button")
	await under.leave(&"test")
	expect(can.is_processing_input() and can.is_physics_processing() and can.left <= 0.0, "house controls restored without a queued offer")
	print("now ",p.global_position," claimed ",p.claimed_by," active ",p in Props.all," visible ",p.visible," mode ",p.process_mode)
	expect(not p in Props.all and not p.visible,"non-mouth prop is asleep, not in house")
	await secs(0.35)
	var dust: Node = under.part(&"sneeze").home
	var tracks := World.props.get_node_or_null(^"Prints") as Prints
	if tracks:
		dust.start(0.6)
		tracks.soak(&"milk")
		var before := tracks.count
		tracks._step(0,cat.global_position)
		var n := before % Prints.MOST
		var rgb := tracks.multimesh.get_instance_custom_data(n)
		dust._paws()
		var after := tracks.multimesh.get_instance_custom_data(n)
		print("milk print ",tracks.count-before," kind ",tracks._kind[0]," color ",rgb," -> ",after)
		expect(before+1==tracks.count and rgb.is_equal_approx(after),"milk print retains its color")


