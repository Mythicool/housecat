class_name MakeReplay
extends RefCounted
## The pet cameras and their films on the television (src/goat/replay).


static func tv(s: Score, of: String) -> void:
	match of:
		"hiss":                                  # no picture for a moment: noise with the hum of the net below it
			s.take(0.36, {"room": 0.2})
			s.air(0.0, 0.31, 0.0, {"a": [Score.HIGH, 0.8], "gust": 40.0}, {"fa": 1500, "gust": 0.25, "gain": [0, 0, 0.004, 1, 0.29, 0.9, 0.305, 0]})
			s.air(0.0, 0.31, -7.0, {"kind": Score.PULSES, "jitter": 0.02, "power": 1.4, "body": [[240, 60, 1.0], [980, 200, 0.7]]}, {"rate": 100.0, "dry": 0.3, "gain": [0, 0, 0.004, 1, 0.29, 0.8, 0.305, 0]})
			s.hit(0.002, s.tones([[90, 30, 1.0], [310, 60, 0.6]]), 0.8, 1.0, 1500.0, 0.0006)
			s.ring(-4.0)
		"zoom":                                  # a hard step nearer
			s.take(0.13, {"room": 0.12})
			s.hit(0.0, s.tones([[1240, 55, 1.0], [2480, 80, 0.4]]), 1.0, 1.0, 0.0, 0.0015)
			s.ring(0.0)
		"beep":                                  # it has seen something
			s.take(0.30, {"room": 0.2})
			s.hit(0.0, s.tones([[2093, 40, 1.0], [4186, 70, 0.2]]), 0.8, 1.0, 0.0, 0.002)
			s.hit(0.085, s.tones([[2637, 32, 1.0], [5274, 60, 0.2]]), 1.0, 1.0, 0.0, 0.002)
			s.ring(0.0)
