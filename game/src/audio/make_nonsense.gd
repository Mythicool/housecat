class_name MakeNonsense
extends RefCounted
## What the nonsense sounds like (src/goat). Every one of them could be a real thing in this house, a bed spring, a wet sock on a floor board, a wooden bowl, only its timing comes from a cartoon.
## What rises and falls (boing_*, slip_whistle ...) is the throat of throat.gdshaderinc with "whistle": then it is a clean tone that can be bent as one likes, or a jaw harp when its pulses go through a mouth that moves.

const TONE := {"whistle": 1.0, "glide": 0.003, "jitter": 0.0, "shimmer": 0.0, "drift": 0.0, "vib": 0.0}
const TWANG := {"glide": 0.002, "mouth_glide": 0.003, "jitter": 0.004, "shimmer": 0.03, "drift": 0.0, "vib": 0.0, "w1": 60.0, "w2": 75.0, "w3": 120.0, "w4": 200.0, "dark": 90.0, "bright": 9000.0, "oq_tense": 0.3, "oq_soft": 0.5}


## A curve that swings around base and comes to rest: [time, value ...]. deep: share, hz: swings per second at the start, up: how much faster they get, calm: how quickly it is over
static func swing(base: Variant, deep: float, hz: float, long: float, up := 0.6, calm := 3.0, phase := 0.0) -> Array:
	var out := []
	var n := int(long * 90.0)
	for i in n + 1:
		var t := i * long / n
		var b: float = base if base is float else lerpf(base[0], base[1], t / long)
		out.append_array([t, b * (1.0 + deep * exp(-calm * t) * sin(TAU * hz * t * (1.0 + up * t / long) + phase))])
	return out


## The coils under a cover: many small springs that knock on each other, faster and weaker.
static func coils(s: Score, at: float, long: float, pitch: float, gap: float, db: float) -> void:
	var a := MakeMatter.tones(s, "metal", pitch)
	var b := MakeMatter.tones(s, "metal", pitch * 1.13)
	var t := at
	var i := 0
	while t < at + long:
		s.hit(t, a if i % 2 == 0 else b, exp(-3.4 * (t - at) / long) * s.r(0.6, 1.0), 1.0 + 0.06 * exp(-4.0 * (t - at)), 1500.0 * exp(-1.2 * (t - at)), 0.0012, 5.0)
		t += gap * s.near(1.0, 0.08)
		gap *= 1.006
		i += 1
	s.ring(db)


static func spring(s: Score, of: String) -> void:
	match of:
		"soft":                                  # a sofa: more cloth than spring
			s.take(0.75, {"room": 0.15})
			var p := s.near(118.0, 0.04)
			s.voice(0.012, 0.66, 0.0, TWANG, {"pitch": swing([p * 0.92, p * 1.25], 0.16, 8.5, 0.6), "voice": [0, 0, 0.012, 1, 0.15, 0.5, 0.45, 0.1, 0.6, 0], "tense": 0.35, "f1": swing([300.0, 520.0], 0.45, 8.5, 0.6), "f2": swing([800.0, 1300.0], 0.35, 8.5, 0.6), "f3": 2000, "f4": 3000})
			s.hit(0.0, MakeMatter.under(s, "fabric", 0.85), 1.0, 1.0, 400.0, 0.008)
			s.ring(2.0)
			coils(s, 0.02, 0.45, 0.42, 0.030, -11.0)
			s.air(0.0, 0.3, -2.0, {"a": [Score.LOW, 1.3], "gust": 26.0}, {"fa": [0, 1500, 0.28, 600], "gust": 0.4, "gain": [0, 0, 0.012, 1, 0.08, 0.35, 0.29, 0]})          # the cushion breathes out
		"big":                                   # a bed: the whole mattress sings after the cat
			s.take(1.25, {"room": 0.22})
			var p := s.near(78.0, 0.04)
			s.voice(0.015, 1.15, 0.0, TWANG, {"pitch": swing([p * 0.9, p * 1.5], 0.24, 6.2, 1.1, 0.9, 2.2), "voice": [0, 0, 0.015, 1, 0.3, 0.7, 0.8, 0.25, 1.1, 0], "tense": 0.55, "f1": swing([280.0, 620.0], 0.55, 6.2, 1.1, 0.9, 2.0), "f2": swing([760.0, 1700.0], 0.45, 6.2, 1.1, 0.9, 2.0), "f3": 2300, "f4": 3300})
			s.hit(0.0, s.tones([[42, 20, 1.0], [67, 26, 0.9], [104, 40, 0.5]]), 1.0, 1.0, 0.0, 0.01)
			s.ring(-1.0)
			coils(s, 0.01, 0.85, 0.30, 0.040, -6.0)
			coils(s, 0.03, 0.70, 0.47, 0.033, -14.0)
		"cucumber":                              # a cat goes straight up: quick, and it only goes up
			s.take(0.62, {"room": 0.2})
			var p := s.near(150.0, 0.04)
			s.voice(0.0, 0.55, 0.0, TWANG, {"pitch": swing([p, p * 2.6], 0.14, 13.0, 0.5, 0.8, 1.5), "voice": [0, 0, 0.006, 1, 0.3, 0.7, 0.5, 0], "tense": 0.6, "f1": swing([420.0, 1250.0], 0.4, 13.0, 0.5, 0.8, 1.5), "f2": swing([1100.0, 2700.0], 0.3, 13.0, 0.5, 0.8, 1.5), "f3": 3200, "f4": 4200})
			coils(s, 0.0, 0.32, 0.95, 0.022, -10.0)
		"bungee":                                # an elastic line is plucked. Its pitch says how tight it is
			s.take(0.55, {"room": 0.15})
			s.hit(0.001, s.tones([[196, 9, 1.0, 0.0], [393, 13, 0.7, 0.0], [591, 18, 0.5, 0.0], [789, 25, 0.35, 0.0], [990, 33, 0.25, 0.0], [1390, 48, 0.12, 0.0]]), 1.0, 1.0, 0.0, 0.0008, 1.0, -0.16)
			s.ring(0.0)
			s.air(0.0, 0.05, -14.0, {"a": [Score.BAND, 1.1]}, {"fa": 1500, "gain": [0, 1, 0.008, 0.4, 0.045, 0]})
		"wall":                                  # rubber bones against a wall
			s.take(0.36, {"room": 0.25})
			s.voice(0.0, 0.3, 0.0, TONE, {"pitch": [0, 210, 0.03, 330, 0.12, 392, 0.3, 380], "voice": [0, 0, 0.004, 1, 0.09, 0.5, 0.29, 0], "tense": 0.3})
			s.hit(0.0, MakeMatter.under(s, "plastic", 0.8), 1.0, 1.0, 900.0, 0.002)
			s.ring(-5.0)


