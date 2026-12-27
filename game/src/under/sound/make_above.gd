extends RefCounted
## The house above, through 40 cm of boards, wool and dust. Everything sharp has stayed up there: what comes down is a hum with a rhythm.

const FLOOR := [[73, 14, 0.8], [118, 18, 1.0], [187, 25, 0.8], [296, 36, 0.5], [451, 55, 0.25]]          ## what the boards answer


## A radio in another room: a slow song that nobody can name, and a man who explains something in between.
static func radio(s: Score, _of: String) -> void:
	s.take(9.5, {"room": 0.4, "fade_in": 1.6, "fade_out": 2.4, "rumble": 60.0})
	if s.turn == 3:                              # the man. A sentence has a tune, also without words
		var t := 0.3
		while t < 8.4:
			var long := s.r(0.9, 1.9)
			var pitch := []
			var gain := []
			var f1 := []
			var u := 0.0
			while u < long:
				var hz := lerpf(136.0, 92.0, u / long) * s.r(0.9, 1.14)
				pitch.append_array([u, hz, u + 0.09, hz * s.r(0.95, 1.06)])
				gain.append_array([u, 0.12, u + 0.05, s.r(0.6, 1.0)])
				f1.append_array([u, s.r(300.0, 620.0)])
				u += s.r(0.14, 0.23)
			gain.append_array([long, 0.0])
			s.voice(t, long, 0.0, {"dark": 700.0, "bright": 900.0}, {"pitch": pitch, "gain": gain, "f1": f1, "f2": 900.0, "f3": 1700.0})
			t += long + s.r(0.25, 0.7)
		return
	var root: float = [87.3, 98.0, 77.8][s.turn]
	var beat := s.r(0.62, 0.74)
	var chords := [[0, 4, 7, 11], [-3, 0, 4, 7], [2, 5, 9, 12], [-5, -1, 2, 5]]
	var tune := [12, 16, 19, 16, 14, 12, 9, 12, 14, 17, 16, 14, 11, 14, 12, 12]
	for i in 15:
		var c: Array = chords[(i / 4) % 4]
		if i % 2 == 0: s.hit(i * beat, _soft(s, root * pow(2.0, c[0 if i % 4 == 0 else 2] / 12.0), 2.2), 1.0, 1.0, 0.0, 0.012)
		if i % 4 == 1 or i % 4 == 3:
			for n: int in c: s.hit(i * beat + s.r(0.0, 0.02), _soft(s, root * 2.0 * pow(2.0, n / 12.0), 3.4), 0.30, 1.0, 0.0, 0.012)
		if s.r(0.0, 1.0) < 0.72: s.hit(i * beat + (beat * 0.5 if s.r(0.0, 1.0) < 0.3 else 0.0), _soft(s, root * 2.0 * pow(2.0, tune[i] / 12.0), 2.0), 0.55, 1.0, 0.0, 0.02)
	s.ring(0.0)
	s.air(0.0, 9.5, -15.0, {"a": [Score.LOW, 1.2], "beat": 1.0 / beat, "gust": 2.0}, {"fa": 330, "beat": 0.7, "gust": 0.3})


static func _soft(s: Score, f: float, fade: float) -> int:
	return s.tones([[f, fade, 1.0], [f * 2.0, fade * 1.5, 0.35 * exp(-f / 500.0)], [f * 3.0, fade * 2.2, 0.12 * exp(-f / 400.0)]])


