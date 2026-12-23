class_name MakeNature
extends RefCounted
## Water, wind, fire, birds and what is far away outside.


## Air trapped under water sings: one small tone for every bubble, rising while it comes up. f: Hz, small bubbles are high.
static func bubble(s: Score, at: float, f: float, gain: float, rise := 4.0) -> void:
	s.hit(at, _drop_tone(s, f), gain, s.near(1.0, 0.02), 0.0, minf(0.0025, 2.0 / f), 1.0, rise)


static func _drop_tone(s: Score, f: float) -> int:
	return s.tones([[f, 14.0 + f * 0.030, 1.0], [f * 1.9, 40.0 + f * 0.06, 0.10]])


static func water(s: Score, of: String) -> void:
	match of:
		"drop":                                  # into a full sink or a bowl
			s.take(0.5, {"room": 0.45})
			MakeHouse.click(s, 0.0, -9.0, 5200.0, 0.0012)
			var f := s.r(850.0, 1700.0)
			bubble(s, s.r(0.016, 0.03), f, 1.0, s.r(3.0, 7.0))
			if s.r(0.0, 1.0) < 0.6: bubble(s, s.r(0.05, 0.1), f * s.r(1.3, 2.1), s.r(0.2, 0.5), 6.0)
			s.ring(0.0)
		"drip":                                  # on metal or tile
			s.take(0.3, {"room": 0.4})
			s.hit(0.001, s.tones([[s.near(620, 0.15), 70, 0.7], [s.near(1340, 0.15), 95, 0.8], [s.near(2500, 0.15), 140, 0.5], [s.near(4100), 200, 0.3]]), 1.0, 1.0, 0.0, 0.0003)
			bubble(s, 0.006, s.r(1700.0, 2900.0), 0.5, 5.0)
			s.ring(0.0)
			s.air(0.0, 0.03, -4.0, {"a": [Score.BAND, 1.1], "glide": 0.0003}, {"fa": 4300, "gain": [0, 1, 0.003, 0.4, 0.026, 0]})
		"tap":                                   # water runs into the sink
			s.take(5.0, {"loop": 0.7, "room": 0.3})
			s.air(0.0, 5.7, 0.0, {"a": [Score.BAND, 1.4], "gust": 13.0, "wobble": 0.35}, {"fa": 2300, "gust": 0.3})
			s.air(0.0, 5.7, -3.0, {"a": [Score.HIGH, 1.3], "gust": 17.0}, {"fa": 4200, "gust": 0.3})
			s.air(0.0, 5.7, -3.0, {"kind": Score.GRAINS, "power": 1.6, "burst": 0.002, "click": 1.0, "body": [[330, 60, 0.7], [520, 75, 0.9], [790, 95, 1.0], [1150, 120, 0.8], [1650, 160, 0.6], [2300, 220, 0.4]], "gust": 9.0}, {"rate": 260, "gust": 0.4, "dry": 0.05})
			_bubbles(s, 5.7, 260, 350.0, 1900.0)
			s.ring(-3.0)
		"shower":
			s.take(6.0, {"loop": 0.8, "room": 0.4})
			s.air(0.0, 6.8, 0.0, {"a": [Score.HIGH, 1.3], "b": [Score.LOW, 1.3], "gust": 7.0}, {"fa": 1500, "fb": 9000, "gust": 0.18})
			s.air(0.0, 6.8, -4.0, {"kind": Score.GRAINS, "burst": 0.0012, "power": 2.0, "a": [Score.BAND, 1.2], "gust": 4.0}, {"fa": 2600, "rate": 1700, "gust": 0.4})
			s.air(0.0, 6.8, -5.0, {"a": [Score.LOW, 1.2], "gust": 5.0}, {"fa": 520, "gust": 0.35})
			_bubbles(s, 6.8, 160, 260.0, 1300.0)
			s.ring(-8.0)
		"pour":                                  # a cup fills up, so the sound climbs
			s.take(2.6, {"room": 0.2, "fade_out": 0.1})
			s.air(0.0, 2.5, 0.0, {"a": [Score.BAND, 0.5], "gust": 14.0, "wobble": 0.3}, {"fa": [0, 620, 2.4, 1900], "gust": 0.4, "gain": [0, 0, 0.08, 1, 2.3, 0.9, 2.45, 0]})
			s.air(0.0, 2.5, -4.0, {"a": [Score.BAND, 1.3], "gust": 15.0}, {"fa": 3600, "gust": 0.4, "gain": [0, 0, 0.05, 1, 2.35, 0.8, 2.48, 0]})
			for i in 90:
				var t := s.r(0.03, 2.4)
				bubble(s, t, lerpf(420.0, 1100.0, t / 2.4) * s.r(0.6, 1.8), pow(s.r(0.2, 1.0), 2.0), s.r(2.0, 6.0))
			s.ring(-1.0)
		"splash", "plop":                        # a thing or a paw falls in
			var big := of == "splash"
			s.take(1.3 if big else 0.6, {"room": 0.3})
			s.air(0.0, 0.7 if big else 0.25, 0.0, {"a": [Score.BAND, 1.4], "glide": 0.0006, "gust": 25.0}, {"fa": [0, 3200, 0.06, 1700, 0.6, 2800], "gust": 0.4, "gain": [0, 1, 0.012, 0.8, 0.07, 0.35, 0.3 if big else 0.12, 0.12, 0.68 if big else 0.24, 0]})
			for i in (60 if big else 14):
				var t := 0.01 + pow(s.r(0.0, 1.0), 2.0) * (0.9 if big else 0.3)
				bubble(s, t, 320.0 * pow(5.5, s.r(0.0, 1.0)) * (1.0 if big else 1.7), pow(s.r(0.2, 1.0), 1.5) * exp(-t * 2.0), s.r(2.0, 6.0))
			s.ring(1.0)
			if big:
				for i in 4: MakeHouse.click(s, s.r(0.25, 1.1), s.r(-24.0, -14.0), s.r(3000.0, 6000.0), 0.0015)
		"spill":                                 # a glass empties itself over the floor
			s.take(1.4, {"room": 0.25})
			s.air(0.0, 1.0, 0.0, {"a": [Score.BAND, 1.4], "gust": 16.0, "wobble": 0.6}, {"fa": [0, 1500, 0.3, 2400, 1.0, 3300], "gust": 0.6, "gain": [0, 0, 0.02, 1, 0.25, 0.55, 0.6, 0.18, 0.98, 0]})
			for i in 45:
				var t := pow(s.r(0.0, 1.0), 1.7) * 1.2
				bubble(s, 0.01 + t, 500.0 * pow(5.0, s.r(0.0, 1.0)), pow(s.r(0.2, 1.0), 2.0) * exp(-t * 1.5), s.r(3.0, 8.0))
			s.ring(-2.0)
			s.hit(0.0, MakeMatter.under(s, "tile", 0.8), 1.0, 1.0, 700.0, 0.003)
			s.ring(-9.0)
		"flush":
			s.take(6.5, {"room": 0.35, "fade_out": 0.6})
			s.hit(0.01, MakeHouse.some(s, MakeHouse.LATCH, 0.8), 1.0, 1.0, 0.0, 0.0003)
			s.ring(-8.0)
			s.air(0.08, 6.3, 0.0, {"a": [Score.LOW, 1.2], "gust": 11.0, "wobble": 0.4}, {"fa": [0, 700, 0.5, 2300, 2.2, 1700, 3.4, 800, 6.2, 2400], "gust": 0.4, "gain": [0, 0, 0.25, 1, 2.0, 0.9, 3.2, 0.4, 3.9, 0.1, 6.2, 0.05]})
			s.air(0.1, 6.2, -5.0, {"a": [Score.HIGH, 1.2], "gust": 14.0}, {"fa": 3000, "gust": 0.4, "gain": [0, 0, 0.3, 1, 2.2, 0.8, 3.4, 0.25, 6.1, 0.16]})
			for i in 70:
				var t := 0.4 + pow(s.r(0.0, 1.0), 0.7) * 3.4
				bubble(s, t, s.r(170.0, 620.0), pow(s.r(0.2, 1.0), 1.5), s.r(1.0, 3.0))
			s.ring(-4.0)


