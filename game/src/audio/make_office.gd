class_name MakeOffice
extends RefCounted
## The office (src/goat/office): a copier that takes a picture of a cat, and people in a small loudspeaker who like it. Voices of people are Voice.say, only what has no words is here.

const FAR := {"w1": 110.0, "w2": 150.0, "f5": 4100.0, "f6": 5200.0, "jitter": 0.012, "shimmer": 0.08, "dark": 330.0, "bright": 3000.0}


static func copier(s: Score, of: String) -> void:
	match of:
		"scan":                                  # a small motor pulls the light along, and a click at each end
			s.take(1.0, {"room": 0.18})
			var f := s.near(118.0, 0.02)
			s.hit(0.004, MakeMatter.under(s, "plastic", 0.8), 0.6, 1.0, 2200.0, 0.001)
			s.hit(0.86, MakeMatter.under(s, "plastic", 0.7), 0.9, 1.0, 1800.0, 0.001)
			s.ring(-6.0)
			s.air(0.03, 0.84, 0.0, {"kind": Score.PULSES, "jitter": 0.006, "power": 0.1, "body": [[470, 60, 1.0], [940, 90, 0.7], [1900, 150, 0.6], [3100, 240, 0.35]]}, {"rate": [0, f * 0.6, 0.08, f, 0.76, f * 1.03, 0.84, f * 0.5], "dry": 0.04, "gain": [0, 0, 0.05, 1, 0.78, 1, 0.84, 0]})
			s.air(0.03, 0.82, -9.0, {"a": [Score.BAND, 0.8]}, {"fa": [0, 2600, 0.8, 3300], "gain": [0, 0, 0.1, 0.7, 0.75, 0.8, 0.82, 0]})
		"sheet":                                 # rollers, and a sheet that leaves them in a hurry
			s.take(0.42, {"room": 0.18})
			s.air(0.0, 0.17, -2.0, {"kind": Score.PULSES, "jitter": 0.03, "power": 0.2, "body": [[330, 70, 1.0], [760, 120, 0.8], [1500, 200, 0.4]]}, {"rate": [0, 90, 0.15, 210], "dry": 0.05, "gain": [0, 0, 0.02, 1, 0.13, 0.8, 0.165, 0]})
			s.air(0.10, 0.28, 0.0, {"a": [Score.BAND, 1.2], "gust": 38.0}, {"fa": [0, 3600, 0.25, 1500], "gust": 0.8, "gain": [0, 0, 0.03, 1, 0.09, 0.5, 0.27, 0]})
		"jam":                                   # something inside goes round that should not, faster and faster, and then it gives up. Six seconds
			s.take(6.2, {"room": 0.25, "drive": 0.35, "fade_out": 0.1})
			var body := [[210, 50, 1.0], [420, 70, 0.9], [980, 120, 0.6], [2300, 220, 0.5]]
			s.air(0.0, 5.9, 0.0, {"kind": Score.PULSES, "jitter": 0.10, "power": 0.5, "body": body}, {"rate": [0, 24, 0.6, 60, 4.4, 118, 5.0, 60, 5.85, 9], "dry": 0.1, "gain": [0, 0, 0.1, 0.9, 4.6, 1, 5.7, 0.6, 5.9, 0]})
			s.air(0.2, 4.8, -8.0, {"a": [Score.BAND, 0.35], "gust": 7.0}, {"fa": [0, 900, 4.0, 2300, 4.7, 700], "gust": 0.6, "gain": [0, 0, 0.5, 0.7, 4.0, 1, 4.75, 0]})
			for i in 7: s.hit(0.3 + i * 0.62 + s.r(0.0, 0.1), MakeMatter.under(s, "plastic", s.r(1.1, 1.5)), s.r(0.5, 1.0), s.r(0.8, 1.1), 1400.0, 0.002)
			s.ring(-3.0)


