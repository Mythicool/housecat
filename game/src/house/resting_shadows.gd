class_name RestingShadows
extends MeshInstance3D
## One shadow for all loose things of a room that lie still. Every thing has a slot in one mesh: its points in the space of the room. A thing that begins to move leaves its slot in the same
## picture (all its points go to one place, nothing is left to draw) and throws its own shadow, until it rests in this room again. RoomShadows makes one for every room.

const NOWHERE := Vector3(0.0, -50.0, 0.0)

var room: StringName
var _slots: Array[Dictionary] = []         ## {prop, from, count, at: where it lay when it was written, full}
var _next := 0


static func of(name_of_room: StringName, things: Array[Prop], bit: int) -> RestingShadows:
	var n := RestingShadows.new()
	n.name = "RestingShadows"
	n.room = name_of_room
	n.layers = bit
	n.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	n.custom_aabb = AABB(Vector3(-8, -0.5, -8), Vector3(16, 4, 16))        # things may lie anywhere later, and the box of the mesh is only made once
	n._build(things)
	return n


func _build(things: Array[Prop]) -> void:
	var v := PackedVector3Array()
	var tri := PackedVector3Array()
	var low := Vector3(INF, INF, INF)
	var high := -low
	for p in things:
		var l := p.look
		if l.dark_v.is_empty() or p._throws.is_empty(): continue
		_slots.append({"prop": p, "from": v.size(), "count": l.dark_v.size(), "at": p.global_transform, "full": true})
		tri.append_array(Transform3D(Basis.IDENTITY, Vector3.ONE * v.size()) * l.dark_tri)
		v.append_array(_place(p) * l.dark_v)
		var b := p.global_transform * l.box
		low = low.min(b.position)
		high = high.max(b.end)
		p.throw_shadow(false)
		p.tree_exiting.connect(_gone.bind(p))
	if v.is_empty(): return
	var r: Rect2 = Plan.ROOMS[room]
	low = low.min(Vector3(r.position.x, 0.0, r.position.y))
	high = high.max(Vector3(r.end.x, Plan.CEIL, r.end.y))
	custom_aabb = AABB(low, high - low)
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = v
	a[Mesh.ARRAY_INDEX] = PackedInt32Array(Array(tri.to_byte_array().to_float32_array()))
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, Mesh.ARRAY_FLAG_USE_DYNAMIC_UPDATE)
	m.surface_set_material(0, RoomShadows.plain())
	mesh = m


static func _place(p: Prop) -> Transform3D:
	return p.global_transform * Transform3D(Basis.from_scale(p.look.fit), Vector3.ZERO)


## Every thing is asked in every picture if it still lies there (0.1 ms for 360 things): a shadow that stays behind for a moment would be seen. Coming back may take a while.
func _process(_delta: float) -> void:
	for s in _slots:
		if s.full and not (s.prop as Prop).rests(): _leave(s)
	if _slots.is_empty(): return
	_next = (_next + 1) % _slots.size()
	var s := _slots[_next]
	var p: Prop = s.prop
	if not p.rests() or p.room != room: return
	if not s.full or not p.global_transform.is_equal_approx(s.at): _enter(s)


func _leave(s: Dictionary) -> void:
	s.full = false
	var none := PackedVector3Array()
	none.resize(s.count)
	none.fill(NOWHERE)
	(mesh as ArrayMesh).surface_update_vertex_region(0, s.from * 12, none.to_byte_array())
	(s.prop as Prop).throw_shadow(true)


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
	(mesh as ArrayMesh).surface_update_vertex_region(0, s.from * 12, v.to_byte_array())
	p.throw_shadow(false)


## The thing is taken out of the game.
func _gone(p: Prop) -> void:
	for i in _slots.size():
		if _slots[i].prop != p: continue
		if _slots[i].full: _leave(_slots[i])
		_slots.remove_at(i)
		return
