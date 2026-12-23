class_name Score
extends RefCounted
## Collects the numbers of many sounds for one run of the graphics card (Synth.render). A recipe is a function that writes one take into it:
##
##   s.take(0.9)                                               # seconds. A take is one version of a sound
##   var cup := s.tones([[1900, 30, 1.0], [4400, 60, 0.5]])    # the natural tones of a thing: Hz, fade per second, strength
##   s.hit(0.0, cup, 1.0)                                      # when, what, how hard
##   s.hit(0.09, cup, 0.4, 1.02)
##   s.ring(0.0)                                               # all hits so far become one layer
##   s.air(0.0, 0.03, -9.0, {"a": [BAND, 1.2]}, {"fa": 3000, "gain": [0, 1, 0.03, 0]})        # noise through a filter
##   s.voice(0.1, 0.5, -3.0, {}, {"pitch": [0, 500, 0.5, 700], ...})                          # a throat
##
## The number behind the length of a layer is its loudness in dB compared with the other layers. It is measured, so filters and widths do not change it.
## Curves are written as [time, value, time, value ...], time counts from the start of the layer. A single number means it stays the same.

const SR := 44100.0
const PIECE := 110250                          ## samples of one piece of a long layer (2.5 s)
const MELT := 700                              ## how long two pieces overlap
enum { NOISE, GRAINS, PULSES }                 ## kinds of air: smooth noise, single random grains, a row of pulses
enum { ALL, LOW, BAND, HIGH, NOTCH }           ## kinds of filter

const AIR := {"gain": 1.0, "fa": 1000.0, "fb": 1000.0, "rate": 100.0, "gust": 0.0, "beat": 0.0, "dry": 1.0, "body": 1.0}
const MOUTH := {"pitch": 200.0, "voice": 1.0, "breath": 0.0, "tense": 0.5, "f1": 700.0, "f2": 1300.0, "f3": 2600.0, "f4": 3500.0,
	"rough": 0.0, "hiss": 0.0, "hiss_hz": 5000.0, "hiss_width": 3000.0, "nose": 0.0, "trill": 0.0, "wide": 1.0, "gain": 1.0}
## The rest of a throat, see the head in throat.gdshaderinc. These are the values of a grown person.
const THROAT := {"glide": 0.012, "mouth_glide": 0.010, "jitter": 0.008, "shimmer": 0.06, "vib_hz": 5.2, "vib": 0.0, "drift": 0.012, "trill_hz": 25.0,
	"w1": 75.0, "w2": 95.0, "w3": 150.0, "w4": 220.0, "f5": 4500.0, "w5": 300.0, "f6": 5600.0, "w6": 400.0, "nose_hz": 270.0, "hole_hz": 460.0,
	"whistle": 0.0, "breath_hz": 700.0, "dark": 450.0, "bright": 6000.0, "oq_tense": 0.45, "oq_soft": 0.78, "leak": 0.0}

var d := PackedFloat32Array()
var rings := PackedFloat32Array()
var airs := PackedFloat32Array()
var throats := PackedFloat32Array()
var pieces := PackedFloat32Array()             ## [last block + 1, place, samples] per piece, for weigh.gdshaderinc
var layers := PackedFloat32Array()             ## [first block, blocks, samples] per layer, for tally.gdshaderinc
var refs := PackedFloat32Array()               ## 6 numbers per piece, for blend.gdshaderinc
var takes := PackedFloat32Array()              ## 6 numbers per take, the same
var whole_takes := PackedFloat32Array()        ## [last block + 1, place, samples] per take
var take_sums := PackedFloat32Array()          ## [first block, blocks, samples] per take
var pressed := PackedFloat32Array()            ## 10 numbers per take, for press.gdshaderinc
var starts := PackedInt32Array()               ## first number of every take in the result, two samples each
var samples := PackedInt32Array()              ## length of every take
var loops: Array[bool] = []
var ring_tiles := 0
var blend_tiles := 0
var press_tiles := 0
var blocks := 0                                ## pieces of 1024 samples that are weighed, of layers
var take_blocks := 0
var used := 0                                  ## work memory in pieces of 64 samples
var out := 0
var seconds := 0.0                             ## length of the take that is being written
var rng := RandomNumberGenerator.new()         ## recipes take all their chance from here, so a sound is the same at every start
var turn := 0                                  ## number of the take that is being written, 0, 1, 2 ...

var _n := 0
var _seed := 1
var _first_ref := 0
var _o := {}
var _set_at := PackedInt32Array()
var _set_n := PackedInt32Array()
var _set_slow := PackedFloat32Array()
var _ev := PackedFloat32Array()


