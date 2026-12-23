extends Bench
## Does the game start? Prints how long every boot step took and takes one picture.
func go() -> void:
	var names: Array = World.main.timings.keys()
	names.sort_custom(func(a: String, b: String) -> bool: return World.main.timings[a] > World.main.timings[b])
	var sum := 0.0
	for n: String in names: sum += World.main.timings[n]
	print("  boot  %.1f s in %d steps" % [sum, names.size()])
	for n: String in names.slice(0, 12): print("        %6.2f s  %s" % [World.main.timings[n], n])
	await wait(30)
	await snap("boot")
	expect(World.clock != null, "the clock exists")
