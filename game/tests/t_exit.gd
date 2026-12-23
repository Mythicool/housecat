extends Bench
## Does the program end cleanly?   TAG=exit bash tools/gd.sh 60 --resolution 320x180 -- --auto=t_exit --mods=core,gen --frames=40      The line [exit 0] is the proof, 139 is a crash.
## --do=free,all,looks,shards empties parts of the loose things before the end, to find who is guilty. --do=stop stops the shard cutter 200 times at random moments: does it ever hang?

func go() -> void:
	await wait(int(World.arg("frames", "40")))
	var what := World.arg("do").split(",", false)
	if what.has("free") and World.props:
		World.props.queue_free()
		await wait(5)
		print("  freed")
	if what.has("all"): Props.all.clear()
	if what.has("looks"): PropLooks._made.clear()
	if what.has("shards"): PropShards._made.clear()
	if what.has("stop"):
		var worst := 0.0
		for i in 200:
			PropShards.stop()
			PropShards._running = false
			PropShards._made.clear()
			PropShards.prepare(Props.all)
			var until := Time.get_ticks_usec() + randi() % 25000
			while Time.get_ticks_usec() < until: await get_tree().process_frame
			var t0 := Time.get_ticks_usec()
			PropShards.stop()
			worst = maxf(worst, (Time.get_ticks_usec() - t0) / 1000.0)
			if i % 20 == 0: print("  round ", i)
		expect(worst < 1500.0, "the cutter was stopped 200 times, at most %.0f ms each" % worst)
	await wait(5)
	expect(true, "%d pictures were drawn" % Engine.get_process_frames())
