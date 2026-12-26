extends "res://tests/under_bench.gd"
## The records of the Under.
## --only=stand (a sitting cat stays on its spot), spin (running makes them fast, they run on, all three together), fling (the cat is thrown off), dice (they leave the rim too), arms, coins, blow, home, cost (QUIET=1, on the computer with the good card), look film (pictures)

var v: Node
var cat: Cat
var tricks: Array = []


func go() -> void:
	await there([&"vinyl"])
	v = under.part(&"vinyl")
	cat = World.cat
	if not expect(v != null, "the records are there"): return
	Bus.trick.connect(func(id: StringName, words: String, points: int, _at: Vector3) -> void: tricks.append([id, words, points]))
	for id: StringName in [&"stand", &"spin", &"fling", &"dice"]: if wants(id): await call("_" + id)
	if World.arg("only").contains("look"): await _look()          # they need a window
	expect(cat.rescues == 0, "the cat was never lost")


# --- helpers ---

func ticks(n: int) -> void: for i in n: await get_tree().physics_frame


## Puts the cat on a record, r metres from the middle, on the side where the angle is a (degrees, 0 = east).
func put_on(i: int, r: float, a := 0.0) -> void:
	cat.driver = Callable()
	cat.teleport(v.records[i].global_position + Vector3(cos(deg_to_rad(a)) * r, 0.03, -sin(deg_to_rad(a)) * r))
	await ticks(12)


## The cat runs against the turn and steers a little, so that it stays r metres from the middle, as a player does.
func run_wheel(i: int, r: float, zoom: bool) -> void:
	cat.zooming = zoom
	cat.zoom_left = 99.0
	cat.driver = func(c: Cat) -> void:
		var p: Node3D = v.records[i]
		var out := c.global_position - p.global_position
		out.y = 0.0
		var against := Vector3(out.z, 0.0, -out.x).normalized() * -signf(v.records[i].speed)
		c.wish = (against - out.normalized() * clampf((out.length() - r) * 1.2, -0.7, 0.7)).normalized()
		c.running = true


func stop_running() -> void:
	cat.driver = Callable()
	cat.zooming = false


func has(id: StringName) -> Array: return tricks.filter(func(t: Array) -> bool: return t[0] == id)


# --- parts ---

func _stand() -> void:
	for row: Array in [[0, 3.6, 5.0], [0, 1.8, 40.0], [1, 2.6, 25.0], [2, 1.5, 30.0]]:
		v.speed = row[2] * TAU / 60.0 / absf(v.records[row[0]].gear)
		await put_on(row[0], row[1], 200.0)
		await ticks(30)
		var p: Node3D = v.records[row[0]]
		var first := p.to_local(cat.global_position)
		var worst := 0.0
		var shake := 0.0
		var last := first
		var turned := 0.0
		var a: float = v.records[row[0]].angle
		for i in 1200 if row[0] == 0 and row[1] > 3.0 else 420:
			v.speed = row[2] * TAU / 60.0 / absf(v.records[row[0]].gear)
			await get_tree().physics_frame
			var now := p.to_local(cat.global_position)
			worst = maxf(worst, now.distance_to(first))
			shake = maxf(shake, now.distance_to(last))
			last = now
			turned += absf(angle_difference(a, v.records[row[0]].angle))
			a = v.records[row[0]].angle
		expect(worst < 0.02, "record %d, %.1f m from the middle, %.0f turns a minute: the spot of the cat moved %.1f mm in %.1f turns, at most %.2f mm in a tick" % [row[0] + 1, row[1], row[2], worst * 1000.0, turned / TAU, shake * 1000.0])


