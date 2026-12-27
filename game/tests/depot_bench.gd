extends Bench
## Base of the tests of the Depot. Write  extends "res://tests/depot_bench.gd"  and  func go() -> void:
##   await there()              loads the place when the normal start has not, builds all of it and brings the cat there
##   await there([&"belts"])    builds only these parts and what is always there (light, shell, labels, pulse, the ways): faster. Only the first call of a test can choose
##   await home()               and back, at once
##   put_cat(Depot.at(0, 0, 5), yaw)    the cat stands there and everything has settled. await it
##   wants(&"ride")             is this part of the test asked for? --only=ride,stop. Without --only all of them are
##   depot                      the place, the same as Depot.now

const Depot := preload("res://src/depot/depot.gd")
const Boot := preload("res://src/depot/boot.gd")

var depot: Node3D


## The place is loaded, the cat is still in the house.
func load_place(ids: Array = []) -> void:
	if World.state != &"playing": World.set_state(&"playing")
	if Depot.now == null: await Boot.install(ids)
	depot = Depot.now


func there(ids: Array = []) -> void:
	await load_place(ids)
	if not expect(depot != null, "the Depot is loaded"): return
	if depot.inside: return
	var t0 := Time.get_ticks_msec()
	await depot.enter(&"test")
	print("  the cat is in the Depot after %.1f s, built (ms): %s" % [(Time.get_ticks_msec() - t0) / 1000.0, depot.build_ms])
	await wait(10)


func home() -> void:
	await depot.leave(&"test")
	await wait(10)


func put_cat(to: Vector3, yaw := 0.0) -> void:
	var cat := World.cat as Cat
	cat.teleport(to + Vector3.UP * 0.02, yaw)
	cat._safe.assign([cat.global_transform])
	await wait(12)


func wants(id: StringName) -> bool:
	var only := World.arg("only")
	return only == "" or only.split(",").has(String(id))
