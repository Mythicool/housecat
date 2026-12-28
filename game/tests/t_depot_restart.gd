extends "res://tests/depot_bench.gd"
## A ticket to catch when a fast line restarts. Run with normal,full,interrupt.
const SLOTS: Array[StringName] = [&"express", &"fragile", &"dangerous", &"heavy"]


func go() -> void:
	if wants(&"normal"):
		await there([&"belts", &"labels"])
		var before := _printed()
		await _land(false)
		await put_cat(Depot.HERE)
		await wait(330)
		expect(not depot.pulse.is_stopped() and _printed() == before, "a normal stop restarts quietly")
		await home()
	if wants(&"full"):
		await full_stop()
		await home()
	if wants(&"interrupt"):
		await there([&"belts", &"labels"])
		var before := _printed()
		await _land(true)
		await home()
		await there()
		await wait(120)
		expect(not depot.pulse.is_stopped() and _printed() == before, "leaving during STOP cancels all four tickets")
		await home()


func _printed() -> Dictionary:
	var totals := {}
	for printer: Node in depot.part(&"labels").printers:
		totals[printer.kind] = printer.printed
	return totals


func _land(fast: bool) -> void:
	# Use the desk's second speed without random printing from the wild phase.
	if fast:
		depot.pulse.hold(&"restart_test", 2.4)
		await wait(72)
		expect(is_equal_approx(depot.pulse.speed, 2.4), "the belt reaches double speed before braking")
	await put_cat(Depot.at(0, 1.12, 5))
	if fast: depot.pulse.release(&"restart_test")
	expect(depot.pulse.is_stopped(), "landing on the red switch stops the line")


## Also callable in the packaged tour on a fresh visit. Leaves the cat inside.
func full_stop() -> void:
	await there([&"belts", &"labels"])
	var before := _printed()
	await _land(true)
	var slot := depot.part(&"labels").get_node(^"Express") as Node3D
	await put_cat(slot.global_position + slot.global_basis.z * .44, slot.rotation.y)
	await wait(204)
	expect(depot.pulse.is_stopped() and _printed() == before, "the printers wait through the silence")
	expect(not depot.tags.has(World.cat, &"express"), "the cat waits in front of an empty slot")
	var order: Array[StringName] = []
	var last := before
	for i in 125:
		await get_tree().physics_frame
		var now := _printed()
		for kind: StringName in now:
			if now[kind] != last[kind]: order.append(kind)
		last = now
	expect(not depot.pulse.is_stopped(), "the motors restart")
	expect(order == SLOTS, "only the four sorting printers fire in order: %s" % [order])
	expect(depot.tags.has(World.cat, &"express"), "the cat catches the real EXPRESS ticket on restart")
