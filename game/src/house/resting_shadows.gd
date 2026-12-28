class_name RestingShadows
extends Node3D
## Shared shadows for the loose things of a room that lie still, one mesh for each cell of the floor. Every thing has a slot in one of them: its points in the space of the room. A thing that really moves (awake is not enough) leaves its slot in the same
## picture (all its points go to one place, nothing is left to draw) and throws its own shadow, until it rests in this room again. RoomShadows makes one for every room.

const NOWHERE := Vector3(0.0, -50.0, 0.0)
const CALM := 600                ## milliseconds

var room: StringName
var _slots: Array[Dictionary] = []         ## {prop, caster: the mesh, from, count, at: where it lay when it was written, full}
var _awake: Dictionary[Prop, Dictionary] = {}
var _next := 0
var _beat := 0.0001


## Setting sleeping by hand sends no sleeping_state_changed. Catch the first actual move, even if physics has not taken a step yet.
class Motion extends Node3D:
	signal moved

	func _notification(what: int) -> void:
		# Frozen decorations sway with the tree. Leave their occasional refit to the sweep.
		if what == NOTIFICATION_TRANSFORM_CHANGED and not (get_parent() as Prop).freeze: moved.emit()


static func of(name_of_room: StringName, things: Array[Prop], bit: int) -> RestingShadows:
	var n := RestingShadows.new()
	n.name = "RestingShadows"
	n.room = name_of_room
	n._build(things, bit)
	return n


func _build(things: Array[Prop], bit: int) -> void:
	Bus.prop_broke.connect(_gone.unbind(2))
	var by_cell := {}
	# Sparse props need fewer batches than fixed furniture. Start at the
	# room corner so a world grid line cannot split a small room in four.
	var corner: Vector2 = Plan.ROOMS[room].position
	for p in things:
		if p.look.dark_v.is_empty() or p._throws.is_empty(): continue
		var at := Vector2(p.global_position.x, p.global_position.z) - corner
		by_cell.get_or_add(Vector2i((at / (2.0 * ShadowCells.SIZE)).floor()), []).append(p)
	for cell: Vector2i in by_cell:
		var v := PackedVector3Array()
		var tri := PackedVector3Array()
		var mine: Array[Dictionary] = []
		for p: Prop in by_cell[cell]:
			var motion := Motion.new()
			p.add_child(motion, false, Node.INTERNAL_MODE_BACK)
			var slot := {"prop": p, "from": v.size(), "count": p.look.dark_v.size(), "at": p.global_transform, "full": true, "motion": motion}
			mine.append(slot)
			tri.append_array(Transform3D(Basis.IDENTITY, Vector3.ONE * v.size()) * p.look.dark_tri)
			v.append_array(_place(p) * p.look.dark_v)
			p.throw_shadow(false)
			p.sleeping_state_changed.connect(_watch.bind(slot))
			p.carried_changed.connect(_watch.bind(slot))
			p.tree_exiting.connect(_gone.bind(p), CONNECT_ONE_SHOT)
			motion.moved.connect(_watch.bind(slot))
			motion.set_notify_transform(true)
		var c := ShadowCells.caster(v, PackedInt32Array(Array(tri.to_byte_array().to_float32_array())), bit, Mesh.ARRAY_FLAG_USE_DYNAMIC_UPDATE)
		add_child(c)
		for s in mine: s.caster = c
		_slots.append_array(mine)
		_fit(c)


## The box of a mesh is only made once, but things come and go. NOWHERE does not count, there is nothing to draw.
## New points alone tell no lamp to draw again, a new box does. So it is always a little different from the one before.
func _fit(c: MeshInstance3D) -> void:
	var box := AABB()
	for s in _slots:
		if s.caster != c or not s.full: continue
		var b: AABB = (s.at as Transform3D) * (s.prop as Prop).look.box
		box = box.merge(b) if box.has_surface() else b
	_beat = -_beat
	c.custom_aabb = box.grow(0.02 + _beat)


static func _place(p: Prop) -> Transform3D:
	return p.global_transform * Transform3D(Basis.from_scale(p.look.fit), Vector3.ZERO)


