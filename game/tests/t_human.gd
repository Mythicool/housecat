extends Bench
## Robin in the studio. So far: the body in its rest pose, two sheets (human_body, human_near) and the measures of the mesh.
## bash: TAG=human bash tools/gd.sh 60 --resolution 1280x720 -- --mods=core,gen --auto=t_human
## From the live bench: load("res://tests/t_human.gd").clay(t, ["head"]) shows single pieces of HumanMake.specs in plain clay.

func go() -> void:
	(load("res://tests/t_cat_studio.gd") as GDScript).call("studio", World.stage)
	var t0 := Time.get_ticks_usec()
	var robin := HumanBody.new()
	World.stage.add_child(robin)
	print("  built in %.2f s (limit when finished: 4 s once, 0.6 s from the cache)" % ((Time.get_ticks_usec() - t0) / 1e6))
	expect(robin.skel.get_bone_count() == HumanBones.order.size() and robin.skin.mesh != null and robin.clothes.mesh != null, "%d bones, skin and clothes" % HumanBones.order.size())
	for m: MeshInstance3D in [robin.skin, robin.clothes]: _measure(m)
	await wait(40)
	var e := Vector3(0, 0.88, 0)
	await sheet("human_body", [[e + Vector3(0, 0, -5), e, 21.0], [e + Vector3(-3.4, 0.0, -3.4), e, 21.0], [e + Vector3(0.8, 0.2, 5), e, 21.0]], 3, 480, 8)
	await sheet("human_near", [[Vector3(0, 1.58, -1.33), Vector3(0, 1.60, -0.03), 11.5], [Vector3(-0.55, 0.30, -0.95), Vector3(-0.05, 0.30, 0.0), 50.0], [Vector3(-0.8, 1.35, -1.0), Vector3(-0.05, 1.42, 0), 34.0]], 3, 480, 8)


## The feet stand on the floor, all weights add up to 1, and left and right limbs share no points.
func _measure(m: MeshInstance3D) -> void:
	var a := m.mesh.surface_get_arrays(0)
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var bones: PackedInt32Array = a[Mesh.ARRAY_BONES]
	var weights: PackedFloat32Array = a[Mesh.ARRAY_WEIGHTS]
	var low := INF
	var loose := 0
	var wrong := 0
	for i in v.size():
		low = minf(low, v[i].y)
		var sum := 0.0
		for k in 4:
			var w := weights[i * 4 + k]
			sum += w
			var b := HumanBones.order[bones[i * 4 + k]]
			if w > 0.02 and not b.begins_with("groin") and (b.ends_with("_l") and v[i].x > 0.002 or b.ends_with("_r") and v[i].x < -0.002): wrong += 1
		if absf(sum - 1.0) > 0.01: loose += 1
	expect(loose == 0 and wrong == 0, "%s: %d points, weights add up (%d wrong), sides are apart (%d wrong)" % [m.name, v.size(), loose, wrong])
	if m.name == "Clothes": expect(absf(low) < 0.004, "the socks stand on the floor (%.1f mm)" % (low * 1000.0))


## Pieces of the body without colours, to judge their shape.
static func clay(_t: Bench, pieces: Array, color := Color(0.62, 0.56, 0.52)) -> MeshInstance3D:
	var old := World.stage.get_node_or_null("Clay")
	if old: old.free()
	var a := HumanMake.arrays(pieces)
	HumanMake.close()
	print("  clay ", HumanMake.log_text)
	HumanMake.log_text = ""
	if a.is_empty(): return null
	var mi := MeshInstance3D.new()
	mi.name = "Clay"
	mi.mesh = HumanMake.mesh(HumanMake.pack(a))
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = 0.6
	mi.material_override = m
	World.stage.add_child(mi)
	return mi
