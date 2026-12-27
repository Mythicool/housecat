extends RefCounted
## The machines of the Under: a metronome like a wardrobe, a brass scale, records like dance floors, copper pipes, a bridge of pegs.

## A box of thin wood, 2 m high: its walls hum below, its front claps above.
## The synthesizer weighs layers as the ear does: a layer below 80 Hz at -5 dB takes all the room a sample has, and small loudspeakers then play nothing. So what is deep is written far lower than it seems to need.
const BOX := [[58, 8, 0.22], [87, 10, 0.42], [131, 13, 0.75], [203, 18, 1.0], [318, 26, 0.95], [486, 40, 0.75], [760, 62, 0.52], [1240, 100, 0.32], [2050, 170, 0.16]]


## Wood on wood, slow and with a chest. Tock is the other wall of the same box: a little lower, a little shorter.
static func clock(s: Score, of: String) -> void:
	if of == "work":                             # the wheels inside, for whoever puts an ear to the case. Loop
		s.take(4.0, {"loop": 0.5, "room": 0.4, "rumble": 60.0})
		s.air(0.0, 4.5, 0.0, {"kind": Score.PULSES, "jitter": 0.04, "power": 0.5, "body": [[640, 90, 0.7], [1180, 130, 1.0], [2100, 190, 0.6], [310, 60, 0.5]]}, {"rate": 11.0, "dry": 0.05})
		s.air(0.0, 4.5, -8.0, {"kind": Score.PULSES, "jitter": 0.10, "power": 0.8, "body": [[190, 30, 1.0], [410, 50, 0.6]]}, {"rate": 2.75, "dry": 0.0})
		s.air(0.0, 4.5, -16.0, {"a": [Score.BAND, 0.7], "beat": 2.75, "gust": 3.0}, {"fa": 900, "beat": 0.5, "gust": 0.4})
		return
	var is_tick := of == "tick"
	s.take(1.9, {"room": 0.45, "fade_out": 0.5, "drive": 0.10})
	var high := 1.0 if is_tick else 0.84
	var arrive := 0.045                          # the pawl slides off its tooth before the wood gets the blow
	s.hit(0.004, s.tones([[s.near(1730.0 * high, 0.02), 75, 1.0], [s.near(2810.0 * high, 0.02), 95, 0.7], [s.near(4300.0, 0.03), 140, 0.4]]), 1.0, 1.0, 0.0, 0.0004)
	s.ring(-17.0)
	s.hit(arrive, MakeMatter.thick(s, BOX, high, 4, 0.06), 1.0, 1.0, 2600.0, 0.0012)
	s.hit(arrive + s.r(0.026, 0.034), MakeMatter.thick(s, BOX, high * 1.05, 3, 0.06), 0.30, 1.0, 900.0, 0.002)
	s.ring(0.0)
	MakeMatter.rough(s, arrive, BOX.slice(2, 8), -6.0, 2200.0, 0.02, high)
	s.hit(arrive, s.tones([[46.0 * high, 4.2, 1.0, 0.0], [69.5 * high, 5.0, 0.6, 0.0], [92.0 * high, 6.0, 0.4, 0.0]]), 1.0, 1.0, 0.0, 0.010)          # the plinth and the books below it
	s.ring(-18.0)
	s.hit(arrive, s.tones([[417.0 * high, 2.6, 1.0], [419.5 * high, 2.8, 0.8], [981.0 * high, 4.4, 0.35]]), 1.0, 1.0, 0.0, 0.004)          # the great spring in there hums a little
	s.ring(-24.0)


static func brass(s: Score, of: String) -> void:
	match of:
		"pan":                                   # something has come down on 1.9 m of brass
			s.take(3.2, {"room": 0.4, "fade_out": 0.8})
			var l := []
			for m: Array in [[118, 1.9, 0.9], [187, 2.2, 1.0], [271, 2.5, 0.8], [398, 3.1, 0.7], [562, 3.9, 0.55], [771, 5.0, 0.42], [1043, 6.8, 0.32], [1490, 9.5, 0.22], [2130, 14, 0.14]]:
				var f: float = s.near(m[0], 0.025)
				l.append([f, m[1], m[2] * s.r(0.6, 1.0)])
				l.append([f * (1.0 + s.r(0.003, 0.009)), m[1] * 1.1, m[2] * s.r(0.3, 0.8)])
			s.hit(0.004, s.tones(l), 1.0, 1.0, 2600.0, 0.0018)
			s.ring(0.0)
			s.hit(0.003, MakeMatter.under(s, "fabric", 0.9), 1.0, 1.0, 0.0, 0.004)
			s.ring(-6.0)
			_links(s, 0.09, 11, 0.6, -17.0)
		"gong":                                  # the beam strikes its stop. It begins low, then the high tones wake up
			s.take(6.5, {"room": 0.6, "fade_out": 2.0})
			var low := []
			for f: float in [49.0, 73.5, 98.4, 123.0, 147.5, 196.0, 247.0, 311.0, 392.0]: low.append([s.near(f, 0.006), 0.42 + f * 0.0012, exp(-f / 260.0) * s.r(0.7, 1.0)])
			s.hit(0.0, s.tones(low), 1.0, 1.0, 0.0, 0.010)
			s.ring(0.0)
			var high := []
			for i in 40: high.append([430.0 * pow(8.0, (i + s.r(0.0, 1.0)) / 40.0), s.r(1.0, 2.2), s.r(0.2, 1.0)])
			s.hit(0.02, s.tones(high), 1.0, 1.0, 1500.0, 0.30)
			s.ring(-10.0)
			s.hit(0.0, MakeMatter.thick(s, BOX, 0.7), 1.0, 1.0, 500.0, 0.003)
			s.ring(-6.0)
		"chain":
			s.take(1.4, {"room": 0.4, "fade_out": 0.3})
			_links(s, 0.004, 15, 0.85, 0.0)