static func toaster(s: Score, of: String) -> void:
	match of:
		"tick":                                  # the clockwork of a cheap timer
			s.take(0.09, {"room": 0.2})
			s.hit(0.0006, s.tones([[s.near(2450), 150, 1.0], [s.near(3700), 190, 0.7], [s.near(1180), 110, 0.6], [s.near(620), 120, 0.4], [s.near(6100), 300, 0.3]]), 1.0, 1.0, 0.0, 0.0001)
			s.ring(0.0)
			MakeHouse.click(s, 0.0, -6.0, 4200.0, 0.002)
		"lever":                                 # down, against a spring, and it stays
			s.take(0.34, {"room": 0.25})
			var tin := s.tones([[410, 40, 0.8], [760, 48, 1.0], [1320, 60, 0.8], [2250, 85, 0.5], [3600, 120, 0.3]])
			s.air(0.0, 0.12, -8.0, {"kind": Score.PULSES, "jitter": 0.1, "burst": 0.001, "click": 1.0, "a": [Score.BAND, 1.1]}, {"rate": [0, 90, 0.11, 260], "fa": 2100, "gain": [0, 0.2, 0.1, 1, 0.118, 0]})
			s.hit(0.12, tin, 1.0, 1.0, 0.0, 0.0003, 1.4)
			s.hit(0.137, tin, 0.4, 1.12, 0.0, 0.0002, 2.0)
			s.ring(0.0)
		"pop":                                   # the catch lets go, the spring throws, the crumbs rattle
			s.take(0.85, {"room": 0.3, "drive": 0.15})
			var tin := s.tones([[330, 24, 0.9], [545, 30, 1.0], [930, 38, 0.9], [1540, 52, 0.7], [2600, 75, 0.45], [4100, 110, 0.25]])
			MakeHouse.click(s, 0.0, 0.0, 3100.0, 0.006)                              # clack
			s.hit(0.0, tin, 0.7, 1.35, 0.0, 0.0002, 3.0)
			s.hit(0.045, tin, 1.0, 1.0, 0.0, 0.0002, 1.3)                              # and up against its stop
			s.hit(0.085, tin, 0.4, 0.9, 0.0, 0.0003, 1.3)
			s.ring(0.0)
			MakeHouse.click(s, 0.045, 2.0, 1900.0, 0.009)
			s.hit(0.045, MakeMatter.under(s, "metal", 0.7), 1.0, 1.0, 900.0, 0.001, 2.5)
			s.ring(-2.0)
			coils(s, 0.05, 0.40, 1.15, 0.021, -5.0)
			s.voice(0.05, 0.60, -8.0, TWANG, {"pitch": swing([210.0, 300.0], 0.18, 21.0, 0.55, 0.4, 4.0), "voice": [0, 0, 0.004, 1, 0.55, 0], "tense": 0.7, "f1": swing([700.0, 1000.0], 0.3, 21.0, 0.55, 0.4, 4.0), "f2": 2100, "f3": 3300, "f4": 4700})
			s.air(0.12, 0.5, -17.0, {"kind": Score.GRAINS, "burst": 0.001, "click": 1.0, "power": 2.0, "a": [Score.HIGH, 1.2]}, {"fa": 2500, "rate": [0, 260, 0.5, 20], "gain": [0, 1, 0.45, 0]})
		"ding":
			s.take(1.7, {"room": 0.25, "fade_out": 0.3})
			s.hit(0.0004, s.tones([[2093, 2.6, 1.0], [2096.5, 2.8, 0.5], [5650, 7.0, 0.35], [8900, 14.0, 0.18], [4190, 6.0, 0.12]]), 1.0, 1.0, 0.0, 0.0002)
			s.ring(0.0)
			MakeHouse.click(s, 0.0, -12.0, 5000.0, 0.002)


## Something quick goes through the air.
static func air(s: Score, of: String) -> void:
	match of:
		"flip":                                  # a small body turns over: up, and past
			var long := s.r(0.26, 0.32)
			s.take(long + 0.04, {"room": 0.1})
			s.air(0.0, long, 0.0, {"a": [Score.BAND, 0.85], "gust": 34.0}, {"fa": [0, 420, long * 0.45, 1750, long, 620], "gust": 0.25, "gain": [0, 0, long * 0.35, 1, long * 0.6, 0.6, long, 0]})
			s.air(0.0, long, -9.0, {"a": [Score.HIGH, 1.3], "gust": 40.0}, {"fa": 2600, "gust": 0.6, "gain": [0, 0, long * 0.42, 1, long * 0.9, 0]})
		"warp":                                  # the cat is not here any more: air falls into the hole
			s.take(0.42, {"room": 0.18})
			s.air(0.0, 0.17, -2.0, {"a": [Score.BAND, 0.7], "gust": 30.0}, {"fa": [0, 480, 0.1, 1900, 0.16, 5200], "gust": 0.2, "gain": [0, 0, 0.09, 0.6, 0.15, 1, 0.165, 0]})
			s.hit(0.163, s.tones([[s.near(178.0), 34, 1.0], [s.near(296.0), 60, 0.6], [s.near(1240.0), 210, 0.3]]), 1.0, 1.0, 0.0, 0.0015)
			s.ring(-1.0)
			s.air(0.17, 0.2, -13.0, {"a": [Score.HIGH, 1.2], "gust": 44.0}, {"fa": 3000, "gust": 0.6, "gain": [0, 0, 0.02, 1, 0.19, 0]})
		"cloth":                                 # a table cloth goes off like a whip
			s.take(0.5, {"room": 0.25})
			s.air(0.0, 0.24, -3.0, {"a": [Score.BAND, 1.0], "gust": 24.0}, {"fa": [0, 700, 0.2, 2800], "gust": 0.5, "gain": [0, 0, 0.17, 1, 0.23, 0]})
			s.air(0.2, 0.09, 0.0, {"a": [Score.HIGH, 1.2], "glide": 0.0003}, {"fa": 900, "gain": [0, 1, 0.006, 0.6, 0.03, 0.15, 0.085, 0]})
			s.hit(0.2, MakeMatter.under(s, "fabric", 2.0), 1.0, 1.0, 0.0, 0.001)
			s.ring(-6.0)


