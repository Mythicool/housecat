extends Bench
## --make=cat.step:wood,meow.call_:ask   writes takes as wav files into --dir
func go() -> void:
	var y := Synth.new()
	if not expect(y.open(), "a device for sounds"): return
	y.warm()
	var s := Score.new()
	s.rng.seed = 5
	var t0 := Time.get_ticks_usec()
	var names := []
	for one in World.arg("make").split(","):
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
		var w := AudioStreamWAV.new()
		w.format = AudioStreamWAV.FORMAT_16_BITS
		w.mix_rate = 44100
		w.data = r[i].pcm
		w.save_to_wav(dir.path_join(names[i] + ".wav"))
		print("  %s  n %d  loud %.1f  average %.1f" % [names[i], r[i].n, r[i].loud, r[i].average])
	y.close()
