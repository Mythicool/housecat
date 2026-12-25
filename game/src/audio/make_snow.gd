class_name MakeSnow
extends RefCounted
## Behind the glass door (src/goat/porch): a ball of snow that rolls and grows, how it bursts, and ice.


static func ball(s: Score, of: String) -> void:
	match of:
		"roll":                                  # cold snow is pressed together: it creaks, and the weight rumbles below. Loop
			s.take(2.8, {"loop": 0.4, "room": 0.12, "rumble": 38.0})
			var rate := []
			var creak := []
			for i in 33:                         # one side of the ball is always heavier than the other
				var turn := 0.5 + 0.5 * sin(i * 0.1 * TAU / 0.4)
				rate.append_array([i * 0.1, lerpf(90.0, 420.0, turn) * s.r(0.7, 1.3)])
				creak.append_array([i * 0.1, lerpf(0.15, 1.0, turn * turn) * s.r(0.5, 1.2)])
			s.air(0.0, 3.2, 0.0, {"kind": Score.GRAINS, "burst": 0.0030, "power": 1.7, "a": [Score.BAND, 0.8]}, {"fa": 1250, "rate": rate})
			s.air(0.0, 3.2, -1.0, {"a": [Score.LOW, 1.3], "beat": 2.5, "gust": 9.0}, {"fa": 240, "beat": 0.55, "gust": 0.45})
			s.air(0.0, 3.2, -7.0, {"kind": Score.PULSES, "jitter": 0.24, "power": 1.0, "body": [[560, 120, 0.8], [1050, 190, 1.0], [1900, 300, 0.5]]}, {"rate": 74, "dry": 0.1, "gain": creak})
			s.air(0.0, 3.2, -15.0, {"kind": Score.GRAINS, "burst": 0.0008, "power": 1.4, "a": [Score.HIGH, 1.0]}, {"fa": 4200, "rate": 160})
		"burst":                                 # a pillow full of powder. First the weight, then the cloud, then everything comes down
			s.take(1.5, {"room": 0.3, "fade_out": 0.3})
			s.hit(0.004, s.tones([[s.near(58.0), 14, 1.0], [s.near(96.0), 20, 0.8], [s.near(171.0), 34, 0.45]]), 1.0, 1.0, 380.0, 0.006)
			s.ring(-1.0)
			s.air(0.0, 0.55, 0.0, {"a": [Score.LOW, 1.1], "gust": 22.0}, {"fa": [0, 3200, 0.05, 1700, 0.5, 500], "gust": 0.4, "gain": [0, 0, 0.012, 1, 0.09, 0.45, 0.53, 0]})
			s.air(0.03, 0.5, -5.0, {"kind": Score.GRAINS, "burst": 0.0035, "power": 1.6, "a": [Score.BAND, 0.8]}, {"fa": [0, 1700, 0.45, 900], "rate": [0, 700, 0.2, 260, 0.48, 60], "gain": [0, 1, 0.5, 0]})
			s.air(0.32, 1.1, -13.0, {"kind": Score.GRAINS, "burst": 0.0016, "power": 2.1, "a": [Score.BAND, 0.9]}, {"fa": 1500, "rate": [0, 80, 0.25, 210, 1.05, 14], "gain": [0, 0, 0.12, 1, 1.05, 0]})


## Thin ice is a bad glass: it rings high and stops at once.
static func ice(s: Score, of: String) -> void:
	var f := s.near(2350.0, 0.22)
	var set_ := s.tones([[f, 34, 1.0], [f * 1.94, 52, 0.7], [f * 2.71, 66, 0.5], [f * 4.05, 95, 0.3]])
	match of:
		"ring":
			s.take(0.45, {"room": 0.12})
			s.hit(0.001, set_, 1.0, 1.0, 9000.0, 0.0002)
			s.ring(0.0)
			s.air(0.0, 0.012, -14.0, {"a": [Score.HIGH, 1.0]}, {"fa": 3800, "gain": [0, 1, 0.011, 0]})
		"note":                                  # the row under the bench: one clean tone (E6) that hangs in the cold air
			s.take(1.3, {"room": 0.22})
			s.hit(0.001, s.tones([[1318.5, 9, 1.0], [1318.5 * 2.76, 20, 0.45], [1318.5 * 5.40, 44, 0.22]]), 1.0, 1.0, 9000.0, 0.0002)
			s.ring(0.0)
			s.air(0.0, 0.010, -18.0, {"a": [Score.HIGH, 1.0]}, {"fa": 4200, "gain": [0, 1, 0.009, 0]})
		"break":
			s.take(0.9, {"room": 0.14})
			s.air(0.0, 0.03, -5.0, {"a": [Score.HIGH, 0.9]}, {"fa": 2400, "gain": [0, 0, 0.001, 1, 0.028, 0]})
			s.hit(0.001, set_, 1.0, 1.0, 0.0, 0.0001)
			var t := 0.03
			for i in 9:
				var g := s.near(3400.0, 0.4)
				s.hit(t, s.tones([[g, 60, 1.0], [g * 1.7, 84, 0.6], [g * 2.9, 120, 0.3]]), s.r(0.15, 0.55) * (1.0 - i * 0.07), 1.0, 12000.0, 0.0001)
				t += s.r(0.015, 0.09)
			s.ring(0.0)
			s.air(0.02, 0.6, -20.0, {"kind": Score.GRAINS, "burst": 0.0007, "power": 1.8, "a": [Score.HIGH, 1.1]}, {"fa": 4800, "rate": [0, 420, 0.55, 20], "gain": [0, 1, 0.58, 0]})