## Wet sock on dry wood. It squeals as long as it slips.
static func slip(s: Score, of: String) -> void:
	match of:
		"whistle":
			s.take(0.95, {"room": 0.25})
			var p := s.near(720.0, 0.05)
			var up := s.near(0.24, 0.08)
			var way := [0, p * 0.8, up * 0.5, p * 1.5, up, p * 2.35, up + 0.10, p * 2.5, up + 0.30, p * 1.75, up + 0.5, p * 1.0, 0.9, p * 0.62]
			var o := TONE.duplicate()
			o.merge({"whistle": 0.86, "jitter": 0.012, "drift": 0.012, "vib": 0.012, "vib_hz": 11.0, "breath_hz": 900.0}, true)
			s.voice(0.0, 0.92, 0.0, o, {"pitch": way, "voice": [0, 0, 0.03, 0.55, up, 1.0, up + 0.35, 0.8, 0.8, 0.35, 0.9, 0], "breath": 0.25, "tense": 0.5, "rough": 0.12, "f1": way, "f2": 2600, "f3": 3900, "f4": 5200, "wide": 2.0})
			s.air(0.0, 0.9, -13.0, {"a": [Score.BAND, 0.5], "gust": 38.0, "wobble": 0.1}, {"fa": way, "gust": 0.8, "gain": [0, 0, 0.02, 1, up, 0.7, 0.8, 0.3, 0.88, 0]})
			s.air(0.0, 0.3, -4.0, {"a": [Score.LOW, 1.2], "gust": 20.0}, {"fa": 1300, "gust": 0.5, "gain": [0, 0, 0.012, 1, 0.1, 0.4, 0.28, 0]})
			s.air(0.0, 0.2, -4.0, {"kind": Score.PULSES, "jitter": 0.12, "power": 0.6, "colour": 5000, "body": [[900, 120, 1.0], [1700, 170, 0.8], [2900, 260, 0.5]]}, {"rate": [0, 150, 0.08, 330, 0.19, 480], "dry": 0.2, "gain": [0, 0, 0.01, 1, 0.12, 0.7, 0.19, 0]})          # the wet wool takes hold and lets go
		"zing":                                  # wet soap leaves from under a paw
			s.take(0.55, {"room": 0.3})
			var p := s.near(1150.0, 0.08)
			var o := TONE.duplicate()
			o.merge({"whistle": 0.9, "jitter": 0.01}, true)
			s.voice(0.02, 0.4, 0.0, o, {"pitch": [0, p * 0.7, 0.05, p * 1.9, 0.14, p * 2.5, 0.38, p * 3.1], "voice": [0, 0, 0.012, 1, 0.1, 0.55, 0.37, 0], "tense": 0.4, "f1": 2400, "f2": 3300, "f3": 4600, "f4": 6000})
			s.air(0.0, 0.11, 0.0, {"kind": Score.PULSES, "jitter": 0.2, "power": 0.8, "body": [[520, 110, 1.0], [1100, 160, 0.9], [2300, 260, 0.5]]}, {"rate": [0, 95, 0.1, 420], "dry": 0.2, "gain": [0, 0, 0.006, 1, 0.1, 0]})          # squelch
			s.air(0.0, 0.07, -3.0, {"a": [Score.BAND, 0.8]}, {"fa": [0, 700, 0.06, 2600], "gain": [0, 0, 0.004, 1, 0.03, 0.4, 0.068, 0]})
			s.hit(0.0, s.tones([[260, 60, 1.0], [430, 80, 0.6]]), 1.0, 1.0, 0.0, 0.002, 1.0, 2.5)
			s.ring(-4.0)
			s.air(0.05, 0.42, -14.0, {"a": [Score.HIGH, 1.2], "gust": 30.0}, {"fa": 3200, "gust": 0.6, "gain": [0, 0, 0.03, 1, 0.4, 0]})
		"rug":                                   # wool over varnish. Loop
			s.take(2.6, {"loop": 0.4, "room": 0.15, "rumble": 40.0})
			s.air(0.0, 3.0, 0.0, {"a": [Score.BAND, 1.6], "gust": 15.0, "wobble": 0.15}, {"fa": 950, "gust": 0.4})
			s.air(0.0, 3.0, -5.0, {"kind": Score.GRAINS, "burst": 0.002, "power": 1.6, "a": [Score.BAND, 1.2], "gust": 9.0}, {"fa": 2600, "rate": 900, "gust": 0.4})
			s.air(0.0, 3.0, -8.0, {"a": [Score.LOW, 1.3], "gust": 7.0}, {"fa": 170, "gust": 0.5})


## Hard heads and soft bodies.
static func knock(s: Score, of: String) -> void:
	match of:
		"bonk":                                  # a wooden bowl, or a head
			s.take(0.45, {"room": 0.3})
			var p := s.near(1.0, 0.05)
			s.hit(0.0006, s.tones([[392 * p, 26, 1.0], [398 * p, 30, 0.5], [842 * p, 44, 0.65], [1390 * p, 70, 0.4], [2140 * p, 110, 0.25], [196 * p, 40, 0.3]]), 1.0, 1.0, 0.0, 0.0004)
			s.ring(0.0)
			MakeMatter.touch(s, 0.0, [1900, 1.2, 0.004, -8.0])
			s.hit(0.0, MakeMatter.under(s, "wood", 0.8), 1.0, 1.0, 500.0, 0.002)
			s.hit(0.0, MakeMatter.under(s, "skin", 0.9), 0.8, 1.0, 500.0, 0.002)
			s.ring(-3.5)
		"flop":                                  # four kilograms of cat let go of all their bones
			s.take(0.55, {"room": 0.2})
			s.hit(0.004, MakeMatter.under(s, "skin", 0.62), 1.0, 1.0, 260.0, 0.009, 0.7)          # the belly
			s.hit(0.004, MakeMatter.under(s, "wood", 0.7), 0.5, 1.0, 300.0, 0.006)
			s.hit(s.r(0.07, 0.09), MakeMatter.under(s, "skin", 0.9), 0.55, 1.0, 400.0, 0.008)
			s.hit(s.r(0.16, 0.20), MakeMatter.under(s, "skin", 1.3), 0.3, 1.0, 500.0, 0.005)
			s.ring(0.0)
			s.air(0.0, 0.34, -11.0, {"a": [Score.BAND, 1.4], "gust": 22.0}, {"fa": 1100, "gust": 0.6, "gain": [0, 0, 0.015, 1, 0.08, 0.5, 0.16, 0.5, 0.33, 0]})
			s.voice(0.02, 0.16, -15.0, MakeMeow.CAT, {"pitch": [0, 420, 0.15, 300], "voice": [0, 0, 0.02, 0.4, 0.14, 0], "breath": [0, 0, 0.02, 1.5, 0.15, 0], "tense": 0.2, "f1": 700, "f2": 1700, "f3": 4400, "f4": 6900})          # and some air
		"heavy":                                 # forty kilograms on four small paws
			s.take(0.95, {"room": 0.4, "drive": 0.2})
			s.hit(0.003, s.tones([[36, 9, 1.0], [54, 12, 1.0], [83, 18, 0.8], [131, 30, 0.5], [214, 50, 0.3]]), 1.0, 1.0, 0.0, 0.004)
			s.ring(0.0)
			s.hit(0.003, MakeMatter.under(s, "wood", 0.8), 1.0, 1.0, 1000.0, 0.002)
			s.ring(-3.0)
			var cups := MakeMatter.tones(s, "glass", 1.3)
			for i in 5: s.hit(0.05 + i * s.near(0.045, 0.2), cups, 0.5 * pow(0.7, i), s.near(1.0, 0.03), 0.0, 0.0002, 2.0)          # everything on the shelves answers
			s.ring(-13.0)
			s.air(0.12, 0.6, -15.0, {"kind": Score.PULSES, "jitter": 0.16, "power": 0.6, "colour": 5000, "body": [[610, 90, 0.7], [1130, 110, 1.0], [1870, 140, 0.8], [2900, 190, 0.5]]}, {"rate": [0, 62, 0.2, 118, 0.5, 74], "dry": 0.04, "gain": [0, 0, 0.08, 1, 0.45, 0]})
		"hoof":                                  # three in the morning: one paw of a small cat
			s.take(0.42, {"room": 0.3, "drive": 0.1})
			var p := s.near(1.0, 0.05)
			s.hit(0.002, s.tones([[74 * p, 20, 1.0], [118 * p, 28, 0.9], [236 * p, 42, 0.7], [430 * p, 62, 0.8], [715 * p, 90, 0.55], [1180 * p, 150, 0.25]]), 1.0, 1.0, 0.0, 0.0008)
			s.ring(0.0)
			s.hit(0.002, MakeMatter.under(s, "wood", 0.9), 1.0, 1.0, 1200.0, 0.0015)
			s.ring(-2.0)
			s.hit(0.034, MakeMatter.under(s, "wood", 1.3), 0.35, 1.1, 0.0, 0.001)          # the board answers
			s.ring(-8.0)
		"kick":                                  # paws push off from the edge of a table
			s.take(0.3, {"room": 0.25})
			s.hit(0.002, MakeMatter.under(s, "wood", 1.3), 1.0, 1.0, 1400.0, 0.001)
			s.ring(0.0)
			s.air(0.0, 0.14, -5.0, {"kind": Score.GRAINS, "burst": 0.0009, "click": 1.0, "power": 1.6, "a": [Score.BAND, 1.1]}, {"fa": 3000, "rate": 420, "gain": [0, 1, 0.13, 0]})
		"pour":                                  # a cat runs into a bowl like dough
			s.take(1.1, {"room": 0.3})
			s.air(0.0, 1.0, 0.0, {"a": [Score.LOW, 1.2], "gust": 9.0}, {"fa": [0, 500, 0.5, 1100, 1.0, 1900], "gust": 0.5, "gain": [0, 0, 0.1, 0.7, 0.6, 1, 0.98, 0]})
			for i in 9: s.hit(0.05 + i * 0.1 * s.near(1.0, 0.1), s.tones([[s.near(170.0 + i * 24.0, 0.08), 30, 1.0]]), s.r(0.5, 1.0), 1.0, 0.0, 0.006, 1.0, 3.0)
			s.ring(-6.0)
			s.hit(1.0, MakeMatter.tones(s, "ceramic", 0.55), 0.5, 1.0, 0.0, 0.0006)
			s.ring(-10.0)


