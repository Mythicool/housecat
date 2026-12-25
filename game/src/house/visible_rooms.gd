class_name VisibleRooms
extends Node
## Draws furniture only in rooms that the eye can see through doors and arches. The picture stays the same, the processor has half of the work.
## It is worked out on the floor plan: a cone of view starts at the eye and gets narrower in every opening. Only the place of the eye counts, not where it looks.
## Loose things and other nodes join a room with attach(room, node). A lamp of a room that is neither seen nor next to a seen room is switched off, too.

const NODES := {&"kitchen": "Kitchen", &"utility": "Utility", &"bath": "Bath", &"office": "Office", &"hall": "Hall", &"entry": "Hall", &"living": "Living", &"bedroom": "Bedroom"}
const MARGIN := 0.18             ## every opening counts as wider than it is, so a room is there before it comes into view (metres)
const LINGER := 0.5              ## seconds that a room stays after it was seen

var on := true                   ## false draws everything, for comparison
var seen := {}                   ## room -> true, for the rooms that the eye can see now
var also: Array[StringName] = [] ## rooms that a second eye looks at (the pet cameras while they record), src/goat/replay

var _links := {}                 ## room -> [[other room, one end, other end, name of the door or empty], ...]
var _panes := []                 ## [room, one end, other end, way out] of every window and of the glass door: from the porch one looks through these
var _eaves: Array[Node3D] = []   ## roof, its snow and its ice: seen from outside, or when one stands at the glass of the living room and looks up
var _extra := {}                 ## room -> nodes that others attached
var _left := {}                  ## room -> seconds until it disappears
var _last := Vector3.INF
var _age := 0.0


func _ready() -> void:
	name = "VisibleRooms"
	process_priority = 90        # after the camera has moved
	for n: StringName in Plan.OPENINGS:
		var o: Dictionary = Plan.OPENINGS[n]
		if not o.kind in ["arch", "door"]: continue
		_link(o.run, o.at, o.from, o.to, n if o.kind == "door" else &"")
	_link("x", -1.0, 0.4, 2.4, &"")          # hall and entry are one space
	for n: StringName in Plan.OPENINGS:
		var o: Dictionary = Plan.OPENINGS[n]
		if not o.kind in ["window", "slider"]: continue
		var x: bool = o.run == "x"
		var out := Vector2(0, signf(o.at)) if x else Vector2(signf(o.at), 0)          # the outer walls stand on both sides of the origin
		var mid: float = (o.from + o.to) * 0.5
		var inside := Plan.room_at((Vector3(mid, 0, o.at) if x else Vector3(o.at, 0, mid)) - Vector3(out.x, 0, out.y) * 0.3)
		_panes.append([inside, Vector2(o.from, o.at) if x else Vector2(o.at, o.from), Vector2(o.to, o.at) if x else Vector2(o.at, o.to), out])
	for r: StringName in Plan.ROOMS: _left[r] = LINGER


func _link(run: String, at: float, from: float, to: float, door: StringName) -> void:
	var mid := (from + to) * 0.5
	var a := Vector2(from - MARGIN, at) if run == "x" else Vector2(at, from - MARGIN)
	var b := Vector2(to + MARGIN, at) if run == "x" else Vector2(at, to + MARGIN)
	var side := Vector3(0, 0, 0.3) if run == "x" else Vector3(0.3, 0, 0)
	var center := Vector3(mid, 0, at) if run == "x" else Vector3(at, 0, mid)
	var r1 := Plan.room_at(center - side)
	var r2 := Plan.room_at(center + side)
	_links.get_or_add(r1, []).append([r2, a, b, door])
	_links.get_or_add(r2, []).append([r1, a, b, door])


## The node is hidden together with this room.
func attach(room: StringName, node: Node3D) -> void:
	_extra.get_or_add(room, []).append(node)
	if node is RigidBody3D and World.house.shadows: World.house.shadows.follow(node, room)
	node.visible = _left.get(room, 1.0) > 0.0


## The node has gone to another room.
func move(node: Node3D, from: StringName, to: StringName) -> void:
	if _extra.has(from): _extra[from].erase(node)
	attach(to, node)


## The node leaves the lists: its room no longer shows or hides it.
func detach(node: Node3D, room: StringName) -> void:
	if _extra.has(room): _extra[room].erase(node)


func is_open(door: StringName) -> bool:
	if door == &"" or World.house == null or not World.house.doors.has(door): return true
	return World.house.doors[door].angle > 0.03


