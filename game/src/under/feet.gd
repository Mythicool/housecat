extends "res://src/under/air.gd"
## The light of the hall (air.gd), and the shade at the feet of whatever stands on the floor (shell_contact.gd). Under.now.air is this node.
## The map of the feet is drawn as soon as everything stands, so the shade is there at the first look, and through Under.aside(), which waits for its jobs when the game ends.
## Contact.lay() had its own job and began at the first visit: whoever closed the game in the second after the arrival left it behind, and the program crashed at its very end (exit1 in docs/under/REVIEW.md).

const Feet := preload("res://src/under/shell_contact.gd")

var _knows := false


func _look_for_feet() -> void:
	_has_feet = true
	learn_feet()


func learn_feet() -> void:
	if _knows: return
	_knows = true
	var place := get_parent()
	var under := place.get_parent()
	var ground := place.find_child("Ground", true, false) as MeshInstance3D
	if ground == null: return
	var list: Array[Array] = []          # [triangles, their place]
	var n := 0
	for c: Variant in place.find_children("*", "CollisionShape3D", true, false):
		if not is_instance_valid(c) or not c.get_parent() is StaticBody3D or c.shape == null or c.disabled: continue
		var t := Feet._low_part(c)
		if not t.is_empty(): list.append([t, c.global_transform if c.shape is ConcavePolygonShape3D else Transform3D.IDENTITY])
		n += 1
		if n % 20 == 0: await get_tree().process_frame
	var made: Array[Image] = []
	await under.aside(func() -> void: made.append(Feet._draw(list)))
	if made.is_empty(): return
	var floor_ := ground.mesh.surface_get_material(0) as ShaderMaterial
	floor_.set_shader_parameter("feet", ImageTexture.create_from_image(made[0]))
	if under.inside: place.create_tween().tween_method(func(v: float) -> void: floor_.set_shader_parameter("feet_on", v), 0.0, 1.0, 0.6)          # somebody looks at the floor already
	else: floor_.set_shader_parameter("feet_on", 1.0)
