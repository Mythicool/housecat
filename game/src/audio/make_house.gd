class_name MakeHouse
extends RefCounted
## Doors, clocks and machines of the house.

const LATCH := [[1850, 110, 0.8], [2950, 140, 1.0], [4300, 180, 0.7], [6100, 260, 0.4], [820, 120, 0.5]]
const PANEL := [[57, 24, 0.9], [89, 30, 1.0], [141, 40, 0.8], [226, 56, 0.6], [367, 76, 0.45], [590, 105, 0.3], [930, 150, 0.18], [1480, 220, 0.09]]


## Tones from a list, every take a little different.
static func some(s: Score, list: Array, pitch := 1.0, spread := 0.05) -> int:
	return s.tones(list.map(func(t: Array) -> Array: return [s.near(t[0] * pitch, spread), s.near(t[1], 0.1), t[2] * s.r(0.75, 1.1)]))


static func click(s: Score, at: float, db: float, hz: float, long := 0.004) -> void:
	s.air(at, long * 3.0, db, {"a": [Score.BAND, 1.1], "glide": 0.0003}, {"fa": s.near(hz, 0.12), "gain": [0, 1, long, 0.3, long * 2.8, 0]})


static func door(s: Score, of: String) -> void:
	match of:
		"shut":
			s.take(0.75, {"room": 0.4, "drive": 0.1})
			var p := MakeMatter.thick(s, PANEL, 1.0)
			s.hit(0.004, p, 1.0, 1.0, 900.0, 0.0016)
			s.hit(0.026, p, 0.45, 1.05, 1200.0, 0.001)
			s.hit(s.r(0.06, 0.09), p, 0.14, 1.1, 700.0, 0.002)
			s.ring(0.0)
			var l := some(s, LATCH)
			s.hit(0.018, l, 1.0, 1.0, 0.0, 0.0001)
			s.hit(0.031, l, 0.7, 1.08, 0.0, 0.0001)
			s.hit(s.r(0.07, 0.1), l, 0.2, 0.94, 0.0, 0.0001)
			s.ring(-10.0)
			s.air(0.0, 0.2, -7.0, {"a": [Score.LOW, 1.2]}, {"fa": 480, "gain": [0, 0, 0.004, 1, 0.05, 0.35, 0.19, 0]})
			click(s, 0.017, -10.0, 2600.0)
		"bump":                                  # the door knocks against its stopper
			s.take(0.5, {"room": 0.35})
			var p := MakeMatter.thick(s, PANEL, 1.15)
			s.hit(0.003, p, 1.0, 1.0, 500.0, 0.004)
			s.hit(s.r(0.05, 0.08), p, 0.3, 1.05, 450.0, 0.004)
			s.ring(0.0)
			s.hit(0.01, some(s, LATCH), 1.0, 0.8, 4000.0, 0.0002)
			s.ring(-17.0)
		"creak":
			var long := s.r(0.75, 1.15)
			s.take(long + 0.1, {"room": 0.35})
			var a := s.r(52.0, 74.0)
			s.air(0.0, long, 0.0, {"kind": Score.PULSES, "jitter": 0.10, "power": 0.55, "colour": 5200, "gust": 9.0, "wobble": 0.12,
				"body": [[395, 42, 0.7], [648, 52, 1.0], [962, 62, 0.95], [1435, 80, 0.8], [2080, 110, 0.6], [2890, 150, 0.45], [4020, 220, 0.25], [235, 45, 0.3]]},
				{"rate": [0, a, long * 0.22, a * 1.9, long * 0.45, a * 1.5, long * 0.7, a * 2.5, long, a * 1.3], "gust": 0.55, "dry": 0.05, "gain": [0, 0, 0.04, 0.6, long * 0.3, 1, long * 0.5, 0.45, long * 0.75, 0.9, long, 0]})
		"latch":                                 # a handle goes down and up
			s.take(0.42, {"room": 0.3})
			var l := some(s, LATCH, 0.9)
			s.hit(0.004, l, 0.5, 1.0, 0.0, 0.0002)
			s.hit(0.05, l, 1.0, 1.05, 0.0, 0.0001)
			s.hit(s.r(0.21, 0.27), l, 0.7, 0.92, 0.0, 0.0002)
			s.ring(0.0)
			s.hit(0.05, MakeMatter.thick(s, PANEL, 1.8), 1.0, 1.0, 800.0, 0.001)
			s.ring(-5.0)
			s.air(0.004, 0.06, -10.0, {"kind": Score.GRAINS, "burst": 0.001, "power": 1.5, "a": [Score.BAND, 1.0]}, {"fa": 2700, "rate": 300, "gain": [0, 0.4, 0.04, 1, 0.055, 0]})
		"knock":
			s.take(0.95, {"room": 0.35})
			var p := MakeMatter.thick(s, [[168, 48, 0.9], [312, 62, 1.0], [518, 80, 0.8], [845, 115, 0.55], [1390, 180, 0.3], [92, 45, 0.6]], 1.0, 3)
			var t := 0.004
			for i in 3 + s.rng.randi_range(0, 1):
				s.hit(t, p, s.r(0.75, 1.0), s.near(1.0, 0.02), 1900.0, 0.0011)
				touch_(s, t, -12.0)
				t += s.r(0.155, 0.19)
			s.ring(0.0)
		"front":                                 # the heavy one, with the bolt
			s.take(1.0, {"room": 0.4, "drive": 0.15})
			var p := MakeMatter.thick(s, PANEL, 0.8)
			s.hit(0.004, p, 1.0, 1.0, 800.0, 0.002)
			s.hit(0.03, p, 0.5, 1.04, 1000.0, 0.0015)
			s.ring(0.0)
			var l := some(s, LATCH, 0.72)
			s.hit(0.022, l, 1.0, 1.0, 0.0, 0.0002)
			s.hit(0.42, l, 0.8, 1.1, 0.0, 0.0002)
			s.hit(0.455, l, 1.0, 1.0, 0.0, 0.0002)
			s.ring(-7.0)
			s.air(0.0, 0.3, -6.0, {"a": [Score.LOW, 1.2]}, {"fa": 420, "gain": [0, 0, 0.005, 1, 0.06, 0.35, 0.28, 0]})


