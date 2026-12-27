extends RefCounted
## What falls, what lives here, and what one should not have rung.


## Everything here was small once. Now it is large, so its tones lie two octaves lower, and it comes to rest slowly.
static func fall(s: Score, of: String) -> void:
	match of:
		"wood":
			s.take(2.6, {"room": 0.55, "fade_out": 0.6, "drive": 0.12})
			var plank := [[49, 7, 0.22], [77, 9, 0.45], [122, 13, 0.85], [195, 18, 1.0], [311, 27, 0.85], [503, 43, 0.55], [820, 72, 0.32]]
			var t := 0.004
			var g := 1.0
			for i in 4:                          # one end, the other end, and once more
				s.hit(t, MakeMatter.thick(s, plank, s.near(1.0, 0.08), 3), g, 1.0, 1500.0, 0.0025)
				t += s.r(0.17, 0.30) * pow(0.72, i)
				g *= s.r(0.35, 0.55)
			s.ring(0.0)
			_weight(s, -15.0)
		"metal":
			s.take(3.4, {"room": 0.45, "fade_out": 1.0})
			var f := s.near(172.0, 0.15)
			var l := []
			for m: Array in [[1.0, 2.0, 0.8], [1.58, 2.3, 1.0], [2.24, 2.8, 0.8], [3.17, 3.6, 0.65], [4.4, 5.0, 0.45], [6.1, 7.5, 0.3], [8.7, 12.0, 0.16]]:
				l.append([f * m[0], m[1], m[2] * s.r(0.6, 1.0)])
				l.append([f * m[0] * 1.006, m[1] * 1.1, m[2] * s.r(0.3, 0.8)])
			var set_ := s.tones(l)
			var t := 0.004
			for i in 5:                          # it turns on its rim
				s.hit(t, set_, pow(0.52, i), s.near(1.0, 0.004), 2400.0, 0.0014)
				t += s.r(0.20, 0.27) * pow(0.80, i)
			s.ring(0.0)
			_weight(s, -14.0)
		"china":
			s.take(2.6, {"room": 0.45, "fade_out": 0.7})
			var f := s.near(265.0, 0.14)
			var set_ := s.tones([[f, 5.5, 1.0], [f * 1.008, 6.0, 0.6], [f * 2.34, 8.5, 0.7], [f * 4.1, 14, 0.4], [f * 6.2, 24, 0.2], [f * 8.9, 40, 0.1]])
			var t := 0.004
			for i in 4:
				s.hit(t, set_, pow(0.45, i), s.near(1.0, 0.006), 3000.0, 0.0010)
				t += s.r(0.15, 0.24) * pow(0.78, i)
			s.ring(0.0)
			_weight(s, -14.0)
		"soft":
			s.take(1.7, {"room": 0.3, "fade_out": 0.5})
			s.air(0.0, 0.8, -3.0, {"a": [Score.LOW, 1.2], "gust": 12.0}, {"fa": [0, 1300, 0.1, 700, 0.7, 260], "gust": 0.4, "gain": [0, 0, 0.02, 1, 0.12, 0.45, 0.78, 0]})
			_weight(s, -9.0)
			s.air(0.15, 1.3, -17.0, {"kind": Score.GRAINS, "burst": 0.0015, "power": 2.2, "a": [Score.BAND, 1.0]}, {"fa": 1700, "rate": [0, 200, 0.3, 120, 1.2, 10], "gain": [0, 0, 0.1, 1, 1.25, 0]})


## The floor gets the news: cork and dust, very low, and it needs half a second to forget it.
static func _weight(s: Score, db: float) -> void:
	s.hit(0.004, s.tones([[s.near(43.0), 5.5, 1.0, 0.0], [s.near(64.0), 7.0, 0.8, 0.0], [s.near(97.0), 11, 0.6], [s.near(150.0), 18, 0.35]]), 1.0, 1.0, 0.0, 0.012)
	s.ring(db)


