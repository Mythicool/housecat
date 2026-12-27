extends RefCounted
## Who else falls up: the dust bunnies in a long gray ribbon, and the fat orange sleeper, who does not wake up. Both belong to other parts, here somebody only blows at them.

const Way := preload("res://src/under/storm/way.gd")
const FROM := 1.2                ## second in which the first bunny goes
const EACH := 0.24               ## and the next ones
const SNOW := 1.5                ## metres per second downwards
const NAP := 8.0                 ## the sleeper is heavy
const ARM := 17.0                ## metres from which the wind gets him

var ribbon := 0                  ## bunnies in the air, for the tests

var _under: Node3D
var _snowing := {}


func _init(under: Node3D) -> void: _under = under


func clear() -> void:
	_snowing.clear()
	ribbon = 0


func _herd() -> Array:
	var part: Node = _under.call(&"part", &"bunnies")
	return part.herd.list if part and part.get(&"herd") else []


func _sleeper() -> Node:
	var part: Node = _under.call(&"part", &"sleeper")
	return part if part and part.is_processing() else null


func blow(now: float, pull: float) -> void:
	ribbon = 0
	for b: Node3D in _herd():
		var since: float = now - FROM - EACH * b.num
		if since < 0.0 or b.state == b.DUST: continue
		if b.state != b.FLY: b.fly(Vector3.UP * 2.5)
		b.since = 0.0
		ribbon += 1
		# one behind the other on a screw that climbs
		var y := minf(1.2 + since * 2.4, 20.0)
		var c := Way.lean(now - b.num * 0.05, y)
		var a: float = now * 1.5 - b.num * 0.34
		var goal := Vector3(c.x + cos(a) * 2.7, y + sin(now * 2.0 + b.num) * 0.25, c.z + sin(a) * 2.7)
		# The direct route from the slipper to the first crack runs under the
		# peg bridge. Sweep round the north edge of the books and up the gap
		# between the tower and the shelves before joining the column.
		if now < 11.4:
			goal.z = minf(goal.z, -8.6 + 18.0 * smoothstep(7.0, 10.8, now))
			goal.x = lerpf(goal.x, 43.5 + cos(a) * 0.85, smoothstep(4.5, 6.3, now) * (1.0 - smoothstep(10.2, 11.4, now)))
		var to: Vector3 = goal - b.global_position
		b.v = (b.v as Vector3).lerp((to * 2.4).limit_length(9.0) * (1.0 if pull > 0.0 else 0.5) + (Vector3.DOWN * 2.0 if pull < 0.0 else Vector3.ZERO), 0.12)
	var s := _sleeper()
	if s == null or now < NAP: return
	var at: Vector3 = s.where()
	var c := Way.lean(now, at.y)
	var off := Vector3(c.x - at.x, 0.0, c.z - at.z)
	if s.state != s.FLIES:
		if not s.is_asleep() or off.length() > ARM or pull < 0.5: return
		s.thrown(Vector3.UP * 2.0)
	s.since = 1.0
	var top := minf(Way.top(at.x), Way.top(at.x + s._v.x * 0.3)) - 0.6
	var v := off.normalized() * clampf(off.length() - 2.0, -1.0, 5.5) + Way.speed(now) * 0.8 + off.cross(Vector3.UP).normalized() * 1.2 + Vector3.UP * 2.3 * pull
	if at.y > top - 1.0: v.y = minf(v.y, (top - at.y) * 2.5)
	# He still applies gravity in his own flight tick. Offset it at the same
	# 3/s response as the wind, or he cannot rise again after the sock releases.
	v.y += (s.UP if s._v.y > 0.0 else s.DOWN) / 3.0
	s._v = (s._v as Vector3).lerp(v, 0.05)


func hang() -> void:
	for b: Node3D in _herd():
		if b.state != b.FLY: continue
		_snowing[b] = true
		b.since = 0.0
		b.v = (b.v as Vector3) * 0.85 + Vector3.UP * 0.10
	var s := _sleeper()
	if s and s.state == s.FLIES:
		s.since = 1.0
		s._v = (s._v as Vector3) * 0.88 + Vector3.UP * 0.12


## Dust comes down like snow. The sleeper falls by himself, and he is a cat after all.
func snow(gone: float) -> void:
	ribbon = 0
	if _snowing.is_empty(): return
	for b: Node3D in _herd():
		if not _snowing.has(b): continue
		if b.state != b.FLY or gone > 22.0:
			_snowing.erase(b)
			continue
		ribbon += 1
		b.since = 0.0
		b.v = Vector3(sin(gone * 1.1 + b.num) * 0.5, -SNOW * (0.8 + 0.4 * b.brave), cos(gone * 0.9 + b.num * 2.0) * 0.5)