static func touch_(s: Score, at: float, db: float) -> void:
	click(s, at, db, 1500.0, 0.005)


## Doors, drawers and lids of furniture. pitch and loud parts of the board, latch: a small click [Hz, dB], what rattles inside [material, pitch, how many, dB]
const LEAF := {
	"cupboard": {"board": 2.4, "latch": [2300, -7.0], "inside": ["ceramic", 1.3, 2, -19.0]},
	"drawer": {"board": 2.0, "latch": [1900, -12.0], "inside": ["metal", 2.6, 9, -4.0], "slides": true},
	"oven": {"board": 1.5, "metal": 0.62, "latch": [1500, -9.0], "inside": ["metal", 0.9, 4, -9.0]},
	"fridge": {"board": 1.1, "latch": [900, -9.0], "inside": ["glass", 0.9, 7, -7.0]},
	"trash": {"board": 0.0, "plastic": 0.75, "latch": [1700, -8.0]},
	"piano_lid": {"board": 1.25, "latch": [1300, -14.0], "strings": true},
	"plastic_lid": {"board": 0.0, "plastic": 1.25, "latch": [2600, -9.0]},
	"wardrobe": {"board": 1.35, "latch": [1700, -9.0], "inside": ["metal", 2.9, 3, -20.0]},
	"washer_door": {"board": 0.0, "plastic": 0.62, "latch": [2100, -3.0]},
	"toilet_lid": {"board": 0.0, "plastic": 1.0, "latch": [2900, -8.0], "inside": ["ceramic", 0.55, 1, -6.0]},
	"laptop": {"board": 0.0, "plastic": 1.7, "latch": [3300, -8.0]}}


static func leaf(s: Score, of: String) -> void:
	var cut := of.rfind("_")
	var k: Dictionary = LEAF[of.left(cut)]
	var way := of.substr(cut + 1)
	var hard: float = {"open": 0.35, "shut": 1.0, "stop": 0.6}[way]
	s.take(1.6 if k.has("strings") else (0.75 if k.has("inside") else 0.45), {"room": 0.3})
	var at := 0.003
	if k.has("slides"):                          # runners, then the end
		at = 0.30 if way == "open" else 0.14
		var move := [0, 0, at * 0.3, 0.8, at * 0.8, 1, at, 0.7, at + 0.018, 0]
		s.air(0.0, at + 0.02, -3.0 if way != "stop" else -14.0, {"a": [Score.LOW, 1.4], "gust": 19.0, "body": [[130, 90, 0.8], [240, 110, 1.0], [430, 150, 0.8], [780, 220, 0.5], [1350, 320, 0.3]]}, {"fa": 1500, "gust": 0.45, "dry": 0.6, "body": 0.5, "gain": move})       # wood rubs on wood
		s.air(0.0, at + 0.02, -9.0 if way != "stop" else -18.0, {"a": [Score.BAND, 1.6], "gust": 25.0}, {"fa": 3200, "gust": 0.5, "gain": move})
	var board := MakeMatter.thick(s, PANEL, k.board) if k.board > 0.0 else MakeMatter.tones(s, "plastic", k.plastic)
	var dull := 2200.0 if way == "shut" else 1500.0
	s.hit(at, board, 1.0, 1.0, dull, 0.0008)
	if way != "open":
		s.hit(at + s.r(0.026, 0.05), board, 0.35, 1.04, dull * 0.8, 0.0009)
		s.hit(at + s.r(0.06, 0.09), board, 0.13, 1.06, dull * 0.7, 0.001)
	if k.has("metal"): s.hit(at, MakeMatter.tones(s, "metal", k.metal), 0.5, 1.0, 2500.0, 0.0006, 4.0)
	s.ring(-1.0 if way != "open" else -5.0)
	if k.board > 0.0: MakeMatter.rough(s, at, PANEL.slice(1), -4.0 if way != "open" else -9.0, dull * 1.3, 0.035, k.board)
	click(s, at, k.latch[1] + (3.0 if way == "open" else 0.0), k.latch[0], 0.004)
	if way == "open" and not k.has("slides"):    # hinges
		s.air(0.04, 0.32, -9.0, {"kind": Score.PULSES, "jitter": 0.22, "power": 0.6, "body": [[610, 70, 0.8], [1050, 90, 1.0], [1720, 130, 0.7], [2600, 180, 0.4]]}, {"rate": [0, 85, 0.3, 140], "dry": 0.05, "gain": [0, 0, 0.08, 1, 0.31, 0]})
	if k.has("inside"):
		var n: Array = k.inside
		for i in int(n[2]): s.hit(at + pow(s.r(0.0, 1.0), 1.7) * 0.26, MakeMatter.tones(s, n[0], n[1] * s.r(0.75, 1.3)), s.r(0.2, 1.0), 1.0, 6500.0, 0.0002, s.r(2.0, 6.0))
		s.ring(n[3] + 6.0 * hard - 6.0)
	if k.has("strings"):                         # every string of the piano answers a little
		var l := []
		for i in 34: l.append([55.0 * pow(2.0, s.r(0.0, 4.2)), s.r(1.6, 4.0), s.r(0.2, 1.0) * exp(-i * 0.02)])
		s.hit(at, s.tones(l), 1.0, 1.0, 900.0, 0.004)
		s.ring(-13.0 + 5.0 * hard)