static func spark(s: Score, of: String) -> void:
	match of:
		"zap":                                   # the longest spark a jumper ever made
			s.take(0.5, {"room": 0.2, "drive": 0.8})
			s.air(0.0, 0.03, 0.0, {"a": [Score.HIGH, 1.2], "glide": 0.0002}, {"fa": 1700, "gain": [0, 1, 0.002, 0.7, 0.01, 0.15, 0.028, 0]})
			s.air(0.004, 0.36, -5.0, {"kind": Score.PULSES, "jitter": 0.35, "power": 1.2, "burst": 0.0012, "click": 1.0, "a": [Score.BAND, 0.9], "body": [[1450, 260, 1.0], [2900, 330, 0.8], [5200, 460, 0.6]]}, {"rate": [0, 300, 0.1, 170, 0.34, 48], "fa": [0, 4600, 0.3, 2200], "body": 0.5, "gain": [0, 1, 0.05, 0.6, 0.12, 0.2, 0.3, 0]})
		"crackle":                               # one thing sticks to the fur
			s.take(0.2, {"room": 0.1})
			for i in s.rng.randi_range(3, 5): MakeHouse.click(s, s.r(0.0, 0.13), s.r(-8.0, 0.0), s.r(3500.0, 7500.0), 0.0012)
			s.air(0.0, 0.17, -9.0, {"kind": Score.GRAINS, "power": 2.6, "burst": 0.0006, "a": [Score.HIGH, 1.2]}, {"fa": 3200, "rate": 170, "gain": [0, 1, 0.16, 0]})
			s.hit(0.0, s.tones([[1244, 40, 1.0], [2489, 60, 0.4]]), 1.0, 1.0, 0.0, 0.0006)          # a small tone, so that one hears it climb
			s.ring(-9.0)
		"balloon":                               # pop. What is left flutters down
			s.take(0.4, {"room": 0.45, "drive": 0.9})
			s.air(0.0, 0.05, 0.0, {"a": [Score.LOW, 1.1], "glide": 0.0002}, {"fa": 6500, "gain": [0, 1, 0.002, 0.8, 0.012, 0.2, 0.045, 0]})
			s.hit(0.0, s.tones([[290, 48, 1.0], [720, 80, 0.7], [1650, 130, 0.4]]), 1.0, 1.0, 0.0, 0.0002)
			s.ring(-3.0)
			s.air(0.03, 0.3, -20.0, {"a": [Score.BAND, 1.0], "gust": 45.0}, {"fa": 1800, "gust": 0.9, "gain": [0, 1, 0.28, 0]})
		"party":                                 # a confetti cannon: a cork, and paper that rains
			s.take(1.4, {"room": 0.4, "drive": 0.7})
			s.air(0.0, 0.16, 0.0, {"a": [Score.LOW, 1.1], "glide": 0.0003}, {"fa": [0, 5200, 0.05, 1500, 0.15, 500], "gain": [0, 1, 0.006, 0.8, 0.04, 0.3, 0.15, 0]})
			s.hit(0.0, s.tones([[72, 18, 1.0], [118, 26, 0.9], [205, 42, 0.6], [520, 80, 0.3]]), 1.0, 1.0, 0.0, 0.0006)
			s.ring(-1.0)
			s.air(0.08, 1.25, -15.0, {"kind": Score.GRAINS, "burst": 0.003, "power": 1.6, "a": [Score.HIGH, 1.2]}, {"fa": 2400, "rate": [0, 900, 0.5, 380, 1.2, 40], "gain": [0, 0, 0.05, 1, 0.6, 0.5, 1.22, 0]})


