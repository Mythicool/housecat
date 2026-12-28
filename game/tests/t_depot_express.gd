extends "res://tests/depot_bench.gd"
## Hold a real EXPRESS ticket, stamp the orange pedestal and watch the black slot.
const PARTS := [&"labels", &"movers", &"arm"]
var arm: Node3D
var relay: Node3D
var printer: Node3D
var mover: Node3D


func go() -> void:
	if wants(&"delivery") or wants(&"through"):
		if wants(&"through"): await there(PARTS + [&"tube", &"city", &"belts"])
		await delivery()
		if wants(&"through") and not failed: await _second_address()
		await home()
	if wants(&"interrupt"):
		await _interrupt()
		await home()


func _throw() -> bool:
	await there(PARTS)
	var labels: Node = depot.part(&"labels")
	arm = depot.part(&"arm")
	relay = arm.parcels.relay
	printer = labels.get_node(^"Heavy")
	var red := labels.get_node(^"Express") as Node3D
	await put_cat(red.global_position + red.global_basis.z * .36, red.rotation.y)
	await press("paw", .76)
	await wait(5)
	if not expect(labels.held() == &"express", "a real hold takes the red ticket"): return false
	await put_cat(arm.global_position + Vector3.BACK * .64)
	await press("paw", .08)
	await wait(16)
	if not expect(relay.visible and labels.held() == &"" and arm.patience == 4, "the pedestal lights the receiving bay without a scolding"): return false
	mover = relay._runner
	if not expect(is_instance_valid(mover), "a free mover answers"): return false
	for i in 330:
		if is_instance_valid(relay.carton): break
		await get_tree().physics_frame
	if not is_instance_valid(relay.carton):
		print("  waiting ", relay._time, " state ", arm.mood, " order ", arm._order, " aiming ", relay.aiming, " cycle ", arm._cycle, " sent ", arm.parcels.sent)
	return expect(is_instance_valid(relay.carton) and not depot.tags.has(arm.hand, &"express"), "one red ticket posts one physical carton")


## The packaged tour also calls this on a fresh visit. Leave the cat inside.
func delivery() -> void:
	if not await _throw(): return
	var p: Prop = relay.carton
	var start := p.global_position
	var printed: int = printer.printed
	var hits: int = relay.impacts
	if wants(&"look"): look(Depot.at(13.6, 3.2, -4.6), Depot.at(8.3, 2.6, -8.4), 64)
	await wait(36)
	if wants(&"look"): await snap("lob", 1200)
	var above := p.global_position
	expect(above.y > 3.1 and above.distance_to(start) > 3.0, "the arm lobs the carton over the moving grid")
	depot.pulse.stop(.82)
	await wait(32)
	expect(depot.pulse.is_stopped() and p.global_position.is_equal_approx(above) and printer.printed == printed, "STOP suspends the throw before the slot fires")
	if wants(&"look"):
		look(Depot.at(8.4, 1.7, -2.1), Depot.at(6.3, 0.52, -4.0), 54)
	var dispatch: RefCounted = depot.part(&"movers").dispatch
	for i in 210:
		await get_tree().physics_frame
		if dispatch.cargo == mover and dispatch.crew.size() == 6: break
	expect(relay.impacts == hits + 1 and p.claimed_by != &"depot_grip", "the released carton physically strikes the black printer")
	expect(printer.printed == printed + 1, "the impact prints one HEAVY ticket")
	expect(depot.tags.has(mover, &"heavy"), "the flying ticket sticks to the waiting mover at %s" % mover.global_position)
	expect(dispatch.cargo == mover and dispatch.crew.size() == 6, "six others come to carry the seventh")
	if wants(&"look"):
		await snap("receiver", 1200)
		game_view()
		eye.queue_free()


func _second_address() -> void:
	var dispatch: RefCounted = depot.part(&"movers").dispatch
	var tube: Node = depot.part(&"tube")
	if not expect(depot.part(&"labels").stick(mover, &"express", true), "the waiting mover takes a second ticket"): return
	for i in 1300:
		if dispatch.lifted or dispatch.cargo != mover: break
		await get_tree().physics_frame
	if not expect(dispatch.lifted, "the crew lifts its addressed passenger at %s" % mover.position):
		print("  dispatch cargo ", dispatch.cargo, " labels ", depot.tags.kinds(mover), " timer ", dispatch._timer)
		for m in dispatch.crew: print("  crew ", m.position, " going to ", m.target)
		return
	for i in 1400:
		if dispatch.cargo != mover: break
		await get_tree().physics_frame
	if not expect(not mover.booked and depot.tags.kinds(mover) == [&"express"], "the crew delivers the passenger with the red ticket intact at %s" % mover.position):
		for m in dispatch.crew: print("  crew ", m.position, " going to ", m.target, " hit ", m._hit.get_collider() if m._hit.get_collision_count() else "")
		return
	for i in 600:
		if tube.load_body == mover: break
		await get_tree().physics_frame
	if not expect(tube.load_body == mover and tube._player_plug, "the same mover drives from the scale to the tube at %s" % mover.position): return
	var seated := mover.position
	await wait(120)
	expect(mover.position.is_equal_approx(seated), "the mover stays lodged until the pressure releases")
	await wait(70)
	expect(is_instance_valid(tube._shot), "the second ticket starts the carton chain")


func _interrupt() -> void:
	if not await _throw(): return
	var p: Prop = relay.carton
	await wait(24)
	await home()
	expect(not relay.visible and not relay.carton and not p.carried, "leaving midair releases the carton and extinguishes the bay")
	var printed: int = printer.printed
	await there()
	await wait(155)
	expect(not relay.visible and printer.printed == printed, "a cancelled shot cannot print on the next visit")