## A wall clock with a wooden case. The wheel stops, slips and is caught again, three small clicks within a fiftieth of a second.
static func clock(s: Score, of: String) -> void:
	if of == "both":
		s.take(8.0, {"loop": 0.05, "room": 0.45})
		for i in 8: _beat(s, 0.1 + i, 1.0 if i % 2 == 0 else 0.84)
		return
	s.take(0.28, {"room": 0.45})
	_beat(s, 0.0, 1.0 if of == "tick" else 0.84)


static func _beat(s: Score, at: float, up: float) -> void:
	var gear := some(s, [[2550 * up, 620, 1.0], [3900 * up, 760, 0.8], [5600 * up, 900, 0.6], [7900 * up, 1200, 0.3], [1480 * up, 420, 0.5]], 1.0, 0.02)
	var case_ := some(s, [[248 * up, 88, 0.8], [402 * up, 105, 1.0], [655 * up, 135, 0.8], [1060 * up, 200, 0.5]], 1.0, 0.015)
	var beats := [[at + 0.001, 0.45], [at + s.near(0.0078, 0.05), 1.0], [at + s.near(0.0195, 0.05), 0.55]]
	for b: Array in beats: s.hit(b[0], gear, b[1], s.near(1.0, 0.03), 0.0, 0.0001)
	s.ring(0.0)
	for b: Array in beats: s.hit(b[0], case_, b[1], 1.0, 0.0, 0.0006)
	s.ring(-1.0)
	for b: Array in beats: click(s, b[0], linear_to_db(b[1]) - 3.0, 4200.0 * up, 0.0016)


static func radiator(s: Score, of: String) -> void:
	if of == "tick":                             # warm iron grows a hair's breadth
		s.take(0.55, {"room": 0.35})
		var l := some(s, [[238, 30, 0.6], [412, 34, 0.7], [1130, 52, 0.8], [2290, 74, 1.0], [3540, 100, 0.7], [5380, 150, 0.4]])
		var t := 0.002
		for i in s.rng.randi_range(1, 3):
			s.hit(t, l, s.r(0.4, 1.0), s.near(1.0, 0.03), 0.0, 0.0002)
			t += s.r(0.06, 0.2)
		s.ring(0.0)
	else:                                        # air in the pipes
		s.take(2.2, {"room": 0.25, "fade_out": 0.3})
		var b := s.tones([[1.0, 0.026, 1.0]])
		for i in 22:
			var f := s.r(230.0, 720.0)
			s.hit(s.r(0.0, 1.9), b, s.r(0.2, 1.0), f, 0.0, 0.003, f * 0.9, s.r(1.5, 4.0))
		s.ring(0.0)
		s.air(0.0, 2.2, -8.0, {"a": [Score.LOW, 1.2], "gust": 6.0}, {"fa": 420, "gust": 0.8, "gain": [0, 0, 0.3, 1, 1.8, 0.8, 2.2, 0]})


static func fridge(s: Score, of: String) -> void:
	match of:
		"hum":
			s.take(9.0, {"loop": 1.2, "room": 0.2, "rumble": 40.0})
			var l := []
			for k: Array in [[60, 0.4], [120, 1.0], [180, 0.34], [240, 0.5], [300, 0.12], [360, 0.24], [480, 0.12], [600, 0.06], [840, 0.04]]:
				l.append([k[0], 0.0, k[1]])
				l.append([k[0] * (1.0 + s.r(0.0012, 0.0030)), 0.0, k[1] * 0.45])
			s.hit(0.0, s.tones(l), 1.0, 1.0, 0.0, 0.05)
			s.ring(0.0)
			s.air(0.0, 10.2, -7.0, {"a": [Score.LOW, 1.0], "gust": 3.0}, {"fa": 330, "gust": 0.25})
			s.air(0.0, 10.2, -17.0, {"a": [Score.BAND, 1.3], "gust": 2.0}, {"fa": 1500, "gust": 0.3})
			for i in 7: s.hit(s.r(0.0, 9.0), s.tones([[s.r(420.0, 900.0), 24, 1.0]]), s.r(0.3, 1.0), 1.0, 0.0, 0.002, 1.0, 2.5)        # the coolant bubbles
			s.ring(-20.0)
		"on":
			s.take(1.3, {"room": 0.25, "fade_out": 0.4})
			s.hit(0.002, some(s, [[47, 14, 1.0], [76, 20, 0.9], [122, 30, 0.6], [240, 60, 0.3]]), 1.0, 1.0, 0.0, 0.004)
			s.ring(-2.0)
			click(s, 0.0, -12.0, 1900.0)
			s.air(0.02, 1.28, 0.0, {"kind": Score.PULSES, "power": 0.2, "jitter": 0.02, "body": [[60, 30, 0.7], [120, 35, 1.0], [240, 45, 0.6], [360, 60, 0.3], [700, 100, 0.12]]}, {"rate": [0, 24, 0.25, 60, 1.2, 60], "dry": 0.02, "gain": [0, 0, 0.2, 1, 1.28, 0.7]})
		"off":                                   # the whole thing shudders, the bottles too
			s.take(1.3, {"room": 0.25, "fade_out": 0.2})
			var low := some(s, [[43, 13, 1.0], [71, 18, 0.9], [118, 30, 0.5]])
			var t := 0.002
			for i in 7:
				s.hit(t, low, pow(0.72, i), 1.0, 0.0, 0.006)
				t += 0.105 + i * 0.008
			s.ring(0.0)
			for i in 9: s.hit(0.02 + pow(s.r(0.0, 1.0), 1.5) * 0.6, MakeMatter.tones(s, "glass", s.r(0.7, 1.3)), s.r(0.2, 1.0), 1.0, 5000.0, 0.0003, 6.0)
			s.ring(-15.0)
		"open":
			s.take(0.6, {"room": 0.3})
			s.air(0.0, 0.12, 0.0, {"a": [Score.BAND, 0.9]}, {"fa": [0, 500, 0.06, 1500, 0.11, 700], "gain": [0, 0, 0.03, 1, 0.055, 0.8, 0.07, 0.15, 0.11, 0]})
			s.hit(0.06, MakeMatter.thick(s, PANEL, 1.3), 1.0, 1.0, 400.0, 0.004)
			s.ring(-3.0)
			for i in 7: s.hit(0.09 + s.r(0.0, 0.25), MakeMatter.tones(s, "glass", s.r(0.6, 1.2)), s.r(0.2, 1.0), 1.0, 5000.0, 0.0002, 5.0)
			s.ring(-9.0)
		"shut":
			s.take(0.6, {"room": 0.3})
			s.hit(0.003, MakeMatter.thick(s, PANEL, 1.05), 1.0, 1.0, 420.0, 0.005)
			s.ring(0.0)
			s.air(0.0, 0.12, -6.0, {"a": [Score.LOW, 1.2]}, {"fa": 900, "gain": [0, 0, 0.006, 1, 0.11, 0]})
			for i in 9: s.hit(0.012 + pow(s.r(0.0, 1.0), 1.6) * 0.3, MakeMatter.tones(s, "glass", s.r(0.6, 1.2)), s.r(0.2, 1.0), 1.0, 5500.0, 0.0002, 5.0)
			s.ring(-9.0)


