class_name LivingHours
extends Node
## Switches the lamps of the living room by the clock, like HouseLight does it for the ceiling lamps, as long as the human does not do it (World.light.automatic).

## [on, off, brightness]
const HOURS := {
	&"floor_lamp": [[6.7, 8.1, 0.8], [16.1, 23.2, 1.0]],
	&"table_lamp": [[16.3, 22.7, 1.0]],
}
var _was := -9.0


func _process(_dt: float) -> void:
	if World.light == null or World.clock == null or not World.light.automatic: return
	var h := World.clock.hour
	if absf(h - _was) < 0.01: return
	_was = h
	for id: StringName in HOURS:
		var bright := 0.0
		for t: Array in HOURS[id]:
			if h >= t[0] and h < t[1]: bright = t[2]
		World.light.switch(id, bright > 0.0, bright if bright > 0.0 else 1.0)
