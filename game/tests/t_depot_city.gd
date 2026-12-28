extends "res://tests/depot_bench.gd"

const Wear := preload("res://src/depot/wear.gd")


func go() -> void:
	await there([&"city",&"fits"])
	var city: Node = depot.part(&"city")
	var fits: Node = depot.part(&"fits")
	if not expect(city != null and fits != null,"skyline and returns built"): return
	var cat := World.cat as Cat
	if wants(&"climb"):
		for i in 5:
			var p := Depot.at(-10.6,(i+1)*1.30,3.4-i*1.35)
			await put_cat(p)
			expect(absf(cat.global_position.y-p.y)<.08,"landing at %.1f m" % p.y)
		await put_cat(Depot.at(-5.4,6.5,-2))
		expect(absf(cat.global_position.y-6.5)<.08,"bridge carries the cat")
	if wants(&"look"):
		await put_cat(Depot.at(-11.8,0,11.2))
		look(Depot.at(-8.8,.33,12.9),Depot.at(-12.1,1.9,5.8),72.0)
		await wait(12)
		await snap("city")
	if wants(&"domino") or wants(&"rebuild") or wants(&"fall"):
		await put_cat(Depot.at(-15.2,0,9.42))
		await press("paw",.07)
		await secs(2.5)
		expect(city.fallen()>=24 and _down(city,0,8)==8,"one real paw brings down all eight towers")
		expect(city._loose.size()<=24,"no more than 24 loose city cartons")
		await put_cat(Depot.HERE)
		city.rebuild()
		await secs(2.4)
		expect(city.fallen()==0 and _down(city,0,8)==0,"the fallen row rebuilds (%d cartons still down)" % city.fallen())
		if city.fallen() != 0:
			for i in city.stacks.size():
				var s: Dictionary = city.stacks[i]
				if not s.gone: continue
				print("  stack ",i," recall ",s.recall," return ",s["return"])
				for p: Variant in s.pieces:
					if is_instance_valid(p): print("    distance ",p.global_position.distance_to(cat.global_position)," claim ",p.claimed_by)
	if wants(&"fall"):
		city.knock(8)
		await secs(2)
		expect(city.fallen()>=18 and _down(city,8,14)==6 and _down(city,0,8)==0,"the sorting wall can be toppled separately (%d cartons down)" % city.fallen())
	if wants(&"wear") or wants(&"ring") or wants(&"look"):
		for i in 8:
			if not wants(&"wear") and not (wants(&"look") and i==1 or wants(&"ring") and i==7): continue
			await put_cat(fits.boxes[i].global_position)
			await secs(1.32)
			expect(Wear.now != null and fits.current == i,"trying on "+String(fits.TYPES[i]))
			if i==1 and wants(&"look"):
				var p := cat.global_position
				look(p+Vector3(1.52,.38,.84),p+Vector3.UP*.13,59)
				await wait(10)
				await snap("skis")
			if i==7:
				await secs(2.7)
				expect(depot.pulse.is_stopped(),"the ring box commands attention")
			await press("jump",.09)
			await wait(10)
			expect(Wear.now==null,"jump frees the cat")
	await home()
	expect(Wear.now==null and not cat.driver.is_valid(),"no costume or driver at home")


func _down(city: Node, first: int, end: int) -> int:
	var count := 0
	for i in range(first,end):
		if city.stacks[i].gone: count += 1
	return count