static func _bubbles(s: Score, long: float, count: int, low: float, high: float) -> void:
	for i in count: bubble(s, s.r(0.0, long), low * pow(high / low, s.r(0.0, 1.0)), pow(s.r(0.1, 1.0), 2.0), s.r(2.0, 6.0))


static func wind(s: Score, of: String) -> void:
	match of:
		"blow":                                  # around the corners of the house, heard from inside
			s.take(15.0, {"loop": 2.0, "rumble": 40.0})
			s.air(0.0, 17.0, 0.0, {"a": [Score.LOW, 0.9], "gust": 0.45, "wobble": 0.9}, {"fa": 300, "gust": 0.75})
			s.air(0.0, 17.0, -5.0, {"a": [Score.BAND, 0.35], "gust": 0.55, "wobble": 0.8}, {"fa": 480, "gust": 0.85})
			s.air(0.0, 17.0, -13.0, {"a": [Score.BAND, 0.05], "gust": 0.7, "wobble": 0.45}, {"fa": 690, "gust": 0.95})
			s.air(0.0, 17.0, -16.0, {"a": [Score.BAND, 1.0], "gust": 0.9, "wobble": 0.6}, {"fa": 1700, "gust": 0.8})
		"gust":                                  # one push that whistles in the window frame
			var long := s.r(2.6, 3.8)
			s.take(long + 0.1, {"fade_out": 0.2})
			s.air(0.0, long, 0.0, {"a": [Score.BAND, 0.5], "gust": 1.6, "wobble": 0.4}, {"fa": [0, 260, long * 0.45, 620, long, 240], "gust": 0.4, "gain": [0, 0, long * 0.4, 1, long * 0.6, 0.8, long, 0]})
			s.air(0.0, long, -7.0, {"a": [Score.BAND, 0.045], "gust": 2.1, "wobble": 0.2}, {"fa": [0, 520, long * 0.45, 940, long, 500], "gust": 0.5, "gain": [0, 0, long * 0.42, 1, long * 0.6, 0.6, long * 0.95, 0]})
		"hush":                                  # the sound of a quiet house: almost nothing, but never nothing
			s.take(10.0, {"loop": 1.5, "rumble": 30.0})
			s.air(0.0, 11.5, 0.0, {"a": [Score.LOW, 1.2], "gust": 0.4}, {"fa": 220, "gust": 0.3})
			s.air(0.0, 11.5, -14.0, {"a": [Score.BAND, 1.4], "gust": 0.6}, {"fa": 1400, "gust": 0.3})