static func washer(s: Score, of: String) -> void:
	if of == "wash":                             # clothes fall in water, the drum turns one way, rests, turns the other way
		s.take(12.0, {"loop": 0.8, "room": 0.2, "rumble": 32.0})
		var g := [0, 0.0, 0.5, 1, 5.0, 1, 5.5, 0.05, 6.4, 0.05, 6.9, 1, 11.6, 1, 12.1, 0.05, 12.8, 0.0]
		var hum := [0, 60.0, 0.5, 118.0, 5.0, 118.0, 5.5, 50.0, 6.4, 50.0, 6.9, 118.0, 11.6, 118.0, 12.1, 50.0]
		s.air(0.0, 12.8, 0.0, {"kind": Score.PULSES, "jitter": 0.02, "power": 0.15, "body": [[118, 25, 1.0], [236, 35, 0.8], [354, 45, 0.6], [590, 60, 0.45], [945, 90, 0.35], [1650, 140, 0.2]]}, {"rate": hum, "gain": g, "dry": 0.02})
		s.air(0.0, 12.8, -6.0, {"a": [Score.BAND, 1.5], "gust": 9.0, "wobble": 0.5}, {"fa": 1500, "gust": 0.35, "gain": g})
		s.air(0.0, 12.8, -5.0, {"kind": Score.GRAINS, "burst": 0.012, "power": 2.2, "a": [Score.BAND, 1.0], "wobble": 0.7}, {"fa": 900, "rate": 11, "gain": g})                 # water splashes
		var b := s.tones([[1.0, 0.05, 1.0]])
		for i in 90:
			var at := s.r(0.3, 12.0)
			var f := s.r(260.0, 820.0)
			if fmod(at, 6.4) < 5.0: s.hit(at, b, pow(s.r(0.2, 1.0), 2.0), f, 0.0, 0.003, f * 0.8, s.r(0.5, 2.5))
		s.ring(-7.0)
		var t := 0.35
		while t < 12.0:                          # clothes are lifted and fall
			if fmod(t, 6.4) < 5.0:
				var f := s.near(1.0, 0.12)
				s.hit(t, MakeMatter.under(s, "fabric", f), s.r(0.5, 1.0), 1.0, 260.0, 0.012)
				s.hit(t + s.r(0.08, 0.2), MakeMatter.under(s, "fabric", f * 1.2), s.r(0.2, 0.5), 1.0, 300.0, 0.012)
			t += s.near(1.16, 0.08)
		s.ring(0.0)
	else:
		s.take(6.0, {"loop": 0.8, "room": 0.2, "rumble": 28.0})
		s.air(0.0, 6.8, 0.0, {"a": [Score.LOW, 1.0], "beat": 17.0, "gust": 3.0}, {"fa": 420, "beat": 0.5, "gust": 0.25})
		s.air(0.0, 6.8, -5.0, {"a": [Score.BAND, 1.1], "gust": 4.0}, {"fa": 1250, "gust": 0.2})
		var l := []
		for k in range(1, 9): l.append([612.0 * k, 0.0, 1.0 / k])
		for k in range(1, 6): l.append([17.0 * k * 2.0, 0.0, 0.9 / k])
		l.append([616.0, 0.0, 0.5])
		s.hit(0.0, s.tones(l), 1.0, 1.0, 2500.0, 0.05)
		s.ring(-6.0)
		s.air(0.0, 6.8, -8.0, {"kind": Score.PULSES, "jitter": 0.10, "power": 0.5, "body": [[210, 60, 1.0], [440, 80, 0.8], [900, 120, 0.5], [1700, 180, 0.3]]}, {"rate": 17.0, "dry": 0.1})


