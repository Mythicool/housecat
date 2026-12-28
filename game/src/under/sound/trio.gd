extends RefCounted
## The trio of the game down here. It has pressed a record once, twelve bars of blues in F: that is what turns in the vinyl sea. And it plays live, for as long as the great metronome beats time for it.
##   trio.tick(near, beat, dt)        near 0..1 how much one hears of it, beat: beats a second of the metronome
##   trio.beaten()                    the metronome has just ticked: the trio puts its beat there

const RATE := 22050                      ## of the record. Old shellac has nothing above that
const TURNS := 100.0 / 3.0               ## turns a minute at which it sounds as it was played
const BARS := 12
const AHEAD := 0.26                      ## seconds of music that are ready in advance
const PULL := 0.22                       ## how fast it finds the beat again when the metronome has moved on
const LOST := 0.09                       ## beats. Whoever is so far beside at two ticks in a row stops and comes in again, as musicians do: pulling would take more than ten seconds
const KNOCK := 0.057                     ## seconds from the tick to the blow of wood that one hears: 0.045 in the sound itself (make_machines.gd), the rest until a player has begun

var playing := 0                         ## a mode of Band
var cost_ms := 0.0
var off := 0.0                           ## beats between the tick and the trio, for the tests
var _band: Band
var _loaded := false
var _player: AudioStreamPlayer
var _out: AudioStreamGeneratorPlayback
var _size := 0
var _busy := false
var _asked := false
var _near := 0.0
var _beats := 0.0                        ## beats that were handed over
var _tempo := 106.0
var _shift := 0.0
var _ticked := 0                         ## when the metronome has ticked last, microseconds. 0: not yet
var _is_new := false                     ## and nobody has compared it with the trio
var _lost := 0                           ## ticks in a row at which it was LOST. That happens when the computer was too busy to make the next notes in time, or a picture took so long that the metronome fell behind
var _goal := 0.0                         ## the tempo that the metronome wanted last


# --- the record ---

class Press:
	var bank: Bank
	var band: Band
	var frames := PackedVector2Array()
	var eighths := 0
	var ms := 0.0
	func _init(of: Bank) -> void: bank = of


## In the sound thread, a few bars in each job, so that the trio in the living room never waits for its double.
static func press(y: Synth, p: Press, done: Callable) -> void:
	var t0 := Time.get_ticks_usec()
	if p.band == null:
		p.band = Band.new()
		p.band.rng.seed = 78
		if not _load_samples(y, p.band, p.bank):
			if done.is_valid(): done.call_deferred(PackedVector2Array(), 0.0)
			return
		p.band.mode = Band.WALK
		p.band.tempo = Band.TEMPO[Band.WALK]
		p.band.blues = true
	# Band wraps the bar counter at the first eighth of the next chorus.
	# Keep one complete beat for the overlap, independent of its form.
	const CUT := BARS * 8 + 2
	for i in mini(16, CUT - p.eighths):
		p.frames.append_array(p.band.next(y, Band.WALK))
		p.eighths += 1
	p.ms += (Time.get_ticks_usec() - t0) / 1000.0
	if p.eighths < CUT: Sfx.work(press.bind(p, done))
	else:
		_release(y, p.band)
		if done.is_valid(): done.call_deferred(p.frames, p.ms)


## One channel, no bass drum and no silver, a needle that has seen better days. The end melts into the beginning.
static func master(raw: PackedVector2Array) -> Dictionary:
	var n := raw.size() / 2
	var x := PackedFloat32Array()
	x.resize(n)
	var low := 0.0
	var lower := 0.0
	var floor_ := 0.0
	var top := 0.0
	for i in n:
		var v := raw[i * 2] + raw[i * 2 + 1]
		low += (v.x + v.y - low) * 0.58      # nothing above 3 kHz
		lower += (low - lower) * 0.58
		floor_ += (lower - floor_) * 0.028   # and little below 100 Hz
		var y := lower - floor_ * 0.75
		x[i] = y
		top = maxf(top, absf(y))
	var melt := roundi(float(n) / (4 * BARS + 1))
	var long := n - melt
	var gain := 1.5 / maxf(top, 1e-6)
	var there := PackedByteArray()
	var back := PackedByteArray()
	there.resize(long * 2)
	back.resize(long * 2)
	var sum := 0.0
	for i in long:
		var y := x[i]
		if i < melt: y = y * sin(PI * 0.5 * i / melt) + x[long + i] * cos(PI * 0.5 * i / melt)
		y = tanh(y * gain) * 0.9             # it was cut too loud, as they all were
		sum += y * y
		there.encode_s16(i * 2, int(y * 32000.0))
		back.encode_s16((long - 1 - i) * 2, int(y * 32000.0))
	var own := linear_to_db(sqrt(sum / long))
	var r := {}
	for one: Array in [[&"groove", there], [&"groove_back", back]]:
		var w := Bank.wav(one[1], true)
		w.mix_rate = RATE
		r[one[0]] = [[w, own]]
	return r


# --- live ---

func start(under: Node) -> void:
	if Sfx.bank == null or _player: return
	var g := AudioStreamGenerator.new()
	g.mix_rate = 44100.0
	g.buffer_length = 0.8
	_player = AudioStreamPlayer.new()
	_player.name = "Trio"
	_player.stream = g
	_player.bus = &"Music"
	_player.volume_db = -80.0
	under.add_child(_player)


