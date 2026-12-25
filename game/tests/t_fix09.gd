extends Bench
## --auto=t_fix09 --ui --mind --life=fix09

const INDOORS := Vector3(-2.0, 0.1, 1.0)
const NEAR := Vector3(-3.9, 0.05, 4.1)
const FAR := Vector3(-3.6, 0.03, -1.5)
var melts := 0


func _spill(kind: StringName, at: Vector3, liters: float, _by_cat: bool) -> void:
	if kind == &"water" and is_equal_approx(liters, 0.35) and Vector2(at.x - INDOORS.x, at.z - INDOORS.z).length() < 0.05:
		melts += 1


func go() -> void:
	var porch := Porch.now
	var cat := World.cat as Cat
	var ui := World.ui as Ui
	if not expect(porch != null and cat != null and ui != null and World.state == &"playing", "the porch is ready in play"): return
	var man := porch.snowman
	var ice := porch.ice.row[0]
	var longer := porch.ice.row[1]
	Bus.spilled.connect(_spill)
	cat.teleport(NEAR)
	porch._look()
	expect(porch.is_physics_processing() and not man.is_physics_processing() and not ice.is_physics_processing(), "the porch is awake and intact parts have no timers running")
	porch.ice.snap(ice, Vector3.ZERO)
	porch.ice.snap(longer, Vector3.ZERO)
	man.lose_head(Vector3.RIGHT)
	var head := man.head
	head.freeze = true
	head.global_position = Snowman.AT + Vector3.UP
	man._warm = 1.0
	porch.cat_in.dry()
	porch.door.shut_now()
	cat.teleport(FAR)
	porch._look()
	await wait(3)
	expect(not porch.is_physics_processing() and man._warm == 0.0, "the porch sleeps and an outdoor head cools off")

	# Shorten the long waits, leaving the actual melt, growth and pause paths in charge.
	head.global_position = INDOORS
	man._warm = Snowman.MELTS - 0.2
	ice._wait = 0.075
	longer._wait = 0.0
	longer.grown = 0.4
	ui.pause()
	await wait(18)
	expect(get_tree().paused and man._warm == Snowman.MELTS - 0.2 and melts == 0, "the pause menu holds the melt timer")
	expect(ice._wait == 0.075 and ice.grown == 0.0 and longer.grown == 0.4, "both waiting and growing stop during pause")
	ui.go_on()
	await get_tree().physics_frame
	var step := 1.0 / Engine.physics_ticks_per_second
	for k in 8: await get_tree().physics_frame
	expect(is_instance_valid(head) and is_equal_approx(man._warm, Snowman.MELTS - 0.2 + 8 * step), "only unpaused time warms the indoor head")
	expect(is_equal_approx(ice.grown, (8 * step - 0.075) / Icicles.GROWS), "growth starts with the remainder of the wait tick")
	for k in 12: await get_tree().physics_frame
	expect(not porch.is_physics_processing() and not is_instance_valid(head) and melts == 1, "the head melts once while the cat is in the kitchen")
	expect(not man.is_physics_processing() and man.nose.claimed_by != &"snowman" and not man.nose.freeze, "melting stops the timer and frees the carrot")
	expect(not longer.looks.visible and is_equal_approx(longer.grown, 0.4 + 20 * step / Icicles.GROWS), "ice grows without drawing it from the kitchen")
	ice.grown = 1.0 - step * 2.5 / Icicles.GROWS
	for k in 4: await get_tree().physics_frame
	expect(ice.grown == 1.0 and not ice.is_physics_processing() and not ice.looks.visible, "a finished icicle stops counting while the porch sleeps")

	cat.teleport(NEAR)
	porch._look()
	expect(porch.is_physics_processing() and longer.looks.visible and is_equal_approx(longer.looks.scale.y, longer.long()), "return immediately shows the partly grown icicle at its current length")
	expect(ice.looks.visible and is_equal_approx(ice.looks.scale.y, Icicles.LONG[0]), "return restores the whole icicle too")
	var before := longer.grown
	for k in 6: await get_tree().physics_frame
	expect(melts == 1 and is_equal_approx(longer.grown, before + 6 * step / Icicles.GROWS), "no second spill or double growth on return")
	porch.reset()
	expect(man.has_head() and man._warm == 0.0 and not longer.is_physics_processing() and longer.grown == 1.0, "reset restores the head and cancels remaining growth")
