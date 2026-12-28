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
var _garden_windows := []        ## inward only, including the windows in both doors
var _extra := {}                 ## room -> nodes that others attached
var _left := {}                  ## room -> seconds until it disappears
var _last := Vector3.INF
var _age := 0.0


func _ready() -> void:
	name = "VisibleRooms"
	process_priority = 90        # after the camera has moved
	World.booted.connect(_use_walls, CONNECT_ONE_SHOT)
	for n: StringName in Plan.OPENINGS:
		var o: Dictionary = Plan.OPENINGS[n]
		if o.run == "x" and o.at == Plan.BOUNDS.end.y:
			var centre := Vector3((o.from + o.to) * 0.5, 0, o.at - MARGIN)
			_garden_windows.append([Plan.room_at(centre), Vector2(o.from - MARGIN, o.at), Vector2(o.to + MARGIN, o.at)])
		if not o.kind in ["arch", "door"]: continue
		_link(o.run, o.at, o.from, o.to, n if o.kind == "door" else &"")
	_link("x", -1.0, 0.4, 2.4, &"")          # hall and entry are one space
	for r: StringName in Plan.ROOMS: _left[r] = LINGER


## Reuse the inset, open-door wall occluder built for the garden. Indoors
## it also rejects furniture behind walls during the half-second overlap.
func _use_walls() -> void:
	if not on or not World.house or not World.house.garden: return
	for node in (World.house.garden as Node).get_children():
		if node is OccluderInstance3D and node.occluder:
			get_viewport().use_occlusion_culling = true
			return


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
	_draw(node, _left.get(room, 1.0) > 0.0)


## The node has gone to another room.
func move(node: Node3D, from: StringName, to: StringName) -> void:
	if _extra.has(from): _extra[from].erase(node)
	attach(to, node)


## The node leaves the lists: its room no longer shows or hides it.
func detach(node: Node3D, room: StringName) -> void:
	if _extra.has(room): _extra[room].erase(node)
	if node.has_meta(&"room_culled"): _draw(node, true)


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
	var changed := false
	for r: StringName in _left:
		var before: bool = _left[r] > 0.0
		_left[r] = LINGER if seen.has(r) or not on else _left[r] - delta
		if (_left[r] > 0.0) == before: continue
		_show(r, not before)
		changed = true
	if changed: _lamps(Plan.room_at(cam.global_position) == &"outside")


## Fills seen for an eye at this place.
func look(eye: Vector3) -> void:
	seen.clear()
	var r := Plan.room_at(eye)
	var outside := r == &"outside"
	var b := Plan.BOUNDS
	if not outside:
		_walk(seen, r, Vector2(eye.x, eye.z), 0.0, PI, [r])
	elif eye.z > b.end.y + Plan.OUTER and eye.x > b.position.x and eye.x < b.end.x:
		# The south wall is the only facade visible from here. Begin with
		# the whole glazed opening even for a closed or partly open door.
		# Never feed these links back into reached() or interior sight lines.
		var p := Vector2(eye.x, eye.z)
		for window: Array in _garden_windows:
			var a: Vector2 = window[1] - p
			var z: Vector2 = window[2] - p
			_walk(seen, window[0], p, (a.normalized() + z.normalized()).angle(),
				absf(angle_difference(a.angle(), z.angle())) * 0.5, [window[0]])
	else:
		for q: StringName in Plan.ROOMS: seen[q] = true
	for q in also: seen[q] = true
	_lamps(outside)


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
		_draw(root, yes or other)
		if World.house.shadows: World.house.shadows.show_room(room, yes or other)
	for n: Variant in _extra.get(room, []):
		if is_instance_valid(n): _draw(n, yes)


## Removing any caster invalidates every local shadow map it touches. Only
## withdraw the separate colour meshes, leaving moving and shared shadows live.
func _draw(root: Node3D, yes: bool) -> void:
	if not World.house or not World.house.shadows:
		root.visible = yes
		return
	if yes:
		if not root.has_meta(&"room_culled"): return
		for g: Variant in root.get_meta(&"room_culled"):
			if is_instance_valid(g): RenderingServer.instance_set_visible(g.get_instance(), g.is_visible_in_tree())
		root.remove_meta(&"room_culled")
	elif not root.has_meta(&"room_culled"):
		var list := []
		for g: GeometryInstance3D in root.find_children("*", "GeometryInstance3D", true, false):
			# A leaf can switch back to casting its own shadow while out of view.
			if g.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF or g.has_meta(&"leaf_shadow") or not g.is_visible_in_tree(): continue
			list.append(g)
			RenderingServer.instance_set_visible(g.get_instance(), false)
		root.set_meta(&"room_culled", list)


## A lamp shines into the next room, but no further.
func _lamps(outside := false) -> void:
	if World.light == null: return
	# Keep evening window light and indoor bounce unchanged outdoors.
	var lit := Plan.ROOMS if outside else seen.duplicate()
	if not outside:
		for r: StringName in seen:
			for l: Array in _links.get(r, []):
				if is_open(l[3]): lit[l[0]] = true
	for id: StringName in World.light.lamps:
		var l: Dictionary = World.light.lamps[id]
		if l.has("street"): continue
		var near: bool = not on or lit.has(Plan.room_at(l.light.global_position))
		# A floor lamp formerly inherited its room's visibility. Ceiling lamps
		# hang from the shell, so only the neighbour rule applies to them.
		var parent: Node = l.light.get_parent()
		while near and parent and parent != World.house:
			if parent.has_meta(&"room_culled"): near = false
			parent = parent.get_parent()
		if near != l.near:
			l.near = near
			l.light.visible = l.on and near