## A computer that wants something.
static func tone(s: Score, of: String) -> void:
	match of:
		"ring":                                  # somebody wants to see you. Two rounds
			s.take(2.3, {"room": 0.12})
			for round_ in 2:
				for i in 4:
					var hz: float = [659.3, 830.6, 987.8, 830.6][i]
					s.hit(0.01 + round_ * 1.12 + i * 0.16, s.tones([[hz, 7, 1.0], [hz * 2.0, 12, 0.35], [hz * 3.01, 20, 0.12]]), 1.0, 1.0, 0.0, 0.006)
			s.ring(0.0)
		"join":
			s.take(0.7, {"room": 0.12})
			for i in 2: s.hit(0.004 + i * 0.13, s.tones([[[587.3, 880.0][i], 9, 1.0], [[587.3, 880.0][i] * 2.0, 16, 0.3]]), 1.0, 1.0, 0.0, 0.005)
			s.ring(0.0)
		"leave":
			s.take(0.8, {"room": 0.12})
			for i in 2: s.hit(0.004 + i * 0.15, s.tones([[[784.0, 493.9][i], 8, 1.0], [[784.0, 493.9][i] * 2.0, 15, 0.25]]), 1.0, 1.0, 0.0, 0.005)
			s.ring(0.0)
		"mute":
			s.take(0.3, {"room": 0.1})
			for i in 2: s.hit(0.002 + i * 0.07, s.tones([[[523.3, 392.0][i], 26, 1.0]]), 1.0, 1.0, 0.0, 0.003)
			s.ring(0.0)
		"hand":
			s.take(0.5, {"room": 0.1})
			s.hit(0.002, s.tones([[1174.7, 13, 1.0], [2349.0, 22, 0.3]]), 1.0, 1.0, 0.0, 0.004)
			s.ring(0.0)
		"fanfare":                               # a brass section that fits into a laptop
			s.take(2.3, {"room": 0.35})
			for n: Array in [[0.0, 0.13, 523.3], [0.16, 0.13, 523.3], [0.32, 0.13, 523.3], [0.48, 0.45, 698.5], [0.95, 0.22, 587.3], [1.2, 0.9, 880.0]]:
				for v: Array in [[1.0, 0.0], [0.7492, -4.0], [0.5, -5.0]]:
					var hz: float = n[2] * v[0]
					s.air(n[0], n[1] + 0.05, v[1], {"kind": Score.PULSES, "power": 0.02, "jitter": 0.002, "body": [[hz, 90, 1.0], [hz * 2.0, 130, 0.9], [hz * 3.0, 180, 0.7], [hz * 4.0, 240, 0.5]]}, {"rate": hz, "dry": 0.05, "gain": [0, 0, 0.025, 1, n[1] * 0.7, 0.85, n[1] + 0.04, 0]})


