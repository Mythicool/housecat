class_name LeafShadows
extends Node3D
## One shadow for all doors, drawers and lids of a room that stand still, open or shut, one mesh for each cell of the floor (ShadowCells). Every leaf has a slot in it: its points in the space of the room.
## In the picture in which it begins to move it leaves its slot and throws its own shadow. When it has stood still for a second it goes back. RoomShadows makes one for every room.

const CALM := 1.0                ## seconds

var _slots: Array[Dictionary] = []         ## {leaf, own: its meshes that throw a shadow, v: points in the space of the leaf, caster, from, at: where it stood when it was written, full, last, calm}


## things: [[leaf, its meshes, points in its own space, triangles], ...]
static func of(things: Array[Array], home: Node3D, bit: int) -> LeafShadows:
	var n := LeafShadows.new()
	n.name = "LeafShadows"
	home.add_child(n)
	n._build(things, bit)
	return n


func _build(things: Array[Array], bit: int) -> void:
	var by_cell := {}
	for t in things:
		var at: Vector3 = (t[0] as Node3D).global_position / ShadowCells.SIZE
		by_cell.get_or_add(Vector2i(floori(at.x), floori(at.z)), []).append(t)
	for cell: Vector2i in by_cell:
		var v := PackedVector3Array()
		var tri := PackedVector3Array()
		var mine: Array[Dictionary] = []
		for t: Array in by_cell[cell]:
			var now := (t[0] as Node3D).global_transform
			mine.append({"leaf": t[0], "own": t[1], "v": t[2], "from": v.size(), "at": now, "full": true, "last": now, "calm": 0.0})
			tri.append_array(Transform3D(Basis.IDENTITY, Vector3.ONE * v.size()) * (t[3] as PackedVector3Array))
			v.append_array(global_transform.affine_inverse() * now * (t[2] as PackedVector3Array))
			(t[0] as Node3D).tree_exiting.connect(_gone.bind(t[0]))
		var c := ShadowCells.caster(v, PackedInt32Array(Array(tri.to_byte_array().to_float32_array())), bit, Mesh.ARRAY_FLAG_USE_DYNAMIC_UPDATE)
		add_child(c)
		for s in mine:
			s.caster = c
			_own(s, false)
		_slots.append_array(mine)
		_fit(c)


func _process(delta: float) -> void:
	for s in _slots:
		var now: Transform3D = (s.leaf as Node3D).global_transform
		if s.full:
			if now != s.at: _leave(s, now)
		elif now != s.last:
			s.last = now
			s.calm = 0.0
		else:
			s.calm += delta
			if s.calm > CALM: _enter(s, now)


func _leave(s: Dictionary, now: Transform3D) -> void:
	s.full = false
	s.last = now
	s.calm = 0.0
	var none := PackedVector3Array()
	none.resize(s.v.size())
	none.fill(RestingShadows.NOWHERE)
	_write(s, none)
	_own(s, true)


func _enter(s: Dictionary, now: Transform3D) -> void:
	s.full = true
	s.at = now
	_write(s, global_transform.affine_inverse() * now * (s.v as PackedVector3Array))
	_own(s, false)
	_fit(s.caster)


static func _write(s: Dictionary, v: PackedVector3Array) -> void:
	((s.caster as MeshInstance3D).mesh as ArrayMesh).surface_update_vertex_region(0, s.from * 12, v.to_byte_array())


static func _own(s: Dictionary, yes: bool) -> void:
	for m: MeshInstance3D in s.own:
		if m.has_meta(&"only_shadow"): m.visible = yes
		else: m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if yes else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## The box of a mesh is only made once, but leaves move.
func _fit(c: MeshInstance3D) -> void:
	var box := AABB()
	for s in _slots:
		if s.caster != c or not s.full: continue
		for m: MeshInstance3D in s.own:
			var b := global_transform.affine_inverse() * m.global_transform * m.mesh.get_aabb()
			box = box.merge(b) if box.has_surface() else b
	c.custom_aabb = box.grow(0.02)


func _gone(leaf: Node3D) -> void:
	for i in _slots.size():
		if _slots[i].leaf != leaf: continue
		if _slots[i].full: _leave(_slots[i], _slots[i].at)
		_slots.remove_at(i)
		return
