extends Bench
## The cat in a photo studio: floor, big soft key light, rim light, dim sky.
func go() -> void:
	studio(World.stage)
	await wait(5)


static func studio(parent: Node3D) -> Node3D:
	var s := Node3D.new()
	s.name = "Studio"
	parent.add_child(s)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.20, 0.21, 0.225)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.72, 0.74, 0.80)
	env.ambient_light_energy = 0.30
	env.tonemap_mode = Environment.TONE_MAPPER_AGX
	env.tonemap_exposure = 1.0
	var w := WorldEnvironment.new()
	w.environment = env
	s.add_child(w)
	_lamp(s, "Key", Color(1.0, 0.94, 0.86), 1.35, 38.0, 218.0, 4.0)       # from the front, left and above
	_lamp(s, "Rim", Color(0.80, 0.88, 1.0), 1.1, 24.0, 35.0, 0.0)          # from behind, right
	var floor_ := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(12, 12)
	floor_.mesh = pm
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.40, 0.35, 0.30)
	m.roughness = 0.7
	floor_.material_override = m
	s.add_child(floor_)
	return s


static func _lamp(parent: Node3D, title: String, color: Color, energy: float, down: float, around: float, size: float) -> void:
	var l := DirectionalLight3D.new()
	l.name = title
	l.light_color = color
	l.light_energy = energy
	l.light_angular_distance = size
	l.shadow_enabled = true
	l.directional_shadow_max_distance = 5.0
	l.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	l.rotation = Vector3(deg_to_rad(-down), deg_to_rad(around), 0)
	parent.add_child(l)