static func fire(s: Score, of: String) -> void:
	if of == "burn":
		s.take(13.0, {"loop": 1.0, "room": 0.15})
		s.air(0.0, 14.0, -3.0, {"a": [Score.LOW, 1.1], "gust": 5.0, "wobble": 0.6}, {"fa": 230, "gust": 0.7})
		s.air(0.0, 14.0, -13.0, {"a": [Score.BAND, 1.3], "gust": 8.0, "wobble": 0.5}, {"fa": 1500, "gust": 0.6})
		s.air(0.0, 14.0, -6.0, {"kind": Score.GRAINS, "burst": 0.0008, "click": 1.0, "power": 4.0, "a": [Score.HIGH, 1.2], "gust": 2.2}, {"fa": 1300, "rate": 42, "gust": 0.9})
		var t := 0.2
		while t < 13.8:                          # the wood snaps, often twice or three times in a row
			var g := pow(s.r(0.15, 1.0), 2.0)
			for k in s.rng.randi_range(1, 4):
				_snap(s, t, g * s.r(0.4, 1.0))
				t += s.r(0.012, 0.09)
			t += -log(1.0 - s.r(0.0, 0.97)) * 0.36
		s.ring(2.0)
	else:                                        # one loud pop that makes ears turn
		s.take(0.5, {"room": 0.3})
		_snap(s, 0.001, 1.0)
		_snap(s, s.r(0.03, 0.09), 0.4)
		_snap(s, s.r(0.12, 0.2), 0.2)
		s.ring(0.0)
		s.air(0.0, 0.1, -3.0, {"a": [Score.BAND, 1.3], "glide": 0.0004}, {"fa": 2300, "gain": [0, 1, 0.004, 0.5, 0.03, 0.15, 0.09, 0]})


static func _snap(s: Score, at: float, gain: float) -> void:
	var f := s.r(700.0, 1700.0)
	s.hit(at, s.tones([[f, 260, 1.0], [f * s.r(1.5, 1.8), 340, 0.9], [f * s.r(2.4, 3.0), 460, 0.8], [f * s.r(3.8, 4.8), 640, 0.6], [f * 0.42, 130, 0.5]]), gain, 1.0, 0.0, 0.0001)


