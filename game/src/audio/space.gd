class_name Space
extends RefCounted
## How a sound gets from its place to the ears of the cat: distance, open and closed doors, windows, and the echo of the room it comes from.
## Sound from another room comes out of the doorway, quieter and duller. The way is found on the floor plan, without a single ray cast.

const FALL := 15.0                             ## dB per ten times the distance. In a furnished room less than outside, because the walls give much of it back
const NEAR := 0.45                             ## closer than this it does not get louder (metres)
const WALL_DB := -31.0                         ## what is left when a sound can only go through the wall
const EARS := 0.35                             ## the ears are this far on the way from the cat to the camera

## Echo by room. size and damp as in AudioEffectReverb, wet: how much of it. Measured with t_sound: about 0.35 s of echo in the living room, 1.0 s in the bath
const ECHO := {
	&"soft": {"size": 0.30, "damp": 0.62, "wet": 0.085, "pre": 9.0, "high": 0.22}, &"mid": {"size": 0.40, "damp": 0.45, "wet": 0.115, "pre": 7.0, "high": 0.2},
	&"hard": {"size": 0.62, "damp": 0.16, "wet": 0.21, "pre": 5.0, "high": 0.12}, &"far": {"size": 0.46, "damp": 0.60, "wet": 0.34, "pre": 14.0, "high": 0.2}}
const KIND := {&"living": &"soft", &"bedroom": &"soft", &"entry": &"mid", &"kitchen": &"mid", &"utility": &"mid", &"hall": &"mid", &"office": &"soft", &"bath": &"hard", &"outside": &"far"}

static var sense := 0.0                        ## 0..1, the cat listens hard (key "sense"): walls count less

var ears := Vector3.ZERO
var room: StringName = &"living"
var db := 0.0                                  ## the answer of hear()
var dull := 20000.0                            ## Hz, above this it gets weaker
var from := Vector3.ZERO                       ## the place where the ears think it is
var bus: StringName = &"soft"
var _doors := []                               ## [room a, room b, name, kind, along x?, at, from, to]
var _ways := {}                                ## "kitchen>bath" -> list of ways, each a list of doors


func _init() -> void:
	for n: StringName in Plan.OPENINGS:
		var o: Dictionary = Plan.OPENINGS[n]
		var mid: float = (o.from + o.to) * 0.5
		var a := Vector3(mid, 1.0, o.at - 0.3) if o.run == "x" else Vector3(o.at - 0.3, 1.0, mid)
		var b := Vector3(mid, 1.0, o.at + 0.3) if o.run == "x" else Vector3(o.at + 0.3, 1.0, mid)
		_doors.append([Plan.room_at(a), Plan.room_at(b), n, String(o.kind), o.run == "x", o.at, o.from, o.to])
	_doors.append([&"hall", &"entry", &"", "open", true, -1.0, 0.4, 2.4])            # one space, there is no wall
	var rooms: Array = Plan.ROOMS.keys() + [&"outside"]
	for a: StringName in rooms:
		for b: StringName in rooms:
			if a != b:
				var list := []
				_find(a, b, [a], [], list)
				_ways["%s>%s" % [a, b]] = list


## All ways from room to room with at most four doors. Nothing walks through the garden.
func _find(at: StringName, to: StringName, seen: Array, way: Array, out: Array) -> void:
	for d: Array in _doors:
		var next: StringName = d[1] if d[0] == at else (d[0] if d[1] == at else &"")
		if next == &"" or seen.has(next): continue
		if next == to: out.append(way + [d])
		elif way.size() < 3 and next != &"outside": _find(next, to, seen + [next], way + [d], out)


## Where the ears are now. The view gives the direction, see Sfx.
func listen(at: Vector3) -> void:
	ears = at
	room = Plan.room_at(at)


## Fills db, dull, from and bus for a sound at this place. Takes about 0.03 ms when it comes from another room.
func hear(at: Vector3) -> void:
	var there := Plan.room_at(at)
	from = at
	dull = 20000.0
	bus = KIND.get(there, &"mid")
	var straight := ears.distance_to(at)
	if there == room:
		db = _fall(straight)
		return
	var best := _fall(straight) + WALL_DB + 14.0 * sense
	var best_dull := 380.0 + 1200.0 * sense
	for way: Array in _ways.get("%s>%s" % [room, there], []):
		var p := ears
		var long := 0.0
		var loss := 0.0
		var hz := 20000.0
		var first := Vector3.ZERO
		for d: Array in way:
			var q := _through(d, p, at)
			long += p.distance_to(q)
			if first == Vector3.ZERO: first = q
			p = q
			var shut := _closed(d)
			loss += lerpf(-1.3 if d[3] != "open" else 0.0, -21.0, shut) * (1.0 - 0.6 * sense)
			hz = minf(hz, lerpf(hz * 0.80 if d[3] != "open" else hz, 620.0, sqrt(shut)))
		long += p.distance_to(at)
		var one := _fall(long) + loss
		if one <= best: continue
		best = one
		best_dull = hz
		from = ears + (first - ears).normalized() * maxf(long, 0.3) if first.distance_to(ears) > 0.35 else at
	db = best
	dull = best_dull
	if best_dull < 9000.0 or straight > 4.0: bus = &"far"