func _spin() -> void:
	await put_on(0, 3.0, 180.0)
	print("  at first %.1f turns a minute" % v.turns(0))
	run_wheel(0, 3.0, false)
	await ticks(240)
	print("  4 s of running, 3 m from the middle: %.1f, the cat is %.2f m from it" % [v.turns(0), v.records[0].from_middle(cat.global_position)])
	expect(v.turns(0) > 12.0, "running makes the record fast")
	var from := cat.global_position
	run_wheel(0, 1.45, true)
	var t := 0
	while v.turns(0) < 45.0 and t < 600:
		await get_tree().physics_frame
		t += 1
	print("  %.1f s with zoomies near the label: %.1f, the cat has moved %.1f m in the hall, %.2f m from the middle" % [t / 60.0, v.turns(0), cat.global_position.distance_to(from), v.records[0].from_middle(cat.global_position)])
	expect(v.turns(0) >= 45.0, "45 turns a minute")
	expect(v.turns(1) > v.turns(0) * 1.2 and v.turns(2) > v.turns(1) * 1.2 and v.records[1].speed * v.records[0].speed < 0.0, "the others turn faster: %.0f and %.0f" % [v.turns(1), v.turns(2)])
	run_wheel(0, 0.75, true)
	await ticks(300)
	print("  as near to the middle as it can: %.1f" % v.turns(0))
	stop_running()
	await ticks(300)
	print("  5 s later: %.1f, cat %.2f m from the middle, mode %d" % [v.turns(0), v.records[0].from_middle(cat.global_position), cat.mode])
	expect(v.turns(0) > 20.0, "it keeps turning")
	expect(has(&"vinyl_spin").size() >= 2, "33 and 45 are paid: %s" % [tricks])


func _fling() -> void:
	for turns: float in [45.0, 70.0]:
		tricks.clear()
		await put_on(0, 3.9, 100.0)
		v.dancer.flown = 0.0
		var most := 0.0
		var t := 0
		while v.dancer.flown == 0.0 and t < 480:
			v.speed = move_toward(v.speed, turns * TAU / 60.0, 0.08)
			await get_tree().physics_frame
			if cat.mode == Cat.Mode.FALL: most = maxf(most, Vector3(cat.velocity.x, 0, cat.velocity.z).length())
			t += 1
		print("  %.0f turns: %.1f s until it lies elsewhere, %.1f m far, %.1f m/s, %s" % [turns, t / 60.0, v.dancer.flown, most, tricks])
		expect(v.dancer.flown > 2.0 and most > 4.0 and most < 11.2, "the cat is thrown off")


func _dice() -> void:
	var dice: Array[Prop] = []
	for i in 6: dice.append(Props.make(&"dice", Kit.put(28.5 + cos(i) * (2.4 + i * 0.3), 1.13, 14.5 + sin(i) * (2.4 + i * 0.3)), {}))
	await ticks(90)
	var still := 0
	for d in dice: if v.records[0].is_over(d.global_position): still += 1
	expect(still == 6, "slow, all six dice stay (%d)" % still)
	var best := {}
	for i in 420:
		v.speed = move_toward(v.speed, 60.0 * TAU / 60.0, 0.05)
		await get_tree().physics_frame
		for d in dice: if v.records[0].from_middle(d.global_position) > 4.5: best[d] = maxf(best.get(d, 0.0), d.linear_velocity.length())
	print("  they leave the rim with %s m/s" % [best.values().map(func(x: float) -> float: return snappedf(x, 0.1))])
	expect(best.size() == 6 and (best.values().min() as float) > 4.0 and (best.values().max() as float) < 10.0, "all dice leave the rim with more than 4 m/s")


# --- pictures ---

const VIEWS := {
	"a": [Vector3(24.6, 3.3, 9.6), Vector3(35.0, 1.6, 16.5), 62.0],               # all of it, from the way
	"b": [Vector3(27.0, 1.42, 17.6), Vector3(31.5, 1.2, 12.6), 60.0],             # as the cat stands on the large one
	"c": [Vector3(28.9, 2.5, 16.9), Vector3(28.5, 1.1, 14.6), 50.0],              # the label
	"d": [Vector3(33.4, 1.35, 13.4), Vector3(36.6, 1.7, 18.6), 58.0],             # below the second one, the cords
	"e": [Vector3(43.8, 5.6, 21.5), Vector3(33.0, 1.6, 14.5), 62.0],              # from the other end
	"f": [Vector3(23.0, 8.5, 6.5), Vector3(34.5, 1.0, 16.5), 55.0]}               # from high up


func _look() -> void:
	v.speed = 20.0 * TAU / 60.0
	await put_on(0, 2.6, 150.0)
	var of := World.arg("views", "abcdef")
	for k: String in of:
		look(VIEWS[k][0], VIEWS[k][1], VIEWS[k][2])
		await wait(40)
		await snap("under/vinyl_" + k)
	game_view()
	await wait(40)
	await snap("under/vinyl_game")