# =====================================================================  outside

const WHISTLE := {"whistle": 1.0, "glide": 0.0035, "jitter": 0.0, "shimmer": 0.05, "drift": 0.004, "vib": 0.0}


## notes: [start, seconds, Hz at the start, middle, end, strength]
static func _sing(s: Score, long: float, db: float, notes: Array) -> void:
	var p := []
	var v := []
	for n: Array in notes:
		p.append_array([n[0], n[2], n[0] + n[1] * 0.5, n[3], n[0] + n[1], n[4]])
		v.append_array([n[0], 0.0, n[0] + minf(0.012, n[1] * 0.25), n[5], n[0] + n[1] * 0.7, n[5] * 0.85, n[0] + n[1], 0.0])
	s.voice(0.0, long, db, WHISTLE, {"pitch": p, "voice": v})


static func bird(s: Score, of: String) -> void:
	match of:
		"tit":                                   # tea-cher, tea-cher, tea-cher
			var a := s.near(5300.0, 0.05)
			var b := s.near(3900.0, 0.05)
			var n := s.rng.randi_range(3, 6)
			var notes := []
			for i in n:
				var t := 0.02 + i * 0.31
				notes.append([t, 0.085, a * 1.03, a, a * 0.97, 0.8])
				notes.append([t + 0.125, 0.125, b * 1.05, b, b * 0.98, 1.0])
			s.take(0.1 + n * 0.31, {"room": 0.35})
			_sing(s, s.seconds, 0.0, notes)
		"sparrow":
			var n := s.rng.randi_range(3, 7)
			var notes := []
			var t := 0.02
			for i in n:
				var f := s.r(3300.0, 4300.0)
				notes.append([t, s.r(0.05, 0.09), f * 0.85, f * s.r(1.25, 1.5), f * 0.8, s.r(0.6, 1.0)])
				if s.r(0.0, 1.0) < 0.5: notes.append([t + 0.1, 0.045, f * 1.2, f * 0.95, f * 1.1, 0.6])
				t += s.r(0.2, 0.42)
			s.take(t, {"room": 0.35})
			_sing(s, t, 0.0, notes)
		"robin":                                 # sings also in winter, high and wistful
			var notes := []
			var t := 0.02
			while t < 2.0:
				var f := 2500.0 * pow(2.6, s.r(0.0, 1.0))
				if s.r(0.0, 1.0) < 0.3:          # a trill
					for k in s.rng.randi_range(4, 8):
						notes.append([t, 0.034, f, f * 1.18, f * 1.02, 0.6])
						t += 0.048
				else:
					var l := s.r(0.05, 0.2)
					notes.append([t, l, f, f * s.r(0.8, 1.25), f * s.r(0.8, 1.2), s.r(0.5, 1.0)])
					t += l + s.r(0.015, 0.07)
			s.take(t + 0.1, {"room": 0.4})
			_sing(s, t + 0.05, 0.0, notes)
		"crow":
			var n := s.rng.randi_range(2, 3)
			s.take(n * 0.52 + 0.2, {"room": 0.4})
			for i in n:
				var p := s.near(520.0, 0.04)
				s.voice(0.01 + i * 0.52, 0.36, -1.5 * i, {"w1": 260.0, "w2": 330.0, "w3": 480.0, "w4": 700.0, "f5": 6200.0, "f6": 8300.0, "jitter": 0.03, "shimmer": 0.25, "dark": 1500.0, "bright": 9000.0, "drift": 0.03, "trill_hz": 62.0},
					{"pitch": [0, p * 0.9, 0.06, p * 1.08, 0.25, p, 0.35, p * 0.8], "voice": [0, 0, 0.02, 1, 0.24, 0.8, 0.34, 0], "breath": 1.2, "tense": 0.9, "rough": 0.9, "trill": 0.4, "f1": [0, 900, 0.08, 1450, 0.34, 1050], "f2": [0, 1900, 0.08, 2300, 0.34, 1900], "f3": 3500, "f4": 4800})
		"owl":
			s.take(2.2, {"room": 0.5})
			var p := s.near(395.0, 0.04)
			for one: Array in [[0.02, 0.55, 0.0], [1.05, 0.12, -7.0], [1.28, 0.8, -1.0]]:
				s.voice(one[0], one[1] + 0.02, one[2], {"whistle": 0.9, "glide": 0.03, "vib": 0.018, "vib_hz": 7.0, "shimmer": 0.03}, {"pitch": [0, p * 0.94, one[1] * 0.3, p, one[1], p * 0.9], "voice": [0, 0, 0.07, 1, one[1] * 0.7, 0.8, one[1], 0], "breath": 0.4, "tense": 0.1, "f1": 420, "f2": 900})


