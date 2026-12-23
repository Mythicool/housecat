extends Bench
## Does the program end cleanly?   TAG=exit bash tools/gd.sh 60 --resolution 320x180 -- --auto=t_exit --mods=core,gen --frames=40      The line [exit 0] is the proof, 139 is a crash.
## --do=free,looks,shards,hint empties parts of the loose things before the end, to find who is guilty.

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
	await wait(5)
	expect(true, "%d pictures were drawn" % Engine.get_process_frames())
