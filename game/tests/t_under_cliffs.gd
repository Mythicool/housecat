extends "res://tests/under_bench.gd"
## The porcelain cliffs and the scale. Every part of --only= stands alone, so start them side by side:
## light, heavy (what six weights do to the cat), flat (the wrong pan), push (a jar from the shelf), cliffs, return, film (pictures)

const Giant := preload("res://src/under/giant.gd")

var scale_: Node3D
var tricks: Array[StringName] = []


func go() -> void:
	Bus.trick.connect(func(id: StringName, _w: String, _p: int, _at: Vector3) -> void: tricks.append(id))
	await there([&"cliffs"])
	scale_ = under.part(&"cliffs").scale_
	if wants(&"light"): await _light()
	if wants(&"heavy"): await _heavy()
	if wants(&"flat"): await _flat()
	if World.arg("only").contains("film"): await _film()


## A thing falls on a pan from this height.
func drop(kind: StringName, times: float, pan: int, high: float) -> Prop:
	var p := Giant.thing(kind, Transform3D(Basis.IDENTITY, scale_.spot(pan) + Vector3(0.1, high, 0.05)), {"times": times})
	p.touch(&"cat")
	return p


## Puts the cat on a pan and lets a thing fall on the other. Returns the highest point and the highest speed of the cat.
func shot(kind: StringName, times: float, cat_on: int, high: float) -> Dictionary:
	var cat := World.cat as Cat
	cat.teleport(scale_.spot(cat_on) + Vector3.UP * 0.02, PI * 0.5)
	await wait(50)
	var p := drop(kind, times, 1 - cat_on, high)
	var kg := p.mass
	var r := {"kg": kg, "top": 0.0, "fast": 0.0, "up": 0.0, "low": 99.0, "flew": false}
	var t := 0
	while t < 420:
		await get_tree().physics_frame
		t += 1
		r.top = maxf(r.top, cat.global_position.y)
		if cat.velocity.y > 0.0: r.fast = maxf(r.fast, cat.velocity.length())          # the throw. How fast a cat falls is the matter of the cat
		r.up = maxf(r.up, cat.velocity.y)
		r.flew = r.flew or cat.stunt.by == &"scale"
		if r.flew and cat.mode == Cat.Mode.GROUND: break
	r["at"] = cat.global_position
	r["secs"] = t / 60.0
	if is_instance_valid(p) and not p.is_broken: p.queue_free()
	return r


func _light() -> void: await _weights([[&"mug", 1.4], [&"mug", 2.2], [&"jar", 1.8]], 0.0)
func _heavy() -> void: await _weights([[&"vase", 2.2], [&"jar", 2.5], [&"book", 2.2]], 9.0)


## list: kind and size, from pan to pan. least: so high each of them throws the cat.
func _weights(list: Array, least: float) -> void:
	var cat := World.cat as Cat
	var before := cat.rescues
	var last := 0.0
	for i in list.size():
		var r := await shot(list[i][0], list[i][1], i % 2, 8.0)
		print("  %-5s x%.1f  %5.2f kg  cat to %5.2f m, up with %5.2f, at most %5.2f m/s, %.1f s, lands at %s" % [list[i][0], list[i][1], r.kg, r.top, r.up, r.fast, r.secs, r.at])
		expect(r.fast <= 11.05, "not faster than 11 m/s")
		expect(r.top >= least, "above %.0f m" % least)
		expect(r.top > last or least > 0.0, "heavier is higher")
		last = r.top
	expect(cat.rescues == before, "no rescue")
	expect(tricks.has(&"scale_fly"), "Fair weight")


func _flat() -> void:
	var cat := World.cat as Cat
	cat.teleport(scale_.spot(0) + Vector3.UP * 0.02, 0.0)
	await wait(50)
	drop(&"vase", 2.2, 0, 8.0)
	await wait(110)
	expect(tricks.has(&"scale_flat") and cat.mode == Cat.Mode.FLOP, "under the vase the cat is flat")
	await wait(400)
	expect(absf(scale_.tilt) < 0.15, "after a while it is nearly level: %.3f" % scale_.tilt)


func _film() -> void:
	await sheet("cliffs_scale", [[Vector3(36.5, 2.2, -4.5), Vector3(42.5, 2.6, 0), 60.0], [Vector3(40.2, 2.6, 1.6), Vector3(42.5, 1.7, 3.2), 50.0], [Vector3(39.4, 4.0, 0.3), Vector3(42.3, 4.0, 0), 45.0], [Vector3(39.5, 1.0, 5.2), Vector3(42.5, 1.6, 2.2), 50.0]], 2, 900)
