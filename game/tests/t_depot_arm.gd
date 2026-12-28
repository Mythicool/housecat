extends "res://tests/depot_bench.gd"
const Wear := preload("res://src/depot/wear.gd")
const Carton := preload("res://src/depot/carton.gd")
var arm: Node3D
var cat: Cat
var table := Depot.at(9.56, 1.0, -12.06)


func go() -> void:
	var parts := [&"arm"]
	if wants(&"love"): parts.append(&"den")
	if wants(&"labels"): parts.append_array([&"labels", &"city"])
	await there(parts)
	arm = depot.part(&"arm")
	cat = World.cat
	if not expect(arm != null and is_instance_valid(arm.hand), "the packing station is ready"): return
	if wants(&"look"):
		await put_cat(table)
		look(Depot.at(8, 0.34, -9.17), Depot.at(9.82, 1.71, -13.05), 49.0)
		await wait(30)
		await snap("packing")
		arm.lay_over(cat)
		await wait(64)
		look(Depot.at(9.14, 1.26, -11.02), table + Vector3.UP * 0.24, 42)
		await wait(8)
		await snap("parcel")
		Wear.off(false)
		arm.wake()
	if wants(&"work"):
		# The close-up ends with the cat still standing in the roller lane.
		# Run the same unobstructed job whether or not a photo was requested.
		await put_cat(Depot.HERE)
		var before: int = arm.parcels.sent
		await wait(262)
		expect(arm.parcels.sent > before, "the stamp falls and a carton leaves the bench")
		# The live fleet can have delivered another parcel during the first cycle.
		for i in 300:
			if not arm.is_busy(): break
			await wait()
		var box := Carton.loose(Transform3D(Basis.IDENTITY, Depot.at(9, 0, -11)), &"small")
		expect(arm.give(box), "a delivery can take the next slot")
		await wait(220)
		expect(not box.carried and box.global_position.x > Depot.at(9.5, 0, 0).x, "delivery leaves the cups for the rollers (x %.3f, claim %s, mood %s, cycle %.2f)" % [box.global_position.x - Depot.MIDDLE.x, box.claimed_by, arm.mood, arm._cycle])
	if wants(&"reach"):
		var gap := 0.0
		for i in 60:
			await wait()
			var end: Vector3 = arm.iron.link.transform * (Vector3.UP * 1.67)
			gap = maxf(gap, end.distance_to(arm.hand.position + Vector3.UP * 0.39))
		expect(gap < 0.001, "closed linkage, largest gap %.5f m" % gap)
	if wants(&"box"):
		await put_cat(table)
		arm.lay_over(cat)
		await wait(62)
		expect(Wear.now != null and depot.disguise == &"box", "cardboard disguise")
		hold("jump")
		await wait(3)
		release("jump")
		expect(Wear.now == null and depot.disguise == &"", "jump leaves the carton and gives back the pace")
	if wants(&"patience"):
		arm.wake()
		await put_cat(table)
		await press("paw", 0.08)
		await wait(27)
		expect(arm.patience == 3, "a real swat interrupts the job once")
		expect(arm.iron.head.rotation.z < -0.25, "the camera cocks away from a swat")
		arm.annoy()
		await wait(54)
		expect(cat.mode == Cat.Mode.RIDE, "gripper lifts the cat")
		await wait(90)
		expect(cat.mode == Cat.Mode.GROUND and cat.global_position.distance_to(table) > 1.5, "a gentle move to clear floor")
		await put_cat(table)
		arm.annoy()
		await wait(66)
		expect(Wear.now != null, "third offence gets a box")
		Wear.off(false)
		arm.annoy()
		expect(arm.iron.hood.visible, "fourth offence puts the camera in a box")
		arm.annoy()
		expect(not arm.iron.hood.visible, "a swat uncovers the camera")
	if wants(&"love"):
		await _warm_plate()
		arm.wake()
		await put_cat(table)
		for i in 3: arm.fond()
		expect(arm.mood == &"offer" and arm._gift.visible, "an open carton is offered")
		arm.fond()
		await wait(54)
		expect(cat.mode == Cat.Mode.RIDE and arm._aboard(), "the cat rides the hand")
		await press("jump")
		await wait(3)
		expect(not arm._aboard() and arm.mood == &"work", "the rider can always jump free")
	if wants(&"labels"):
		arm.wake()
		await put_cat(Depot.HERE)
		expect(depot.tags.put(arm.hand, &"express"), "a sticker fits the gripper")
		var sent: int = arm.parcels.sent
		await wait(97)
		expect(arm.parcels.sent > sent, "express actually ships a parcel faster")
		depot.tags.off(arm.hand)
		await _clap()
		await _bow()
	Wear.put()
	await home()
	expect(Wear.now == null and not arm.is_busy() and cat.mode != Cat.Mode.RIDE, "no claims or box follow the cat home")
	expect(not arm.paper.sheet.visible and arm._wave < 0.0 and not arm.parcels.bow.visible, "paper, bow and clap are cleared between visits")


