extends RefCounted
## The sound of a glass marble in a wooden groove: a loop of two seconds in which one hears the board more than the glass. Made of numbers, like every sound here. Call it on another core.

const RATE := 11025
const LONG := 2.0
## What a board of a metre and a half answers: hertz, how long it rings (1 = for ever), how loud
const WOOD := [[96.0, 0.9930, 1.0], [171.0, 0.9910, 0.8], [318.0, 0.9860, 0.45], [640.0, 0.9700, 0.22], [1480.0, 0.9200, 0.12]]


## [the loop, how loud it is by itself in dB]
static func make() -> Array:
	var n := int(RATE * LONG)
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var push := PackedFloat32Array()
	push.resize(n)
	for i in n:
		var t := float(i) / n
		push[i] = rng.randf_range(-1.0, 1.0) * (0.62 + 0.25 * sin(TAU * t) + 0.13 * sin(TAU * 3.0 * t + 1.0))          # no groove is even
		if rng.randf() < 0.0012: push[i] += rng.randf_range(5.0, 11.0)          # crumbs
	var out := PackedFloat32Array()
	out.resize(n)
	for w: Array in WOOD:
		var rings: float = w[1]
		var a := 2.0 * rings * cos(TAU * float(w[0]) / RATE)
		var b := -rings * rings
		var loud: float = w[2] * (1.0 - rings * rings)
		var y1 := 0.0
		var y2 := 0.0
		for again in 2:          # the first time only warms it up, so that the end of the loop fits to its beginning
			for i in n:
				var y := a * y1 + b * y2 + push[i]
				y2 = y1
				y1 = y
				if again: out[i] += y * loud
	var most := 0.0001
	for x in out: most = maxf(most, absf(x))
	var sum := 0.0
	var bytes := PackedByteArray()
	bytes.resize(n * 2)
	for i in n:
		var x := out[i] / most * 0.8
		sum += x * x
		bytes.encode_s16(i * 2, int(x * 32767.0))
	var s := AudioStreamWAV.new()
	s.format = AudioStreamWAV.FORMAT_16_BITS
	s.mix_rate = RATE
	s.loop_mode = AudioStreamWAV.LOOP_FORWARD
	s.loop_end = n
	s.data = bytes
	return [s, linear_to_db(sqrt(sum / n))]
