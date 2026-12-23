class_name Ambience
extends Node
## The house breathes: wind at the windows, birds by day, an owl at night, warm radiators that tick, beams that move, the refrigerator that starts and stops, the church bell far away.
## What it plays follows the hour and the room of the cat. Furniture may take over: a node in the group "sounds_fridge" says where the refrigerator stands.

static var wind := -1.0                        ## 0 calm .. 1 storm. Below 0 it changes slowly by itself
static var on := true

## name: [seconds between two, at least and at most, from hour, to hour (may pass midnight), where, dB]
const NOW_AND_THEN := {
	&"bird_tit": [14.0, 50.0, 7.8, 16.2, "window", 0.0], &"bird_sparrow": [9.0, 40.0, 8.0, 16.4, "window", 0.0], &"bird_robin": [35.0, 110.0, 7.2, 17.2, "window", 0.0], &"bird_crow": [60.0, 200.0, 8.0, 16.6, "window", 0.0],
	&"bird_owl": [60.0, 170.0, 21.5, 5.5, "window", 0.0], &"car": [70.0, 200.0, 6.5, 23.5, "window", 0.0], &"dog": [150.0, 420.0, 7.0, 22.0, "window", 0.0], &"snow_slide": [170.0, 480.0, 10.0, 16.5, "window", 0.0],
	&"wind_gust": [18.0, 70.0, 0.0, 24.0, "window", 0.0], &"radiator_tick": [3.0, 13.0, 5.8, 23.0, "radiator", 0.0], &"radiator_gurgle": [60.0, 200.0, 5.8, 23.0, "radiator", 0.0], &"beam": [20.0, 80.0, 21.0, 7.5, "ceiling", 0.0]}

var _wait := {}
var _winds := {}                               ## opening -> handle
var _breeze := 0.3
var _look := 0.0
var _hush := 0
var _fridge := 0
var _fridge_left := 25.0
var _strikes := 0
var _strike := 0.0


func _ready() -> void:
	name = "Ambience"
	for n: StringName in NOW_AND_THEN: _wait[n] = randf_range(0.2, 1.0) * NOW_AND_THEN[n][1]
	_hush = Sfx.loop(&"hush")
	Bus.hour_passed.connect(func(hour: int, _day: int) -> void:
		if hour >= 7 and hour <= 22 and World.clock and World.clock.speed <= 1.5: _strikes = 4 if hour == 12 else 1)


func _process(dt: float) -> void:
	if not Sfx.ready_: return
	if not on:
		_quiet()
		return
	if _hush == 0: _hush = Sfx.loop(&"hush")
	var hour: float = World.clock.hour if World.clock else 12.0
	for n: StringName in _wait:
		_wait[n] -= dt
		if _wait[n] > 0.0: continue
		var r: Array = NOW_AND_THEN[n]
		_wait[n] = randf_range(r[0], r[1])
		var open: bool = hour >= r[2] and hour <= r[3] if r[2] < r[3] else hour >= r[2] or hour <= r[3]
		if open: Sfx.play(n, _place(r[4]), r[5] + (12.0 * (_breeze - 0.7) if n == &"wind_gust" else randf_range(-5.0, 1.0)))
	_strike -= dt
	if _strikes > 0 and _strike <= 0.0:
		_strikes -= 1
		_strike = 2.6
		Sfx.play(&"church_bell", _place("window"))
	_look -= dt
	if _look > 0.0: return
	_look = 0.7
	_breeze = wind if wind >= 0.0 else clampf(_breeze + randf_range(-0.05, 0.05), 0.12, 0.6)
	_blow()
	_cool(0.7)


## The two nearest windows let the wind be heard.
func _blow() -> void:
	var list := []
	for n: StringName in Plan.OPENINGS:
		if Plan.OPENINGS[n].kind in ["window", "slider"]: list.append([window(n).distance_squared_to(Sfx.space.ears), n])
	list.sort()
	var near := [list[0][1], list[1][1]]
	for n: StringName in _winds.keys():
		if n in near: continue
		Sfx.stop(_winds[n], 1.5)
		_winds.erase(n)
	for n: StringName in near:
		if not _winds.has(n): _winds[n] = Sfx.loop_at(&"wind", window(n), -30.0, randf_range(0.94, 1.06))
		Sfx.tune(_winds[n], lerpf(-13.0, 9.0, _breeze), lerpf(0.9, 1.15, _breeze))


func _cool(dt: float) -> void:
	_fridge_left -= dt
	if _fridge_left > 0.0: return
	var at := _fridge_at()
	if _fridge == 0:
		Sfx.play(&"fridge_on", at)
		_fridge = Sfx.loop_at(&"fridge", at)
		_fridge_left = randf_range(70.0, 130.0)
	else:
		Sfx.stop(_fridge, 0.5)
		Sfx.play(&"fridge_off", at)
		_fridge = 0
		_fridge_left = randf_range(45.0, 100.0)


func _fridge_at() -> Vector3:
	var n := get_tree().get_first_node_in_group(&"sounds_fridge") as Node3D
	if n: return n.global_position + Vector3.UP * 0.4
	if Plan.stations.has(&"fridge"): return (Plan.stations[&"fridge"].at as Transform3D) * Vector3(0, 0.4, -0.6)
	return Vector3(-2.1, 0.4, -4.6)


func _place(where: String) -> Vector3:
	match where:
		"radiator":
			var r: Dictionary = Plan.RADIATORS[Plan.RADIATORS.keys().pick_random()]
			return r.at + Vector3.UP * 0.3
		"ceiling":
			var c := Plan.center(Plan.ROOMS.keys().pick_random())
			return c + Vector3(randf_range(-1.0, 1.0), Plan.CEIL, randf_range(-1.0, 1.0))
	var best := [&"living_south", &"living_west", &"kitchen_north", &"office_east", &"bedroom_south", &"bedroom_east", &"kitchen_west"]
	best.sort_custom(func(a: StringName, b: StringName) -> bool: return window(a).distance_squared_to(Sfx.space.ears) < window(b).distance_squared_to(Sfx.space.ears))
	return window(best[randi() % 3])


## A point just inside of a window.
static func window(n: StringName) -> Vector3:
	var o: Dictionary = Plan.OPENINGS[n]
	var mid: float = (o.from + o.to) * 0.5
	var y: float = (o.sill + o.head) * 0.5
	return Vector3(mid, y, o.at - signf(o.at) * 0.15) if o.run == "x" else Vector3(o.at - signf(o.at) * 0.15, y, mid)


func _quiet() -> void:
	for n: StringName in _winds: Sfx.stop(_winds[n], 0.5)
	_winds.clear()
	Sfx.stop(_hush, 0.5)
	Sfx.stop(_fridge, 0.5)
	_hush = 0
	_fridge = 0
	_look = 0.0