## Links as thick as an arm, one after the other.
static func _links(s: Score, at: float, many: int, long: float, db: float) -> void:
	var t := at
	for i in many:
		var f := s.r(520.0, 1250.0)
		s.hit(t, s.tones([[f, 21, 1.0], [f * 1.71, 28, 0.8], [f * 2.63, 40, 0.5], [f * 4.4, 70, 0.22]]), s.r(0.2, 1.0) * lerpf(1.0, 0.35, float(i) / many), 1.0, 4200.0, 0.0005)
		t += s.r(0.25, 1.8) * long / many
	s.ring(db)


static func record(s: Score, of: String) -> void:
	match of:
		"crackle":                               # fifty years of dust in one groove. Loop
			s.take(9.0, {"loop": 1.0, "rumble": 60.0})
			s.air(0.0, 10.0, 0.0, {"kind": Score.GRAINS, "burst": 0.0004, "click": 1.0, "power": 5.0, "a": [Score.BAND, 0.9], "gust": 1.1}, {"fa": 2300, "rate": 42, "gust": 0.7})
			s.air(0.0, 10.0, -1.0, {"kind": Score.GRAINS, "burst": 0.0010, "click": 1.0, "power": 4.0, "a": [Score.BAND, 1.0]}, {"fa": 900, "rate": 5})
			s.air(0.0, 10.0, -13.0, {"a": [Score.BAND, 1.4], "gust": 0.8, "beat": 0.5556}, {"fa": 3000, "gust": 0.2, "beat": 0.35})          # the hiss comes and goes with each turn
		"rumble":                                # four and a half metres of shellac on a felt. Loop
			s.take(5.4, {"loop": 0.6, "rumble": 28.0})
			s.air(0.0, 6.0, 0.0, {"a": [Score.LOW, 1.2], "beat": 0.5556, "gust": 2.0}, {"fa": 120, "beat": 0.55, "gust": 0.3})
			s.air(0.0, 6.0, -5.0, {"a": [Score.BAND, 0.8], "beat": 0.5556, "gust": 4.0}, {"fa": 300, "beat": 0.75, "gust": 0.5})
			s.air(0.0, 6.0, -14.0, {"kind": Score.PULSES, "jitter": 0.3, "power": 0.8, "body": [[230, 40, 1.0], [390, 55, 0.6]]}, {"rate": 6.0, "dry": 0.0})
		"scratch":                               # SKRRT. Forward, back, and whatever was in the groove screams for a moment
			var there := s.r(0.10, 0.15)
			var back := s.r(0.13, 0.20)
			var long := there + back
			s.take(long + 0.30, {"room": 0.35, "fade_out": 0.12, "drive": 0.5})
			var top := s.r(1500.0, 2100.0)
			var way := [0, 320, there * 0.5, top, there, 260, there + back * 0.4, top * 0.72, long, 190]
			var gain := [0, 0, 0.006, 0.8, there * 0.5, 1, there, 0.12, there + back * 0.35, 0.95, long * 0.94, 0.3, long, 0]
			s.air(0.0, long, 0.0, {"a": [Score.BAND, 0.42], "gust": 40.0, "glide": 0.002}, {"fa": way, "gust": 0.25, "gain": gain})
			var rate := [0, 90, there * 0.5, 620, there, 70, there + back * 0.4, 430, long, 55]
			s.air(0.0, long, -2.0, {"kind": Score.PULSES, "jitter": 0.05, "power": 0.3, "a": [Score.BAND, 0.8], "glide": 0.002}, {"fa": way, "rate": rate, "gain": gain})
			s.air(0.0, long, -7.0, {"a": [Score.HIGH, 1.0], "gust": 60.0}, {"fa": 3600, "gust": 0.5, "gain": gain})
			s.hit(long, MakeMatter.thick(s, BOX, 1.3, 3), 1.0, 1.0, 600.0, 0.002)
			s.ring(-11.0)


