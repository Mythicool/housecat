extends Bench
## The furnished kitchen: pictures at four hours, everything that a cat can reach, doors, speed.
## TAG=kitchen bash tools/gd.sh 280 --resolution 1280x720 -- --auto=t_kitchen --mods=core,gen,house,cat --rooms=kitchen --standin      --only=look,reach,doors,speed   --hours=8.5,13,19,3

const VIEWS := {
	"hall": [Vector3(-2.05, 0.38, -1.45), Vector3(-5.4, 0.62, -4.4), 62.0],
	"living": [Vector3(-3.1, 0.38, 0.6), Vector3(-4.2, 0.7, -5.0), 62.0],
	"floor": [Vector3(-5.15, 0.30, -1.72), Vector3(-3.0, 0.66, -4.6), 62.0],
	"counter": [Vector3(-3.36, 1.10, -4.50), Vector3(-5.9, 0.95, -4.62), 58.0],
	"table": [Vector3(-3.7, 0.42, -3.6), Vector3(-6.2, 0.72, -2.0), 60.0],
	"high": [Vector3(-2.0, 2.05, -2.8), Vector3(-5.0, 0.55, -3.0), 68.0],
}


func go() -> void:
	var only := World.arg("only", "look,doors,speed").split(",")
	if only.has("look"):
		KitchenStandIns.place(World.house)
		for h in World.arg("hours", "8.5,13,19,3").split(","): await hour_sheet(self, float(h))
	expect(true, "sheets are in " + dir)


static func hour_sheet(t: Bench, hour: float, name := "kitchen", pick := [], width := 720, columns := 2) -> void:
	World.clock.set_time(hour)
	await World.light.settle(60)
	var list: Array[Image] = []
	for v: String in VIEWS:
		if not pick.is_empty() and not pick.has(v): continue
		t.look(VIEWS[v][0], VIEWS[v][1], VIEWS[v][2])
		await t.wait(40)
		list.append(await t.picture(width))
	t.paste("%s_%s" % [name, str(hour).replace(".", "_")], list, columns)