static func wool(s: Score, of: String) -> void:
	match of:
		"hop":                                   # it weighs three grams, and it does its best
			s.take(0.26, {"fade_out": 0.08})
			s.hit(0.003, s.tones([[s.near(190.0, 0.12), 34, 1.0, 0.0], [s.near(330.0, 0.12), 52, 0.4, 0.0]]), 1.0, 1.0, 0.0, 0.007, 1.0, 1.5)
			s.ring(0.0)
			s.air(0.0, 0.13, -5.0, {"a": [Score.BAND, 1.1], "gust": 30.0}, {"fa": 1500, "gust": 0.4, "gain": [0, 0, 0.012, 1, 0.05, 0.4, 0.125, 0]})
		"pff":                                   # and then there was only fluff
			s.take(0.9, {"room": 0.1, "fade_out": 0.3})
			s.air(0.0, 0.6, 0.0, {"a": [Score.BAND, 0.9], "gust": 9.0}, {"fa": [0, 750, 0.03, 1700, 0.5, 620], "gust": 0.3, "gain": [0, 0, 0.010, 1, 0.09, 0.35, 0.58, 0]})
			s.hit(0.006, s.tones([[s.near(240.0), 26, 1.0, 0.0]]), 1.0, 1.0, 0.0, 0.006, 1.0, 3.0)
			s.ring(-8.0)
			s.air(0.08, 0.75, -17.0, {"kind": Score.GRAINS, "burst": 0.0012, "power": 2.2, "a": [Score.BAND, 1.0]}, {"fa": 2600, "rate": [0, 260, 0.7, 20], "gain": [0, 0, 0.05, 1, 0.72, 0]})
		"snore":                                 # a fat cat in a brass pan: in through the nose, out with a small whistle
			var turn := s.turn
			s.take(3.0, {"room": 0.18, "fade_out": 0.2})
			var g := [0, 0, 0.25, 0.5, 0.8, 1.0, 1.1, 0.7, 1.2, 0]
			s.air(0.0, 1.25, 0.0, {"kind": Score.PULSES, "jitter": 0.10, "power": 0.4, "burst": 0.004, "click": 0.6, "a": [Score.LOW, 1.2], "gust": 5.0, "body": [[420, 260, 0.8], [840, 360, 0.9], [1600, 600, 0.5]]},
				{"rate": [0, 30, 0.7, 41, 1.2, 28], "fa": 2400, "gust": 0.3, "dry": 0.3, "gain": g})
			s.air(1.45, 1.2, -9.0, {"a": [Score.BAND, 0.8], "gust": 4.0}, {"fa": [0, 900, 0.3, 700, 1.1, 480], "gust": 0.2, "gain": [0, 0, 0.12, 1, 0.5, 0.5, 1.15, 0]})
			if turn == 3: s.air(1.55, 0.9, -13.0, {"a": [Score.BAND, 0.05]}, {"fa": [0, 980, 0.4, 1240, 0.85, 890], "gain": [0, 0, 0.15, 1, 0.6, 0.8, 0.88, 0]})


## One of eight bells that were house keys once. The scale of the peal in storm/keys.gd, from the D of the organ upwards.
static func key(s: Score, of: String) -> void:
	var f := 293.66 * pow(2.0, of.to_int() / 12.0)
	s.take(4.6, {"room": 0.35, "fade_out": 1.6})
	var l := []
	for m: Array in [[0.5, 0.55, 0.45], [1.0, 0.70, 1.0], [1.19, 1.3, 0.35], [2.0, 1.2, 0.75], [2.74, 1.9, 0.5], [3.76, 2.8, 0.34], [5.4, 4.6, 0.22], [7.9, 8.5, 0.12]]:
		l.append([f * m[0], m[1], m[2]])
		l.append([f * m[0] * 1.0022, m[1] * 1.1, m[2] * 0.45])
	s.hit(0.002, s.tones(l), 1.0, 1.0, 6000.0, 0.0005)
	s.ring(0.0)
	s.hit(0.001, s.tones([[s.near(f * 9.1), 50, 1.0], [s.near(f * 11.7), 70, 0.7], [s.near(f * 6.3), 38, 0.8]]), 1.0, 1.0, 0.0, 0.0002)          # iron against iron
	s.ring(-15.0)


## All of them against each other.
static func clash(s: Score, _of: String) -> void:
	s.take(1.6, {"room": 0.4, "fade_out": 0.5})
	var t := 0.003
	for i in 12:
		var f := s.r(700.0, 2300.0)
		s.hit(t, s.tones([[f, 8, 1.0], [f * 1.48, 11, 0.8], [f * 2.33, 17, 0.5], [f * 3.9, 28, 0.25]]), s.r(0.25, 1.0) * pow(0.92, i), 1.0, 6500.0, 0.0003)
		t += s.r(0.01, 0.11)
	s.ring(0.0)