static func pipe(s: Score, of: String) -> void:
	match of:
		"chiff":                                 # the lip of a pipe before it finds its tone
			s.take(0.55, {"room": 0.35, "fade_out": 0.15})
			var f := s.near(590.0, 0.12)
			s.air(0.0, 0.32, 0.0, {"a": [Score.BAND, 0.30], "gust": 24.0, "wobble": 0.2}, {"fa": [0, f * 0.7, 0.05, f * 1.5, 0.16, f], "gust": 0.4, "gain": [0, 0, 0.012, 1, 0.10, 0.5, 0.31, 0]})
			s.air(0.0, 0.40, -5.0, {"a": [Score.BAND, 0.9], "gust": 15.0}, {"fa": [0, 2600, 0.12, 1500], "gust": 0.3, "gain": [0, 0, 0.02, 1, 0.12, 0.35, 0.39, 0]})
			s.hit(0.002, s.tones([[s.near(840), 34, 1.0], [s.near(1390), 48, 0.7], [s.near(2270), 70, 0.4]]), 1.0, 1.0, 0.0, 0.0006)          # brass on brass
			s.ring(-7.0)
		"breath":                                # warm air on its way through copper. Loop
			s.take(7.0, {"loop": 1.0, "rumble": 80.0})
			s.air(0.0, 8.0, 0.0, {"a": [Score.BAND, 0.7], "gust": 0.9, "wobble": 0.25, "body": [[147, 16, 0.7], [294, 22, 1.0], [441, 30, 0.7], [588, 40, 0.5]]}, {"fa": 640, "gust": 0.35, "dry": 0.7, "body": 0.18})
			s.air(0.0, 8.0, -9.0, {"a": [Score.BAND, 1.2], "gust": 1.7}, {"fa": 1900, "gust": 0.5})


static func small(s: Score, of: String) -> void:
	match of:
		"peg":                                   # a clothes peg as long as a cat: two legs of beech and one spring
			s.take(0.75, {"room": 0.35, "fade_out": 0.2})
			var high := s.r(0.88, 1.16)
			var bar := [[228, 24, 0.9], [402, 32, 1.0], [655, 44, 0.8], [1010, 64, 0.5], [1640, 100, 0.28], [2600, 160, 0.12]]
			s.hit(0.003, MakeMatter.thick(s, bar, high, 3, 0.07), 1.0, 1.0, 2600.0, 0.0007)
			s.hit(s.r(0.035, 0.07), MakeMatter.thick(s, bar, high * 1.07, 3, 0.07), 0.45, 1.0, 1900.0, 0.0008)
			s.ring(0.0)
			var f := s.near(196.0, 0.08)
			s.hit(0.006, s.tones([[f, 9, 1.0], [f * 2.76, 12, 0.6], [f * 5.4, 18, 0.35], [f * 8.9, 26, 0.2]]), 1.0, 1.0, 0.0, 0.002, 1.0, 0.25)
			s.ring(-13.0)
		"bellows":                               # an old accordion that was sat on by a cat: all of its breath at once
			s.take(2.2, {"room": 0.4, "fade_out": 0.5})
			s.air(0.0, 0.5, -3.0, {"a": [Score.BAND, 0.7], "gust": 9.0}, {"fa": [0, 380, 0.4, 800], "gust": 0.3, "gain": [0, 0, 0.1, 0.5, 0.40, 1, 0.48, 0]})
			s.hit(0.47, s.tones([[52, 7, 1.0, 0.0], [79, 9, 0.8, 0.0], [124, 13, 0.5, 0.0]]), 1.0, 1.0, 0.0, 0.012, 1.0, 1.2)
			s.ring(0.0)
			s.air(0.46, 1.4, 0.0, {"a": [Score.LOW, 0.9], "gust": 7.0}, {"fa": [0, 2200, 0.15, 1100, 1.3, 260], "gust": 0.3, "gain": [0, 0, 0.02, 1, 0.25, 0.5, 1.35, 0]})
			for f: float in [146.8, 220.0, 293.7, 369.0]: s.hit(0.50 + s.r(0.0, 0.05), s.tones([[f, 2.6, 1.0], [f * 2.0, 3.2, 0.7], [f * 3.01, 4.0, 0.5], [f * 4.02, 5.0, 0.3]]), 0.5, s.near(1.0, 0.012), 0.0, 0.06, 1.0, -0.10)          # its last chord
			s.ring(-12.0)
