class_name Clock
extends Node
## Time of day. One game hour lasts one real minute at speed 1, so a day is 24 minutes.

var hour := 7.5                  ## 0..24
var day := 1
var speed := 1.0                 ## a nap raises it
var running := false
var _last := -1


func _process(delta: float) -> void:
	if not running: return
	hour += delta / 60.0 * speed
	while hour >= 24.0:
		hour -= 24.0
		day += 1
		Bus.day_started.emit(day)
	_tell()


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
