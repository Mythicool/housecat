extends "res://tests/depot_bench.gd"
## A real paw tap, a real hold, a flying ticket, its transfer, and a cat who is a loaf.
const Carton := preload("res://src/depot/carton.gd")
var l: Node
var s: Node
var cat: Cat
var p: Node3D
var stand: StaticBody3D


func go() -> void:
	await there([&"labels",&"scanner"])
	l = depot.part(&"labels")
	s = depot.part(&"scanner")
	cat = World.cat
	if not expect(l != null,"printers built"): return
	p = l.printers[1]
	if wants(&"print"): await _printing()
	if wants(&"hold"): await _holding()
	if wants(&"stick"): await _stick()
	if wants(&"pass"): await _passing()
	if wants(&"scan") or wants(&"sign") or wants(&"look"):
		if not expect(s != null,"scanner built"): return
		if not depot.part(&"belts"):
			stand = Kit.solid(depot,Vector3(1.0,.1,2.4),Depot.at(0,1.95,13),&"metal")
		if wants(&"look"): await _look()
		if wants(&"scan") or wants(&"sign"): await _scan()
	await home()
	expect(l.held() == &"" and l._flying.is_empty() and l._worn.is_empty(),"no ticket comes through the door")


func _printing() -> void:
	expect(l.printers.size() == 6 and not l.printers.back().visible,"five colours before the hall knows CAT")
	await put_cat(p.global_position + Vector3(.36,0,0),PI*.5)
	await press("paw",.09)
	await wait(53)
	expect(p.printed == 1,"one tap, one ticket")
	for i in 9:
		p.fire()
		await wait(69 if i == 8 else 29)
	expect(p.printed == 15,"ten presses end with a jam and a six-way fan")
	await put_cat(p.global_position+Vector3.UP*.30)
	cat.acts.rest = &"sit"
	await wait(90)
	expect(p.printed == 25,"sit to print ten")
	await put_cat(Depot.HERE)
	depot.tags.off(cat)


func _holding() -> void:
	await put_cat(p.global_position + Vector3(.36,0,0),PI*.5)
	await press("paw",.76)
	await wait(4)
	expect(l.held() == &"heavy","holding the paw key takes a label")
	await put_cat(Depot.at(0,0,5))
	var box := Carton.loose(Kit.put(-39,0,4.67),&"small")
	await wait(6)
	await press("paw",.07)
	await wait(26)
	expect(l.held() == &"" and depot.tags.has(box,&"heavy"),"the real paw sticks HEAVY on a parcel")
	depot.tags.off(box)
	box.queue_free()


func _stick() -> void:
	await put_cat(Depot.HERE)
	var a := Carton.loose(Transform3D(Basis.IDENTITY,p.global_position+Vector3(.77,0,0)),&"middle")
	var b := Carton.loose(Transform3D(Basis.IDENTITY,p.global_position+Vector3(1.49,0,0)),&"middle")
	await wait(4)
	p.fire()
	await wait(47)
	expect(depot.tags.has(a,&"heavy") and not depot.tags.has(b,&"heavy"),"paper hits only the first parcel")
	depot.tags.off(a)
	a.queue_free()
	b.queue_free()
	depot.tags.slippery(cat,true)
	expect(not l.stick(cat,&"express"),"nothing sticks to peanuts")
	depot.tags.slippery(cat,false)
	expect(l.stick(cat,&"express") and l.stick(cat,&"fragile"),"two colours share the coat")
	expect(l._worn.size()==2,"the two labels are visible")
	depot.tags.off(cat)
	await wait(92)
	expect(l._flying.is_empty() and l._worn.is_empty(),"old paper falls and clears")


func _passing() -> void:
	await put_cat(Depot.HERE)
	var a := Carton.loose(Kit.put(-39,0,4),&"small")
	var b := Carton.loose(Kit.put(-39,0,3.35),&"small")
	await wait(4)
	l.stick(a,&"express")
	a.sleeping = false
	a.linear_velocity = Vector3.FORWARD*5.0
	await wait(18)
	expect(depot.tags.has(b,&"express") and not depot.tags.has(a,&"express"),"label passes on a real impact")
	depot.tags.off(b)
	a.queue_free()
	b.queue_free()


func _scan() -> void:
	if not wants(&"look"): expect(s.days() == 2190,"years of safety")
	await put_cat(Depot.at(0,2,13))
	expect(s.guess() == &"parcel" and depot.disguise == &"parcel","a parcel without a box")
	for pair: Array in [[&"sit",&"vase"],[&"loaf",&"bread"],[&"sleep",&"cushion"]]:
		cat.acts.rest = pair[0]
		await wait(7)
		expect(s.guess() == pair[1] and depot.disguise == pair[1],"new pose, new guess: "+String(pair[1]))
	cat.acts.rest = &""
	cat.flop()
	await wait(6)
	expect(s.guess() == &"scarf","a warm scarf")
	await wait(47)
	expect(s.days() == 0,"days without cat fell to zero")
	await put_cat(Depot.HERE)
	expect(depot.disguise == &"scarf","the claim follows the cat")
	var b := Carton.loose(Kit.put(-39,2,13),&"small")
	await wait(12)
	expect(s.guess() == &"box" and depot.disguise == &"scarf","box without parcel leaves the cat alone")
	b.queue_free()
	s.understood()
	expect(s.guess() == &"cat" and l.printers.back().visible,"ITEM CAT unlocks the last printer")
	await home()
	await there()
	expect(s.days() == 0 and l.printers.back().visible,"the hall remembers")


func _look() -> void:
	expect(s.days() == 2190,"years of safety")
	await put_cat(Depot.at(0,2,13))
	cat.acts.rest = &"loaf"
	await wait(70)
	look(Depot.at(.09,2.34,15.98),Depot.at(-.49,2.8,13),64)
	await wait(10)
	await snap("scan")
	look(Depot.at(-.55,2.42,14.43),Depot.at(-1.68,2.66,13),58)
	await wait(10)
	await snap("bread")
	await put_cat(p.global_position + Vector3(.37,0,.27),PI*.5)
	l.stick(cat,&"express")
	l.stick(cat,&"fragile")
	look(p.global_position+Vector3(.75,.3,1.0),p.global_position+Vector3(.11,.16,.09),42)
	await wait(16)
	await snap("printer")
