extends Bench
## Sounds. Needs a window (the graphics card makes the samples): TAG=sound bash tools/gd.sh 90 --audio-driver Dummy --resolution 320x200 -- --auto=t_sound --mods=core,audio
##   --make=cat.step:wood:3,meow.call_:ask     only renders these takes as wav files into --dir (maker : word : how many), to work on recipes
##   --new                                     forgets the kept sounds first and measures the first start

func go() -> void:
	if World.arg("make") != "":
		_make(World.arg("make"))
		return
	await _bank()


func _make(what: String) -> void:
	var y := Synth.new()
	if not expect(y.open(), "a device for sounds"): return
	y.warm()
	var s := Score.new()
	var t0 := Time.get_ticks_usec()
	var names := []
	for one in what.split(","):
		var p := one.split(":")
		var f := p[0].split(".")
		var maker: Variant = load("res://src/audio/make_%s.gd" % f[0])
		var n := int(p[2]) if p.size() > 2 else 1
		for i in n:
			s.turn = i
			s.rng.seed = hash(one) + i * 77
			maker.call(f[1], s, p[1] if p.size() > 1 else "")
			names.append("%02d_" % names.size() + ("%s_%s%s" % [f[1], p[1] if p.size() > 1 else "", "" if n == 1 else str(i)]).validate_filename().replace(" ", "_").left(int(World.arg("chars", "28"))))
	print("  score %.2f ms, %d numbers" % [(Time.get_ticks_usec() - t0) / 1000.0, s.d.size()])
	t0 = Time.get_ticks_usec()
	var r := y.render(s)
	print("  render %.2f ms" % ((Time.get_ticks_usec() - t0) / 1000.0))
	print("  ", y.log_text)
	for i in r.size():
		Bank.wav(r[i].pcm).save_to_wav(dir.path_join(names[i] + ".wav"))
		print("  %s  n %d  loud %.1f  average %.1f" % [names[i], r[i].n, r[i].loud, r[i].average])
	y.close()


func _bank() -> void:
	var b := Sfx.bank
	var n := 0
	for k: StringName in b.takes: n += b.takes[k].size()
	print("  bank  %.2f s, %s, %d names, %d takes, %.1f MB" % [b.seconds, "from the cache" if b.from_cache else "made new", b.takes.size(), n, b.bytes / 1048576.0])
	print("  ", b.log_text)
	expect(b.takes.size() == b.rows.size(), "every name has its sounds")