## People in a small loudspeaker, all at once.
static func people(s: Score, of: String) -> void:
	match of:
		"applause":
			s.take(3.3, {"room": 0.3, "rumble": 320.0, "fade_out": 0.2})
			for k in 6:                          # everybody claps at a speed of their own
				var gap := s.r(0.17, 0.27)
				var t := s.r(0.0, 0.25)
				var tone_ := s.r(0.8, 1.35)
				var stop := s.r(2.2, 3.1)
				while t < stop:
					s.air(t, 0.05, s.r(-5.0, 0.0) - 5.0 * smoothstep(1.9, 3.1, t), {"a": [Score.BAND, 1.0], "body": [[760 * tone_, 220, 0.8], [1350 * tone_, 280, 1.0], [2300 * tone_, 400, 0.6]]}, {"fa": 1900 * tone_, "gain": [0, 1, 0.004, 0.5, 0.014, 0.1, 0.045, 0], "dry": 0.8, "body": 0.5})
					t += gap * s.near(1.0, 0.08)
		"aww":                                   # it goes up, it stays, it falls: the sound of work that stops
			s.take(1.9, {"room": 0.25, "rumble": 280.0})
			for k in 5:
				var p: float = [205.0, 262.0, 330.0, 392.0, 247.0][k] * s.near(1.0, 0.03)
				var t := s.r(0.0, 0.16)
				var l := s.r(1.2, 1.55)
				var big := s.r(0.94, 1.12)
				s.voice(t, l, s.r(-4.0, 0.0), FAR, {"pitch": [0, p * 0.86, 0.22, p * 1.10, 0.5, p * 1.04, l, p * 0.70], "voice": [0, 0, 0.07, 0.9, l * 0.65, 0.8, l - 0.02, 0], "breath": 0.35, "tense": 0.35,
					"f1": [0, 760 * big, 0.5, 700 * big, l, 520 * big], "f2": [0, 1180 * big, 0.5, 1000 * big, l, 880 * big], "f3": 2600, "f4": 3500})
		"ooh":                                   # six people have seen it
			s.take(0.95, {"room": 0.25, "rumble": 280.0})
			for k in 5:
				var p: float = [190.0, 300.0, 380.0, 240.0, 330.0][k] * s.near(1.0, 0.04)
				s.voice(s.r(0.0, 0.10), 0.7, s.r(-4.0, 0.0), FAR, {"pitch": [0, p * 1.25, 0.12, p * 1.5, 0.68, p], "voice": [0, 0, 0.04, 1, 0.45, 0.7, 0.68, 0], "breath": 0.7, "tense": 0.4, "f1": [0, 420, 0.3, 480], "f2": [0, 900, 0.3, 980], "f3": 2500, "f4": 3400})
		"munch":                                 # crisps, beside an open microphone
			s.take(1.5, {"room": 0.08, "rumble": 200.0})
			for i in 4:
				var t := 0.02 + i * s.near(0.34, 0.1)
				s.air(t, 0.16, -2.0 * i, {"kind": Score.GRAINS, "burst": 0.0016, "click": 1.0, "power": 2.0, "body": [[900, 300, 1.0], [2100, 420, 0.9], [3700, 700, 0.5]]}, {"rate": [0, 420, 0.05, 260, 0.15, 60], "dry": 0.6, "gain": [0, 0, 0.01, 1, 0.06, 0.6, 0.155, 0]})


## The dog of a colleague. Small room, small loudspeaker, big heart.
static func dog(s: Score, of: String) -> void:
	match of:
		"woof":
			s.take(0.85, {"room": 0.2, "rumble": 240.0})
			for i in 1 + s.turn % 2:
				var p := s.near(330.0, 0.05)
				s.voice(0.01 + i * 0.34, 0.22, -1.0 * i, {"w1": 130.0, "w2": 170.0, "f5": 4100.0, "f6": 5200.0, "jitter": 0.03, "shimmer": 0.2, "dark": 600.0, "bright": 2600.0}, {"pitch": [0, p * 0.7, 0.04, p, 0.13, p * 0.8, 0.21, p * 0.5], "voice": [0, 0, 0.010, 1, 0.12, 0.7, 0.21, 0], "breath": 0.6, "tense": 0.6, "rough": 0.7,
					"f1": [0, 480, 0.05, 900, 0.2, 520], "f2": [0, 1100, 0.05, 1450, 0.2, 950], "f3": 2500, "f4": 3400})
		"whine":
			s.take(0.9, {"room": 0.2, "rumble": 300.0})
			var p := s.near(820.0, 0.05)
			s.voice(0.0, 0.8, 0.0, FAR, {"pitch": [0, p * 0.8, 0.2, p * 1.15, 0.45, p, 0.78, p * 0.62], "voice": [0, 0, 0.05, 0.7, 0.6, 0.6, 0.78, 0], "breath": 0.3, "tense": 0.3, "nose": 0.7, "f1": 420, "f2": 1500, "f3": 2600, "f4": 3500})