static func robot(s: Score, of: String) -> void:
	match of:
		"run":
			s.take(6.0, {"loop": 0.8, "room": 0.2, "rumble": 60.0})
			var l := []
			for k: Array in [[292, 0.8], [584, 1.0], [876, 0.45], [1168, 0.5], [1752, 0.3], [2340, 0.18], [3510, 0.1]]:
				l.append([k[0], 0.0, k[1]])
				l.append([k[0] * 1.0037, 0.0, k[1] * 0.6])
				l.append([k[0] * 0.9952, 0.0, k[1] * 0.4])
			s.hit(0.0, s.tones(l), 1.0, 1.0, 0.0, 0.05)
			s.ring(-1.0)
			s.air(0.0, 6.8, 0.0, {"a": [Score.BAND, 1.6], "b": [Score.LOW, 1.2], "gust": 5.0, "body": [[584, 60, 0.6], [1168, 80, 0.5]]}, {"fa": 900, "fb": 2600, "gust": 0.18, "body": 0.3})       # air through a narrow mouth
			s.air(0.0, 6.8, -3.0, {"kind": Score.PULSES, "jitter": 0.05, "power": 0.3, "body": [[210, 60, 0.8], [430, 80, 1.0], [860, 110, 0.7], [1720, 170, 0.4]]}, {"rate": 73, "dry": 0.05})      # the motor
			s.air(0.0, 6.8, -9.0, {"kind": Score.PULSES, "jitter": 0.14, "power": 0.6, "burst": 0.006, "click": 0.4, "a": [Score.BAND, 1.1], "body": [[330, 80, 0.7], [790, 110, 0.7], [1600, 170, 0.5]]}, {"rate": 8.5, "fa": 2300, "body": 0.5})      # the side brush
		"bump":
			s.take(0.35, {"room": 0.3})
			s.hit(0.001, MakeMatter.under(s, "plastic", 0.9), 1.0, 1.0, 1500.0, 0.0015)
			s.hit(s.r(0.03, 0.05), MakeMatter.under(s, "wood", 1.3), 0.5, 1.0, 900.0, 0.002)
			s.ring(0.0)
			click(s, 0.0, -9.0, 2300.0)
		"chime", "sad":
			var notes := [1046.5, 1318.5, 1568.0, 2093.0] if of == "chime" else [784.0, 622.3, 523.3]
			s.take(1.3 if of == "chime" else 1.2, {"room": 0.25})
			for i in notes.size(): s.hit(0.002 + i * (0.13 if of == "chime" else 0.22), s.tones([[notes[i], 7, 1.0], [notes[i] * 2.0, 11, 0.3], [notes[i] * 3.0, 16, 0.12], [notes[i] * 1.002, 7, 0.4]]), 1.0, 1.0, 0.0, 0.004)
			s.ring(0.0)


