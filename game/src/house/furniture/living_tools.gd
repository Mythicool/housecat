class_name LivingTools
extends RefCounted
## Helpers for furniture that is built with Kit.

const CLEAR: Array[StringName] = [&"glass", &"frosted_glass", &"glow"]      ## materials that let light through

static var _shade: StandardMaterial3D


## Like Kit.build, but all materials throw their shadow through one second mesh. A shadow pass draws every surface of a mesh on its own, and the sun and every lamp have several passes,
## so a piece with six materials would cost six draw calls in each of them. This way it is one.
static func build(k: Kit, parent: Node, name: String, at := Transform3D.IDENTITY) -> MeshInstance3D:
	var node := k.build(parent, name, at, false)
	var v := PackedVector3Array()
	var n := PackedInt32Array()
	for s in node.mesh.get_surface_count():
		if node.mesh.surface_get_material(s).resource_name in CLEAR: continue
		var a := node.mesh.surface_get_arrays(s)
		var base := v.size()
		v.append_array(a[Mesh.ARRAY_VERTEX])
		var t: PackedInt32Array = a[Mesh.ARRAY_INDEX]
		if base > 0: for i in t.size(): t[i] += base
		n.append_array(t)
	if v.is_empty(): return node
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = v
	arrays[Mesh.ARRAY_INDEX] = n
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	if _shade == null:
		_shade = StandardMaterial3D.new()
		_shade.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_shade.cull_mode = BaseMaterial3D.CULL_DISABLED              # cloth and leaves have one side only
	m.surface_set_material(0, _shade)
	var shadow := MeshInstance3D.new()
	shadow.name = "Shadow"
	shadow.mesh = m
	shadow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	shadow.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	node.add_child(shadow)
	return node
