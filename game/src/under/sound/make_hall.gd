extends RefCounted
## The hall itself: air under a sky of boards, wood that settles, dust that runs. Written like the recipes in src/audio, see Score.

## The boards of the sky are 3.2 m wide. Their tones lie an octave below those of a door.
const BEAM := [[41, 9, 0.16], [66, 12, 0.36], [103, 16, 0.72], [167, 24, 1.0], [262, 36, 0.85], [408, 54, 0.60], [655, 82, 0.36], [1080, 130, 0.18]]


static func air(s: Score, of: String) -> void:
	match of:
		"low":                                   # a room so large that its silence has a weight. Loop
			s.take(15.0, {"loop": 2.5, "rumble": 32.0})
			s.air(0.0, 17.5, 0.0, {"a": [Score.LOW, 1.3], "gust": 0.17, "wobble": 0.4}, {"fa": 135, "gust": 0.30})
			s.air(0.0, 17.5, -5.0, {"a": [Score.BAND, 0.8], "gust": 0.12, "wobble": 0.3, "body": [[88, 5, 0.8], [131, 6, 1.0], [196, 8, 0.6], [277, 11, 0.4]]}, {"fa": 210, "gust": 0.45, "dry": 0.7, "body": 0.10})
			s.air(0.0, 17.5, -13.0, {"a": [Score.BAND, 1.1], "gust": 0.21, "wobble": 0.5}, {"fa": 520, "gust": 0.55})
			s.air(0.0, 17.5, -25.0, {"a": [Score.BAND, 1.4], "gust": 0.4}, {"fa": 2100, "gust": 0.5})
		"draft":                                 # what comes through a crack in the sky: not a whistle, only the wish to be one. Loop
			s.take(11.0, {"loop": 2.0, "rumble": 90.0})
			s.air(0.0, 13.0, 0.0, {"a": [Score.BAND, 0.30], "gust": 0.23, "wobble": 0.28}, {"fa": 470, "gust": 0.75})
			s.air(0.0, 13.0, -6.0, {"a": [Score.BAND, 0.22], "gust": 0.31, "wobble": 0.2}, {"fa": 745, "gust": 0.85})
			s.air(0.0, 13.0, -7.0, {"a": [Score.LOW, 1.2], "gust": 0.2}, {"fa": 900, "gust": 0.5})


static func wood(s: Score, of: String) -> void:
	match of:
		"settle":                                # one beam gives way by a hair, and sometimes the next one answers
			s.take(1.9, {"room": 0.6, "fade_out": 0.3})
			var high := s.r(0.75, 1.35)
			s.hit(0.004, MakeMatter.thick(s, BEAM, high), 1.0, 1.0, 800.0, 0.0022)
			if s.turn % 2 == 1:
				s.hit(s.r(0.16, 0.42), MakeMatter.thick(s, BEAM, high * 1.12), 0.45, 1.0, 700.0, 0.0025)
				if s.turn > 2: s.hit(s.r(0.55, 0.80), MakeMatter.thick(s, BEAM, high * 0.94), 0.28, 1.0, 600.0, 0.003)
			s.ring(0.0)
			MakeHouse.click(s, 0.003, -19.0, 950.0, 0.006)
		"groan":                                 # slow friction between two boards as long as a street
			var long := s.r(2.2, 3.2)
			s.take(long + 0.9, {"room": 0.6, "fade_out": 0.6})
			var a := s.r(17.0, 24.0)
			var gain := [0, 0, 0.25, 0.5, long * 0.35, 1.0, long * 0.55, 0.35, long * 0.75, 0.75, long, 0]
			s.air(0.0, long, 0.0, {"kind": Score.PULSES, "jitter": 0.16, "power": 0.5, "colour": 1500, "gust": 4.0, "wobble": 0.15,
				"body": [[s.near(97), 13, 0.7], [s.near(158), 17, 1.0], [s.near(251), 23, 0.9], [s.near(389), 31, 0.7], [s.near(566), 44, 0.45], [s.near(840), 65, 0.25]]},
				{"rate": [0, a, long * 0.3, a * 1.9, long * 0.55, a * 1.4, long * 0.75, a * 2.2, long, a * 0.8], "gust": 0.5, "dry": 0.02, "gain": gain})
			s.air(0.0, long, -17.0, {"a": [Score.BAND, 0.9], "gust": 7.0}, {"fa": 430, "gust": 0.6, "gain": gain})


static func dust(s: Score, of: String) -> void:
	match of:
		"trickle":                               # a little of forty years comes loose somewhere and runs down
			var long := s.r(1.8, 3.2)
			s.take(long + 0.2, {"room": 0.35, "fade_out": 0.3})
			var most := s.r(260.0, 520.0)
			s.air(0.0, long, 0.0, {"kind": Score.GRAINS, "burst": 0.0011, "power": 2.6, "a": [Score.BAND, 0.9], "gust": 5.0, "wobble": 0.4},
				{"fa": [0, 2900, long, 1900], "rate": [0, 30, long * 0.2, most, long * 0.5, most * 0.45, long, 8], "gust": 0.5, "gain": [0, 0, 0.12, 1, long * 0.5, 0.5, long, 0]})
			s.air(0.0, long * 0.8, -10.0, {"a": [Score.BAND, 1.2], "gust": 6.0}, {"fa": 1500, "gust": 0.5, "gain": [0, 0, 0.3, 1, long * 0.75, 0]})
			for i in s.rng.randi_range(1, 4): s.hit(s.r(0.1, long * 0.9), MakeMatter.thick(s, [[310, 60, 1.0], [560, 90, 0.6], [980, 140, 0.3]], s.r(0.8, 1.6), 2), s.r(0.3, 1.0), 1.0, 1300.0, 0.001)          # a crumb that was larger
			s.ring(-7.0)
		"ting":                                  # one cup against its neighbour, up in the cliffs, for no reason
			s.take(1.7, {"room": 0.5, "fade_out": 0.4})
			var f := s.near(720.0, 0.25)
			var set_ := s.tones([[f, 5.0, 1.0], [f * 1.004, 5.4, 0.6], [f * 2.31, 8.5, 0.55], [f * 4.12, 16, 0.25], [f * 6.3, 30, 0.10]])
			s.hit(0.003, set_, 1.0, 1.0, 3500.0, 0.0006)
			if s.turn % 2 == 0: s.hit(s.r(0.10, 0.17), set_, 0.35, 1.002, 2500.0, 0.0008)
			s.ring(0.0)
		"coins":                                 # the sea of coins finds a better place to lie
			s.take(1.9, {"room": 0.4, "fade_out": 0.3})
			var t := 0.01
			for i in s.rng.randi_range(5, 10):
				var f := s.r(620.0, 1500.0)
				s.hit(t, s.tones([[f, 9, 1.0], [f * 1.63, 13, 0.7], [f * 2.71, 20, 0.45], [f * 4.2, 34, 0.2]]), s.r(0.2, 1.0) * pow(0.87, i), 1.0, 4000.0, 0.0004)
				t += s.r(0.03, 0.20)
			s.ring(0.0)
			s.air(0.0, 1.2, -15.0, {"kind": Score.GRAINS, "burst": 0.002, "power": 2.0, "a": [Score.BAND, 0.7]}, {"fa": 2300, "rate": [0, 160, 1.1, 10], "gain": [0, 1, 1.15, 0]})
