extends Node
## The state of the hall: how fast everything runs, and how much mischief there is. All machines multiply their pace with speed.
##   calm -> busy -> wild -> sort (the great sort, part "sort" plays it and calls calm_down) -> tidy -> calm

signal step_changed(step: StringName, before: StringName)
signal stopped(on: bool)                       ## the red button: everything stands, everything goes on
signal fuss_added(why: StringName, amount: float)

const SPEEDS := {&"calm": 0.8, &"busy": 1.2, &"wild": 2.4, &"sort": 2.4, &"tidy": 0.8}
const BUSY := 25.0
const WILD := 60.0
const FULL := 100.0
const BACK := 3.0                              ## so far below its limit a step ends again, or the lamps would flicker at the limit
const PATIENCE := 10.0                         ## seconds without mischief, then the fuss falls
const FALLS := 1.0                             ## each second
const FALLS_LOAFING := 3.0                     ## while the cat lies still
const LAZY: Array[StringName] = [&"loaf", &"sleep", &"curl", &"side"]
const GATHERS := 1.6                           ## how much the speed changes in a second
const BRAKES := 6.0                            ## and when somebody has hit STOP
const TIDY := 60.0
const SORT_MOST := 90.0                        ## a sort that nobody ends does not hold the hall for ever
const STOP_FUSS := 5.0

var speed := 0.8
var fuss := 0.0
var step: StringName = &"calm"
var _quiet := 0.0                              ## seconds since the last mischief
var _in_step := 0.0
var _stop := 0.0                               ## seconds that everything still stands
var _holds := {}                               ## who -> speed, the last one counts


func _physics_process(dt: float) -> void:
	_in_step += dt
	_quiet += dt
	if _stop > 0.0:
		_stop -= dt
		if _stop <= 0.0: stopped.emit(false)
	var goal := goal_speed()
	speed = move_toward(speed, goal, dt * (BRAKES if _stop > 0.0 else GATHERS))
	if step == &"sort":
		if _in_step > SORT_MOST: calm_down()
		return
	if _quiet > PATIENCE: fuss = maxf(fuss - dt * (FALLS_LOAFING if (World.cat as Cat).pose in LAZY else FALLS), 0.0)
	_choose_step()


## Where the speed is going to.
func goal_speed() -> float:
	if _stop > 0.0: return 0.0
	return _holds.values().back() if not _holds.is_empty() else SPEEDS[step]


## Every mischief of the hall.
func add(much: float, why: StringName) -> void:
	if step == &"sort" or much <= 0.0: return
	var before := fuss
	fuss = minf(fuss + much, FULL)
	_quiet = 0.0
	fuss_added.emit(why, fuss - before)
	_choose_step()


## The red button. All faces turn to the cat.
func stop(seconds := 4.0) -> void:
	add(STOP_FUSS, &"stop")
	var stood := _stop > 0.0
	_stop = seconds
	if not stood: stopped.emit(true)
	_depot().stare(World.cat, seconds)


func is_stopped() -> bool: return _stop > 0.0


## The desk or the sort holds the speed. Negative runs backwards.
func hold(who: StringName, at_speed: float) -> void:
	_holds.erase(who)
	_holds[who] = at_speed


func release(who: StringName) -> void: _holds.erase(who)


## The end of the great sort: the hall tidies itself up.
func calm_down() -> void:
	fuss = 0.0
	_go(&"tidy")
	get_tree().call_group(&"depot_tidy", &"tidy", TIDY)


## The cat goes home. The next visit begins calm.
func sleep() -> void:
	_holds.clear()
	fuss = 0.0
	if _stop > 0.0: stopped.emit(false)
	_stop = 0.0
	_go(&"calm")
	speed = SPEEDS[&"calm"]


func _choose_step() -> void:
	if fuss >= FULL: _go(&"sort")
	elif fuss >= WILD or step == &"wild" and fuss > WILD - BACK: _go(&"wild")
	elif fuss >= BUSY or step in [&"busy", &"wild"] and fuss > BUSY - BACK: _go(&"busy")
	elif step != &"tidy" or _in_step > TIDY: _go(&"calm")


func _go(to: StringName) -> void:
	if step == to: return
	var before := step
	step = to
	_in_step = 0.0
	var light: Node = _depot().light
	if light and light.has_method(&"alarm"): light.call(&"alarm", step in [&"wild", &"sort"])
	step_changed.emit(step, before)


func _depot() -> Node: return get_parent().get_parent()