## Starts a new take. options: loop (seconds of blending, makes it endless), room (0..1 near walls), drive (0 clean .. 2 dirty), rumble (Hz, everything below is cut), fade_in, fade_out (seconds)
func take(length: float, options := {}) -> void:
	close()
	seconds = length
	_o = options
	_n = int(ceil(length * SR / 2.0)) * 2
	_seed = rng.randi_range(1, 60000)
	_first_ref = refs.size()


## Ends the open take. Synth calls it too.
func close() -> void:
	if _n == 0: return
	if not _ev.is_empty(): ring()
	var blend := int(float(_o.get("loop", 0.0)) * SR)
	var total := _n + blend
	var place := used
	used += (total + 63) / 64
	blend_tiles += (total + 63) / 64
	takes.append_array([blend_tiles, total, place, _first_ref, (refs.size() - _first_ref) / 6, _o.get("drive", 0.0)])
	take_sums.append_array([take_blocks, (total + 1023) / 1024, total])
	take_blocks += (total + 1023) / 1024
	whole_takes.append_array([take_blocks, place, total])
	press_tiles += (_n / 2 + 63) / 64
	pressed.append_array([press_tiles, place, _n, out, blend, float(_o.get("fade_in", 0.0003)) * SR, float(_o.get("fade_out", 0.006)) * SR, samples.size(), _o.get("room", 0.0), _seed])
	starts.append(out)
	samples.append(_n)
	loops.append(blend > 0)
	out += _n / 2
	_n = 0


## Length of the open take with the part that is blended away at the end of a loop.
func whole() -> float:
	return seconds + float(_o.get("loop", 0.0))


## A random number between a and b.
func r(a: float, b: float) -> float:
	return rng.randf_range(a, b)


## x, a little higher or lower: near(100, 0.1) is 90 .. 110.
func near(x: float, share := 0.06) -> float:
	return x * (1.0 + rng.randf_range(-share, share))


# =====================================================================  things that ring

## Natural tones of a thing. list: [Hz, fade per second, strength] or [.., phase] for each. Fade 0 = it hums on.
func tones(list: Array) -> int:
	_set_at.append(d.size())
	_set_n.append(list.size())
	var slow := 1e9
	for m: Array in list:
		d.append(m[0])
		d.append(m[1])
		d.append(m[2])
		d.append(m[3] if m.size() > 3 else rng.randf() * TAU)
		slow = minf(slow, m[1])
	_set_slow.append(slow)
	return _set_at.size() - 1


## Strikes a set of tones. dull: tones above this many Hz get weaker (0 = none). up: seconds until the full strength, a soft hammer has 0.003.
## hold: how much faster it fades, for a thing that is touched. bend: how fast the tones rise, per second (a bubble has 5).
func hit(at: float, set_no: int, gain := 1.0, pitch := 1.0, dull := 0.0, up := 0.0002, hold := 1.0, bend := 0.0) -> void:
	var slow := _set_slow[set_no] * hold
	var from := int(at * SR)
	var total := _n + int(float(_o.get("loop", 0.0)) * SR)
	if from >= total: return
	var length := total - from
	if slow > 0.01: length = mini(length, int(7.6 / slow * SR) + 200)
	_ev.append(from)
	_ev.append(length)
	_ev.append(_set_at[set_no])
	_ev.append(_set_n[set_no])
	_ev.append(gain)
	_ev.append(pitch)
	_ev.append(1.0 / dull if dull > 0.0 else 0.0)
	_ev.append(up * SR)
	_ev.append(hold)
	_ev.append(bend)


## Makes one layer of all strikes since the last call.
func ring(db := 0.0, average := false) -> void:
	if _ev.is_empty(): return
	var a := 1 << 30
	var b := 0
	for i in range(0, _ev.size(), 10):
		a = mini(a, int(_ev[i]))
		b = maxi(b, int(_ev[i]) + int(_ev[i + 1]))
	for i in range(0, _ev.size(), 10): _ev[i] -= a
	_layer(b - a, db)
	var place := _piece(b - a, a, db, average)
	ring_tiles += (b - a + 63) / 64
	rings.append_array([ring_tiles, place, b - a, d.size(), _ev.size() / 10, 0])
	d.append_array(_ev)
	_ev.clear()


# =====================================================================  air and friction

