extends RefCounted
## Short, deterministic recipes on the game's sound worker. Keep the Depot
## cache separate so opening an old house never changes its bank.

const CACHE := "user://cache/depot/foley.bin"
const VERSION := 1
const LOOPS := [&"depot_hum", &"depot_van", &"depot_servo", &"depot_air"]
const LEVEL := {
	&"depot_hum": -40.0, &"depot_van": -26.0, &"depot_servo": -34.0,
	&"depot_air": -33.0, &"depot_seam": -32.0, &"depot_stamp": -22.0,
	&"depot_print": -23.0, &"depot_scan": -25.0, &"depot_mover_purr": -27.0,
	&"depot_cannon": -20.0, &"depot_sort_horn": -20.0,
	&"depot_calm": -22.5, &"depot_annoyed": -22.5, &"depot_offended": -21.5,
	&"depot_intercom": -26.0
}


static func prepare(y: Synth, done: Callable) -> void:
	var takes := _read()
	var cached := not takes.is_empty()
	if not cached:
		var score := Score.new()
		for id: StringName in LEVEL:
			score.rng.seed = hash(String(id))
			_write(score, id)
		var made := y.render(score)
		if made.size() != LEVEL.size(): return
		var i := 0
		for id: StringName in LEVEL:
			var take := made[i]
			takes[id] = [take.pcm, take.average if take.loop else take.loud]
			i += 1
		Keep.write(CACHE, func(f: FileAccess) -> void:
			f.store_32(VERSION)
			f.store_var(takes))
	var ready := {}
	for id: StringName in LEVEL:
		ready[id] = [Bank.wav(takes[id][0], id in LOOPS), takes[id][1]]
	if done.is_valid(): done.call_deferred(ready, cached)


static func _read() -> Dictionary:
	var f := FileAccess.open(Keep.source(CACHE), FileAccess.READ)
	if not f or f.get_length() < 8 or f.get_length() > 4 * 1024 * 1024: return {}
	if f.get_32() != VERSION: return {}
	var saved: Variant = f.get_var()
	if not saved is Dictionary or saved.size() != LEVEL.size(): return {}
	for id: StringName in LEVEL:
		var row: Variant = saved.get(id)
		if not row is Array or row.size() != 2: return {}
		if not row[0] is PackedByteArray or row[0].size() < 64 or row[0].size() % 2 != 0: return {}
		if not row[1] is float or not is_finite(row[1]) or row[1] < -65.0 or row[1] > 0.0: return {}
	return saved


static func _write(s: Score, id: StringName) -> void:
	match id:
		&"depot_van", &"depot_hum": _motor(s, id == &"depot_van")
		&"depot_servo", &"depot_mover_purr": _servo(s, id == &"depot_mover_purr")
		&"depot_air":
			s.take(2.3, {"loop": 0.31, "rumble": 65.0})
			s.air(0.0, s.whole(), 0.0, {"a": [Score.BAND, 1.3], "gust": 3.8},
					{"fa": 540, "gust": 0.2})
			s.air(0.0, s.whole(), -10.0, {"a": [Score.BAND, 0.16], "wobble": 0.08}, {"fa": 1170})
		&"depot_stamp", &"depot_seam": _clack(s, id == &"depot_stamp")
		&"depot_print":
			s.take(0.38, {"room": 0.12})
			s.air(0.0, 0.26, 0.0, {"kind": Score.PULSES, "jitter": 0.02, "colour": 3700,
					"body": [[520, 90, 0.9], [1130, 130, 0.63], [2460, 180, 0.42]]},
					{"rate": [0, 46, 0.05, 187, 0.19, 182, 0.26, 48], "dry": 0.12})
			s.air(0.03, 0.23, -6.0, {"a": [Score.BAND, 1.6]}, {"fa": 2350})
			s.hit(0.266, s.tones([[280, 65, 1.0], [760, 110, 0.5], [3900, 140, 0.4]]))
			s.ring(-2.0)
		&"depot_scan":
			s.take(0.31)
			var reader := s.tones([[1370, 24, 1.0], [2740, 42, 0.13]])
			s.hit(0.0, reader, 1.0, 0.76, 0.0, 0.003)
			s.hit(0.081, reader, 0.82, 1.0, 0.0, 0.003, 0.72)
			s.ring()
		&"depot_cannon":
			s.take(0.54, {"room": 0.23, "drive": 0.25})
			s.hit(0.0, s.tones([[132, 17, 1.0], [256, 22, 0.68], [676, 48, 0.38]]),
					1.0, 1.0, 0.0, 0.002, 1.0, -2.3)
			s.ring()
			s.air(0.0, 0.39, -3.0, {"a": [Score.BAND, 0.97]},
					{"fa": [0, 1870, 0.1, 730, 0.38, 260], "gain": [0, 1, 0.1, 0.41, 0.39, 0]})
		&"depot_sort_horn":
			s.take(1.06, {"room": 0.3, "drive": 0.5})
			var horn := s.tones([[189, 5, 0.6], [379, 5, 1.0], [567, 7, 0.67], [760, 9, 0.29]])
			s.hit(0.0, horn, 0.83, 1.0, 0.0, 0.021)
			s.hit(0.28, horn, 1.0, 1.03, 0.0, 0.026, 0.82)
			s.ring()
		&"depot_calm": _pa(s, [0.92, 1.17, 1.39], 168.0, 1.04)
		&"depot_annoyed": _pa(s, [1.22, 1.22, 0.86], 210.0, 0.85)
		&"depot_offended": _pa(s, [1.48, 1.11, 0.72], 252.0, 0.69)
		&"depot_intercom": _pa(s, [1.48, 1.11], 0.0, 0.0)