## The cat breathes in and the whole house hears it: a meow three octaves too deep, and the rooms answer one after the other.
static func sonic(s: Score, _of: String) -> void:
	s.take(2.3, {"room": 1.0, "drive": 0.7, "rumble": 22.0, "fade_out": 0.4})
	var deep := {"w1": 60.0, "w2": 85.0, "w3": 130.0, "w4": 210.0, "f5": 3600.0, "w5": 300.0, "f6": 5000.0, "w6": 420.0, "dark": 260.0, "bright": 7000.0, "nose_hz": 210.0, "hole_hz": 390.0, "jitter": 0.012, "shimmer": 0.12, "drift": 0.02, "trill_hz": 17.0, "breath_hz": 300.0}
	var p := s.near(92.0, 0.03)
	var one := func(at: float, long: float, db: float, bright: float) -> void:
		s.voice(at, long, db, deep, {"pitch": [0, p * 0.7, long * 0.12, p * 0.95, long * 0.4, p * 1.42, long * 0.6, p * 1.3, long, p * 0.55], "voice": [0, 0, long * 0.06, 0.7, long * 0.35, 1, long * 0.7, 0.85, long, 0], "tense": 0.95, "rough": 0.42, "breath": 0.35,
			"f1": [0, 190, long * 0.2, 330 * bright, long * 0.42, 720 * bright, long * 0.7, 560 * bright, long, 240], "f2": [0, 900, long * 0.2, 1500 * bright, long * 0.42, 1200 * bright, long * 0.7, 900 * bright, long, 620], "f3": 2300 * bright, "f4": 3200 * bright, "wide": 1.1})
	one.call(0.0, 0.95, 0.0, 1.0)
	one.call(0.42, 0.9, -13.0, 0.8)              # from the hall
	one.call(0.86, 0.95, -20.0, 0.65)             # and from upstairs, where nobody lives
	s.hit(0.02, s.tones([[31, 5, 1.0], [47, 7, 0.9], [71, 10, 0.6]]), 1.0, 1.0, 0.0, 0.02)
	s.ring(-4.0)
	s.air(0.0, 1.1, -7.0, {"a": [Score.LOW, 1.2], "gust": 13.0}, {"fa": [0, 300, 0.25, 1900, 1.0, 250], "gust": 0.4, "gain": [0, 0, 0.12, 1, 0.5, 0.5, 1.05, 0]})
	var panes := MakeMatter.tones(s, "glass", 1.1)
	for i in 14: s.hit(0.14 + i * s.near(0.062, 0.25), panes, 0.6 * pow(0.86, i), s.near(1.0, 0.04), 0.0, 0.0002, 1.6)
	s.ring(-10.0)


## Tones of the charms and of the small machines.
static func tone(s: Score, of: String) -> void:
	match of:
		"toast":                                 # physics does not know what to do. Loop, its pitch rises with the turning
			s.take(3.0, {"loop": 0.5, "room": 0.12, "rumble": 40.0})
			var l := []
			for f: Array in [[110, 0.8], [111.33, 0.6], [220, 1.0], [222.67, 0.8], [330, 0.45], [334, 0.4], [441.33, 0.25], [660, 0.12], [664, 0.12]]: l.append([f[0], 0.0, f[1]])          # pairs that beat: it wobbles
			s.hit(0.0, s.tones(l), 1.0, 1.0, 0.0, 0.01)
			s.ring(0.0)
			s.air(0.0, 3.5, -13.0, {"a": [Score.BAND, 0.8], "beat": 4.0}, {"fa": 520, "beat": 0.9})          # the slice goes round
		"dot":                                   # a small lamp that means it
			s.take(0.12, {"room": 0.1})
			s.voice(0.0, 0.1, 0.0, TONE, {"pitch": [0, 1500, 0.02, 2350, 0.09, 2300], "voice": [0, 0, 0.003, 1, 0.05, 0.5, 0.09, 0], "tense": 0.2})
			MakeHouse.click(s, 0.0, -14.0, 3800.0, 0.002)
		"bell":                                  # one of the nine lost bells. Clear, old, and a little sad. Its pitch is one tone of the chord
			s.take(3.2, {"room": 0.45, "fade_out": 0.6})
			s.hit(0.0008, s.tones([[1567.98, 1.8, 1.0], [1571.0, 1.9, 0.6], [3140.0, 3.0, 0.45], [4280.0, 4.0, 0.35], [6350.0, 7.0, 0.2], [784.0, 2.4, 0.3]]), 1.0, 1.0, 0.0, 0.0004)
			s.ring(0.0)
			var pea := s.tones([[2890, 14, 0.8], [4310, 17, 1.0], [5980, 21, 0.8], [7900, 28, 0.5]])          # the pea in it
			for i in 7: s.hit(0.03 + i * 0.045 + s.r(0.0, 0.03), pea, pow(0.72, i) * s.r(0.6, 1.0), s.near(1.0, 0.02), 0.0, 0.0001)
			s.ring(-9.0)
			MakeHouse.click(s, 0.0, -18.0, 4500.0, 0.002)
			s.air(0.0, 0.8, -26.0, {"kind": Score.GRAINS, "burst": 0.001, "power": 2.0, "a": [Score.HIGH, 1.2]}, {"fa": 5000, "rate": [0, 300, 0.7, 20], "gain": [0, 1, 0.75, 0]})          # dust
		"gong":                                  # it begins low, then the high tones wake up
			s.take(5.5, {"room": 0.6, "fade_out": 1.5})
			var low := []
			for f: float in [58.0, 87.5, 131.0, 146.0, 197.0, 233.0, 297.0, 352.0]: low.append([s.near(f, 0.01), 0.55 + f * 0.0012, exp(-f / 240.0) * s.r(0.7, 1.0)])
			s.hit(0.0, s.tones(low), 1.0, 1.0, 0.0, 0.006)
			s.ring(0.0)
			var high := []
			for i in 46: high.append([370.0 * pow(11.0, (i + s.r(0.0, 1.0)) / 46.0), s.r(0.9, 1.9), s.r(0.2, 1.0)])
			s.hit(0.0, s.tones(high), 1.0, 1.0, 1700.0, 0.35)
			s.ring(-8.0)
			s.hit(0.0, MakeMatter.under(s, "fabric", 0.8), 1.0, 1.0, 0.0, 0.004)
			s.ring(-7.0)
		"chime", "understood":                   # the loudspeaker listens, then it is sure
			var notes := [659.3, 987.8] if of == "chime" else [987.8, 880.0, 1318.5]
			s.take(1.0, {"room": 0.12, "fade_out": 0.2})
			for i in notes.size(): s.hit(0.002 + i * 0.13, s.tones([[notes[i], 5.5, 1.0, 0.0], [notes[i] * 2.0, 9.0, 0.22, 0.0], [notes[i] * 3.0, 14.0, 0.06, 0.0]]), 0.8, 1.0, 0.0, 0.012)
			s.ring(0.0)
		"fly":                                   # its wings beat two hundred times a second, and it never flies straight. Loop
			s.take(5.0, {"loop": 0.5, "room": 0.1, "rumble": 90.0})
			var rate := []
			var loud := []
			for i in 23:
				rate.append_array([i * 0.25, s.near(196.0, 0.09)])
				loud.append_array([i * 0.25, s.r(0.4, 1.0)])
			s.air(0.0, 5.5, 0.0, {"kind": Score.PULSES, "jitter": 0.015, "power": 0.2, "colour": 3800, "body": [[590, 130, 0.8], [1180, 200, 1.0], [2400, 320, 0.5]]}, {"rate": rate, "dry": 0.6, "body": 0.6, "gain": loud})
		"beep":                                  # the robot. Played higher each time
			s.take(0.17, {"room": 0.2})
			s.air(0.0, 0.15, 0.0, {"kind": Score.PULSES, "jitter": 0.0, "power": 0.0, "colour": 4500, "body": [[1660, 90, 1.0], [2490, 120, 0.5]]}, {"rate": 830, "body": 0.8, "dry": 0.5, "gain": [0, 0, 0.004, 1, 0.12, 0.9, 0.148, 0]})


