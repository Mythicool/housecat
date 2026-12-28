extends Bench
## Wall time from Godot's clock starting to World.is_booted, before loading this test or taking the picture.
func go() -> void:
	var main := World.main
	var names: Array = main.timings.keys()
	var steps := 0.0
	var frames := 0.0
	var elapsed := {}
	for n: String in names:
		steps += main.timings[n]
		frames += main.frames[n]
		elapsed[n] = main.timings[n] + main.frames[n]
	var other: float = main.boot_seconds - main.engine_seconds - main.scripts_seconds - steps - frames
	print("  boot  %.3f s to ready (%d steps)" % [main.boot_seconds, names.size()])
	print("        %.3f s engine/autoloads before main, %.3f s module scripts and discovery, %.3f s setup and finish" % [main.engine_seconds, main.scripts_seconds, other])
	print("        %.3f s running steps, %.3f s between steps including Ready" % [steps, frames])
	names.sort_custom(func(a: String, b: String) -> bool: return elapsed[a] > elapsed[b])
	for n: String in names.slice(0, 12):
		print("        %6.3f s  (%6.3f step + %6.3f following frame)  %s" % [elapsed[n], main.timings[n], main.frames[n], n])
	expect(main.frames.size() == names.size() and frames > 0.0, "timed the frame after every step")
	expect(other >= -0.000001 and main.boot_seconds <= Time.get_ticks_usec() / 1e6, "boot phases fit within elapsed time")
	if World.arg("mods") == "core":
		expect(not Sfx.bank and not ResourceLoader.has_cached("res://src/audio/run_sounds.gd"), "core starts without the bank or trick sounds")
		expect(not ResourceLoader.has_cached("res://src/ui/ui.gd"), "the loading screen stands alone")
	if World.arg("mods") == "":
		if World.args.has("ui"): expect(World.ui != null, "the UI is ready")
		if World.args.has("mind"): expect(World.human != null and World.human.mind != null, "Robin's mind is ready")
		if ResourceLoader.exists("res://src/goat/tricks/boot.gd"):
			expect(main.has_node("Tricks") and World.sim.keepers.has("tricks"), "tricks registered after the simulation")
		if DisplayServer.get_name() != "headless":
			expect(Sfx.ready_ and Sfx.bank and Sfx.bank.rows.size() == Sfx.bank.takes.size(), "the sound bank is ready")
	await wait(30)
	await snap("boot")
	expect(World.clock != null, "the clock exists")
	if main.scene_file_path == "res://under.tscn" and World.arg("mods") == "":
		# Discovery starts at World.booted and yields while loading each part.
		# Don't tear the renderer down while a worker is loading a part's shaders.
		var hall := World.stage.get_node_or_null(^"Under")
		if expect(hall != null, "the standalone scene installed the hall"):
			await hall.call(&"know_parts")
			expect(hall.call(&"part", &"storm") != null and hall.call(&"part", &"lost") != null, "hall discovery completed before shutdown")
