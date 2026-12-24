class_name Innocent
extends Node
## "Nothing happened." Within 3 s after a run of 60 points or a crime of 12 the cat washes a paw as if it had always sat there. Half a second of that, and it is worth a quarter of what happened, more than half when Robin looks.

signal done(points: int, seen: bool)

const WITHIN := 3.0
const WASH := 0.5
const RUN := 60
const CRIME := 12
const PART := 0.25
const PART_SEEN := 0.6

var worth := 0                   ## what happened just now
var left := 0.0                  ## so long it still helps to look innocent
var seen: Variant = null         ## a test says if Robin looks
var _washed := -1.0              ## seconds, -1 = it does not wash


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_PAUSABLE
	Bus.cat_did.connect(func(verb: StringName, _w: Node) -> void: if verb == &"groom" and left > 0.0: _washed = 0.0)
	if World.sim: (World.sim as Sim).mischief.judged.connect(func(e: Dictionary) -> void: if int(e.points) >= CRIME: _arm(e.points))


func _arm(points: int) -> void:
	if left <= 0.0: worth = 0
	worth += points
	left = WITHIN


func after_run(bill: Dictionary) -> void: if int(bill.points) >= RUN: _arm(bill.points)


## The key would help now.
func is_time() -> bool: return left > 0.0 and _washed < 0.0


func _process(dt: float) -> void: step(dt)


func step(dt: float) -> void:
	if _washed < 0.0:
		left = maxf(left - dt, 0.0)
		return
	var c := World.cat as Cat
	if c and c.pose != &"groom" and _washed > 0.15:            # something else was more important
		_washed = -1.0
		return
	_washed += dt
	if _washed < WASH: return
	_washed = -1.0
	left = 0.0
	var looks: bool = seen if seen != null else (c != null and Mischief.who_sees(c) > 0)
	var points := maxi(roundi(worth * (PART_SEEN if looks else PART)), 1)
	worth = 0
	if World.sim: (World.sim as Sim).mischief.reward(points)
	done.emit(points, looks)
