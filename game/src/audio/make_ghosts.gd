class_name MakeGhosts
extends RefCounted
## What nobody will believe (src/goat/ghosts): something runs on plaster, knocks from the inside of a wall, and is caught, and is nothing.


static func walls(s: Score, of: String) -> void:
	match of:
		"patter":                                # many small dry feet on old plaster, always two together, a short run that begins and ends in a hurry
			s.take(0.42, {"room": 0.18})
			var dry := s.tones([[s.near(640.0), 190, 0.7], [s.near(1130.0), 240, 1.0], [s.near(1870.0), 320, 0.7], [s.near(2900.0), 430, 0.35]])
			var t := 0.004
			var n := s.rng.randi_range(8, 11)
			for i in n:
				var strong := sin(PI * (i + 0.8) / (n + 0.6)) * (1.0 if i % 2 == 0 else 0.6)
				s.hit(t, dry, strong * s.r(0.7, 1.0), s.near(1.0 if i % 2 == 0 else 1.16, 0.06), 5200.0, 0.0003)
				MakeHouse.click(s, t, linear_to_db(0.22 * strong), 3300.0, 0.0022)
				t += (0.022 if i % 2 == 0 else 0.041) * s.near(1.0, 0.16)
			s.ring(0.0)
			s.air(0.0, 0.40, -21.0, {"kind": Score.GRAINS, "burst": 0.0009, "power": 1.9, "a": [Score.BAND, 0.9]}, {"fa": 2600, "rate": [0, 60, 0.15, 240, 0.38, 30], "gain": [0, 0, 0.05, 1, 0.38, 0]})          # and what they loosen
		"knock":                                 # a knuckle on the other side of the plaster. Between the studs the wall is a drum
			s.take(0.55, {"room": 0.4})
			s.hit(0.003, MakeMatter.thick(s, [[104, 24, 0.9], [176, 30, 1.0], [287, 44, 0.75], [455, 68, 0.45], [760, 110, 0.2]], 1.0, 3), 1.0, 1.0, 900.0, 0.0016)
			s.hit(0.004, s.tones([[s.near(131.0, 0.03), 17, 1.0]]), 0.7, 1.0, 0.0, 0.003)
			s.ring(0.0)
			MakeHouse.touch_(s, 0.002, -13.0)
			s.air(0.05, 0.4, -27.0, {"kind": Score.GRAINS, "burst": 0.0012, "power": 2.2, "a": [Score.BAND, 1.0]}, {"fa": 1900, "rate": [0, 170, 0.35, 14], "gain": [0, 1, 0.38, 0]})
		"nothing":                               # two paws close around it, and it is not there: a small bubble of air goes flat
			s.take(0.42, {"room": 0.16})
			s.air(0.0, 0.13, -3.0, {"a": [Score.BAND, 0.8], "gust": 30.0}, {"fa": [0, 700, 0.03, 1900, 0.12, 500], "gust": 0.3, "gain": [0, 0, 0.008, 1, 0.05, 0.4, 0.125, 0]})
			var f := s.near(310.0, 0.08)
			s.hit(0.018, s.tones([[f, 26, 1.0, 0.0], [f * 2.02, 44, 0.35, 0.0]]), 0.9, 1.0, 0.0, 0.002, 1.0, 5.5)
			s.hit(0.125, s.tones([[f * 1.9, 42, 1.0, 0.0]]), 0.35, 1.0, 0.0, 0.001, 1.0, 7.0)
			s.ring(-1.0)