func _process(delta: float) -> void:
	var cam := get_viewport().get_camera_3d()
	if cam == null: return
	_age += delta
	if cam.global_position.distance_to(_last) > 0.04 or _age > 0.2:
		_age = 0.0
		_last = cam.global_position
		look(_last)
	for r: StringName in _left:
		var before: bool = _left[r] > 0.0
		_left[r] = LINGER if seen.has(r) or not on else _left[r] - delta
		if (_left[r] > 0.0) != before: _show(r, not before)


## Fills seen for an eye at this place.
func look(eye: Vector3) -> void:
	seen.clear()
	var r := Plan.room_at(eye)
	if r == &"outside": _look_in(Vector2(eye.x, eye.z))
	else: _walk(seen, r, Vector2(eye.x, eye.z), 0.0, PI, [r])
	for q in also: seen[q] = true
	if _eaves.is_empty() and World.house and World.house.garden: _eaves.assign(World.house.garden.find_children("Roof*", "Node3D", false, false) + World.house.garden.find_children("Icicles*", "Node3D", false, false))
	var up := r == &"outside" or seen.has(&"living") and eye.z > 2.4
	for n in _eaves: if is_instance_valid(n) and n.visible != up and not n.has_meta(&"gone"): n.visible = up
	_lamps()


## Browser: the eye stands on the porch or in the snow before the house. Only what lies behind the panes is drawn, not the whole house.
func _look_in(at: Vector2) -> void:
	seen[&"living"] = true                   # the porch belongs to it, and its wall is always near
	for p: Array in _panes:
		var a: Vector2 = p[1] - at
		var b: Vector2 = p[2] - at
		if (at - (p[1] as Vector2)).dot(p[3]) < -0.12: continue          # on the other side of the house
		if Geometry2D.get_closest_point_to_segment(at, p[1], p[2]).distance_to(at) < 0.25:
			_walk(seen, p[0], at, 0.0, PI, [p[0]])               # in the niche of a window, or on the sill of the door
			continue
		var half := absf(angle_difference(a.angle(), b.angle())) * 0.5
		if half > 0.025: _walk(seen, p[0], at, (a.normalized() + b.normalized()).angle(), half, [p[0]])


## The rooms that light from this place can reach, or nothing when it is outside. Light goes the same ways as a look.
func reached(from: Vector3) -> Dictionary:
	var found := {}
	var r := Plan.room_at(from)
	if r != &"outside": _walk(found, r, Vector2(from.x, from.z), 0.0, PI, [r])
	return found


## mid and half: the cone of view in this room, radians.
func _walk(found: Dictionary, room: StringName, eye: Vector2, mid: float, half: float, way: Array) -> void:
	found[room] = true
	if way.size() > 6: return
	for l: Array in _links.get(room, []):
		if way.has(l[0]) or not is_open(l[3]): continue
		var a: Vector2 = l[1] - eye
		var b: Vector2 = l[2] - eye
		if Geometry2D.get_closest_point_to_segment(eye, l[1], l[2]).distance_to(eye) < 0.25:
			_walk(found, l[0], eye, 0.0, PI, way + [l[0]])       # the eye is in the opening
			continue
		var center := (a.normalized() + b.normalized()).angle()
		var width := absf(angle_difference(a.angle(), b.angle())) * 0.5
		var off := angle_difference(mid, center)
		var low := maxf(-half, off - width)
		var high := minf(half, off + width)
		if low >= high: continue
		_walk(found, l[0], eye, mid + (low + high) * 0.5, (high - low) * 0.5, way + [l[0]])


func _show(room: StringName, yes: bool) -> void:
	var root: Node3D = World.house.get_node_or_null(NODES[room]) if World.house else null
	if root:
		var other := false                   # hall and entry share one node
		for r: StringName in NODES:
			if r != room and NODES[r] == NODES[room] and _left[r] > 0.0: other = true
		root.visible = yes or other
	for n: Variant in _extra.get(room, []):
		if is_instance_valid(n): (n as Node3D).visible = yes


## A lamp shines into the next room, but no further.
func _lamps() -> void:
	if World.light == null: return
	var lit := seen.duplicate()
	for r: StringName in seen:
		for l: Array in _links.get(r, []):
			if is_open(l[3]): lit[l[0]] = true
	for id: StringName in World.light.lamps:
		var l: Dictionary = World.light.lamps[id]
		if l.has("street"): continue
		var near: bool = not on or lit.has(Plan.room_at(l.light.global_position))
		if near != l.near:
			l.near = near
			l.light.visible = l.on and near