static func kitchen(s: Score, of: String) -> void:
	match of:
		"kettle":                                # nine seconds from the first murmur to the click
			s.take(9.4, {"room": 0.2, "fade_out": 0.4})
			s.air(0.0, 9.3, -2.0, {"a": [Score.LOW, 1.2], "gust": 4.0}, {"fa": [0, 600, 3.0, 1500, 6.0, 1100, 8.6, 800, 9.3, 500], "gust": 0.15, "gain": [0, 0, 0.8, 0.10, 3.0, 0.45, 5.5, 0.5, 8.6, 0.7, 9.3, 0]})
			s.air(0.0, 9.0, -5.0, {"kind": Score.GRAINS, "burst": 0.0012, "click": 1.0, "power": 2.6, "a": [Score.BAND, 1.3]}, {"fa": 1900, "rate": [0, 4, 1.5, 25, 4.0, 190, 6.0, 60, 9.0, 20], "gain": [0, 0, 0.4, 0.5, 3.5, 1, 6.0, 0.6, 9.0, 0]})      # the first small bubbles crackle on the plate
			var b := s.tones([[1.0, 0.05, 1.0]])
			for i in 170:                        # then big ones roll
				var t := 8.7 * pow(s.r(0.12, 1.0), 0.45)
				var big := clampf((t - 3.0) / 5.0, 0.0, 1.0)
				var f := s.r(520.0, 1100.0) * lerpf(1.0, 0.42, big)
				s.hit(t, b, s.r(0.25, 1.0) * (0.15 + big), f, 0.0, 0.003, f * 0.9, s.r(1.0, 4.0))
			s.ring(0.0)
			s.hit(8.62, some(s, LATCH, 0.7), 1.0, 1.0, 0.0, 0.0002)
			s.hit(8.632, MakeMatter.under(s, "plastic"), 1.0, 1.0, 0.0, 0.0008)
			s.ring(-3.0)
		"coffee":                                # the pump rattles, then it drips, then steam
			s.take(8.5, {"room": 0.2, "fade_out": 0.5, "drive": 0.1})
			s.air(0.0, 6.0, 0.0, {"kind": Score.PULSES, "jitter": 0.03, "power": 0.35, "burst": 0.003, "click": 1.0, "a": [Score.LOW, 1.2], "gust": 3.0, "body": [[120, 35, 1.0], [241, 45, 0.8], [362, 55, 0.6], [605, 75, 0.5], [968, 110, 0.4], [1500, 160, 0.3], [2350, 230, 0.2]]},
				{"rate": [0, 60, 6.0, 60], "fa": 3800, "gust": 0.2, "dry": 0.15, "gain": [0, 0, 0.05, 0.7, 0.9, 1, 5.7, 0.9, 5.9, 0]})
			var b := s.tones([[1.0, 0.05, 1.0]])
			for i in 90:
				var f := s.r(420.0, 1500.0)
				s.hit(s.r(1.6, 7.6), b, s.r(0.15, 1.0), f, 0.0, 0.0015, f, s.r(2.0, 7.0))
			s.ring(-9.0)
			s.air(1.5, 5.0, -12.0, {"a": [Score.BAND, 1.2], "gust": 15.0}, {"fa": 1900, "gust": 0.7, "gain": [0, 0, 0.3, 1, 4.6, 0.8, 5.0, 0]})
			s.air(5.9, 2.4, -3.0, {"a": [Score.HIGH, 1.1], "b": [Score.LOW, 1.2], "gust": 12.0}, {"fa": 2200, "fb": [0, 9000, 2.0, 5000], "gust": 0.35, "gain": [0, 0, 0.06, 1, 0.8, 0.7, 2.3, 0]})
		"microwave":
			s.take(5.0, {"loop": 0.8, "room": 0.2, "rumble": 40.0})
			var l := []
			for k: Array in [[120, 1.0], [240, 0.5], [360, 0.4], [480, 0.2], [720, 0.12], [1080, 0.06]]: l.append_array([[k[0], 0.0, k[1]], [k[0] * 1.0021, 0.0, k[1] * 0.4]])
			s.hit(0.0, s.tones(l), 1.0, 1.0, 0.0, 0.05)
			s.ring(-1.0)
			s.air(0.0, 5.8, 0.0, {"a": [Score.LOW, 1.2], "gust": 4.0}, {"fa": 900, "gust": 0.15})
		"beep":
			s.take(1.9, {"room": 0.3})
			for i in 3: s.hit(0.003 + i * 0.62, s.tones([[2048, 0.0, 1.0], [6144, 0.0, 0.10], [4096, 0.0, 0.05]]), 1.0, 1.0, 0.0, 0.003)
			_cut(s, 0.42)
			s.ring(0.0)
		"igniter":                               # tk tk tk, and the gas catches
			s.take(1.9, {"room": 0.25})
			var t := 0.004
			for i in 5:
				click(s, t, -4.0, 5200.0, 0.0012)
				s.hit(t, s.tones([[3100, 700, 1.0], [5400, 900, 0.8], [1700, 420, 0.4]]), 1.0, 1.0, 0.0, 0.0001)
				t += s.near(0.17, 0.05)
			s.ring(-4.0)
			s.air(t - 0.02, 0.9, 0.0, {"a": [Score.LOW, 1.2], "gust": 14.0}, {"fa": [0, 1500, 0.08, 700, 0.8, 380], "gust": 0.3, "gain": [0, 0, 0.03, 1, 0.12, 0.45, 0.4, 0.25, 0.88, 0]})
		"sizzle":
			s.take(6.0, {"loop": 0.7, "room": 0.15})
			s.air(0.0, 6.7, 0.0, {"kind": Score.GRAINS, "burst": 0.0009, "power": 2.4, "a": [Score.HIGH, 1.2], "gust": 6.0}, {"fa": 2600, "rate": 1500, "gust": 0.3})
			s.air(0.0, 6.7, -5.0, {"a": [Score.BAND, 1.3], "gust": 9.0}, {"fa": 5600, "gust": 0.3})
			s.air(0.0, 6.7, -6.0, {"kind": Score.GRAINS, "burst": 0.003, "click": 1.0, "power": 2.2, "a": [Score.BAND, 0.8]}, {"fa": 1700, "rate": 14})


## Shortens the waiting strikes to this many seconds: for beeps that end at once.
static func _cut(s: Score, seconds: float) -> void:
	for i in range(1, s._ev.size(), 10): s._ev[i] = minf(s._ev[i], seconds * Score.SR)


