extends "res://tests/depot_bench.gd"
## One boot, all five machines. Reuse the individual benches so the checks
## exercise their neighbours and the same hall is woken several times.
class ArmChecks extends "res://tests/t_depot_arm.gd":
	func _run() -> void: pass

class MoverChecks extends "res://tests/t_depot_movers.gd":
	func _run() -> void: pass

class BeltChecks extends "res://tests/t_depot_belts.gd":
	func _run() -> void: pass

class HallChecks extends "res://tests/t_depot_hall.gd":
	func _run() -> void: pass

class TravelChecks extends "res://tests/t_depot_ways.gd":
	func _run() -> void: pass

class CityChecks extends "res://tests/t_depot_city.gd":
	func _run() -> void: pass

class PoolChecks extends "res://tests/t_depot_pool.gd":
	func _run() -> void: pass

class SortChecks extends "res://tests/t_depot_sort.gd":
	func _run() -> void: pass


func go() -> void:
	await there()
	var machine_count := 0
	for key: StringName in [&"arm", &"belts", &"labels", &"scanner", &"movers"]:
		if expect(depot.part(key) != null, "connected: " + String(key)): machine_count += 1
	if machine_count != 5: return
	var cat := World.cat as Cat
	var rescues := cat.rescues
	var frames := wants(&"look")
	if frames:
		await put_cat(Depot.at(0, 2, 16))
		look(Depot.at(0.55, 2.49, 17.28), Depot.at(0, 3.85, 0.0), 67)
		await wait(20)
		await snap("arrival", 1280)
		look(Depot.at(-6.4, 3.65, 11.92), Depot.at(2.75, 3.61, -3.5), 57)
		await wait(18)
		await snap("night_shift", 1440)
	if wants(&"chain"):
		var belts: Node = depot.part(&"belts")
		var scanner: Node = depot.part(&"scanner")
		var arm: Node = depot.part(&"arm")
		var movers: Node = depot.part(&"movers")
		await put_cat(Depot.at(0,2.0,14.1))
		await wait(86)
		expect(cat.global_position.z < 13.4 and cat.global_position.y > 1.94, "a passenger arrives at the scanner")
		expect(scanner.days() == 0 and depot.disguise != &"", "the moving scanner classified the cat")
		await put_cat(Depot.at(0,1.12,5))
		await wait(34)
		expect(depot.pulse.is_stopped(), "the real switch stops the whole hall")
		var places := [arm.hand.position, movers.all[0].position, belts.speed_at(0)]
		await wait(15)
		expect(places[0].is_equal_approx(arm.hand.position) and places[1].is_equal_approx(movers.all[0].position) and is_zero_approx(places[2]), "the gripper, orange robot and belt all hold still")
		await put_cat(Depot.HERE)
		await wait(245)
		expect(not depot.pulse.is_stopped() and belts.speed_at(0) > 0.0, "the line restarts")
	if wants(&"cost"):
		look(Depot.at(1.1, 2.4, 15.7), Depot.at(0, 3, 0), 70)
		await wait(40)
		await perf("Depot, infeed", 3.0)
		look(Depot.at(4, 0.34, 4), Depot.at(10, 1, -7), 65)
		await wait(24)
		await perf("Depot, grid", 3.0)
	await home()
	if wants(&"arm"): await _play(ArmChecks.new(), "work,reach,box,patience,love,labels" + (",look" if frames else ""))
	if wants(&"movers"): await _play(MoverChecks.new(), "drive,dot,steer,file,labels,jam" + (",look" if frames else ""))
	if wants(&"belts"): await _play(BeltChecks.new(), "chute,load,stop" + (",look" if frames else ""))
	if wants(&"city"): await _play(CityChecks.new(), "climb,domino,fall,rebuild,wear,ring" + (",look" if frames else ""))
	if wants(&"pool"): await _play(PoolChecks.new(), "shot,swim,cling,aim,cork,dive" + (",look" if frames else ""))
	if wants(&"sort"): await _play(SortChecks.new(), "desk,nap,sort,push" + (",look" if frames else ""))
	if wants(&"laps"): await _play(BeltChecks.new(), "ride,run,loop")
	if wants(&"return"): await _play(HallChecks.new(), "off")
	if wants(&"travel"): await _play(TravelChecks.new(), "in,out,cancel,many")
	expect(not depot.inside and cat.mode != Cat.Mode.RIDE and not depot.place.visible, "back in the house")
	expect(rescues == cat.rescues, "no automatic rescue during the visit")


func _play(bench: Bench, cases: String) -> void:
	var old := World.arg("only")
	World.args["only"] = cases
	add_child(bench)
	await bench.go()
	passed += bench.passed
	failed += bench.failed
	bench.queue_free()
	game_view()
	World.args["only"] = old
	await wait(3)
