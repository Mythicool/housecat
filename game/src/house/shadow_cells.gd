class_name ShadowCells
extends RefCounted
## Cuts a big shadow mesh into cells on the floor plan, each with a tight box. A lamp looks in six directions one after the other, and it only draws the cells that stand in that direction and within its reach.
## Works without the scene, so many meshes can be cut in threads at the same time:   var parts := ShadowCells.cut(points, triangles)       [[points, index], ...]
## No coarser versions (LOD) of the cells: the engine takes them by the distance to the eye, not to the lamp, and a lamp then shines through its own housing.

const SIZE := 2.4                ## a cell on the floor, metres. With 1.6 the evening kitchen needs a tenth fewer triangles but 300 draws more, and the processor is what is slow
const LONG := 1.0                ## a triangle that is longer than this belongs to no cell, or it would make the box of its cell as big as the room


## v: points. tri: three point numbers for each triangle.
static func cut(v: PackedVector3Array, tri: PackedVector3Array) -> Array[Array]:
	var by_cell := {}
	for f in tri:
		var a := v[int(f.x)]
		var b := v[int(f.y)] - a
		var c := v[int(f.z)] - a
		var cell := Vector2i.MAX
		if absf(b.x) < LONG and absf(b.y) < LONG and absf(b.z) < LONG and absf(c.x) < LONG and absf(c.y) < LONG and absf(c.z) < LONG:
			cell = Vector2i(floori(a.x / SIZE), floori(a.z / SIZE))
		if not by_cell.has(cell): by_cell[cell] = PackedVector3Array()
		by_cell[cell].append(f)
	var place := PackedInt32Array()            # where a point is in the new list. Numbers go on from cell to cell, so an older number means: not in this cell yet
	place.resize(v.size())
	place.fill(-1)
	var before := 0
	var parts: Array[Array] = []
	for cell: Vector2i in by_cell:
		var points := PackedVector3Array()
		var index := PackedInt32Array()
		for f: Vector3 in by_cell[cell]:
			for k in 3:
				var old := int(f[k])
				if place[old] < before:
					place[old] = before + points.size()
					points.append(v[old])
				index.append(place[old] - before)
		before += points.size()
		parts.append([points, index])
	return parts


## A thing that is only there for its shadow.
static func caster(points: PackedVector3Array, index: PackedInt32Array, bit: int, flags := 0) -> MeshInstance3D:
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = points
	a[Mesh.ARRAY_INDEX] = index
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, flags)
	var i := MeshInstance3D.new()
	i.mesh = mesh
	i.layers = bit
	i.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	i.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	return i
