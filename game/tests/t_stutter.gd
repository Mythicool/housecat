extends CatBench
## Plays about 40 seconds through three rooms with keys (run, jump, break a glass, open a cupboard, lamps go on at 16 o'clock) and lists every picture that took longer than 33 ms with its cause.
##   QUIET=1 TAG=st bash tools/gd.sh 100 --resolution 2560x1440 -- --auto=t_stutter      --limit=33   --twice plays it a second time in the same start: what is gone then happens only once
##   --deep also takes the time of every single script with priority 0
##   --still=kitchen --hour=19 only stands in this room for eight seconds, with Robin: where the time of a usual picture goes
##   --msaa=off, 2, 4 or 8 selects one level at boot. Compare separate starts, even with --twice.
## A cause is the part of the picture that took much longer than usual, with what happened in it: signals of the Bus, rooms that came into view, new shader programs, new nodes.

const PIPES := [Performance.PIPELINE_COMPILATIONS_MESH, Performance.PIPELINE_COMPILATIONS_SURFACE, Performance.PIPELINE_COMPILATIONS_DRAW, Performance.PIPELINE_COMPILATIONS_SPECIALIZATION, Performance.PIPELINE_COMPILATIONS_CANVAS]

var bot: CatBot
var doing := "start"
var news := PackedStringArray()  ## what happened in this picture
var slow: Array[Dictionary] = []
var usual := {}                  ## part -> its usual time (ms), a slow average
var pictures := 0
var on := false
var _parts := {}                 ## part -> time in this picture (us)
var _stamp := 0
var _from := 0
var _pipes := 0
var _nodes := 0
var _seen := {}
var _ticks := 0
var _sum := {}                   ## script -> all its time (us), with --deep
var _msaa: Viewport.MSAA
var _msaa_changed := false


## Runs after all other nodes with the same priority, and adds the time since the last mark to its part.
class Mark extends Node:
	var bench: Node
	var part := ""
	func _process(_dt: float) -> void: bench.mark(part)
	func _physics_process(_dt: float) -> void: bench.mark(part)


## Calls the scripts of one priority itself and takes the time of each.
class Deep extends Node:
	var bench: Node
	var list: Array[Node] = []
	var ticks := false
	func _process(dt: float) -> void: _go(&"_process", dt)
	func _physics_process(dt: float) -> void: _go(&"_physics_process", dt)
	func _go(what: StringName, dt: float) -> void:
		for n in list:
			if not is_instance_valid(n) or not n.can_process(): continue
			var t0 := Time.get_ticks_usec()
			n.call(what, dt)
			bench.single(n, what, Time.get_ticks_usec() - t0)


func go() -> void:
	_msaa = get_viewport().msaa_3d
	var cap := Engine.max_fps
	World.set_state(&"playing")
	game_view()
	bot = CatBot.new(self)
	_marks()
	for s in Bus.get_signal_list():
		var n: String = s.name
		if n in ["noise", "need_changed"]: continue
		var hear := func() -> void: if on: news.append(n)
		Bus.connect(n, hear.unbind(s.args.size()) if s.args.size() else hear)
	Engine.max_fps = 0
	if World.args.has("still"):
		await _stand(World.arg("still"), float(World.arg("hour", "19")))
	else:
		for round in 2 if World.args.has("twice") else 1:
			slow.clear()
			pictures = 0
			usual.clear()
			await _play()
			_report("round %d" % (round + 1))
	Engine.max_fps = cap
	expect(not _msaa_changed, "MSAA stayed fixed throughout the run")


