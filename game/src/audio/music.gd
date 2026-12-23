class_name Music
extends Node
## The trio follows the mischief. Music.tension: 0 asleep .. 0.2 sneaking (a few single notes) .. 0.5 trotting (walking bass, brushes) .. 0.9 things break in a chain (full swing).
## Music.wild: 0 .. 1 zoomies (frantic). Set them from outside, or leave them below 0: then they follow the cat, broken things and mischief by themselves.
## It answers within one beat, it is quiet, and it often rests for a minute or two. Music.on = false switches it off (the record player and the piano have their own turn).

static var tension := -1.0
static var wild := -1.0
static var on := true
static var playing := Band.REST                ## what the band does now, see Band

const AHEAD := 0.27                            ## seconds of music that are ready in advance. A spoken line may keep the sound thread for a while
const PLAY := [45.0, 80.0]
const PAUSE := [50.0, 120.0]

var band := Band.new()
var cost_ms := 0.0                             ## time in the sound thread for one half beat, for the tests
var _player := AudioStreamPlayer.new()
var _out: AudioStreamGeneratorPlayback
var _size := 0
var _busy := false
var _loaded := false
var _chain := 0.0                              ## rises when things fall and break
var _calm := 20.0                              ## seconds until the next visit of the band (while it rests) or until it rests
var _resting := true


func _ready() -> void:
	name = "Music"
	process_mode = Node.PROCESS_MODE_PAUSABLE
	var g := AudioStreamGenerator.new()
	g.mix_rate = 44100.0
	g.buffer_length = 0.8
	_player.stream = g
	_player.bus = &"Music"
	add_child(_player)
	_player.play()
	_out = _player.get_stream_playback()
	_size = _out.get_frames_available()
	band.rng.randomize()
	Bus.prop_broke.connect(func(_p: Node, _at: Vector3, by_cat: bool) -> void: _chain = minf(_chain + (0.42 if by_cat else 0.1), 1.2))
	Bus.prop_fell.connect(func(_p: Node, _s: float, by_cat: bool) -> void: _chain = minf(_chain + (0.16 if by_cat else 0.03), 1.2))
	Bus.mischief.connect(func(_k: StringName, _w: Node, points: int, _at: Vector3) -> void: _chain = minf(_chain + clampf(points * 0.02, 0.05, 0.4), 1.2))
	Sfx.work(func(y: Synth) -> void:
		band.load_from(Sfx.bank, y)
		_loaded = true)


func _process(dt: float) -> void:
	_chain = maxf(_chain - dt * 0.07, 0.0)
	if not _loaded or _busy or _out == null: return
	var want := _want(dt)
	if want == Band.REST and band.is_silent():
		playing = Band.REST
		return
	if _size - _out.get_frames_available() > int(AHEAD * 44100.0): return
	_busy = true
	Sfx.work(func(y: Synth) -> void:
		var t0 := Time.get_ticks_usec()
		_out.push_buffer(band.next(y, want))
		playing = band.mode
		cost_ms = (Time.get_ticks_usec() - t0) / 1000.0
		_busy = false, true)


## What the band should do now.
func _want(dt: float) -> int:
	if not on or World.state == &"title" and tension < 0.0 and World.ui != null: return Band.REST
	var t := tension
	var w := wild
	var cat: Node3D = World.cat
	if is_instance_valid(cat):
		if w < 0.0: w = 1.0 if cat.get("zooming") else 0.0
		if t < 0.0:
			var v := absf(cat.speed)
			t = 0.12 if v < 0.1 else (0.2 if cat.sneaking or cat.stalking else clampf(0.25 + v * 0.14, 0.0, 0.7))
	t = clampf(maxf(t, 0.0) + _chain, 0.0, 1.0)
	_calm -= dt
	if w > 0.6: return _awake(Band.FRANTIC)
	if t > 0.76 or w > 0.3: return _awake(Band.SWING)
	if _calm <= 0.0:
		_resting = not _resting
		_calm = randf_range(PAUSE[0], PAUSE[1]) if _resting else randf_range(PLAY[0], PLAY[1])
	if _resting: return Band.REST
	var h: float = World.clock.hour if World.clock else 12.0
	if (h >= 21.5 or h < 6.0) and t < 0.5: return Band.NIGHT
	return Band.WALK if t >= 0.32 else Band.SNEAK


## Something is going on: the band is there at once and stays a little while afterwards.
func _awake(mode: int) -> int:
	_resting = false
	_calm = maxf(_calm, 12.0)
	return mode


## Lets the band play now, for example in the evening or at the end of a day.
func visit(seconds := 60.0) -> void:
	_resting = false
	_calm = seconds
