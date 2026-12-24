class_name MakeVisitor
extends RefCounted
## The night of 24 December (src/goat/visitor): sleigh bells, hooves above the ceiling, soot, heavy boots on brick, a man who comes out of a chimney like a cork.


## A strap with twelve small bells on something that trots: every step shakes all of them.
static func bells(s: Score, _of: String) -> void:
	s.take(2.4, {"room": 0.35, "fade_out": 0.5})
	var sets := []
	for i in 4:
		var f := s.near([2740.0, 3110.0, 3490.0, 3920.0][i], 0.01)
		sets.append(s.tones([[f, 9, 1.0], [f * 1.008, 10, 0.7], [f * 1.62, 15, 0.6], [f * 2.38, 24, 0.4], [f * 3.1, 36, 0.2]]))
	var t := 0.01
	var k := 0
	while t < 2.0:
		var strong := 1.0 if k % 2 == 0 else 0.6
		for i in 5: s.hit(t + s.r(0.0, 0.055), sets[s.rng.randi() % 4], strong * s.r(0.25, 0.9), 1.0, s.r(5000.0, 11000.0), 0.0002)
		t += s.near(0.205, 0.05)
		k += 1
	s.ring(0.0)
	s.air(0.0, 2.1, -20.0, {"kind": Score.GRAINS, "burst": 0.0008, "power": 1.3, "a": [Score.HIGH, 1.2]}, {"fa": 5200, "rate": 70, "gain": [0, 1, 1.7, 0.8, 2.1, 0]})


## What one hears of a roof from below: only the low part, and the boards answer.
static func roof(s: Score, of: String) -> void:
	match of:
		"hoof":
			s.take(0.42, {"room": 0.5})
			for i in 2:                          # two toes
				s.hit(0.004 + i * s.r(0.012, 0.022), s.tones([[s.near(92.0, 0.08), 22, 1.0], [s.near(148.0, 0.08), 30, 0.7], [s.near(231.0, 0.08), 44, 0.45], [s.near(402.0, 0.1), 70, 0.2]]), 1.0 - i * 0.45, 1.0, 700.0, 0.002)
			s.ring(0.0)
			s.air(0.0, 0.05, -14.0, {"a": [Score.LOW, 1.2]}, {"fa": 620, "gain": [0, 0, 0.004, 1, 0.045, 0]})
			s.air(0.10, 0.25, -24.0, {"kind": Score.GRAINS, "burst": 0.002, "power": 2.0, "a": [Score.BAND, 1.0]}, {"fa": 1500, "rate": [0, 40, 0.24, 8], "gain": [0, 1, 0.24, 0]})
		"bump":                                  # a sleigh comes down on the snow of a roof
			s.take(1.5, {"room": 0.5, "fade_out": 0.4})
			s.hit(0.01, s.tones([[41, 7, 1.0], [63, 10, 0.9], [97, 16, 0.6], [155, 26, 0.35]]), 1.0, 1.0, 0.0, 0.006)
			s.hit(0.17, s.tones([[52, 10, 0.8], [81, 15, 0.6], [140, 24, 0.3]]), 0.6, 1.0, 0.0, 0.006)
			s.ring(0.0)
			s.air(0.0, 0.9, -7.0, {"a": [Score.LOW, 1.3], "gust": 14.0}, {"fa": [0, 900, 0.8, 300], "gust": 0.6, "gain": [0, 0, 0.02, 1, 0.3, 0.4, 0.88, 0]})
			s.air(0.12, 1.1, -14.0, {"kind": Score.PULSES, "jitter": 0.3, "power": 0.9, "body": [[210, 60, 1.0], [340, 90, 0.6]]}, {"rate": [0, 26, 0.8, 9], "dry": 0.1, "gain": [0, 0.8, 0.5, 0.4, 1.05, 0]})


static func soot(s: Score, of: String) -> void:
	match of:
		"trickle":
			var long := s.r(0.7, 1.2)
			s.take(long + 0.1, {"room": 0.3})
			s.air(0.0, long, 0.0, {"kind": Score.GRAINS, "burst": 0.0014, "power": 2.2, "a": [Score.HIGH, 0.9]}, {"fa": 1700, "rate": [0, 60, long * 0.3, 420, long, 25], "gain": [0, 0, long * 0.25, 1, long, 0]})
			s.air(0.0, long, -9.0, {"a": [Score.HIGH, 1.0], "gust": 20.0}, {"fa": 2600, "gust": 0.6, "gain": [0, 0, long * 0.3, 1, long, 0]})
		"puff":                                  # a load of soot lands: a pillow made of dust
			s.take(0.95, {"room": 0.35})
			s.hit(0.0, s.tones([[s.near(74.0), 16, 1.0], [s.near(118.0), 24, 0.7], [s.near(190.0), 40, 0.3]]), 1.0, 1.0, 420.0, 0.008)
			s.ring(-2.0)
			s.air(0.0, 0.8, 0.0, {"a": [Score.LOW, 1.2], "gust": 17.0}, {"fa": [0, 2100, 0.12, 1100, 0.75, 420], "gust": 0.45, "gain": [0, 0, 0.018, 1, 0.12, 0.5, 0.78, 0]})
			s.air(0.12, 0.7, -15.0, {"kind": Score.GRAINS, "burst": 0.0012, "power": 2.0, "a": [Score.HIGH, 1.0]}, {"fa": 2300, "rate": [0, 260, 0.65, 20], "gain": [0, 1, 0.65, 0]})