static func far(s: Score, of: String) -> void:
	match of:
		"car":                                   # passes on wet snow
			s.take(8.5, {"fade_in": 0.5, "fade_out": 0.8})
			s.air(0.0, 8.5, 0.0, {"a": [Score.LOW, 1.1], "gust": 2.0}, {"fa": [0, 160, 4.0, 850, 4.6, 700, 8.4, 150], "gust": 0.15, "gain": [0, 0, 2.0, 0.12, 3.9, 1, 4.6, 0.9, 6.6, 0.12, 8.4, 0]})
			s.air(0.0, 8.5, -7.0, {"kind": Score.PULSES, "jitter": 0.04, "power": 0.4, "body": [[62, 40, 1.0], [118, 50, 0.7], [205, 70, 0.4]]}, {"rate": [0, 63, 3.9, 62, 4.6, 55, 8.4, 53], "dry": 0.0, "gain": [0, 0, 2.0, 0.2, 4.0, 1, 6.6, 0.2, 8.4, 0]})
		"bell":                                  # the church on the other side of the valley
			s.take(6.5, {"room": 0.6, "fade_out": 1.5})
			var f := 311.0
			s.hit(0.01, s.tones([[f * 0.5, 0.55, 0.7], [f, 0.9, 0.8], [f * 1.189, 1.0, 1.0], [f * 1.5, 1.7, 0.35], [f * 2.0, 1.5, 0.9], [f * 2.52, 2.6, 0.3], [f * 3.01, 3.2, 0.4], [f * 4.17, 5.0, 0.25], [f * 1.1925, 1.1, 0.5], [f * 2.004, 1.6, 0.4]]), 1.0, 1.0, 1300.0, 0.006)
			s.ring(0.0)
			s.air(0.0, 6.4, -26.0, {"a": [Score.LOW, 1.2]}, {"fa": 500, "gain": [0, 0, 0.1, 1, 2.0, 0.5, 6.0, 0]})
		"dog":
			s.take(1.2, {"room": 0.5})
			for i in 2 + s.turn % 2:
				var p := s.near(430.0, 0.05)
				s.voice(0.01 + i * 0.36, 0.2, -1.0 * i, {"w1": 130.0, "w2": 170.0, "f5": 4100.0, "f6": 5200.0, "jitter": 0.03, "shimmer": 0.2, "dark": 700.0, "bright": 2200.0}, {"pitch": [0, p * 0.7, 0.04, p, 0.12, p * 0.8, 0.19, p * 0.5], "voice": [0, 0, 0.012, 1, 0.1, 0.7, 0.19, 0], "breath": 0.6, "tense": 0.5, "rough": 0.7,
					"f1": [0, 500, 0.05, 950, 0.19, 550], "f2": [0, 1100, 0.05, 1500, 0.19, 1000], "f3": 2500, "f4": 3400})
		"snow":                                  # the roof lets go of its load
			s.take(3.2, {"room": 0.3})
			s.air(0.0, 1.7, -2.0, {"a": [Score.LOW, 1.2], "gust": 12.0}, {"fa": [0, 400, 1.5, 1100], "gust": 0.5, "gain": [0, 0, 1.2, 0.8, 1.6, 1, 1.7, 0]})
			s.air(1.6, 1.0, 0.0, {"a": [Score.LOW, 1.2], "gust": 20.0}, {"fa": [0, 800, 0.9, 300], "gust": 0.4, "gain": [0, 0, 0.02, 1, 0.12, 0.5, 0.95, 0]})
			s.hit(1.62, MakeMatter.under(s, "carpet", 0.7), 1.0, 1.0, 200.0, 0.02)
			s.hit(1.78, MakeMatter.under(s, "carpet", 0.8), 0.6, 1.0, 200.0, 0.02)
			s.ring(1.0)
