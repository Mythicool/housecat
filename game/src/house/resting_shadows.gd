class_name RestingShadows
extends Node3D
## Shared shadows for the loose things of a room that lie still, one mesh for each cell of the floor (ShadowCells.SIZE). Every thing has a slot in one of them: its points in the space of the room. A thing that begins to move leaves its slot in the same
## picture (all its points go to one place, nothing is left to draw) and throws its own shadow, until it rests in this room again. RoomShadows makes one for every room.

const NOWHERE := Vector3(0.0, -50.0, 0.0)

var room: StringName
var _slots: Array[Dictionary] = []         ## {prop, caster: the mesh, from, count, at: where it lay when it was written, full}
var _next := 0


static func of(name_of_room: StringName, things: Array[Prop], bit: int) -> RestingShadows:
	var n := RestingShadows.new()
	n.name = "RestingShadows"
	n.room = name_of_room
	n._build(things, bit)
	return n


func _build(things: Array[Prop], bit: int) -> void:
	var by_cell := {}
	for p in things:
		if p.look.dark_v.is_empty() or p._throws.is_empty(): continue
		var at := p.global_position / ShadowCells.SIZE
		by_cell.get_or_add(Vector2i(floori(at.x), floori(at.z)), []).append(p)
	for cell: Vector2i in by_cell:
		var v := PackedVector3Array()
		var tri := PackedVector3Array()
		var mine: Array[Dictionary] = []
		for p: Prop in by_cell[cell]:
			mine.append({"prop": p, "from": v.size(), "count": p.look.dark_v.size(), "at": p.global_transform, "full": true})
			tri.append_array(Transform3D(Basis.IDENTITY, Vector3.ONE * v.size()) * p.look.dark_tri)
			v.append_array(_place(p) * p.look.dark_v)
			p.throw_shadow(false)
			p.tree_exiting.connect(_gone.bind(p))
		var c := ShadowCells.caster(v, PackedInt32Array(Array(tri.to_byte_array().to_float32_array())), bit, Mesh.ARRAY_FLAG_USE_DYNAMIC_UPDATE)
		add_child(c)
		for s in mine: s.caster = c
		_slots.append_array(mine)
		_fit(c)


## The box of a mesh is only made once, but things come and go. NOWHERE does not count, there is nothing to draw.
func _fit(c: MeshInstance3D) -> void:
	var box := AABB()
	for s in _slots:
		if s.caster != c or not s.full: continue
		var b: AABB = (s.at as Transform3D) * (s.prop as Prop).look.box
		box = box.merge(b) if box.has_surface() else b
	c.custom_aabb = box.grow(0.02)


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
	((s.caster as MeshInstance3D).mesh as ArrayMesh).surface_update_vertex_region(0, s.from * 12, none.to_byte_array())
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
	((s.caster as MeshInstance3D).mesh as ArrayMesh).surface_update_vertex_region(0, s.from * 12, v.to_byte_array())
	p.throw_shadow(false)
	_fit(s.caster)


## The thing is taken out of the game.
func _gone(p: Prop) -> void:
	for i in _slots.size():
		if _slots[i].prop != p: continue
		if _slots[i].full: _leave(_slots[i])
		_slots.remove_at(i)
		return