func _fall(d: float) -> float:
	return -FALL * log(maxf(d, NEAR)) / 2.302585


## The point of an opening that lies closest to the straight line.
func _through(d: Array, a: Vector3, b: Vector3) -> Vector3:
	var at: float = d[5]
	if d[4]:
		var k := clampf((at - a.z) / (b.z - a.z), 0.0, 1.0) if absf(b.z - a.z) > 0.01 else 0.5
		return Vector3(clampf(lerpf(a.x, b.x, k), d[6] + 0.08, d[7] - 0.08), lerpf(a.y, b.y, k), at)
	var j := clampf((at - a.x) / (b.x - a.x), 0.0, 1.0) if absf(b.x - a.x) > 0.01 else 0.5
	return Vector3(at, lerpf(a.y, b.y, j), clampf(lerpf(a.z, b.z, j), d[6] + 0.08, d[7] - 0.08))


## 0 wide open .. 1 shut
func _closed(d: Array) -> float:
	match d[3]:
		"arch", "open": return 0.0
		"door", "front":
			var doors: Variant = World.house.get("doors") if is_instance_valid(World.house) else null
			if doors is Dictionary and doors.has(d[2]) and is_instance_valid(doors[d[2]]): return 1.0 - clampf(float(doors[d[2]].call(&"openness")) * 3.0, 0.0, 1.0)
			return 1.0 - clampf(float(Plan.OPENINGS[d[2]].ajar) / 104.0 * 3.0, 0.0, 1.0)
	return 0.86                                # a window: not as thick as a wall


# =====================================================================  buses

const GROUPS := {&"Effects": "audio/effects", &"Voice": "audio/voice", &"Ambience": "audio/ambience", &"Music": "audio/music"}


## Master <- Effects, Voice, Ambience, Music. The first three have one echo for each kind of room: "Effects_soft", "Voice_hard" ...
static func make_buses() -> void:
	if AudioServer.get_bus_index(&"Effects") >= 0: return
	var limit := AudioEffectHardLimiter.new()
	limit.ceiling_db = -1.0
	limit.release = 0.12
	AudioServer.add_bus_effect(0, limit)
	for g: StringName in GROUPS:
		_bus(g, &"Master")
		if g == &"Music": continue
		for k: StringName in ECHO:
			var e: Dictionary = ECHO[k]
			var r := AudioEffectReverb.new()
			r.room_size = e.size
			r.damping = e.damp
			r.wet = e.wet
			r.dry = 1.0 if k != &"far" else 0.72
			r.predelay_msec = e.pre
			r.predelay_feedback = 0.0
			r.hipass = e.high
			r.spread = 1.0
			AudioServer.add_bus_effect(_bus(StringName("%s_%s" % [g, k]), g), r)
	var club := AudioEffectReverb.new()        # the trio plays in a small room of its own
	club.room_size = 0.42
	club.damping = 0.5
	club.wet = 0.10
	club.predelay_msec = 16.0
	club.predelay_feedback = 0.0
	club.hipass = 0.25
	AudioServer.add_bus_effect(AudioServer.get_bus_index(&"Music"), club)
	var duck := AudioEffectCompressor.new()    # it steps back while somebody speaks
	duck.sidechain = &"Voice"
	duck.threshold = -34.0
	duck.ratio = 3.0
	duck.attack_us = 30000.0
	duck.release_ms = 700.0
	AudioServer.add_bus_effect(AudioServer.get_bus_index(&"Music"), duck)
	levels()


static func _bus(name: StringName, to: StringName) -> int:
	AudioServer.add_bus()
	var i := AudioServer.bus_count - 1
	AudioServer.set_bus_name(i, name)
	AudioServer.set_bus_send(i, to)
	return i


## Takes the levels from the settings.
static func levels() -> void:
	AudioServer.set_bus_volume_db(0, _db(Cfg.v("audio/master")))
	for g: StringName in GROUPS: AudioServer.set_bus_volume_db(AudioServer.get_bus_index(g), _db(Cfg.v(GROUPS[g])))


static func _db(v: Variant) -> float:
	return -80.0 if float(v) <= 0.001 else linear_to_db(pow(float(v), 1.6))        # the slider feels even with this curve
