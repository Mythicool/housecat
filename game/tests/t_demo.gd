extends CatBench
## A minute of real play through keys and the game's own camera: run, jump, push a mug over the edge of a table. The pictures of it land in one sheet (demo.jpg).
## It also runs inside the finished Windows build: Housecat.exe -- --auto=t_demo --dir=<folder>
var film: Array[Image] = []
var broken := 0
var fallen := 0


func go() -> void:
	Bus.prop_broke.connect(func(_p: Node, _at: Vector3, by_cat: bool) -> void: broken += int(by_cat))
	Bus.prop_fell.connect(func(_p: Node, _v: float, by_cat: bool) -> void: fallen += int(by_cat))
	World.clock.set_time(float(World.arg("hour", "9.2")))
	game_view()
	var cat: Cat = World.cat
	var bot := CatBot.new(self)
	await secs(1.0)
	await shoot()
	# --- run and jump
	var start := cat.global_position
	hold("forward")
	hold("run")
	var top := 0.0
	for i in 5:
		await secs(0.18)
		top = maxf(top, cat.speed)
		if i % 2 == 0: await shoot()
	release("run")
	release("forward")
	await secs(0.5)
	expect(top > 2.5, "the cat runs (%.1f m/s)" % top)
	expect(start.distance_to(cat.global_position) > 0.8, "the cat came %.1f m far" % start.distance_to(cat.global_position))
	# --- a mug near the edge of a table
	var mug := _mug()
	if not expect(mug != null, "there is a mug to push"): return
	var table := World.ray(mug.global_position + Vector3.UP * 0.05, mug.global_position + Vector3.DOWN * 0.3)
	var out := mug.global_position - ((table.collider as Node3D).global_position if table else mug.global_position + Vector3.FORWARD)
	out = Vector3(out.x, 0, 0).normalized() if absf(out.x) > absf(out.z) else Vector3(0, 0, out.z).normalized()
	cat.teleport(mug.global_position - out * 0.30 + Vector3.UP * 0.01, atan2(-out.x, -out.z))
	World.cam.yaw = atan2(-out.x, -out.z) + 0.25          # a little from the side, or the cat hides the mug. More, and the paw takes the glasses that the camera looks at
	World.cam.pitch = 0.0
	await secs(0.8)
	await shoot()
	# one stroke of the paw is 12 cm and takes 2.5 s. Then the cat steps after the mug, like a player would
	var t0 := Time.get_ticks_msec()
	while broken + fallen == 0 and Time.get_ticks_msec() - t0 < 26000:
		hold("paw")
		for i in 6:
			await secs(0.4)
			if i == 3: await shoot()
			if broken + fallen > 0: break
		release("paw")
		await secs(0.1)
		if broken + fallen == 0 and is_instance_valid(mug): await _after(bot, mug, out)
	await secs(0.35)
	await shoot()
	await secs(1.2)
	expect(broken + fallen > 0, "the mug went over the edge (%d fell, %d broke)" % [fallen, broken])
	paste("demo", film, 4)
	if World.arg("speed") != "": await perf("play", 4.0)


## A step after the mug, with the face to it. (To walk to an exact point is wrong: the cat goes a little too far, turns round for the last centimetres, and strokes the air behind itself.)
func _after(bot: CatBot, mug: Prop, out: Vector3) -> void:
	var cat: Cat = World.cat
	if cat.ahead().dot(out) < 0.8: await bot.go(mug.global_position - out * 0.42, 0.08, false, 1.5)
	await bot.look(atan2(-out.x, -out.z), 0.0)
	hold("forward", 0.45)
	await bot.until(func() -> bool: return not is_instance_valid(mug) or (mug.global_position - cat.global_position).dot(out) < 0.30, 1.0)
	release("forward")
	await secs(0.25)


func shoot() -> void:
	film.append(await picture(480))


func _mug() -> Prop:
	var best: Prop = null
	for p in Props.all:
		if p.kind != &"mug" or p.global_position.y < 0.3: continue
		if best == null or p.global_position.distance_to(World.cat.global_position) < best.global_position.distance_to(World.cat.global_position): best = p
	return best
