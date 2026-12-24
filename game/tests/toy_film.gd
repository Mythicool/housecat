extends RefCounted
## A strip of pictures while something happens. var F = load("res://tests/toy_film.gd"); await F.film(t, "name", 2.0, 12)
## Without a camera of its own it films from the camera of the game. plan: {seconds: Callable}, done when the time has come.

static func film(t: Bench, file: String, seconds: float, count := 12, columns := 4, width := 400, plan := {}) -> void:
	var list: Array[Image] = []
	var tick := 0
	var last := int(seconds * 60.0)
	var todo := plan.duplicate()
	while tick <= last:
		for s: float in todo.keys():
			if tick >= int(s * 60.0):
				(todo[s] as Callable).call()
				todo.erase(s)
		if tick >= int(list.size() * last / float(count - 1)) and list.size() < count: list.append(await t.picture(width))
		else: await t.get_tree().physics_frame
		tick = tick + 1
	t.paste(file, list, columns)