## options: kind (NOISE, GRAINS, PULSES), a and b = [filter, damping] (damping 1.4 is flat, 0.1 sings), body = tones that ring along (up to 8, [Hz, fade, strength]),
## burst (seconds that one grain hisses, 0 = a bare click), click (0..1, the click in front of such a grain), power (GRAINS: how rare strong grains are, PULSES: how uneven), jitter, gust (Hz of random swelling), wobble (octaves that the filters wander),
## beat (Hz of a steady swell), colour (Hz, darker above), glide (seconds of smoothing). curves: see AIR
func air(at: float, length: float, db := 0.0, options := {}, curves := {}, average := false) -> void:
	var n := int(minf(length, whole() - at) * SR)
	if n < 32: return
	var keys := _keys(curves, AIR)
	var a: Array = options.get("a", [ALL, 1.0])
	var b: Array = options.get("b", [ALL, 1.0])
	var body: Array = options.get("body", [])
	var seed_ := rng.randi_range(1, 60000)
	_layer(n, db)
	var from := 0
	while from < n:                              # long layers are worked out in pieces side by side
		var long := mini(PIECE, n - from) if n - from < PIECE * 1.5 else PIECE
		if n - from < PIECE * 1.5: long = n - from
		var last := from + long >= n
		var with_tail := long if last else long + MELT
		var place := _piece(with_tail, int(at * SR) + from, db, average)
		airs.append(d.size())
		d.append_array([seed_, with_tail, place, keys.y, keys.x, options.get("kind", NOISE), options.get("burst", 0.0), options.get("power", 1.0), options.get("jitter", 0.0),
			a[0], a[1], b[0], b[1], options.get("gust", 3.0), options.get("wobble", 0.0), options.get("beat", 1.0), options.get("colour", 0.0), options.get("glide", 0.0015), body.size()])
		for part in 3:
			for i in 8: d.append(body[i][part] if i < body.size() else [100.0, 900.0, 0.0][part])
		d.append(options.get("click", 0.0))
		d.append(_o.get("rumble", 25.0))
		d.append(from)
		d.append(0 if from == 0 else 2048)
		d.append(0 if from == 0 else MELT)
		d.append(0 if last else MELT)
		from += long


# =====================================================================  throats

## options: see THROAT. curves: see MOUTH.
func voice(at: float, length: float, db := 0.0, options := {}, curves := {}) -> void:
	var keys := _keys(curves, MOUTH)
	throat(at, length, db, options, keys)


## The same with finished keys (first number, how many), see frames().
func throat(at: float, length: float, db: float, options: Dictionary, keys: Vector2i) -> void:
	var n := int(minf(length, whole() - at) * SR)
	if n < 32: return
	_layer(n, db)
	var place := _piece(n, int(at * SR), db, false)
	throats.append(d.size())
	d.append(rng.randi_range(1, 60000))
	d.append(n)
	d.append(place)
	d.append(keys.y)
	d.append(keys.x)
	for k: String in THROAT: d.append(options.get(k, THROAT[k]))
	d.append(_o.get("rumble", 25.0))


## Adds finished keys, 17 numbers each: time, then the values in the order of MOUTH.
func frames(list: PackedFloat32Array) -> Vector2i:
	var at := d.size()
	d.append_array(list)
	return Vector2i(at, list.size() / 17)


# =====================================================================  inside

func _layer(n: int, _db: float) -> void:
	layers.append(blocks)
	layers.append(0)
	layers.append(n)


## Makes room for a part of the newest layer and tells the blending where it goes.
func _piece(n: int, from: int, db: float, average: bool) -> int:
	var place := used
	used += (n + 63 + 32) / 64
	refs.append_array([layers.size() / 3 - 1, db_to_linear(db), from, 1.0 if average or _o.has("loop") else 0.0, place, n])
	blocks += (n + 1023) / 1024
	layers[layers.size() - 2] += (n + 1023) / 1024
	pieces.append_array([blocks, place, n])
	return place


## Writes the curves as keys that all share the same times. Returns the first number and how many keys there are.
func _keys(curves: Dictionary, all: Dictionary) -> Vector2i:
	var times := PackedFloat32Array([0.0])
	for k: String in curves:
		var c: Variant = curves[k]
		if c is float or c is int: continue
		for i in range(0, c.size(), 2):
			if not times.has(c[i]): times.append(c[i])
	times.sort()
	var width := all.size() + 1
	var at := d.size()
	d.resize(at + times.size() * width)
	for i in times.size(): d[at + i * width] = times[i]
	var col := 1
	for k: String in all:
		var c: Variant = curves.get(k, all[k])
		if c is float or c is int:
			var v := float(c)
			for i in times.size(): d[at + i * width + col] = v
		else:
			var p := 0
			var last: int = c.size() - 2
			for i in times.size():
				var t := times[i]
				while p < last and c[p + 2] <= t: p += 2
				var v: float = c[p + 1]
				if p < last and t > c[p]: v = lerpf(v, c[p + 3], (t - c[p]) / (c[p + 2] - c[p]))
				d[at + i * width + col] = v
		col += 1
	return Vector2i(at, times.size())