static func house(s: Score, of: String) -> void:
	match of:
		"pipe":                                  # somebody lets water run, and somebody closes the tap
			var long := s.r(3.8, 5.6)
			s.take(long + 0.9, {"room": 0.45, "fade_out": 0.4, "rumble": 70.0})
			var gain := [0, 0, 0.5, 0.8, long * 0.5, 1.0, long - 0.25, 0.8, long, 0]
			s.air(0.0, long, 0.0, {"a": [Score.BAND, 0.7], "gust": 6.0, "wobble": 0.25, "body": [[212, 26, 0.9], [337, 34, 1.0], [508, 45, 0.7], [690, 60, 0.4]]}, {"fa": 460, "gust": 0.35, "dry": 0.35, "body": 0.4, "gain": gain})
			s.air(0.2, long - 0.3, -4.0, {"kind": Score.GRAINS, "burst": 0.010, "power": 2.0, "a": [Score.BAND, 0.35], "wobble": 0.9, "gust": 8.0}, {"fa": 390, "rate": 24, "gain": [0, 0, 0.6, 1, long - 0.5, 0.6, long - 0.35, 0]})
			s.hit(long, MakeMatter.thick(s, FLOOR, 1.5), 1.0, 1.0, 420.0, 0.003)          # the pipe jumps in its clamp
			s.hit(long + 0.11, MakeMatter.thick(s, FLOOR, 1.6), 0.4, 1.0, 400.0, 0.003)
			s.ring(-1.0)
		"chair":                                 # four legs, one of them a little later
			var long := s.r(0.45, 0.85)
			s.take(long + 0.9, {"room": 0.5, "fade_out": 0.3})
			var a := s.r(48.0, 66.0)
			s.air(0.0, long, 0.0, {"kind": Score.PULSES, "jitter": 0.2, "power": 0.7, "colour": 620, "gust": 14.0, "body": [[126, 24, 1.0], [204, 32, 0.9], [318, 44, 0.6], [476, 62, 0.35]]},
				{"rate": [0, a, long * 0.4, a * 1.5, long, a * 0.8], "dry": 0.04, "gust": 0.5, "gain": [0, 0, 0.05, 1, long * 0.6, 0.8, long, 0]})
			s.hit(long + 0.03, MakeMatter.thick(s, FLOOR), 0.9, 1.0, 350.0, 0.004)
			s.hit(long + s.r(0.12, 0.2), MakeMatter.thick(s, FLOOR, 1.1), 0.5, 1.0, 330.0, 0.004)
			s.ring(1.0)
		"fridge":                                # it clears its throat, thinks about winter, and stops
			s.take(9.0, {"room": 0.35, "fade_out": 0.8, "rumble": 40.0})
			s.hit(0.02, MakeMatter.thick(s, FLOOR, 0.9), 1.0, 1.0, 320.0, 0.004)
			s.hit(0.13, MakeMatter.thick(s, FLOOR, 1.2), 0.5, 1.0, 300.0, 0.004)
			s.hit(8.0, MakeMatter.thick(s, FLOOR, 0.85), 1.0, 1.0, 300.0, 0.005)
			s.hit(8.16, MakeMatter.thick(s, FLOOR, 1.0), 0.6, 1.0, 300.0, 0.005)
			s.ring(-2.0)
			var gain := [0, 0, 0.5, 0.7, 2.0, 1.0, 7.8, 0.9, 8.05, 0]
			s.air(0.1, 8.0, 0.0, {"kind": Score.PULSES, "jitter": 0.02, "power": 0.1, "colour": 420, "gust": 0.8, "body": [[100, 9, 0.45], [200, 14, 1.0], [150, 14, 0.7], [300, 22, 0.5]]}, {"rate": [0, 43, 0.6, 49.5, 8.0, 50], "dry": 0.02, "gust": 0.2, "gain": gain})
			s.air(0.1, 8.0, -9.0, {"a": [Score.LOW, 1.2], "gust": 1.0}, {"fa": 300, "gust": 0.3, "gain": gain})
		"door":
			s.take(1.3, {"room": 0.6, "fade_out": 0.3})
			s.hit(0.005, MakeMatter.thick(s, FLOOR, 0.75), 1.0, 1.0, 330.0, 0.005)
			s.hit(0.035, MakeMatter.thick(s, FLOOR, 1.0), 0.4, 1.0, 300.0, 0.005)
			s.hit(s.r(0.10, 0.15), MakeMatter.thick(s, FLOOR, 0.9), 0.2, 1.0, 300.0, 0.005)
			s.ring(0.0)
			s.air(0.0, 0.5, -8.0, {"a": [Score.LOW, 1.2]}, {"fa": 210, "gain": [0, 0, 0.012, 1, 0.12, 0.4, 0.48, 0]})
		"dishes":                                # plates into a cupboard. From below it sounds like a very careful accident
			s.take(2.4, {"room": 0.5, "fade_out": 0.4})
			var t := 0.05
			for i in s.rng.randi_range(5, 9):
				var f := s.r(430.0, 760.0)
				s.hit(t, s.tones([[f, 17, 1.0], [f * 1.52, 26, 0.5], [f * 2.3, 44, 0.14]]), s.r(0.25, 0.9), 1.0, 700.0, 0.0022)
				s.hit(t, MakeMatter.thick(s, FLOOR, 1.5, 2), s.r(0.3, 0.7), 1.0, 350.0, 0.004)
				t += s.r(0.10, 0.34)
			s.ring(0.0)
		"marble":                                # every house has it, and nobody has ever found the marble
			s.take(4.8, {"room": 0.45, "fade_out": 0.6})
			var t := 0.02
			var gap := s.r(0.36, 0.44)
			while gap > 0.035:
				s.hit(t, MakeMatter.thick(s, FLOOR, 1.9, 3), gap * 2.2, 1.0, 600.0, 0.0016)
				t += gap
				gap *= 0.70
			s.ring(0.0)
			var left := 4.4 - t
			var steps := []
			for i in 9: steps.append_array([left * i / 8.0, lerpf(1.0, 0.0, i / 8.0) * s.r(0.6, 1.0)])
			s.air(t, left, -9.0, {"a": [Score.BAND, 0.6], "beat": 7.0, "gust": 5.0, "body": [[190, 30, 1.0], [310, 45, 0.8], [480, 60, 0.5]]}, {"fa": 360, "beat": 0.6, "gust": 0.3, "dry": 0.3, "body": 0.4, "gain": steps})