static func boot(s: Score, of: String) -> void:
	match of:
		"kick":                                  # a thick sole against brick
			s.take(0.34, {"room": 0.4})
			s.hit(0.002, s.tones([[s.near(128.0, 0.08), 34, 1.0], [s.near(214.0, 0.08), 46, 0.8], [s.near(371.0, 0.08), 70, 0.5], [s.near(690.0, 0.1), 120, 0.25]]), 1.0, 1.0, 1400.0, 0.0016)
			s.ring(0.0)
			s.air(0.0, 0.06, -8.0, {"a": [Score.BAND, 0.8]}, {"fa": 900, "gain": [0, 0, 0.002, 1, 0.055, 0]})
			s.air(0.03, 0.2, -17.0, {"kind": Score.GRAINS, "burst": 0.0014, "power": 2.0, "a": [Score.HIGH, 1.0]}, {"fa": 1700, "rate": [0, 300, 0.18, 30], "gain": [0, 1, 0.19, 0]})
		"tug":                                   # leather, wool and a belly along a chimney: it gives a little, with a bark
			var long := s.r(0.34, 0.46)
			s.take(long + 0.1, {"room": 0.35, "drive": 0.2})
			s.air(0.0, long, 0.0, {"kind": Score.PULSES, "jitter": 0.18, "power": 0.8, "body": [[260, 60, 1.0], [430, 90, 0.8], [780, 150, 0.4]]}, {"rate": [0, 34, long * 0.6, 88, long, 40], "dry": 0.15, "gain": [0, 0, 0.03, 0.6, long * 0.65, 1, long, 0]})
			s.air(0.0, long, -8.0, {"a": [Score.LOW, 1.2], "gust": 24.0}, {"fa": 1300, "gust": 0.5, "gain": [0, 0, long * 0.5, 1, long, 0]})
			s.hit(long * 0.72, s.tones([[96, 26, 1.0], [160, 40, 0.6]]), 1.0, 1.0, 0.0, 0.004)
			s.ring(-3.0)
		"creak":
			var long := s.r(0.14, 0.26)
			s.take(long + 0.05, {"room": 0.12})
			s.air(0.0, long, 0.0, {"kind": Score.PULSES, "jitter": 0.10, "power": 0.6, "body": [[620, 90, 1.0], [1180, 140, 0.8], [2300, 260, 0.4]]}, {"rate": [0, s.r(45, 70), long, s.r(80, 130)], "dry": 0.2, "gain": [0, 0, long * 0.3, 1, long, 0]})


## Out of a bottle that is as high as a house.
static func cork(s: Score, _of: String) -> void:
	s.take(1.1, {"room": 0.4, "fade_out": 0.3})
	s.air(0.0, 0.16, -5.0, {"kind": Score.PULSES, "jitter": 0.12, "power": 0.7, "body": [[310, 60, 1.0], [560, 100, 0.7]]}, {"rate": [0, 50, 0.15, 210], "dry": 0.1, "gain": [0, 0, 0.13, 1, 0.155, 0]})
	s.hit(0.165, s.tones([[176, 17, 1.0], [262, 24, 0.7], [395, 40, 0.35]]), 1.0, 1.0, 0.0, 0.0008, 1.0, 5.5)
	s.ring(2.0)
	s.air(0.165, 0.05, 0.0, {"a": [Score.LOW, 1.0]}, {"fa": 1500, "gain": [0, 1, 0.008, 0.6, 0.045, 0]})
	s.air(0.19, 0.7, -9.0, {"a": [Score.BAND, 0.8], "gust": 26.0}, {"fa": [0, 380, 0.45, 2100, 0.68, 2600], "gust": 0.3, "gain": [0, 0.7, 0.1, 1, 0.68, 0]})


static func sack(s: Score, of: String) -> void:
	match of:
		"drop":
			s.take(0.7, {"room": 0.3})
			s.hit(0.0, s.tones([[s.near(68.0), 18, 1.0], [s.near(112.0), 28, 0.7]]), 1.0, 1.0, 0.0, 0.008)
			var wood := MakeMatter.tones(s, "wood", 1.0)
			for i in 6: s.hit(s.r(0.01, 0.22), wood, s.r(0.08, 0.3), s.r(0.7, 1.4), 1600.0, 0.001, 2.0)
			s.ring(0.0)
			s.air(0.0, 0.4, -7.0, {"a": [Score.LOW, 1.1], "gust": 22.0}, {"fa": 1500, "gust": 0.5, "gain": [0, 0, 0.012, 1, 0.1, 0.4, 0.38, 0]})
		"drag":
			var long := s.r(0.45, 0.65)
			s.take(long + 0.05, {"room": 0.2})
			s.air(0.0, long, 0.0, {"a": [Score.BAND, 0.7], "gust": 30.0}, {"fa": [0, 700, long * 0.5, 1300, long, 600], "gust": 0.5, "gain": [0, 0, long * 0.4, 1, long, 0]})