func _play() -> void:
	World.clock.set_time(15.78)
	await World.light.settle(60)
	var cat: Cat = World.cat
	cat.teleport(Vector3(-1.0, 0.03, 0.2), PI * 0.5)
	await secs(1.5)
	World.clock.running = true
	_from = 0
	on = true
	var t0 := Time.get_ticks_msec()
	doing = "runs in the living room"
	await bot.go(Vector3(-3.4, 0, 0.1), 0.3, true, 5.0)
	doing = "jumps"
	await bot.jump(1.5)
	doing = "runs into the kitchen"
	await bot.go(Vector3(-3.0, 0, -0.5), 0.3, false, 5.0)
	await bot.go(Vector3(-3.0, 0, -2.0), 0.3, true, 5.0)
	doing = "breaks a glass"
	_throw_glass()
	await secs(2.5)
	doing = "opens a cupboard"
	await _open("FridgeDoor")
	doing = "runs into the hall"
	await _way([Vector3(-2.2, 0, -1.7), Vector3(-0.6, 0, -1.7), Vector3(1.4, 0, -1.7)])
	doing = "runs through the entry"
	await _way([Vector3(1.4, 0, 1.8), Vector3(1.4, 0, 3.6)])
	doing = "meows and jumps"
	press("meow")
	await bot.jump(1.5)
	doing = "comes back"
	await _way([Vector3(1.4, 0, -1.6), Vector3(-1.0, 0, -1.7)])
	doing = "plays on"
	while Time.get_ticks_msec() - t0 < 42000: await bot.jump(1.0)
	bot.let_go_all()
	on = false
	World.clock.running = false
	print("  played %.0f s, the clock says %.2f" % [(Time.get_ticks_msec() - t0) / 1000.0, World.clock.hour])


func _stand(room: String, hour: float) -> void:
	var rooms := load("res://tests/t_rooms.gd")
	World.clock.set_time(hour)
	await World.light.settle()
	var v: Array = rooms.VIEWS[room][1]
	look(v[0], v[1], v[2])
	rooms.bring(v[0], v[1])
	await secs(2.0)
	_from = 0
	_ticks = Engine.get_physics_frames()
	on = true
	await secs(8.0)
	on = false
	print("  %.0f pictures per second, %.2f ticks in every picture" % [pictures / 8.0, (Engine.get_physics_frames() - _ticks) / float(maxi(pictures, 1))])
	_report("%s at %.0f" % [room, hour])


func _way(points: Array) -> void:
	for p: Vector3 in points: await bot.go(p, 0.35, true, 6.0)


func _throw_glass() -> void:
	for p in Props.all:
		if is_instance_valid(p) and p.look.shapes and String(p.kind).contains("glass") and not p.is_broken and p.room == &"kitchen":
			p.global_position = World.cat.global_position + Vector3(-0.8, 1.1, -0.6)
			p.freeze = false
			p.sleeping = false
			p.linear_velocity = Vector3(0, -4.0, 0)
			return
	news.append("no glass was found")


func _open(what: String) -> void:
	for n in Uses._leaves(World.stage):
		for c in n.get_children():
			if not c is Uses.Open or String((c as Uses.Open).leaf.name) != what: continue
			var d := c as Uses.Open
			var h := World.ray(d.global_position + d._way * 0.5 + Vector3.UP * 0.05, d.global_position + d._way * 0.5 + Vector3.DOWN * 0.45)
			if h.is_empty(): return
			await bot.go(h.position, 0.08, false, 6.0)
			await bot.look_at(d.global_position)
			press("use", 0.06)
			await secs(3.0)
			World.cat.acts.stop()
			return


# =====================================================================  the clockwork
func _marks() -> void:
	var order := {}
	var ticks_order := {}
	for n in get_tree().root.find_children("*", "", true, false):
		if n.is_processing(): order[n.process_priority] = true
		if n.is_physics_processing(): ticks_order[n.process_physics_priority] = true
	for list: Dictionary in [order, ticks_order]:
		for p: int in [-1000] + list.keys() + [1000]:
			var m := Mark.new()
			m.bench = self
			m.process_mode = Node.PROCESS_MODE_ALWAYS
			m.part = "%s %d" % ["process" if list == order else "tick", p]
			if p == -1000: m.part = "between"            # physics, events, signals, waiting for the graphics card
			m.process_priority = p
			m.process_physics_priority = p
			World.stage.add_child(m)
			m.set_process(list == order)
			m.set_physics_process(list == ticks_order)
	if World.args.has("deep"): for ticks: bool in [false, true]: _deep(ticks)
	RenderingServer.frame_pre_draw.connect(mark.bind("timers and deferred calls"))
	RenderingServer.frame_post_draw.connect(func() -> void:
		mark("drawing")
		_picture())


