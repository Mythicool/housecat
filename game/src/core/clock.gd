class_name Clock
extends Node
## Time of day. One game hour lasts one real minute at speed 1, so a day is 24 minutes.

var hour := 7.5                  ## 0..24
var day := 1
var speed := 1.0                 ## a nap raises it
var running := false
var _last := -1
var _woke := -1                  ## the last day that has got its morning. -1: nobody knows, today counts as done

const MORNING := 6.5


func _process(delta: float) -> void:
	if not running: return
	# A life without a saved morning may cross dawn on the very first tick.
	if World.state == &"playing" and (_woke < 0 or _woke > day):
		_woke = day if hour >= MORNING else day - 1
	hour += delta / 60.0 * speed
	while hour >= 24.0:
		hour -= 24.0
		day += 1
		Bus.day_started.emit(day)
	_tell()
	if World.state == &"playing": _wake()


## Bus.morning, however the clock got here.
func _wake() -> void:
	if hour < MORNING or _woke >= day: return
	_woke = day
	Bus.morning.emit(day)
	Bus.event_started.emit(&"morning")          # the same dawn, after the house has reset for the day


# --- in the life of the cat (Sim.keepers) ---

func pack() -> Dictionary: return {"woke": _woke}
func unpack(d: Dictionary) -> void: _woke = int(d.get("woke", -1))


func set_time(h: float, d := -1) -> void:
	hour = fposmod(h, 24.0)
	if d > 0: day = d
	_tell()


func _tell() -> void:
	var h := int(hour)
	if h == _last: return
	_last = h
	Bus.hour_passed.emit(h, day)


func text() -> String:
	return "%d:%02d" % [int(hour), int(fmod(hour, 1.0) * 60.0)]
