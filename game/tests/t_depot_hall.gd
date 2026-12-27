extends "res://tests/depot_bench.gd"
## The hall of the Depot: cardboard, steel, building, light.
##   look_parts    every size of carton, open and shut, new, worn and wet, and the materials of steel.gd

const Carton := preload("res://src/depot/carton.gd")
const Steel := preload("res://src/depot/steel.gd")


func go() -> void:
	DirAccess.make_dir_recursive_absolute(dir.path_join("depot"))
	if wants(&"carton"): await _carton()
	if wants(&"look_parts"): await _look_parts()


# --- cardboard ---

func _carton() -> void:
	await there([&"none"])
	for size: StringName in Carton.SIZE:
		var at := Depot.at(-3.0 + 1.5 * Carton.SIZE.keys().find(size), 0.0, 5.0)
		var t0 := Time.get_ticks_usec()
		var p := Carton.loose(Transform3D(Basis.IDENTITY, at), size, {"seed": 7})
		var ms := (Time.get_ticks_usec() - t0) / 1000.0
		await secs(0.4)
		expect(p.global_position.distance_to(at) < 0.02 and p.mass > 0.39 and p.mass < 1.61 and Props.all.has(p), "a %s carton lies where it was put (%.3f m beside it): %.2f kg, made in %.1f ms" % [size, p.global_position.distance_to(at), p.mass, ms])
		p.shove(p.center(), Vector3(0, 0.5, 1.5) * p.mass)
		await secs(0.7)
		expect(p.global_position.distance_to(at) > 0.03, "and can be shoved")
	var box: Node3D = Carton.open(depot.zone(&"stage"), Kit.put(-39, 0, 3), Vector3(0.55, 0.35, 0.45))
	box.flaps(1.0)
	await put_cat(box.position + Vector3(0, 0.03, 0))
	await secs(1.0)
	expect(World.cat.global_position.distance_to(box.position) < 0.15 and World.cat.global_position.y < 0.1, "the cat fits into an open one %s" % (World.cat.global_position - box.position))
	var m: Node3D = Carton.many(depot.zone(&"stage"), &"small", 100)
	m.set_one(3, Transform3D(Basis.IDENTITY, Depot.at(1, 0, 3)), {"seed": 5})
	expect(m.multimesh.instance_count == 100, "a hundred are one node")


func _look_parts() -> void:
	await there([&"none"])
	await TexBaker.finish()
	World.cat.teleport(Depot.at(12, 0.02, 12), 0.0)
	var root: Node3D = depot.zone(&"stage")
	var k := Kit.new()
	var x := -1.9
	for size: StringName in Carton.SIZE:
		var s: Vector3 = Carton.SIZE[size]
		x += s.x * 0.5
		Carton.into(k, Kit.put(-39 + x, 0, 5.0, 14), s, {"seed": 11 + int(x * 10), "worn": 0.15})
		Carton.into(k, Kit.put(-39 + x, 0, 4.0, -20), s, {"seed": 60 + int(x * 10), "worn": 1.0, "label": &"fragile" if size == &"middle" else &""})
		x += s.x * 0.5 + 0.12
	Carton.into(k, Kit.put(-38.0, 0, 6.0, -30), Carton.SIZE[&"large"], {"seed": 5, "worn": 0.7, "wet": 1.0})
	Carton.into(k, Kit.put(-40.4, 0, 6.0, 25), Carton.SIZE[&"large"], {"seed": 9, "worn": 0.35, "hole": true, "words": "RETURN\nTO SENDER"})
	k.build(root, "Row")
	var b: Node3D = Carton.open(root, Kit.put(-39.2, 0, 6.1, 20), Vector3(0.5, 0.32, 0.4), {"seed": 3, "hole": true})
	b.flaps(1.0)
	await wait(40)
	look(Depot.at(0.0, 0.75, 7.6), Depot.at(0, 0.25, 5.0), 55.0)
	await wait(50)
	await snap("depot/parts_row")
	look(Depot.at(-0.9, 0.55, 7.0), Depot.at(-0.5, 0.18, 6.0), 45.0)
	await wait(20)
	await snap("depot/parts_near")
	look(Depot.at(0.95, 0.5, 6.75), Depot.at(1.0, 0.22, 6.0), 40.0)
	await wait(20)
	await snap("depot/parts_wet")
	look(Depot.at(-0.6, 0.62, 4.75), Depot.at(-0.8, 0.22, 4.0), 40.0)
	await wait(20)
	await snap("depot/parts_worn")
	var s := Kit.new()
	var list := [Steel.paint(Steel.ORANGE, 0.2), Steel.paint(Steel.BLUE, 0.9), Steel.bare(), Steel.rubber(), Steel.concrete(), Steel.stripes(), Steel.acrylic(), Steel.screen()]
	for i in list.size():
		s.box(Vector3(0.34, 0.4, 0.3), Depot.at(-1.6 + i * 0.45, 0.2, 9.0), list[i], 0.012)
		s.cylinder(0.08, 0.25, Depot.at(-1.6 + i * 0.45, 0.4, 9.0), list[i], 0.004)
	Steel.roller(s, Kit.put(-39.0, 0.06, 9.4), 0.8)
	Steel.post(s, Depot.at(0.9, 0, 9.4), 0.5, Steel.paint(Steel.YELLOW, 0.8))
	Steel.cable(s, [Depot.at(-1.5, 0.01, 9.5), Depot.at(-1.1, 0.01, 9.35), Depot.at(-0.7, 0.01, 9.5)])
	s.build(root, "Steel")
	Steel.sign(root, "DAYS WITHOUT\nCAT: 2190", Kit.put(-39.9, 0.75, 9.0), Vector2(0.7, 0.24))
	Steel.sign(root, "BREAD 4.2 KG", Kit.put(-38.6, 0.75, 9.0), Vector2(0.6, 0.2), Color(0.3, 0.9, 1.0), Color(0.02, 0.08, 0.1), 2.0)
	look(Depot.at(0, 0.7, 10.9), Depot.at(0, 0.35, 9.0), 55.0)
	await wait(60)
	await snap("depot/parts_steel")