## The vacuum of the house, heard from the wrong side.
static func vacuum(s: Score, of: String) -> void:
	match of:
		"plug":                                  # two pins look for two holes, and find them
			s.take(1.5, {"room": 0.5, "fade_out": 0.4})
			for t: float in [0.01, 0.31, 0.42]: s.hit(t, MakeMatter.thick(s, [[142, 26, 1.0], [260, 38, 0.8], [470, 60, 0.4]], 1.0, 3), 0.5 if t < 0.4 else 1.0, 1.0, 700.0, 0.003)
			s.ring(0.0)
		"click":
			s.take(0.8, {"room": 0.6, "fade_out": 0.2})
			s.hit(0.003, MakeMatter.thick(s, [[131, 20, 0.8], [290, 32, 1.0], [560, 52, 0.8], [1080, 90, 0.4]], 1.0, 3), 1.0, 1.0, 1500.0, 0.0008)
			s.hit(0.05, MakeMatter.thick(s, [[131, 24, 0.8], [330, 36, 1.0], [640, 60, 0.6]], 1.1, 3), 0.4, 1.0, 1200.0, 0.0010)
			s.ring(0.0)
		"howl":                                  # a motor as large as a room behind a mouth as wide as a bus. Loop
			s.take(8.0, {"loop": 1.2, "room": 0.4, "rumble": 35.0, "drive": 0.35})
			s.air(0.0, 9.2, 0.0, {"a": [Score.BAND, 0.55], "gust": 1.7, "wobble": 0.16, "body": [[164, 14, 1.0], [246, 18, 0.8], [411, 26, 0.6], [655, 36, 0.4]]}, {"fa": 520, "gust": 0.35, "dry": 0.8, "body": 0.25})
			s.air(0.0, 9.2, -4.0, {"kind": Score.PULSES, "jitter": 0.015, "power": 0.15, "colour": 2400, "gust": 1.3, "body": [[328, 40, 1.0], [656, 60, 0.7], [1148, 90, 0.5], [1968, 140, 0.3]]}, {"rate": 164, "dry": 0.25, "gust": 0.25})
			s.air(0.0, 9.2, -3.0, {"a": [Score.LOW, 1.1], "gust": 2.6}, {"fa": 170, "gust": 0.4})
			s.air(0.0, 9.2, -13.0, {"a": [Score.BAND, 0.9], "gust": 3.0}, {"fa": 2800, "gust": 0.4})
		"squeal":                                # a sock is stuck in it. Loop
			s.take(3.5, {"loop": 0.6, "room": 0.3, "drive": 0.4})
			s.air(0.0, 4.1, 0.0, {"kind": Score.PULSES, "jitter": 0.03, "power": 0.2, "gust": 7.0, "colour": 5000, "body": [[620, 40, 0.8], [1240, 50, 1.0], [1860, 70, 0.7], [2480, 90, 0.4]]}, {"rate": 310, "dry": 0.1, "gust": 0.3})
			s.air(0.0, 4.1, -5.0, {"a": [Score.BAND, 0.12], "gust": 9.0, "wobble": 0.12}, {"fa": 1500, "gust": 0.5})
		"plop":                                  # and now it is not
			s.take(0.9, {"room": 0.5, "fade_out": 0.3})
			var f := s.near(128.0, 0.08)
			s.hit(0.004, s.tones([[f, 13, 1.0, 0.0], [f * 2.02, 19, 0.45, 0.0], [f * 3.1, 28, 0.2, 0.0]]), 1.0, 1.0, 0.0, 0.004, 1.0, 5.0)
			s.ring(0.0)
			s.air(0.0, 0.25, -9.0, {"a": [Score.BAND, 0.8]}, {"fa": [0, 500, 0.04, 1500, 0.2, 500], "gain": [0, 0, 0.006, 1, 0.07, 0.3, 0.24, 0]})
		"rattle":                                # something large goes along the boards of the sky
			s.take(1.6, {"room": 0.45, "fade_out": 0.4})
			var t := 0.004
			while t < 1.05:
				s.hit(t, MakeMatter.thick(s, [[104, 16, 1.0], [171, 22, 0.9], [283, 32, 0.6], [466, 50, 0.35], [810, 85, 0.2]], s.r(0.85, 1.25), 2), s.r(0.3, 1.0), 1.0, 1100.0, 0.0016)
				t += s.r(0.05, 0.17)
			s.ring(0.0)
