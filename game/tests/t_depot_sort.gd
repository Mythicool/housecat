extends "res://tests/depot_bench.gd"

var show: Node
var desk: Node
var den: Node
var recognized := 0


func go() -> void:
	await there([&"sort", &"desk", &"den", &"scanner", &"labels"])
	show = depot.part(&"sort")
	desk = depot.part(&"desk")
	den = depot.part(&"den")
	if not expect(show != null and desk != null and den != null,"the stage, desk and den open"): return
	show.built.connect(func() -> void: recognized += 1)
	if wants(&"desk"): await _desk()
	if wants(&"nap"): await _nap()
	if wants(&"sort") or wants(&"carton_cat") or wants(&"push") or wants(&"look") or wants(&"film"):
		await _sort()
	await home()
	expect(not show.is_on() and show.statue.landed == 0, "going home clears the stage")


func _desk() -> void:
	await put_cat(desk.centre + Vector3(-0.975,0.02,0))
	expect(desk.pressed == 1 and is_equal_approx(depot.pulse.goal_speed(),1.2), "the first key speeds up the belts")
	(World.cat as Cat).acts.rest = &"loaf"
	await wait(8)
	expect(desk.pressed == 15 and desk.dance > 0, "a loaf presses all four fields")
	Bus.cat_meowed.emit(&"ask",desk.centre + Vector3(-1.55,0.24,0))
	expect(depot.kept(&"desk").get("meow",false), "the microphone remembers the meow")
	desk.sleep()


func _nap() -> void:
	await put_cat(den.plates[4].position + Vector3.UP * 0.032)
	(World.cat as Cat).acts.rest = &"loaf"
	await wait(6)
	den._physics_process(8.0)
	expect(den.gathered == 1 and is_equal_approx(depot.pulse.goal_speed(),0.4), "eight quiet seconds call the first mover")
	await put_cat(Depot.HERE)
	expect(den.gathered == 0 and depot.pulse.goal_speed() > 0.4, "the hall wakes when the cat leaves")


func _sort() -> void:
	await put_cat(Depot.HERE)
	await get_tree().physics_frame
	depot.pulse.add(100,&"test")
	expect(show.is_on(),"fuss starts the great sort")
	if wants(&"film"):
		look(Depot.at(-2.5,0.42,8.0),Depot.at(0,1.64,2.25),50.0)
		for i in 4:
			await wait(450)
			await snap("sort_%d" % i)
	else:
		for i in 345: show._physics_process(0.1)
	if show.is_on(): await wait(260)
	expect(not show.is_on() and depot.pulse.step == &"tidy","the great sort leaves tidy time")
	expect(recognized == 1 and depot.kept(&"scanner").get("known",false),"the scanner learns CAT exactly once")
	expect(show.statue.landed == 48 and show.statue.face.visible, "48 parcels, with the ears on top")
	if wants(&"look"):
		look(Depot.at(-1.7,0.35,8.2),Depot.at(0,1.62,2.25),49.0)
		await wait(18)
		await snap("carton_cat",1280)
		look(Depot.at(0.6,5.58,-19.1),desk.centre,49.0)
		await wait(18)
		await snap("desk")
		look(Depot.at(-1.6,0.34,-15.5),den.plates[2].position,54.0)
		await wait(18)
		await snap("warm")
	if wants(&"push"):
		var b: RigidBody3D = show.statue.bodies[4]
		await put_cat(show.statue.centre + Vector3.BACK * 0.69)
		var at := b.position
		var ear: RigidBody3D = show.statue.bodies[47]
		var top := ear.position.y
		expect(b.freeze and show.statue.face.visible, "the carton cat stands until touched")
		await press("paw", 0.07)
		await wait(36)
		var travel := b.position.distance_to(at)
		expect(not b.freeze and travel > 0.08 and not show.statue.face.visible, "one swat sends the stack into free fall (foot moved %.2f m)" % travel)
		await wait(24)
		expect(ear.position.y < top - 0.25, "the ears fall with the stack")