static func small(s: Score, of: String) -> void:
	match of:
		"key":                                   # one key of a keyboard, down and up
			s.take(0.16, {"room": 0.2})
			var p := s.near(1.0, 0.09)
			s.hit(0.001, some(s, [[1880, 330, 0.8], [3150, 420, 1.0], [4700, 560, 0.7], [7100, 760, 0.35], [860, 230, 0.6]], p), 1.0, 1.0, 0.0, 0.0001)
			s.hit(0.004, some(s, [[225, 120, 1.0], [418, 150, 0.8], [690, 190, 0.5]], p), 1.0, 1.0, 0.0, 0.0007)
			var up := s.r(0.065, 0.1)
			s.hit(up, some(s, [[2300, 420, 0.8], [3900, 520, 1.0], [5900, 700, 0.5]], p), 0.32, 1.0, 0.0, 0.0001)
			s.ring(0.0)
			click(s, 0.0, -7.0, 3600.0, 0.002)
		"mouse":
			s.take(0.14, {"room": 0.15})
			var l := some(s, [[2900, 520, 1.0], [4600, 680, 0.9], [6900, 900, 0.5], [1300, 330, 0.4]])
			s.hit(0.001, l, 1.0, 1.0, 0.0, 0.0001)
			s.hit(s.r(0.06, 0.085), l, 0.6, 1.12, 0.0, 0.0001)
			s.ring(0.0)
		"switch":
			s.take(0.16, {"room": 0.35})
			var l := some(s, [[1420, 300, 0.7], [2350, 380, 1.0], [3800, 520, 0.8], [5900, 760, 0.4]])
			s.hit(0.001, l, 0.5, 1.0, 0.0, 0.0001)
			s.hit(s.r(0.010, 0.014), l, 1.0, 0.95, 0.0, 0.0001)
			s.ring(0.0)
			s.hit(0.012, some(s, [[310, 110, 1.0], [540, 140, 0.8], [900, 190, 0.5]]), 1.0, 1.0, 0.0, 0.0006)
			s.ring(-4.0)
			click(s, 0.011, -8.0, 3000.0, 0.002)
		"printer":
			s.take(3.6, {"room": 0.2, "fade_out": 0.1})
			var t := 0.05
			while t < 3.1:
				var l := s.r(0.32, 0.4)
				var f := s.r(150.0, 175.0)
				s.air(t, l, 0.0, {"kind": Score.PULSES, "jitter": 0.01, "power": 0.2, "body": [[320, 60, 0.8], [640, 80, 1.0], [1150, 110, 0.7], [2050, 170, 0.5], [3300, 260, 0.3]]}, {"rate": [0, f * 0.5, 0.05, f, l - 0.06, f * 1.05, l, f * 0.5], "dry": 0.05, "gain": [0, 0, 0.03, 1, l - 0.04, 1, l, 0]})
				t += l + 0.07
			s.air(0.0, 3.4, -5.0, {"a": [Score.BAND, 1.3], "gust": 4.0}, {"fa": 1800, "gust": 0.5, "gain": [0, 0, 0.1, 1, 3.3, 0.8, 3.4, 0]})
		"vinyl":                                 # the needle in the groove
			s.take(7.0, {"loop": 0.6})
			s.air(0.0, 7.6, 0.0, {"kind": Score.GRAINS, "burst": 0.0005, "click": 1.0, "power": 3.2, "a": [Score.HIGH, 1.2], "b": [Score.LOW, 1.2]}, {"fa": 700, "fb": 7000, "rate": 16})
			s.air(0.0, 7.6, -9.0, {"a": [Score.BAND, 1.3]}, {"fa": 3500})
			s.air(0.0, 7.6, -6.0, {"a": [Score.LOW, 1.0], "beat": 0.555}, {"fa": 90, "beat": 0.4})
		"creak":                                 # a floor board under a foot
			var long := s.r(0.28, 0.5)
			s.take(long + 0.1, {"room": 0.35})
			var a := s.r(30.0, 46.0)
			s.air(0.0, long, 0.0, {"kind": Score.PULSES, "jitter": 0.3, "power": 0.8, "colour": 3500, "gust": 12.0, "body": [[182, 45, 0.6], [334, 55, 1.0], [560, 70, 0.9], [905, 95, 0.6], [1420, 140, 0.35], [2150, 210, 0.2]]},
				{"rate": [0, a, long * 0.4, a * 1.9, long, a * 1.2], "gust": 0.5, "dry": 0.04, "gain": [0, 0, 0.05, 1, long * 0.6, 0.7, long, 0]})
		"beam":                                  # the old house moves in the cold
			s.take(0.6, {"room": 0.6})
			s.hit(0.002, MakeMatter.thick(s, PANEL, 1.7), 1.0, 1.0, 700.0, 0.0015)
			if s.r(0.0, 1.0) < 0.5: s.hit(s.r(0.08, 0.25), MakeMatter.thick(s, PANEL, 1.9), 0.4, 1.0, 600.0, 0.0015)
			s.ring(0.0)
		"curtain":
			s.take(0.75, {"room": 0.2})
			for i in 11: s.hit(0.03 + i * 0.05 + s.r(-0.015, 0.015), MakeMatter.tones(s, "metal", s.r(2.6, 3.6)), s.r(0.3, 1.0), 1.0, 0.0, 0.0002, 9.0)
			s.ring(-5.0)
			s.air(0.0, 0.7, 0.0, {"a": [Score.BAND, 1.4], "gust": 13.0}, {"fa": [0, 1300, 0.6, 2300], "gust": 0.5, "gain": [0, 0, 0.1, 1, 0.5, 0.9, 0.68, 0]})
		"roll":                                  # a paper roll unwinds on its holder, a dream comes true
			s.take(2.4, {"loop": 0.4, "room": 0.3})
			s.air(0.0, 2.8, 0.0, {"kind": Score.PULSES, "jitter": 0.12, "power": 0.5, "burst": 0.006, "click": 0.6, "a": [Score.BAND, 1.2], "body": [[290, 80, 0.8], [540, 100, 0.8], [980, 150, 0.6], [1900, 230, 0.4]]}, {"rate": 11, "fa": 1500, "dry": 0.6, "body": 0.5})
			s.air(0.0, 2.8, -2.0, {"a": [Score.BAND, 1.3], "beat": 5.5, "gust": 16.0}, {"fa": 3100, "beat": 0.6, "gust": 0.5})