static func robot(s: Score, _of: String) -> void:          # its motor at three times the speed, and it means it. Loop
	s.take(3.2, {"loop": 0.5, "room": 0.2, "rumble": 60.0, "drive": 0.5})
	s.air(0.0, 3.7, 0.0, {"kind": Score.PULSES, "jitter": 0.012, "power": 0.3, "colour": 5200, "wobble": 0.02, "gust": 5.0, "body": [[610, 60, 0.7], [1500, 90, 1.0], [2980, 130, 0.7], [4300, 190, 0.4]]}, {"rate": 217, "dry": 0.5, "body": 0.7, "gust": 0.25})
	s.air(0.0, 3.7, -5.0, {"a": [Score.BAND, 1.0], "gust": 6.0, "beat": 7.0}, {"fa": 2300, "gust": 0.2, "beat": 0.35})
	s.air(0.0, 3.7, -8.0, {"kind": Score.PULSES, "jitter": 0.2, "power": 0.8, "burst": 0.006, "click": 0.5, "a": [Score.BAND, 1.2]}, {"rate": 27, "fa": 3100})          # the brush whips
	s.voice(0.0, 3.7, -8.0, TWANG, {"pitch": 108.5, "voice": 1.0, "tense": 0.9, "rough": 0.3, "f1": 520, "f2": 1250, "f3": 2500, "f4": 3700})


static func furniture(s: Score, of: String) -> void:
	match of:
		"lamp":                                  # a cord and a hook carry more than they were bought for
			var long := s.r(0.5, 0.66)
			s.take(long + 0.1, {"room": 0.3})
			var a := s.r(330.0, 390.0)
			s.air(0.0, long, 0.0, {"kind": Score.PULSES, "jitter": 0.035, "power": 0.35, "colour": 7500, "wobble": 0.05, "body": [[1310, 45, 0.8], [2050, 52, 1.0], [3160, 70, 0.8], [4860, 95, 0.55], [7000, 150, 0.3]]},
				{"rate": [0, a, long * 0.45, a * 2.2, long, a * 1.3], "dry": 0.05, "gain": [0, 0, 0.03, 0.7, long * 0.45, 1, long, 0]})
			s.hit(0.0, MakeMatter.tones(s, "metal", 1.4), 0.4, 1.0, 0.0, 0.001, 3.0)
			s.ring(-16.0)
		"whirr":                                 # an office chair turns. Loop
			s.take(2.4, {"loop": 0.4, "room": 0.15, "rumble": 50.0})
			s.air(0.0, 2.8, 0.0, {"a": [Score.BAND, 1.5], "beat": 2.5}, {"fa": 800, "beat": 0.45})
			s.air(0.0, 2.8, -6.0, {"kind": Score.PULSES, "jitter": 0.06, "power": 0.4, "colour": 2600, "body": [[310, 60, 0.8], [760, 80, 1.0], [1700, 120, 0.5]]}, {"rate": 42, "dry": 0.2})
		"roll":                                  # its castors on the boards
			var long := s.r(0.5, 0.62)
			s.take(long + 0.05, {"room": 0.2})
			s.air(0.0, long, 0.0, {"kind": Score.PULSES, "jitter": 0.25, "power": 0.9, "burst": 0.0012, "click": 0.6, "a": [Score.LOW, 1.2], "body": [[150, 55, 1.0], [330, 70, 0.8], [710, 100, 0.5]]}, {"rate": [0, 60, 0.12, 95, long, 26], "fa": 2300, "gain": [0, 0, 0.03, 1, long * 0.6, 0.5, long, 0]})
			s.air(0.0, long, -4.0, {"a": [Score.LOW, 1.3], "gust": 18.0}, {"fa": 420, "gust": 0.5, "gain": [0, 0, 0.05, 1, long, 0]})
		"sled":                                  # one stroke, and the cardboard goes over the boards
			var long := s.r(0.42, 0.55)
			s.take(long + 0.05, {"room": 0.2})
			s.air(0.0, long, 0.0, {"a": [Score.BAND, 1.1], "gust": 23.0, "body": [[180, 60, 1.0], [340, 80, 0.8], [720, 120, 0.4]]}, {"fa": [0, 900, 0.1, 1700, long, 800], "gust": 0.35, "body": 0.7, "gain": [0, 0, 0.05, 1, long * 0.5, 0.5, long, 0]})
			s.air(0.0, long, -7.0, {"kind": Score.GRAINS, "burst": 0.0014, "click": 1.0, "power": 1.8, "a": [Score.BAND, 1.2]}, {"fa": 1500, "rate": 330, "gain": [0, 0, 0.04, 1, long, 0]})


## The paper strip counts.
static func count(s: Score, of: String) -> void:
	match of:
		"tick":                                  # a pencil ticks something off, with a tone, because it climbs
			s.take(0.28, {"room": 0.12})
			s.hit(0.0006, s.tones([[523.25, 38, 1.0, 0.0], [527, 44, 0.4], [1417, 75, 0.45], [2610, 120, 0.3], [262, 60, 0.35]]), 1.0, 1.0, 0.0, 0.0004)          # one small bar of wood
			s.ring(0.0)
			s.air(0.0, 0.06, -11.0, {"a": [Score.BAND, 1.1], "gust": 60.0}, {"fa": 3800, "gust": 0.5, "gain": [0, 0.4, 0.01, 1, 0.055, 0]})
		"bank":                                  # the stamp comes down, and a bell of a till a moment later
			s.take(1.3, {"room": 0.2, "fade_out": 0.3})
			s.hit(0.003, MakeMatter.under(s, "wood", 0.9), 1.0, 1.0, 1500.0, 0.001)
			s.ring(0.0)
			s.air(0.0, 0.05, -7.0, {"a": [Score.LOW, 1.1]}, {"fa": 2300, "gain": [0, 1, 0.01, 0.4, 0.045, 0]})
			s.hit(0.11, s.tones([[1568, 3.4, 1.0], [1571, 3.6, 0.5], [4240, 9, 0.35], [6700, 16, 0.15]]), 1.0, 1.0, 0.0, 0.0002)
			s.ring(-6.0)
		"record":                                # three bars of the xylophone and a till that opens
			s.take(1.9, {"room": 0.25, "fade_out": 0.4})
			for i in 5:
				var f: float = [523.25, 659.26, 783.99, 1046.5, 1318.5][i]
				var at: float = [0.0, 0.09, 0.18, 0.30, 0.30][i]
				s.hit(at, s.tones([[f, 8.0 if i > 2 else 17.0, 1.0, 0.0], [f * 4.0, 34, 0.3, 0.0], [f * 3.0, 30, 0.2, 0.0]]), 1.0, 1.0, 0.0, 0.0004)
			s.ring(0.0)
			s.hit(0.44, s.tones([[2093, 2.6, 1.0], [2097, 2.8, 0.6], [5650, 8, 0.3]]), 1.0, 1.0, 0.0, 0.0003)
			s.ring(-7.0)
			s.air(0.40, 0.3, -14.0, {"kind": Score.GRAINS, "burst": 0.001, "click": 1.0, "power": 2.0, "a": [Score.BAND, 1.1]}, {"fa": 3600, "rate": 240, "gain": [0, 1, 0.28, 0]})


