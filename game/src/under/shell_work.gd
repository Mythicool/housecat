extends RefCounted
## The large meshes of the hall are drawn on another core, so that nobody in the living room notices it. In `work` only arithmetic: every material has to be asked for before.

static func mesh(under: Node3D, work: Callable) -> ArrayMesh:
	var made: Array[ArrayMesh] = []
	await under.call(&"aside", func() -> void:
		var k := Kit.new()
		work.call(k)
		made.append(k.mesh()))
	return made[0]


static func show(parent: Node, name: String, m: ArrayMesh, shadow := true) -> MeshInstance3D:
	var i := MeshInstance3D.new()
	i.name = name
	i.mesh = m
	i.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	i.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadow else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(i)
	return i
