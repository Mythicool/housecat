class_name Director
extends Node
## The day as data: at these hours it sends Bus.event_started(id) and, when it has a length, event_ended. Robin, the robot and others act by themselves, they only listen.
## Every day also has one special event. Those that nobody can act yet are left out: a module that learns one sets World.sim.director.can[&"plumber"] = true.

## [hour, id, hours that it lasts]
const DAY := [
	[7.0, &"breakfast", 0.8], [10.0, &"video_call", 0.75], [12.5, &"lunch", 0.6], [14.0, &"parcel", 0.4], [16.4, &"dusk", 0.0], [18.0, &"dinner", 0.4],
	[19.6, &"television", 2.4], [22.5, &"bedtime", 0.0], [3.0, &"cat_hour", 1.0],
]
## id: [from hour, to hour, hours that it lasts, words of the cat when it begins]
const SPECIAL := {
	&"snow_storm": [8.0, 13.0, 6.0, "The sky is falling. In small pieces."], &"fly": [9.0, 15.0, 3.0, "A fly. Finally someone with ambition."], &"power_cut": [17.2, 20.0, 1.2, "Someone has switched off the evening. You see fine."],
	&"big_parcel": [13.8, 14.4, 0.3, "A big box! There was something in it. Who cares."],
	&"guest": [15.0, 17.0, 1.5, "Someone else is here. They smell of dog."], &"plumber": [9.5, 11.0, 1.0, "The bell. A man with a red box. He smells of pipes."], &"bath_day": [10.0, 16.0, 0.4, "Robin has filled the tub. Robin is looking at you."],
	&"vet": [9.0, 10.0, 1.5, "The box with the door is out. You do not live here any more."], &"baking": [15.0, 17.0, 1.2, "It smells of butter. You love butter. You have always loved Robin."],
}

var can := {&"snow_storm": true, &"fly": true, &"power_cut": true, &"big_parcel": true}
var special: StringName = &""    ## of today
var special_at := 0.0
var running := {}                ## id -> hour (counted on over midnight) when it ends
var _was := -1.0
var _last_special: StringName = &""


func plan_day(day: int) -> void:
	var list: Array = can.keys().filter(func(k: StringName) -> bool: return can[k] and k != _last_special and SPECIAL.has(k))
	special = &"big_parcel" if day == 1 else (list[randi() % list.size()] if not list.is_empty() else &"")
	_last_special = special
	if special != &"": special_at = randf_range(SPECIAL[special][0], SPECIAL[special][1])


func _process(_dt: float) -> void:
	if World.clock == null or World.state != &"playing": return
	var now := World.clock.day * 24.0 + World.clock.hour
	if _was < 0.0 or now < _was or now - _was > 3.0: _was = now
	if now == _was: return
	for e: Array in DAY: if _passed(e[0], now): start(e[1], e[2])
	if special != &"" and _passed(special_at, now):
		start(special, SPECIAL[special][2])
		Bus.thought.emit(SPECIAL[special][3], 6.0)
	for id: StringName in running.keys():
		if now < float(running[id]): continue
		running.erase(id)
		Bus.event_ended.emit(id)
	_was = now


## A life was opened in the middle of a snow storm, a power cut or the visit of a fly: it goes on for the rest of its time. What Robin acts has to wait for another day.
func go_on() -> void:
	_was = World.clock.day * 24.0 + World.clock.hour          # even the first tick can cross bedtime
	if not special in [&"snow_storm", &"fly", &"power_cut"]: return
	var rest: float = special_at + SPECIAL[special][2] - World.clock.hour
	if World.clock.hour >= special_at and rest > 0.05: start(special, rest)


func _passed(hour: float, now: float) -> bool:
	var day := floorf(now / 24.0) * 24.0
	return _was < day + hour and now >= day + hour or _was < day - 24.0 + hour and now >= day - 24.0 + hour


func start(id: StringName, hours := 0.0) -> void:
	if hours > 0.0: running[id] = World.clock.day * 24.0 + World.clock.hour + hours
	Bus.event_started.emit(id)


func is_on(id: StringName) -> bool: return running.has(id)