## Eight cats in the dark, all round, each with its own breath: in is a little higher and shorter than out. Loop
static func crowd(s: Score, _of: String) -> void:
	s.take(8.0, {"loop": 0.8, "room": 0.5, "rumble": 24.0})
	for i in 4:
		var hz := s.r(21.0, 30.0)
		var body := [[s.r(58, 80), 40, 0.7], [s.r(130, 190), 55, 1.0], [s.r(260, 360), 80, 0.7], [s.r(520, 760), 120, 0.4]]
		var breath := s.r(0.72, 0.95)
		var gain := [0, 0.0]
		var rate := [0, hz]
		var t := s.r(0.02, 0.9)
		var is_in := i % 2 == 0
		while t < 8.7:
			var long := breath * (0.85 if is_in else 1.1)
			var strong := 0.4 if is_in else 1.0          # breathing in is quieter: only so one hears that they breathe
			gain.append_array([t, 0.02, t + long * 0.25, strong, t + long * 0.55, strong * 0.7, t + long * 0.85, 0.0])
			rate.append_array([t, hz * (1.12 if is_in else 0.95), t + long * 0.94, hz * (1.16 if is_in else 0.92)])
			t += long + 0.03
			is_in = not is_in
		s.air(0.0, 8.8, s.r(-8.0, 0.0) if i > 1 else 1.0, {"kind": Score.PULSES, "jitter": 0.08, "power": 0.35, "colour": 1500, "burst": 0.007, "body": body}, {"rate": rate, "dry": 0.4, "body": 0.8, "gain": gain}, true)


## Plastic film: a bubble gives up, a label comes off, a label is pressed on.
static func stick(s: Score, of: String) -> void:
	match of:
		"bubble":                                # a tiny drum skin that breaks, and the air behind it
			s.take(0.16, {"room": 0.18, "drive": 0.15})
			var f := s.near(610.0, 0.16)
			s.hit(0.0006, s.tones([[f, 95, 1.0], [f * 1.9, 130, 0.6], [f * 3.4, 190, 0.35], [f * 0.42, 70, 0.7]]), 1.0, 1.0, 0.0, 0.0003, 1.0, -0.22)
			s.ring(0.0)
			s.air(0.0, 0.022, -2.0, {"a": [Score.HIGH, 1.2]}, {"fa": 3400, "gain": [0, 1, 0.004, 0.5, 0.021, 0]})
			s.air(0.012, 0.09, -15.0, {"kind": Score.GRAINS, "burst": 0.0004, "click": 1.0, "power": 3.0, "a": [Score.HIGH, 1.2]}, {"fa": 3000, "rate": 260, "gain": [0, 1, 0.085, 0]})
		"peel":                                  # it comes off in small jerks that get faster
			s.take(0.34, {"room": 0.15})
			s.air(0.0, 0.28, 0.0, {"kind": Score.GRAINS, "burst": 0.0011, "click": 1.0, "power": 1.2, "a": [Score.BAND, 1.3]}, {"fa": [0, 1500, 0.27, 3600], "rate": [0, 90, 0.27, 520], "gain": [0, 0.3, 0.02, 0.8, 0.24, 1, 0.275, 0]})
			s.air(0.0, 0.28, -9.0, {"a": [Score.HIGH, 1.1], "gust": 50.0}, {"fa": 4200, "gust": 0.7, "gain": [0, 0, 0.05, 0.7, 0.27, 0]})
		"press":
			s.take(0.14, {"room": 0.12})
			s.hit(0.001, MakeMatter.under(s, "paper", 1.1), 1.0, 1.0, 1400.0, 0.002)
			s.ring(0.0)
			s.air(0.004, 0.05, -8.0, {"a": [Score.HIGH, 1.1]}, {"fa": 2600, "gain": [0, 1, 0.045, 0]})


## Sixty-two centimetres of thick rubber with nothing in it but good intentions.
static func rubber(s: Score, of: String) -> void:
	match of:
		"boing":                                 # hollow: the air inside rings longer than the skin
			s.take(0.95, {"room": 0.3, "fade_out": 0.2})
			var p := s.near(1.0, 0.05)
			s.hit(0.0, s.tones([[66 * p, 17, 1.0], [97 * p, 11, 0.8], [181 * p, 7.5, 0.75], [268 * p, 7, 0.6], [351 * p, 8, 0.42], [437 * p, 9, 0.3], [604 * p, 12, 0.18]]), 1.0, 1.0, 1500.0, 0.004, 1.0, 0.10)
			s.ring(0.0)
			s.voice(0.006, 0.7, -5.0, TWANG, {"pitch": swing([96.0 * p, 150.0 * p], 0.2, 7.5, 0.65, 0.7, 2.6), "voice": [0, 0, 0.01, 1, 0.2, 0.5, 0.6, 0.05, 0.68, 0], "tense": 0.3, "f1": swing([260.0, 460.0], 0.5, 7.5, 0.65, 0.7, 2.2), "f2": swing([700.0, 1100.0], 0.4, 7.5, 0.65, 0.7, 2.2), "f3": 1900, "f4": 2900})
			s.air(0.0, 0.05, -9.0, {"a": [Score.BAND, 1.0]}, {"fa": 1700, "gain": [0, 1, 0.01, 0.4, 0.045, 0]})
		"hiss":                                  # one claw, and it shuts again
			var long := s.r(0.36, 0.5)
			s.take(long + 0.06, {"room": 0.15})
			s.hit(0.0, s.tones([[420, 60, 1.0], [880, 80, 0.7]]), 1.0, 1.0, 0.0, 0.0006)
			s.ring(-7.0)
			s.air(0.004, long, 0.0, {"a": [Score.HIGH, 1.6], "gust": 40.0}, {"fa": [0, 2600, long, 5200], "gust": 0.35, "gain": [0, 0, 0.006, 1, long * 0.5, 0.55, long, 0]})
			s.air(0.02, long, -9.0, {"a": [Score.BAND, 7.0]}, {"fa": [0, 3900, long, 6100], "gain": [0, 0, 0.03, 1, long, 0]})
		"jet":                                   # the lips of the hole flap. Everybody knows this sound. Loop, higher the smaller the ball
			s.take(2.6, {"loop": 0.4, "room": 0.2, "rumble": 40.0, "drive": 0.5})
			var rate := []
			for i in 31: rate.append_array([i * 0.1, s.near(88.0 + 15.0 * sin(i * 1.3), 0.12)])
			s.air(0.0, 3.0, 0.0, {"kind": Score.PULSES, "jitter": 0.09, "power": 0.4, "colour": 3000, "body": [[240, 90, 0.9], [560, 120, 1.0], [1250, 190, 0.8], [2600, 330, 0.4]]}, {"rate": rate, "dry": 0.35, "body": 0.9})
			s.air(0.0, 3.0, -3.0, {"a": [Score.HIGH, 1.1], "gust": 22.0}, {"fa": 2100, "gust": 0.5})
			s.air(0.0, 3.0, -8.0, {"a": [Score.BAND, 1.0], "gust": 6.0}, {"fa": 480, "gust": 0.5})
		"pump":                                  # down: the air goes in. Up: the small valve wheezes
			s.take(0.75, {"room": 0.2})
			s.air(0.0, 0.3, 0.0, {"a": [Score.BAND, 1.5]}, {"fa": [0, 620, 0.26, 2300], "gain": [0, 0, 0.03, 0.8, 0.22, 1, 0.29, 0]})
			s.hit(0.28, MakeMatter.under(s, "plastic", 0.8), 1.0, 1.0, 1300.0, 0.002)
			s.ring(-5.0)
			s.air(0.40, 0.28, -6.0, {"kind": Score.PULSES, "jitter": 0.05, "power": 0.4, "colour": 5000, "body": [[900, 60, 1.0], [1900, 90, 0.7]]}, {"rate": [0, 360, 0.26, 540], "dry": 0.1, "gain": [0, 0, 0.05, 1, 0.27, 0]})
			s.air(0.40, 0.3, -5.0, {"a": [Score.BAND, 1.2]}, {"fa": [0, 1900, 0.28, 900], "gain": [0, 0, 0.05, 1, 0.29, 0]})
		"skin":                                  # what is left of it comes down on something
			s.take(0.6, {"room": 0.25})
			s.hit(0.0, MakeMatter.under(s, "fabric", 0.8), 1.0, 1.0, 700.0, 0.006)
			s.hit(0.10, MakeMatter.under(s, "plastic", 1.2), 0.5, 1.0, 900.0, 0.004)
			s.ring(0.0)
			s.air(0.0, 0.16, -2.0, {"kind": Score.PULSES, "jitter": 0.3, "power": 0.8, "body": [[330, 90, 1.0], [780, 140, 0.8], [1700, 240, 0.4]]}, {"rate": [0, 160, 0.15, 40], "dry": 0.3, "gain": [0, 0, 0.005, 1, 0.15, 0]})
			s.air(0.18, 0.38, -13.0, {"a": [Score.BAND, 4.0]}, {"fa": [0, 1500, 0.36, 620], "gain": [0, 0, 0.05, 1, 0.37, 0]})          # its last breath


