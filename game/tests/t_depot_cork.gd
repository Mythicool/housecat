extends "res://tests/depot_bench.gd"
## A mover cannot fit through the pipe. Its back pressure can still deliver
## one last parcel. Run with --only=chain,repeat,interrupt,miss,automatic.

var tube: Node
var city: Node
var button: Node
var fleet: Node


func go() -> void:
	if wants(&"grid"):
		await _open()
		var mover: Node3D = fleet.all[0]
		depot.pulse.hold(&"test", 2.4)
		depot.tags.put(mover, &"express", true)
		for i in 900:
			if tube.is_plugged and tube._player_plug: break
			await get_tree().physics_frame
		if expect(tube.is_plugged and tube._player_plug, "the grid ticket reaches the tube at full speed"):
			mover = tube.load_body
			var seat := mover.position
			await wait(145)
			expect(mover.position.is_equal_approx(seat) and tube.is_plugged, "the whistle holds the fast mover at the inlet")
		else:
			print("  runner ", mover.position, " heading ", mover.target, " ", mover.mood)
			for m in depot.tags.bearers(&"express"): print("  express ", m, " at ", m.position)
		await home()
	if wants(&"chain") or wants(&"repeat"):
		await chain()
		if wants(&"repeat") and not failed:
			depot.pulse.calm_down()
			await wait(262)
			expect(not depot.pulse.is_stopped() and _down() == 0, "the red switch resets and all eight stacks rebuild")
			await _run_chain(false)
		await home()
	if wants(&"interrupt"):
		await _open()
		if await _launch():
			await wait(22)
			var parcel := tube._shot as Prop
			await home()
			await wait(5)
			expect(not is_instance_valid(parcel) and tube._shot == null, "a departing shot releases its carton")
			await _open()
			await wait(130)
			expect(_down() == 0 and button.presses == 0, "no late hit reaches the next visit")
		await home()
	if wants(&"miss"):
		await _open()
		city.knock(4, false)
		if await _launch():
			await wait(300)
			expect(_down() == 8 and not city.stacks[7].cork and button.presses == 0, "a gap breaks the relay to STOP")
		await home()
	if wants(&"automatic"):
		await _open()
		if await _plug(false):
			await wait(206)
			expect(not tube.is_plugged and tube._shot == null and _down() == 0, "an unattended ticket frees the mover without a chain")
		await home()
	if eye:
		game_view()
		eye.queue_free()


## Entry point for the packaged tour on a fresh visit. Leaves the cat inside.
func chain() -> void:
	await _open()
	await _run_chain(true)


func _open() -> void:
	await there([&"tube", &"city", &"movers", &"belts", &"labels"])
	tube = depot.part(&"tube")
	city = depot.part(&"city")
	fleet = depot.part(&"movers")
	button = depot.part(&"belts").button


func _down() -> int:
	var n := 0
	for i in city.ROW:
		if city.stacks[i].gone: n += 1
	return n


func _plug(player: bool) -> bool:
	# Line a real mover up on the final approach. Dispatch must read the
	# ticket, drive the last metre and hand the mover to the pipe.
	var mover: Node3D = fleet.all[0]
	var inlet := Depot.at(2.4, 0, 12)
	mover.reset(inlet + Vector3.FORWARD * 1.36, inlet, mover.index)
	depot.tags.put(mover, &"express", player)
	for i in 135:
		if tube.is_plugged: break
		await get_tree().physics_frame
	return expect(tube.is_plugged and tube.load_body == mover and not depot.tags.has(mover, &"express"),
		"EXPRESS brings the mover into the inlet at %s" % mover.global_position)


func _launch() -> bool:
	if not await _plug(true): return false
	var mover: Node3D = tube.load_body
	if wants(&"look"): look(Depot.at(4.4, 1.22, 10.6), Depot.at(2.4, 1.10, 12), 64)
	await wait(162)
	expect(tube.is_plugged and tube._shot == null and tube._rings[2].visible, "the third pressure ring lights before the plug gives way")
	if wants(&"look"):
		await snap("whistle", 1200)
		game_view()
	await wait(28)
	return expect(not tube.is_plugged and not tube._rings[0].visible and mover.recoil.length() > 12.0 and is_instance_valid(tube._shot),
		"the mover springs back and the cannon fires")


func _run_chain(pause: bool) -> void:
	var before: int = button.presses
	if not await _launch(): return
	var parcel := tube._shot as Prop
	await wait(25)
	expect(parcel.carried and parcel.has_node(^"PressureBand") and _down() == 0, "the striped parcel rises above the stairs")
	if pause:
		depot.pulse.stop(0.74)
		var at := parcel.global_position
		await wait(30)
		expect(parcel.global_position.is_equal_approx(at) and button.presses == before, "STOP holds the parcel in midair")
	for i in 166:
		if city.stacks[0].cork: break
		await get_tree().physics_frame
	if not expect(city.stacks[0].cork and not parcel.carried and not city.stacks[7].cork, "the parcel hits only the first tower"): return
	if wants(&"look"):
		look(Depot.at(-10.2, 2.7, 14.2), Depot.at(-11.2, 1.3, 9), 58)
		await wait(54)
		await snap("dominoes", 1200)
		game_view()
	for i in 152:
		if city._last_air >= 0.0: break
		await get_tree().physics_frame
	if not expect(_down() == 8 and city._last_air >= 0.0 and button.presses == before,
		"all eight stacks fall before the last carton reaches STOP"): return
	if pause:
		await wait(21)
		depot.pulse.stop(0.65)
		var t: float = city._last_air
		await wait(25)
		expect(is_equal_approx(city._last_air, t), "the final carton also waits for restart")
	for i in 120:
		if button.presses > before: break
		await get_tree().physics_frame
	expect(button.presses == before + 1 and depot.pulse.is_stopped(), "the final carton presses the red switch once")
	expect(city.stacks[7].pieces.size() == 3 and city._loose.size() <= city.CAP, "the last carton returns to the same row within the body budget")
