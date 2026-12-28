extends "res://tests/depot_bench.gd"
## Exercise the same machines across visits. The packaged tour also uses
## these cases, stopping after the first complete run of each chain.
class Express extends "res://tests/t_depot_express.gd":
	func _run() -> void: pass

class Cork extends "res://tests/t_depot_cork.gd":
	func _run() -> void: pass

class Copycat extends "res://tests/t_depot_copycat.gd":
	func _run() -> void: pass


func go() -> void:
	await there([&"arm", &"tube", &"city", &"belts", &"movers", &"labels", &"desk"])
	await home()
	if wants(&"express"): await _check(Express.new(), "delivery,through,interrupt")
	if wants(&"cork"): await _check(Cork.new(), "grid,chain,repeat,interrupt,miss,automatic")
	if wants(&"copycat"): await _check(Copycat.new(), "copy,short,look")


func tour() -> void:
	await load_place()
	await _check(Express.new(), "delivery,look")
	await _check(Cork.new(), "chain,look")
	await _check(Copycat.new(), "copy,look")


func _check(test: Bench, cases: String) -> void:
	var original := World.arg("only")
	World.args["only"] = cases
	add_child(test)
	await test.go()
	passed += test.passed
	failed += test.failed
	test.queue_free()
	if original.is_empty(): World.args.erase("only")
	else: World.args["only"] = original