static func _motor(s: Score, van: bool) -> void:
	s.take(3.0, {"loop": 0.42, "room": 0.15})
	var hz := 19.0 if van else 24.0
	s.hit(0.0, s.tones([[hz * 2, 0, 0.54], [hz * 4, 0, 1.0], [hz * 7, 0, 0.23],
			[120, 0, 0.37], [120.67, 0, 0.12], [hz * 12, 0, 0.11]]))
	s.ring(-3.0 if van else 0.0)
	# A loose metal panel buzzes in time with the crank. The line is behind
	# a guard, the van suspension knocks quite close under the box.
	s.air(0.0, s.whole(), 0.0 if van else -9.0, {"kind": Score.PULSES, "jitter": 0.026,
			"colour": 1450, "gust": 2.1, "power": 0.55,
			"body": [[85, 21, 0.8], [170, 33, 0.6], [437, 80, 0.26], [914, 95, 0.1]]},
			{"rate": hz, "dry": 0.03, "gust": 0.19})
	s.air(0.0, s.whole(), -12.0, {"a": [Score.LOW, 1.5], "gust": 0.73},
			{"fa": 530 if van else 760, "gust": 0.23})


static func _servo(s: Score, purr: bool) -> void:
	s.take(0.93 if purr else 1.8, {"loop": 0.0 if purr else 0.2, "fade_out": 0.12})
	var rate: Variant = [0, 28, 0.36, 49, 0.77, 32, 0.93, 20] if purr else 91.0
	s.air(0.0, s.whole(), 0.0, {"kind": Score.PULSES, "jitter": 0.016, "power": 0.27,
			"colour": 1350, "body": [[172, 43, 1.0], [457, 65, 0.61], [1300, 130, 0.21]]},
			{"rate": rate, "dry": 0.07})
	s.air(0.0, s.whole(), -8.0, {"a": [Score.BAND, 0.45], "wobble": 0.03},
			{"fa": 315 if purr else 920})


static func _clack(s: Score, stamp: bool) -> void:
	s.take(0.49, {"room": 0.18})
	var plate := s.tones([[133, 21, 0.82], [346, 40, 0.63], [771, 33, 0.55], [1830, 62, 0.25]])
	s.hit(0.0, plate, 1.0, 0.84 if stamp else 1.29)
	s.hit(0.048 if stamp else 0.081, plate, 0.52, 1.13)
	s.ring()
	s.air(0.0, 0.135, -3.0 if stamp else -9.0, {"a": [Score.BAND, 1.45]},
			{"fa": 1370, "gain": [0, 1, 0.04, 0.28, 0.135, 0]})


## Relay, three rounded call tones, then a cramped little speaker. Formants
## change independently of pitch. The microphone leaves room for a real meow.
static func _pa(s: Score, pitches: Array, hz: float, inflection: float) -> void:
	s.take(1.39 if hz > 0.0 else 0.42, {"drive": 0.42, "room": 0.21, "rumble": 175.0})
	var bell := s.tones([[764, 12, 1.0], [1530, 24, 0.19], [2300, 27, 0.06]])
	for i in pitches.size():
		s.hit(0.028 + i * 0.145, bell, 1.0, pitches[i], 0.0, 0.004)
	s.ring(-2.5)
	s.air(0.0, 0.039, -13.0, {"a": [Score.BAND, 1.7]}, {"fa": 2620})
	if hz <= 0.0: return
	s.air(0.477, 0.83, -23.0, {"a": [Score.BAND, 1.4]}, {"fa": 1850})
	s.voice(0.501, 0.799, 0.0, {"jitter": 0.001, "shimmer": 0.012, "drift": 0.002, "bright": 3000.0},
			{"pitch": [0, hz, 0.19, hz * 1.12, 0.4, hz * 0.96, 0.74, hz * inflection],
			"f1": [0, 380, 0.12, 792, 0.2, 340, 0.29, 590, 0.42, 310, 0.53, 750, 0.74, 411],
			"f2": [0, 1060, 0.17, 1200, 0.29, 1880, 0.39, 1600, 0.55, 1150, 0.77, 870],
			"nose": 0.39, "breath": 0.08, "tense": 0.63,
			"gain": [0, 0, 0.03, 0.88, 0.15, 0.83, 0.195, 0.02, 0.24, 0.74,
					0.36, 0.68, 0.42, 0, 0.48, 0.88, 0.57, 1, 0.73, 0.65, 0.795, 0]})
