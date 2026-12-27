extends RefCounted
## The floor, and the snow that has blown in below the door at x 14.

const Steel := preload("res://src/depot/steel.gd")
const Depot := preload("res://src/depot/depot.gd")
const FLAKES := 90


func build(shell: Node3D) -> void:
	var q := PlaneMesh.new()
	q.size = Vector2(36.0, 42.0)
	q.material = Steel.own("floor")
	var f: MeshInstance3D = shell.show_mesh("Floor", &"stage", q, false)
	f.position = Depot.MIDDLE
	shell.solid(&"stage", [[Vector3(37.0, 0.5, 43.0), Vector3(0, -0.25, 0)]], &"stone", World.L_WORLD)
	var snow := Steel.own("yard")
	await shell.draw("SnowBelowTheDoor", &"gate", func(k: Kit) -> void:
		k.sheet(28, 18, _drift, Kit.HERE, snow, Vector2(3.6, 3.4)), false)
	shell.solid(&"gate", [[Vector3(2.8, 0.06, 0.8), Kit.put(14.0, 0.02, 20.7, 0, 6)]], &"snow")
	flakes(shell, "SnowBlowsIn", FLAKES, Vector3(12.5, 0.02, 18.6), Vector3(3.0, 0.45, 2.9), {"brakes": 1.0, "big": 0.008})


## Deep at the gap, thin and ragged 1.5 m into the hall.
func _drift(u: float, v: float) -> Vector3:
	var x := lerpf(12.2, 15.8, u)
	var z := lerpf(19.0, 22.4, v)
	var side := clampf(1.25 - absf(u * 2.0 - 1.0) * 1.15, 0.0, 1.0)
	var wave := 0.5 + 0.5 * sin(x * 3.1 + 1.7 * sin(z * 2.3)) * cos(z * 4.7 + x)
	var deep := smoothstep(0.0, 1.0, (z - 19.3 - 0.5 * wave) / 2.1)
	return Vector3(x, -0.012 + 0.17 * deep * side * (0.75 + 0.35 * wave) + 0.012 * sin(x * 11.0) * deep, z)


## Snow in the air: a box in hall numbers, from its lowest corner.
static func flakes(shell: Node3D, name: String, count: int, from: Vector3, size: Vector3, o := {}) -> void:
	var m := Steel.own("yard_flakes")
	m.set_shader_parameter("box_from", Depot.MIDDLE + from)
	m.set_shader_parameter("box_size", size)
	for key: String in o: m.set_shader_parameter(key, o[key])
	var q := QuadMesh.new()
	q.material = m
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = q
	mm.instance_count = count
	mm.custom_aabb = AABB(Depot.MIDDLE + from, size)
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	for i in count:
		mm.set_instance_transform(i, Transform3D.IDENTITY)
		mm.set_instance_custom_data(i, Color(rng.randf(), rng.randf(), rng.randf(), rng.randf()))
	var n := MultiMeshInstance3D.new()
	n.name = name
	n.multimesh = mm
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	(shell.depot.call(&"zone", &"gate") as Node3D).add_child(n)
