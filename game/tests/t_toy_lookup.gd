extends Bench
## --auto=t_toy_lookup --mods=core,gen,house,props,cat,goat
## Step the detectors by hand above the house, away from the usual toys.

func go() -> void:
	var cat := World.cat as Cat
	var s := SoapSlide.now
	var c := Cucumber.now
	var at := Kit.put(0, 7, 0)
	s.set_physics_process(false)
	c._timer.stop()
	cat.teleport(at.origin)
	cat.velocity = Vector3.RIGHT
	var old_soap := Props.make(&"soap", at)
	var old_green := Props.make(&"cucumber", at)
	var count := Props.all.size()
	old_soap.carried = true
	s._soaps.clear()
	s._physics_process(1.0 / 60.0)
	c._look_out()
	expect(s._soaps.has(old_soap) and s._flying == null, "carried soap stays in the list but cannot slip")
	expect(c._list == [old_green], "only the nearby cucumber wakes the detector")
	c.set_physics_process(false)
	old_soap.queue_free()
	old_green.queue_free()
	await wait(2)

	cat.teleport(at.origin)
	cat.velocity = Vector3.RIGHT
	var soap := Props.make(&"soap", at)
	var green := Props.make(&"cucumber", at)
	expect(Props.all.size() == count, "replacement leaves the number of props unchanged")
	c._look_out()
	expect(c._list == [green], "the next timer check sees the replacement cucumber")
	cat.holding = green
	green.carried = true
	c._physics_process(1.0 / 60.0)
	expect(c._seen.has(green.get_instance_id()) and c._gasp < 0.0, "the cucumber in the mouth is familiar")
	cat.holding = null
	green.carried = false
	green.is_broken = true
	c._look_out()
	expect(c._list.is_empty() and not c.is_physics_processing(), "a broken cucumber leaves the detector asleep")

	var second := Props.make(&"soap", at)
	s._look = 13
	s._physics_process(1.0 / 60.0)
	expect(s._flying == null and not s._soaps.has(soap), "a populated soap list waits for its next refresh")
	s._physics_process(1.0 / 60.0)
	expect(s._flying == soap, "tick 15 picks the first of two soaps under the paws")
	s.dry()
	s._rest = 0.0
	soap.is_broken = true
	s._physics_process(1.0 / 60.0)
	expect(s._flying == second, "a cached piece that broke is skipped immediately")
	s.dry()
