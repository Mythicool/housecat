extends "res://tests/under_bench.gd"
## Exercise the moving batches with the same geometry and neighbouring parts
## as the timed views. Load the hall once, then make a fresh visit per case.
## Only this outer bench owns the run and prints RESULT.

const LightBounds := preload("res://src/under/air.gd")
const Views := preload("res://tests/t_under_all.gd")

class Fabric extends "res://tests/t_under_welcome.gd":
	func _ready() -> void: pass
	func exercise() -> void:
		await _open([])
		await _velvet_range()

class Crossing extends "res://tests/t_under_spire.gd":
	func _ready() -> void: pass
	func exercise() -> void: await _bridge()

class Coins extends "res://tests/t_under_vinyl.gd":
	func _ready() -> void: pass
	func exercise() -> void:
		await there()
		v = under.part(&"vinyl")
		cat = World.cat
		await _coins()

class Falling extends "res://tests/t_under_storm.gd":
	func _ready() -> void: pass
	func exercise() -> void:
		await there()
		part = under.part(&"storm")
		await _spill()

class Herd extends "res://tests/t_under_bunnies.gd":
	func _ready() -> void: pass
	func exercise() -> void: await _look()


func go() -> void:
	await load_place()
	await under.build(true)
	check_parts()
	if failed: return
	await there()
	await _shadows()
	await home()
	for test: Node in [Fabric.new(), Crossing.new(), Coins.new(), Falling.new(), Herd.new()]:
		test.dir = dir
		add_child(test)
		await test.exercise()
		game_view()
		if under.inside: await home()
		passed += test.passed
		failed += test.failed
		if test.eye: test.eye.queue_free()
		test.queue_free()
	expect(World.cat.rescues == 0 and not under.is_travelling, "all visits returned without rescue")


func _shadows() -> void:
	var v: Array = Views.VIEWS[&"east"]
	look(v[0], v[1], v[2])
	await secs(2.0)
	var vp := get_viewport()
	var masks := {}
	var total := 0
	var skipped := 0
	var errors := 0
	for id: StringName in LightBounds.SPOTS:
		var lamp: SpotLight3D = under.air._lamps[id]
		masks[lamp] = lamp.shadow_caster_mask
		for item: GeometryInstance3D in under.place.find_children("*", "GeometryInstance3D", true, false):
			if not (item.layers & LightBounds.FIXED): continue
			total += 1
			if lamp.shadow_caster_mask & item.layers: continue
			skipped += 1
			var bounds := item.custom_aabb if item.custom_aabb.has_volume() else item.get_aabb()
			if LightBounds.reaches(lamp, item.global_transform * bounds): errors += 1
		lamp.shadow_caster_mask = 0xFFFFF
	await wait(12)
	await snap("all_casters", 0)
	var full := vp.get_render_info(Viewport.RENDER_INFO_TYPE_SHADOW, Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME)
	for lamp: SpotLight3D in masks: lamp.shadow_caster_mask = masks[lamp]
	await wait(12)
	await snap("bounded_casters", 0)
	var kept := vp.get_render_info(Viewport.RENDER_INFO_TYPE_SHADOW, Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME)
	expect(skipped > 0 and errors == 0, "%d of %d lamp and object pairs out of range, %d overlaps lost" % [skipped, total, errors])
	expect(kept < full, "shadow submissions from %d to %d triangles" % [full, kept])
	game_view()