static func bells(s: Score, of: String) -> void:
	match of:
		"door":                                  # ding dong
			s.take(3.0, {"room": 0.35, "fade_out": 0.4})
			for i in 2:
				var f := [659.3, 523.3][i] as float
				var at := 0.003 + i * 0.62
				s.hit(at, s.tones([[f, 1.9, 1.0], [f * 1.0016, 2.1, 0.6], [f * 2.0, 3.6, 0.35], [f * 2.756, 5.0, 0.5], [f * 5.404, 12, 0.3], [f * 8.9, 30, 0.15]]), 1.0, 1.0, 0.0, 0.0012)
				s.hit(at, s.tones([[190, 60, 1.0], [420, 90, 0.7], [1150, 200, 0.5]]), 0.35, 1.0, 0.0, 0.0008)
			s.ring(0.0)
		"alarm":                                 # two bells and a hammer between them
			s.take(2.0, {"loop": 0.25, "room": 0.2})
			var a := s.tones([[1985, 16, 1.0], [1997, 17, 0.7], [3290, 21, 0.9], [4870, 28, 0.7], [6930, 40, 0.4], [860, 40, 0.3]])
			var b := s.tones([[2140, 16, 1.0], [2155, 17, 0.7], [3560, 21, 0.9], [5230, 28, 0.7], [7400, 40, 0.4], [940, 40, 0.3]])
			var t := 0.0
			var i := 0
			while t < 2.25:
				s.hit(t, a if i % 2 == 0 else b, s.r(0.7, 1.0), 1.0, 9000.0, 0.0001)
				t += s.near(0.036, 0.05)
				i += 1
			s.ring(0.0)
			s.air(0.0, 2.25, -13.0, {"kind": Score.PULSES, "jitter": 0.06, "power": 0.4, "burst": 0.001, "click": 1.0, "body": [[330, 90, 1.0], [720, 120, 0.8], [1500, 200, 0.5]]}, {"rate": 27.7, "dry": 0.3})
		"phone":                                 # a small tune of wooden bars
			s.take(2.5, {"room": 0.15})
			var tune := [76, 79, 84, 83, 79, 76, 81, 79]
			for i in tune.size():
				var f := 440.0 * pow(2.0, (tune[i] - 69) / 12.0)
				s.hit(0.003 + i * 0.15 + (0.15 if i > 5 else 0.0), s.tones([[f, 9, 1.0], [f * 3.93, 30, 0.35], [f * 9.2, 70, 0.12], [f * 2.0, 16, 0.15]]), [1.0, 0.7, 0.9, 0.6, 0.8, 0.7, 1.0, 0.9][i], 1.0, 0.0, 0.0008)
			s.ring(0.0)
		"buzz":                                  # the same phone, silent, on a table
			s.take(1.7, {"room": 0.2})
			for i in 2: s.air(0.02 + i * 0.85, 0.55, 0.0, {"kind": Score.PULSES, "jitter": 0.02, "power": 0.25, "burst": 0.001, "click": 1.0, "body": [[156, 40, 1.0], [312, 50, 0.9], [470, 60, 0.6], [780, 90, 0.5], [1400, 150, 0.35], [2500, 230, 0.2]]},
				{"rate": [0, 140, 0.05, 157, 0.5, 157, 0.54, 130], "dry": 0.1, "gain": [0, 0, 0.03, 1, 0.5, 1, 0.54, 0]})


## The screen: paper, a pencil and a rubber stamp.
static func screen(s: Score, of: String) -> void:
	match of:
		"note":                                  # a sheet is laid on the table
			s.take(0.3)
			s.air(0.0, 0.2, 0.0, {"a": [Score.BAND, 1.2], "gust": 30.0}, {"fa": [0, 1500, 0.08, 2900, 0.19, 1700], "gust": 0.4, "gain": [0, 0, 0.05, 1, 0.09, 0.5, 0.19, 0]})
			s.hit(0.085, MakeMatter.under(s, "paper", 1.2), 1.0, 1.0, 900.0, 0.003)
			s.ring(-4.0)
		"pencil":                                # a few quick strokes
			var n := s.rng.randi_range(3, 5)
			s.take(n * 0.11 + 0.06)
			for i in n:
				var l := s.r(0.055, 0.095)
				s.air(0.01 + i * 0.11, l, s.r(-4.0, 0.0), {"a": [Score.BAND, 1.1], "gust": 50.0, "body": [[420, 120, 0.4], [900, 170, 0.4]]}, {"fa": [0, s.r(2600.0, 3400.0), l, s.r(3400.0, 4400.0)], "gust": 0.4, "body": 0.25, "gain": [0, 0, 0.008, 1, l * 0.8, 0.8, l, 0]})
		"sticker":                               # slapped on with a flat paw
			s.take(0.3)
			s.hit(0.002, MakeMatter.under(s, "paper", 0.9), 1.0, 1.0, 1200.0, 0.0015)
			s.ring(0.0)
			s.air(0.0, 0.09, -2.0, {"a": [Score.BAND, 1.1], "glide": 0.0004}, {"fa": 2100, "gain": [0, 1, 0.004, 0.6, 0.02, 0.2, 0.085, 0]})
		"tick":
			s.take(0.07)
			s.hit(0.001, some(s, [[1900, 420, 1.0], [3300, 560, 0.7], [820, 260, 0.6]]), 1.0, 1.0, 0.0, 0.0003)
			s.ring(0.0)
		"pick":
			s.take(0.12)
			s.hit(0.001, some(s, [[980, 190, 1.0], [2150, 330, 0.7], [430, 130, 0.8]]), 1.0, 1.0, 0.0, 0.0004)
			s.hit(0.034, some(s, [[1300, 230, 1.0], [2800, 380, 0.6]]), 0.6, 1.0, 0.0, 0.0004)
			s.ring(0.0)
		"wish", "title":                         # a few bars of the vibraphone
			var tune := [65, 69, 72, 76] if of == "wish" else [53, 60, 64, 67, 70, 74]
			var step := 0.085 if of == "wish" else 0.05
			s.take(2.0 if of == "wish" else 3.2, {"room": 0.2, "fade_out": 0.3})
			for i in tune.size():
				var f := 440.0 * pow(2.0, (tune[i] - 69) / 12.0)
				s.hit(0.004 + i * step, s.tones([[f, 1.9, 1.0], [f * 1.001, 2.1, 0.5], [f * 3.98, 7.5, 0.22], [f * 10.3, 30, 0.06]]), 0.8 + 0.05 * i, 1.0, 0.0, 0.0015)
			s.ring(0.0)