func wake() -> void:
	if _player == null: return
	_player.volume_db = -80.0
	_player.play()
	_out = _player.get_stream_playback()
	_size = _out.get_frames_available()
	_near = 0.0
	_busy = false
	_shift = 0.0
	_beats = 0.0
	_ticked = 0
	_is_new = false
	_lost = 0


func stop() -> void:
	if _player == null: return
	_player.stop()
	_out = null
	playing = Band.REST
	if _band: Sfx.work(_release.bind(_band))
	_band = null
	_asked = false
	_loaded = false


## The trio has played so many beats now. The driver takes its samples in blocks, some of them long: between two of them the clock goes on.
func _heard() -> float: return _beats + (AudioServer.get_time_since_last_mix() - (_size - _out.get_frames_available()) / 44100.0) * _tempo / 60.0


func beaten() -> void:
	_ticked = Time.get_ticks_usec()
	_is_new = true


func _since_tick() -> float: return (Time.get_ticks_usec() - _ticked) / 1e6


## Not while half a beat is on its way: then it lies in the buffer already and is not counted yet.
func _compare() -> void:
	if not _is_new or _busy or playing == Band.REST: return
	_is_new = false
	off = wrapf(_heard() - (_since_tick() - KNOCK) * _tempo / 60.0, -0.5, 0.5)
	_shift = -off
	_lost = _lost + 1 if absf(off) > LOST else 0


## Silence until the next blow of the metronome, or the one that would lie between two of them. So the first note is on the beat.
func _count_in() -> void:
	var one := 60.0 / _tempo
	var wait := fposmod(KNOCK - _since_tick(), one) - (_size - _out.get_frames_available()) / 44100.0 + AudioServer.get_time_since_last_mix()
	while wait < 0.08: wait += one
	var nothing := PackedVector2Array()
	nothing.resize(int(wait * 44100.0))
	_out.push_buffer(nothing)
	_beats = 0.0
	_is_new = false
	_lost = 0


## Two beats of the trio for each beat of the metronome. A slow one gives a walk, Presto is more than a drummer can take.
func tick(near: float, beat: float, dt: float) -> void:
	if _out == null: return
	_near = move_toward(_near, near, dt * (0.7 if near > _near else 1.2))
	_player.volume_db = linear_to_db(maxf(_near * _near, 0.0001))
	var want := Band.REST
	if near > 0.02 and beat > 0.1: want = Band.WALK if beat < 1.12 else Band.SWING
	if want == Band.REST and not _asked: return
	if not _asked:
		_asked = true
		_band = Band.new()
		_band.rng.randomize()
		Sfx.work(_load.bind(_band, Sfx.bank, _instruments))
	_compare()
	if not _loaded or _busy or _size - _out.get_frames_available() > int(AHEAD * 44100.0): return
	if want == Band.REST and _band.is_silent():
		playing = Band.REST
		return
	var starts := playing == Band.REST and want != Band.REST
	if starts and _ticked == 0: return
	_busy = true
	var goal := maxf(beat, 0.5) * 120.0
	# Only between two whole beats, or it would come in on the wrong half. And not while somebody moves the weight: then it follows as well as it can.
	if _lost > 1 and want != Band.REST and is_equal_approx(goal, _goal) and is_equal_approx(_beats, roundf(_beats)): starts = true
	_goal = goal
	if want != Band.REST:
		if starts or absf(goal - _tempo) > 8.0: _shift = 0.0
		_tempo = goal * (1.0 + clampf(_shift * PULL, -0.06, 0.06))
		_shift *= 0.75
	if starts: _count_in()
	Sfx.work(_next.bind(_band, want, _tempo, _out, _ready), true)


## In the original game Band owns a buffer. In the newer audio module Synth
## shares it among all trios, and load_from reports whether the upload worked.
static func _load_samples(y: Synth, band: Band, bank: Bank) -> bool:
	var ok: Variant = band.call(&"load_from", bank, y)
	return not y.failed and (ok == null or bool(ok))


static func _release(y: Synth, band: Band) -> void:
	if y.has_method(&"load_instruments"): return
	var buffer: RID = band.get(&"_buffer")
	if buffer.is_valid(): y.rd.free_rid(buffer)


static func _load(y: Synth, band: Band, bank: Bank, done: Callable) -> void:
	if _load_samples(y, band, bank) and done.is_valid(): done.call_deferred(band)


func _instruments(band: Band) -> void:
	if band == _band: _loaded = true


static func _next(y: Synth, band: Band, want: int, tempo: float, out: AudioStreamGeneratorPlayback, done: Callable) -> void:
	var t0 := Time.get_ticks_usec()
	if want != Band.REST:
		band.push = tempo / float(Band.TEMPO[want])
		band.tempo = tempo                   # at once: a clock does not get faster little by little
	var sound := band.next(y, want)
	out.push_buffer(sound)
	if done.is_valid(): done.call_deferred(band, want, band.half, sound.size(), (Time.get_ticks_usec() - t0) / 1000.0)


## The two halves of a beat are not equally long, because it swings. So it counts what was really played.
func _ready(band: Band, mode: int, half: int, frames: int, ms: float) -> void:
	if band != _band: return              # left and returned before the previous beat arrived
	playing = mode
	cost_ms = ms
	_busy = false
	_beats += frames / 44100.0 * _tempo / 60.0
	if half % 2 == 0: _beats = roundf(_beats)
