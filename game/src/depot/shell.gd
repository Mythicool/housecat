extends Node3D
## The building of the Depot. Everything here stands still and lies in few meshes. Places are hall numbers of docs/depot/PLAN.md.
##   shell/ground.gd   floor, snow that comes in        shell/walls.gd     sheet walls, columns, the four doors
##   shell/roof.gd     trusses, skylight, lamps, pipes  shell/control.gd   control room, balcony, stair, den
##   shell/rack.gd     the rack and what lies in it     shell/yard.gd      the van and the night outside     shell/small.gd   what people have left
## Tower, belts, pool, table, printers belong to the other builders: their places stay free.

const Depot := preload("res://src/depot/depot.gd")
const WORK := ["ground", "walls", "roof", "control", "rack", "yard", "small"]

var depot: Node3D


func build(of: Node3D) -> void:
	depot = of
	for file: String in WORK:
		await (load("res://src/depot/shell/%s.gd" % file) as GDScript).new().build(self)
		await depot.call(&"breath")


## Draws a mesh on another core. work gets a Kit that counts in hall numbers. Ask for all materials before.
func draw(name_: String, zone: StringName, work: Callable, shadow := true) -> MeshInstance3D:
	var made: Array[ArrayMesh] = []
	await depot.call(&"aside", func() -> void:
		var k := Kit.new()
		k.frame = Transform3D(Basis.IDENTITY, Depot.MIDDLE)
		work.call(k)
		made.append(k.mesh()))
	return show_mesh(name_, zone, made[0], shadow)


func show_mesh(name_: String, zone: StringName, m: Mesh, shadow := true) -> MeshInstance3D:
	var i := MeshInstance3D.new()
	i.name = name_
	i.mesh = m
	i.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	i.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadow else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	(depot.call(&"zone", zone) as Node3D).add_child(i)
	return i


## Solid boxes that belong together and sound the same: each [size, place of the middle: Vector3 or Transform3D].
func solid(zone: StringName, boxes: Array, surf: StringName, layer := World.L_FURNITURE) -> StaticBody3D:
	var b := StaticBody3D.new()
	b.collision_layer = layer
	b.collision_mask = 0
	b.position = Depot.MIDDLE
	for a: Array in boxes:
		var c := CollisionShape3D.new()
		var s := BoxShape3D.new()
		s.size = a[0]
		c.shape = s
		c.transform = a[1] if a[1] is Transform3D else Transform3D(Basis.IDENTITY, a[1])
		b.add_child(c)
	Kit.mark(b, surf)
	(depot.call(&"zone", zone) as Node3D).add_child(b)
	return b
