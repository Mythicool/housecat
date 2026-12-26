extends RefCounted
## The four voices of the organ. Each is one loop of a flute of copper, worked out here (no file), and its tones are the same loop played faster. All tones come from one scale of five, so whatever a paw turns sounds well.

## Half tones above the deepest tone of the voice: closed, one quarter, two, three, open.
const STEPS := [[0, 2, 4, 7, 9], [0, 2, 5, 7, 9], [0, 4, 7, 9, 12], [0, 5, 12, 14, 17]]
const BASE := [293.66, 220.0, 146.83, 55.0]          ## D4 A3 D3 A1
const RATE := 22050
const LONG := 2                                        ## seconds, so a whole number of waves fits when the tone is a multiple of half a hertz
const LOUD := -25.0
const LEVEL := [-24.0, -5.0, -3.0, -1.5, 0.0]          ## closed: only a hum in the copper

var streams: Array[AudioStreamWAV] = []
var _loops := PackedInt32Array([0, 0, 0, 0])
var _pitch := PackedFloat32Array([1, 1, 1, 1])
var _db := PackedFloat32Array([-60, -60, -60, -60])
var _late := PackedFloat32Array([0, 0, 0, 0])          ## seconds since the tap was turned: the tone looks for its place
var _bend := 0.0


## For another core.
func work() -> void:
	for i in 4: streams.append(_flute(BASE[i], i))


static func _flute(tone: float, number: int) -> AudioStreamWAV:
	var waves := roundf(tone * LONG)
	var many := RATE * LONG
	var parts := [1.0, 0.30, 0.16, 0.05, 0.03] if number < 3 else [1.0, 0.75, 0.55, 0.32, 0.20, 0.12, 0.07]
	var rng := RandomNumberGenerator.new()
	rng.seed = 100 + number
	var breath := PackedFloat32Array()
	breath.resize(many)
	var low := 0.0
	var band := 0.0
	for turn in 2:          # the second time round it fits its own beginning
		for i in many:
			if turn == 0: breath[i] = rng.randf_range(-1.0, 1.0)
			else:
				low += (breath[i] - low) * 0.22
				band += (low - band) * 0.05
				breath[i] = low - band
	var pcm := PackedByteArray()
	pcm.resize(many * 2)
	var sum := 0.0
	var w := TAU * waves / many
	for i in many:
		var slow := TAU * i / many
		var s := 0.0
		var bend := 0.05 * sin(slow * 5.0)
		for k in parts.size(): s += float(parts[k]) * sin(w * i * (k + 1) + bend * (k + 1) + k * 0.7)
		s = s * (0.30 + 0.018 * sin(slow * 5.0 + 1.0) + 0.012 * sin(slow * 2.0)) * 0.72 + breath[i] * 0.10
		s = clampf(s, -0.98, 0.98)
		sum += s * s
		pcm.encode_s16(i * 2, int(s * 32000.0))
	var r := Bank.wav(pcm, true)
	r.mix_rate = RATE
	r.set_meta(&"own", linear_to_db(sqrt(sum / many)))
	return r


func start(places: Array[Vector3]) -> void:
	for i in 4:
		if _loops[i] == 0 and i < streams.size(): _loops[i] = Sfx.speak(streams[i], streams[i].get_meta(&"own"), LOUD, places[i], &"Effects")
		_db[i] = -50.0


func stop() -> void:
	for i in 4:
		if _loops[i] != 0: Sfx.stop(_loops[i], 0.5)
		_loops[i] = 0


func turned(i: int) -> void: _late[i] = 0.0


## The deepest tone of all pipes for a moment: somebody has sneezed into them.
func groan() -> void: _bend = 1.6


## open: quarters of the four taps. swell 0..1: the chord. calm 0..1: the cat rests, everything gets softer.
func tick(open: PackedInt32Array, swell: float, calm: float, dt: float) -> void:
	_bend = maxf(_bend - dt, 0.0)
	for i in 4:
		if _loops[i] == 0: continue
		_late[i] += dt
		var n := 0 if _bend > 0.0 else open[i]
		var want := pow(2.0, float(STEPS[i][n]) / 12.0)
		_pitch[i] = lerpf(_pitch[i], want, 1.0 - exp(-dt * 7.0))
		var off := 1.0 + 0.011 * exp(-_late[i] * 1.7) * sin(_late[i] * 21.0)          # water in the pipe
		var loud: float = 1.0 if _bend > 0.0 and i >= 2 else float(LEVEL[open[i]])
		_db[i] = lerpf(_db[i], loud + swell * 4.0 - calm * 1.5, 1.0 - exp(-dt * 4.0))
		Sfx.tune(_loops[i], _db[i], _pitch[i] * off)


## Four open taps, and no two of them sing the same tone: a chord of four.
static func is_chord(open: PackedInt32Array) -> bool:
	var seen := {}
	for i in 4:
		if open[i] == 0: return false
		seen[(int(STEPS[i][open[i]]) + [2, 9, 2, 9][i]) % 12] = true
	return seen.size() == 4 or seen.size() == 3 and open[3] == 1
