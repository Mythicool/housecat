extends Bench
## The cat in a photo studio: floor, big soft key light, rim light, dim sky.
func go() -> void:
	studio(World.stage)
	await wait(5)


static func studio(parent: Node3D) -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.30, 0.31, 0.33)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.62, 0.68, 0.78)
	env.ambient_light_energy = 0.55
	env.tonemap_mode = Environment.TONE_MAPPER_AGX
	var w := WorldEnvironment.new()
	w.environment = env
	parent.add_child(w)
	var key := DirectionalLight3D.new()
	key.name = "Key"
	key.light_color = Color(1.0, 0.95, 0.88)
	key.light_energy = 2.2
	key.light_angular_distance = 3.0
	key.shadow_enabled = true
	key.directional_shadow_max_distance = 4.0
	key.rotation = Vector3(deg_to_rad(-42), deg_to_rad(-38), 0)
	parent.add_child(key)
	var rim := DirectionalLight3D.new()
	rim.name = "Rim"
	rim.light_color = Color(0.75, 0.85, 1.0)
	rim.light_energy = 1.6
	rim.rotation = Vector3(deg_to_rad(-22), deg_to_rad(150), 0)
	parent.add_child(rim)
	var floor_ := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(8, 8)
	floor_.mesh = pm
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.42, 0.36, 0.30)
	m.roughness = 0.7
	floor_.material_override = m
	parent.add_child(floor_)