## The toilet has had enough.
static func pipes(s: Score, of: String) -> void:
	match of:
		"rumble":                                # 2.8 seconds, and it only gets worse
			s.take(2.9, {"room": 0.35, "rumble": 22.0})
			var up := [0, 0.05, 0.6, 0.25, 1.6, 0.55, 2.7, 1.0, 2.88, 0.7]
			s.air(0.0, 2.88, 0.0, {"a": [Score.LOW, 2.2], "gust": 11.0}, {"fa": [0, 60, 2.8, 170], "gust": 0.7, "gain": up})
			s.air(0.0, 2.88, -4.0, {"kind": Score.PULSES, "jitter": 0.35, "power": 1.2, "burst": 0.02, "body": [[83, 30, 1.0], [141, 40, 0.9], [236, 60, 0.7], [410, 90, 0.4]]}, {"rate": [0, 5, 2.8, 24], "dry": 0.1, "gain": up})          # bubbles that are too big
			var pipe := s.tones([[196, 9, 1.0], [311, 12, 0.7], [523, 15, 0.6], [871, 22, 0.35], [1410, 30, 0.2]])
			var t := 0.35
			while t < 2.8:
				s.hit(t, pipe, 0.3 + 0.7 * t / 2.8, s.near(1.0, 0.05), 1800.0, 0.0008)
				t += lerpf(0.5, 0.09, t / 2.8) * s.near(1.0, 0.25)
			s.ring(-7.0)
			s.voice(1.0, 1.85, -9.0, TONE, {"pitch": [0, 95, 1.8, 240], "voice": [0, 0, 0.6, 0.4, 1.7, 1, 1.84, 0], "tense": 0.7, "rough": 0.4, "f1": 330, "f2": 760})
		"geyser":                                # up, the roof gets wet, and it all comes down again
			s.take(3.0, {"room": 0.4, "fade_out": 0.5, "drive": 0.3})
			s.hit(0.0, s.tones([[46, 9, 1.0], [71, 11, 0.9], [118, 16, 0.6]]), 1.0, 1.0, 0.0, 0.006, 1.0, 0.4)
			s.ring(1.0)
			s.air(0.0, 1.75, 0.0, {"a": [Score.BAND, 0.7], "gust": 18.0}, {"fa": [0, 500, 0.12, 1900, 1.2, 1500, 1.7, 700], "gust": 0.35, "gain": [0, 0, 0.02, 1, 1.1, 0.75, 1.72, 0]})
			s.air(0.0, 1.6, -5.0, {"a": [Score.HIGH, 1.0], "gust": 30.0}, {"fa": 3600, "gust": 0.4, "gain": [0, 0, 0.04, 1, 1.0, 0.7, 1.58, 0]})
			s.air(0.28, 2.6, -5.0, {"kind": Score.PULSES, "jitter": 0.6, "power": 1.6, "burst": 0.01, "body": [[620, 70, 0.8], [1180, 110, 1.0], [2100, 190, 0.6]]}, {"rate": [0, 60, 1.2, 130, 2.5, 9], "dry": 0.25, "gain": [0, 0, 0.2, 0.6, 1.1, 1, 2.55, 0]})
			s.air(1.0, 0.9, -6.0, {"a": [Score.LOW, 1.2], "gust": 14.0}, {"fa": 900, "gust": 0.6, "gain": [0, 0, 0.12, 1, 0.88, 0]})
		"plunger":                               # it lets go
			s.take(0.42, {"room": 0.3})
			var p := s.near(150.0, 0.06)
			s.voice(0.0, 0.2, 0.0, TONE, {"pitch": [0, p, 0.07, p * 1.8, 0.18, p * 4.2], "voice": [0, 0, 0.02, 1, 0.1, 0.6, 0.19, 0], "tense": 0.3, "f1": [0, 300, 0.18, 1100], "f2": [0, 800, 0.18, 2200]})
			s.hit(0.045, s.tones([[210, 26, 1.0], [370, 34, 0.7], [610, 48, 0.4]]), 1.0, 1.0, 0.0, 0.001, 1.0, 0.9)
			s.ring(-2.0)
			s.air(0.0, 0.12, -5.0, {"kind": Score.PULSES, "jitter": 0.25, "power": 0.8, "body": [[480, 110, 1.0], [1050, 160, 0.8]]}, {"rate": [0, 60, 0.11, 300], "dry": 0.2, "gain": [0, 0, 0.01, 1, 0.115, 0]})