func _deep(ticks: bool) -> void:
	var d := Deep.new()
	d.bench = self
	for n in World.stage.find_children("*", "", true, false) + get_tree().root.get_children():
		if n is Mark or n is Bench or n.get_script() == null: continue
		if ticks and n.is_physics_processing() and n.process_physics_priority == 0 and n.has_method("_physics_process"):
			n.set_physics_process(false)
			d.list.append(n)
		elif not ticks and n.is_processing() and n.process_priority == 0 and n.has_method("_process"):
			n.set_process(false)
			d.list.append(n)
	World.stage.add_child(d)
	d.set_process(not ticks)
	d.set_physics_process(ticks)


func single(n: Node, what: StringName, us: int) -> void:
	var who := "%s.%s" % [n.name, what]
	_sum[who] = _sum.get(who, 0) + us
	if us > 3000 and on: news.append("%s took %.0f ms" % [who, us / 1000.0])


func mark(part: String) -> void:
	var now := Time.get_ticks_usec()
	_parts[part] = _parts.get(part, 0) + now - _stamp
	_stamp = now


func _observe_msaa(mode: Viewport.MSAA) -> void:
	if not _msaa_changed and mode != _msaa:
		_msaa_changed = true
		print("  MSAA changed during ", doing, ". Discard this run.")


## A picture is done.
func _picture() -> void:
	var now := Time.get_ticks_usec()
	_observe_msaa(get_viewport().msaa_3d)
	var pipes := 0
	for p: int in PIPES: pipes += int(Performance.get_monitor(p))
	var nodes := int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT))
	var seen: Dictionary = World.house.view.seen
	for r: StringName in seen: if not _seen.has(r): news.append("sees " + r)
	_seen = seen.duplicate()
	if on and _from > 0:
		pictures += 1
		var ms := (now - _from) / 1000.0
		if ms > float(World.arg("limit", "33")): _note(ms, pipes - _pipes, nodes - _nodes)
		for p: String in _parts: usual[p] = lerpf(usual.get(p, _parts[p] / 1000.0), minf(_parts[p] / 1000.0, usual.get(p, 1e9) * 2.0 + 0.1), 0.05)
	_from = now
	_pipes = pipes
	_nodes = nodes
	_parts.clear()
	news.clear()


func _note(ms: float, pipes: int, nodes: int) -> void:
	var why := []
	for p: String in _parts:
		var more: float = _parts[p] / 1000.0 - usual.get(p, 0.0)
		if more > 3.0: why.append([more, "%s %.0f" % [p, _parts[p] / 1000.0]])
	why.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
	slow.append({"ms": ms, "text": "%5.0f ms  picture %4d at %.2f, %s: %s%s%s%s" % [ms, pictures, World.clock.hour, doing, ", ".join(why.map(func(w: Array) -> String: return w[1])),
		"   new shader programs: %d" % pipes if pipes else "", "   nodes %+d" % nodes if nodes else "", "   " + " ".join(news) if news else ""]})


func _report(title: String) -> void:
	var sum := 0.0
	var worst := 0.0
	for s in slow:
		if World.args.has("still"): break
		sum += s.ms
		worst = maxf(worst, s.ms)
		print("  ", s.text)
	print("  usual: ", ", ".join(usual.keys().filter(func(p: String) -> bool: return usual[p] > 0.3).map(func(p: String) -> String: return "%s %.1f" % [p, usual[p]])))
	var names := _sum.keys()
	names.sort_custom(func(a: String, b: String) -> bool: return _sum[a] > _sum[b])
	if names: print("  scripts, ms in every picture: ", ", ".join(names.slice(0, 14).map(func(w: String) -> String: return "%s %.2f" % [w, _sum[w] / 1000.0 / maxi(pictures, 1)])))
	_sum.clear()
	expect(worst < 100.0, "%s: %d of %d pictures took too long, %.0f ms together, the longest %.0f ms" % [title, slow.size(), pictures, sum, worst])
