extends Bench
## Eight fixed views at the height of a cat, one sheet per hour.   --hours=8.5,13,16.3,21,3   --views=1,7 (only some)   --name=before (file name in front of the hour)
## From the live bench: await load("res://tests/t_shots.gd").hour_sheet(t, 13.0, "try")

const VIEWS := [
	["kitchen", Vector3(-2.05, 0.38, -1.45), Vector3(-5.4, 0.62, -4.4), 62.0],
	["living, to the sun", Vector3(-1.6, 0.42, -0.35), Vector3(-4.1, 0.62, 5.0), 62.0],
	["living, from the sun", Vector3(-5.3, 0.40, 4.25), Vector3(-1.7, 0.62, -0.9), 62.0],
	["hall", Vector3(1.55, 0.36, 3.9), Vector3(1.15, 0.62, -2.2), 62.0],
	["bedroom", Vector3(2.95, 0.40, 0.0), Vector3(5.6, 0.62, 4.6), 62.0],
	["bath", Vector3(2.45, 0.36, -2.85), Vector3(0.9, 0.62, -4.9), 66.0],
	["floor", Vector3(-3.3, 0.15, 1.7), Vector3(-3.75, 0.0, 2.45), 50.0],
	["window", Vector3(-2.5, 0.72, 3.75), Vector3(-1.45, 1.05, 5.0), 55.0],
]


func go() -> void:
	var pick := []
	for v in World.arg("views").split(",", false): pick.append(int(v) - 1)
	for h in World.arg("hours", "8.5,13,16.3,21,3").split(","): await hour_sheet(self, float(h), World.arg("name", "shots"), pick)
	expect(true, "sheets are in " + dir)


## Sets the clock, gives light and exposure time to settle, and saves one sheet named <name>_<hour>.
static func hour_sheet(t: Bench, hour: float, name := "shots", pick := [], width := 720) -> void:
	World.clock.set_time(hour)
	if World.light and World.light.has_method("settle"): await World.light.settle()
	var list: Array[Image] = []
	for i in VIEWS.size():
		if not pick.is_empty() and not pick.has(i): continue
		var v: Array = VIEWS[i]
		t.look(v[1], v[2], v[3])
		await t.wait(45)
		list.append(await t.picture(width))
	t.paste("%s_%s" % [name, str(hour).replace(".", "_")], list, 2)