func _warm_plate() -> void:
	var den: Node = depot.part(&"den")
	if not expect(den != null, "the charging plates are connected"): return
	arm.wake()
	await put_cat(table)
	await press("groom")
	await wait(24)
	expect(arm.love == 1 and arm.iron.head.rotation.z > 0.25, "the camera tilts the other way for a groom")
	await wait(10)
	await press("groom")
	await press("groom")
	await wait(6)
	expect(arm.love == 2 and arm.mood == &"admire", "a second groom wins the arm over")
	await put_cat(den.plates[4].position + Vector3.UP * 0.032)
	await press("rest")
	await press("rest")
	await wait(6)
	den._physics_process(8.0)
	expect(arm.mood == &"tuck" and arm.paper.sheet.visible, "the arm sends packing paper to the sleeping cat")
	await wait(119)
	expect(arm.paper.sheet.visible and arm.paper.sheet.global_position.distance_to(cat.global_position) < 0.02, "the sheet opens on the charging plate")
	expect(Wear.now == null and cat.mode == Cat.Mode.GROUND and depot.disguise != &"box", "the blanket leaves the cat in control")
	if wants(&"look"):
		look(cat.global_position + Vector3(.56,.28,-.68), cat.global_position + Vector3.UP * .12, 37)
		await wait(6)
		await snap("tucked_in")
	await press("jump")
	await wait(4)
	expect(not arm.paper.sheet.visible and den.gathered == 0, "a jump throws off the packing paper")


func _clap() -> void:
	var labels: Node = depot.part(&"labels")
	var city: Node = depot.part(&"city")
	if not expect(city != null and labels != null, "printers and carton wall connected"): return
	var printer: Node3D = labels.printers[1]
	await put_cat(printer.global_position + Vector3(.36, 0, 0), PI * .5)
	await press("paw", .76)
	await wait(5)
	expect(labels.held() == &"heavy", "a real hold at the black printer takes HEAVY")
	var printed: int = printer.printed
	await put_cat(arm.global_position + Vector3(0, 0, .64))
	await press("paw", .08)
	await wait(20)
	expect(labels.held() == &"" and depot.tags.has(arm.hand, &"heavy") and arm.patience == 4, "a ticket on the pedestal reaches the arm without a scolding")
	var hit := false
	for i in 60:
		await wait()
		if arm.mood == &"slam" and arm._stamped:
			hit = true
			break
	expect(hit and depot.pulse.fuss >= 6, "heavy makes the table jump")
	depot.pulse.stop(.92)
	await wait(24)
	var still: Vector3 = arm.hand.position
	await wait(20)
	expect(arm.hand.position.is_equal_approx(still), "STOP arrests the linkage")
	expect(printer.printed == printed and is_zero_approx(arm._wave), "the clap waits for the restart")
	await wait(163)
	expect(printer.printed > printed, "the shock makes the printer spit out a second ticket")
	expect(city.stacks[city.ROW].gone and not city.stacks[city.ROW].by_cat, "the short wall falls without paying out an automatic combo")


func _bow() -> void:
	depot.tags.off(arm.hand)
	await put_cat(table)
	depot.tags.put(cat, &"fragile")
	await wait(51)
	expect(arm._aboard() and arm.mood == &"gentle", "FRAGILE gives a gentle lift")
	await press("jump")
	await wait(5)
	expect(not arm._aboard() and not depot.tags.has(cat, &"fragile") and not arm.parcels.bow.visible, "jump tears the wrapping and cancels the ticket")
	await put_cat(table)
	depot.tags.put(cat, &"fragile")
	await wait(141)
	expect(not arm._aboard() and arm.parcels.bow.visible and not depot.tags.has(cat, &"fragile"), "waiting for the set-down earns a red bow")