## Only mark it here: a hand may still be setting freeze and the final position, or physics may be flushing contacts.
func _watch(s: Dictionary) -> void:
	_awake[s.prop] = s
	(s.motion as Motion).set_notify_transform(false)


## One extra slot per room catches quiet changes of sleep, freeze and room that send no signal.
## Being awake is no reason to leave: Robin's body at the table keeps the whole dinner awake, and the glasses then creep by 0.002 mm in a second for ever. With a shadow of its own
## one such thing made every lamp in reach draw all its shadows again in every picture (26 M triangles instead of 10 M, 25 December).
func _process(_delta: float) -> void:
	if _slots.is_empty(): return
	_next = (_next + 1) % _slots.size()
	var s := _slots[_next]
	var extra := not _awake.has(s.prop)
	if not _awake.is_empty():
		for active: Dictionary in _awake.values(): _check(active)
	if extra: _check(s)


func _check(s: Dictionary) -> void:
	var p: Prop = s.prop
	if p.carried or p.is_broken or p.room != room:
		if s.full: _leave(s)
		s.erase("seen")
	elif p.rests():
		if not s.full or not p.global_transform.is_equal_approx(s.at): _enter(s)
	else:
		if s.full:
			if not still(p, s.at): _leave(s)
		elif calm(p, s): _enter(s)
		if not _awake.has(p): _watch(s)
		return
	if _awake.erase(p) and not p.carried and not p.is_broken: (s.motion as Motion).set_notify_transform(true)


## Awake or not, it is where it was, to half a millimetre, and nobody has it.
static func still(p: Prop, at: Transform3D) -> bool:
	if p.carried or p.is_broken: return false
	var now := p.global_transform
	return now.origin.distance_squared_to(at.origin) < 2.5e-7 and now.basis.x.distance_squared_to(at.basis.x) < 1e-5 and now.basis.y.distance_squared_to(at.basis.y) < 1e-5


## It has been still for CALM. note: a dictionary of the one who asks now and then, it keeps where the thing was seen.
static func calm(p: Prop, note: Dictionary) -> bool:
	var now := Time.get_ticks_msec()
	if not note.has("seen") or not still(p, note.seen):
		note.seen = p.global_transform
		note.since = now
		return false
	return now - int(note.since) > CALM


func _leave(s: Dictionary, gone := false) -> void:
	s.full = false
	s.erase("seen")
	var none := PackedVector3Array()
	none.resize(s.count)
	none.fill(NOWHERE)
	((s.caster as MeshInstance3D).mesh as ArrayMesh).surface_update_vertex_region(0, s.from * 12, none.to_byte_array())
	_fit(s.caster)
	var all := World.house.shadows as RoomShadows if World.house else null
	(s.prop as Prop).throw_shadow(true)
	if not gone and all and all.on and not (s.prop as Prop).is_queued_for_deletion(): all.stirs.add(s.prop, true)


func _enter(s: Dictionary) -> void:
	var p: Prop = s.prop
	s.full = true
	s.at = p.global_transform
	var v := _place(p) * p.look.dark_v
	if p._fill and not p._fill.visible:           # an empty pot has no plant
		v.resize(p.look.dark_body)
		var none := PackedVector3Array()
		none.resize(s.count - v.size())
		none.fill(NOWHERE)
		v.append_array(none)
	((s.caster as MeshInstance3D).mesh as ArrayMesh).surface_update_vertex_region(0, s.from * 12, v.to_byte_array())
	p.throw_shadow(false)
	_fit(s.caster)


## The thing is taken out of the game.
func _gone(p: Node) -> void:
	for i in _slots.size():
		var s := _slots[i]
		if s.prop != p: continue
		_awake.erase(p)
		(p as Prop).sleeping_state_changed.disconnect(_watch.bind(s))
		(p as Prop).carried_changed.disconnect(_watch.bind(s))
		(s.motion as Motion).moved.disconnect(_watch.bind(s))
		(s.motion as Motion).queue_free()
		if s.full: _leave(s, true)
		_slots.remove_at(i)
		return
