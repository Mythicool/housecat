extends RefCounted
## Signed distance from the merge. Negative metres run out to the hatch.
## The remainder is periodic, with an analytic helix between the straight runs.

const Depot := preload("res://src/depot/depot.gd")
const CENTRE := Vector3(0, 0, -2)
const TURNS := TAU * 2.0
const HELIX := sqrt(4.0 * TURNS * TURNS + 6.5 * 6.5)
const ENTRY := Vector3(0, 2, 11)
const HATCH := -10.0
const FAST := 2.5 / 0.8
const SLIDE := 5.0 / 0.8
const SEGMENTS := 64
const PUSH_CYCLE := 0.63                  ## extend, then withdraw before accepting another carton

var lines: Array[Dictionary] = []
var top: float
var foot: float
var length := HATCH
var push_at: float


func _init() -> void:
	_line(Vector3(0, 2, 21), ENTRY)
	_line(ENTRY, Vector3(4.5, 2, 10))
	# Each cross-belt reaches half a metre back over its approach. Finish
	# climbing before that overlap or the cat and cartons hit a 15 cm lip.
	_line(Vector3(4.5, 2, 10), Vector3(4.5, 7.5, -7.25))
	_line(Vector3(4.5, 7.5, -7.25), Vector3(4.5, 7.5, -8))
	_line(Vector3(4.5, 7.5, -8), Vector3(0, 7.5, -8))
	_line(Vector3(0, 7.5, -8), Vector3(0, 7.5, -4))
	top = length
	length += HELIX
	foot = length
	_line(Vector3(0, 1, -4), Vector3(-4.5, 1, -4), FAST)
	push_at = length + 11.0
	_line(Vector3(-4.5, 1, -4), Vector3(-4.5, 1, 10), FAST)
	var merge := ENTRY - Vector3(0.675, 0, 0.15)
	_line(Vector3(-4.5, 1, 10), merge)
	_line(merge, ENTRY)


func _line(a: Vector3, b: Vector3, gear := 1.0) -> void:
	var dir := a.direction_to(b)
	var from := length
	length += a.distance_to(b)
	lines.append({"a": a, "b": b, "dir": dir, "from": from, "end": length, "gear": gear,
			"frame": Transform3D(Basis.looking_at(dir), (a + b) * 0.5)})


func on_line(s: float) -> float:
	return fposmod(s, length) if s >= length else maxf(s, HATCH)


func gear(s: float) -> float:
	if s < top: return 1.0
	if s < foot: return SLIDE
	return FAST if s < push_at + 3.0 else 1.0


func point(s: float) -> Transform3D:
	s = on_line(s)
	if s >= top and s < foot:
		var t := (s - top) / HELIX
		var a := t * TURNS
		var dir := Vector3(-2.0 * cos(a), -6.5 / TURNS, 2.0 * sin(a))
		return Transform3D(Basis.looking_at(dir), Depot.MIDDLE + curve(t))
	for line in lines:
		if s < line.end:
			return Transform3D(line.frame.basis, Depot.MIDDLE + line.a + line.dir * (s - line.from))
	return Transform3D(Basis.IDENTITY, Depot.MIDDLE + ENTRY)


## Radius is measured in the flat plane, so the slide is level from left to right.
static func curve(t: float, r := 2.0) -> Vector3:
	return CENTRE + Vector3(-r * sin(t * TURNS), 7.5 - 6.5 * t, -r * cos(t * TURNS))


func near(world: Vector3) -> float:
	var p := world - Depot.MIDDLE
	var best := INF
	var s := 0.0
	for line in lines:
		var delta: Vector3 = p - line.a
		var d := clampf(delta.dot(line.dir), 0.0, line.end - line.from)
		var error := (delta - (line.dir as Vector3) * d).length_squared()
		if error < best:
			best = error
			s = line.from + d
	# Resolve the two turns by height, then project along the actual slope.
	var q := p - CENTRE
	var a := fposmod(atan2(-q.x, -q.z), TAU)
	for i in 2:
		var t := (a + i * TAU) / TURNS
		var dir := Vector3(-2.0 * cos(a), -6.5 / TURNS, 2.0 * sin(a)).normalized()
		t = clampf(t + (p - curve(t)).dot(dir) / HELIX, 0.0, 1.0)
		var error := p.distance_squared_to(curve(t))
		if error < best:
			best = error
			s = top + t * HELIX
	return on_line(s)
