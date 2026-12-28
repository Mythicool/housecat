extends Bench
## Base of the tests of the Under. Write  extends "res://tests/under_bench.gd"  and  func go() -> void:
##   await there()              loads the place when the normal start has not, builds all of it and brings the cat there
##   await there([&"vinyl"])    builds only these parts and what is always there (air, shell, the ways): faster. Only the first call of a test can choose
##   await home()               and back, at once
##   wants(&"first")            is this part of the test asked for? --only=first,second. Without --only all of them are
##   under                      the place, the same as Under.now

const Under := preload("res://src/under/under.gd")
const Boot := preload("res://src/under/boot.gd")
const EXPECTED_PARTS := [&"above", &"bunnies", &"cliffs", &"dunes", &"lost", &"metronome",
		&"sleeper", &"sneeze", &"sound", &"spire", &"storm", &"vinyl"]

var under: Node3D


func check_parts() -> void:
	for id: StringName in EXPECTED_PARTS:
		expect(under.part(id) != null and under.build_ms.has(id), "loaded and built %s" % id)


## The place is loaded, the cat is still in the house.
func load_place(ids: Array = []) -> void:
	if World.state != &"playing": World.set_state(&"playing")
	if Under.now == null: await Boot.install(ids)
	under = Under.now
	if under: for id: StringName in ids: if id != &"none" and under.part(id) == null: print("  (the part %s is not there: the first call of this run has chosen others)" % id)


func there(ids: Array = []) -> void:
	await load_place(ids)
	if not expect(under != null, "the Under is loaded"): return
	if under.inside: return
	var t0 := Time.get_ticks_msec()
	await under.enter(&"test")
	print("  the cat is in the Under after %.1f s, built (ms): %s" % [(Time.get_ticks_msec() - t0) / 1000.0, under.build_ms])
	await wait(10)


func home() -> void:
	await under.leave(&"test")
	await wait(10)


func wants(id: StringName) -> bool:
	var only := World.arg("only")
	return only == "" or only.split(",").has(String(id))
