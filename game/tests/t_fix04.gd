extends "res://tests/t_visitors.gd"
## Run in an H5 copy with visitors enabled, --mods=core,gen,house,props,cat,human,sim,goat --mind.


func go() -> void:
	cat = World.cat as Cat
	v = Visits.now
	if not expect(v != null and cat != null, "the test copy has visitors and a cat"): return
	World.set_state(&"playing")
	if World.sim: (World.sim as Sim).begin_life()
	World.clock.set_time(9.6)
	await stand(Vector3(-2.6, 0.02, -2.6), Plumber.SPOT)
	if not await below():
		v.go_away(&"test")
		return
	cat.look(&"test", {"pupil": 0.4})
	cat.teleport(Plumber.SPOT)
	pat().t = 1.0
	await ticks(2)
	expect(is_equal_approx(cat.wanted_look("pupil"), 0.8), "the hand finds the cat and its pupils widen")
	expect(is_same(cat.attention, v.he.mouth), "the cat looks at Pat")
	await ticks(90)
	expect(is_equal_approx(cat.wanted_look("pupil"), 0.4), "the pupil reaction ends without removing another look")
	expect(cat.attention == null, "the cat is free to look around again")

	cat.teleport(Plumber.SPOT)
	pat()._cat_next = 0.0
	cat.attention = Plumber.PIPE
	pat()._meet_cat(Plumber.SPOT)
	expect(is_same(cat.attention, Plumber.PIPE), "Pat leaves another target alone")
	expect(is_equal_approx(cat.wanted_look("pupil"), 0.8), "a second reaction begins")
	v.go_away(&"test")
	expect(is_equal_approx(cat.wanted_look("pupil"), 0.4), "cancellation immediately removes only the plumber's look")
	expect(is_same(cat.attention, Plumber.PIPE), "cancellation preserves another target")
	cat.attention = null
	cat.look(&"test", {})
	await ticks(5)
	_clean("after cancelling the reaction")
