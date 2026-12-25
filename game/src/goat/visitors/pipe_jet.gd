class_name PipeJet
extends Node3D
## Water that comes out of an open pipe: a hard white beam to the front, over the belly of whoever lies there, and a fan of drops around it. stop() lets the last drops fall.

var _sprays: Array[GPUParticles3D] = []


func _ready() -> void:
	_spray("Beam", 340, 7.0, Vector2(3.4, 4.5), Vector2(0.020, 0.150), 0.60, 0.30)
	_spray("Drops", 620, 30.0, Vector2(1.8, 4.2), Vector2(0.010, 0.060), 0.62, 0.22)
	Sfx.play(&"geyser", global_position, -8.0, 1.25)


func _spray(named: String, amount: int, spread: float, fast: Vector2, size: Vector2, clear: float, glow: float) -> void:
	var g := GPUParticles3D.new()
	g.name = named
	g.amount = amount
	g.lifetime = 0.62
	g.randomness = 0.4
	g.local_coords = false
	g.visibility_aabb = AABB(Vector3(-1.8, -0.9, -0.8), Vector3(3.6, 2.4, 4.0))
	var m := ParticleProcessMaterial.new()
	m.direction = Vector3(0.0, 0.13, 1.0)        # out below the stone sink, and not against it
	m.spread = spread
	m.flatness = 0.35
	m.initial_velocity_min = fast.x
	m.initial_velocity_max = fast.y
	m.gravity = Vector3(0.0, -9.8, 0.0)
	m.scale_min = 0.45
	m.scale_max = 1.25
	m.particle_flag_align_y = true
	g.process_material = m
	var q := QuadMesh.new()
	q.size = size
	var w := StandardMaterial3D.new()
	w.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	w.albedo_color = Color(0.88, 0.95, 1.0, clear)
	w.roughness = 0.08
	w.metallic_specular = 0.8
	w.cull_mode = BaseMaterial3D.CULL_DISABLED
	w.emission_enabled = true
	w.emission = Color(0.62, 0.76, 0.90)
	w.emission_energy_multiplier = glow
	w.albedo_texture = _soft()
	q.material = w
	g.draw_pass_1 = q
	g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(g)
	_sprays.append(g)


static var _dot: GradientTexture2D

## Round and soft at the edge, or every drop would be a splinter of glass.
static func _soft() -> GradientTexture2D:
	if _dot: return _dot
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.45, 1.0])
	g.colors = PackedColorArray([Color.WHITE, Color(1, 1, 1, 0.8), Color(1, 1, 1, 0)])
	_dot = GradientTexture2D.new()
	_dot.gradient = g
	_dot.width = 32
	_dot.height = 32
	_dot.fill = GradientTexture2D.FILL_RADIAL
	_dot.fill_from = Vector2(0.5, 0.5)
	_dot.fill_to = Vector2(1.0, 0.5)
	return _dot


func stop() -> void:
	for g in _sprays: g.emitting = false
	if not is_inside_tree(): return              # the game is closing
	get_tree().create_timer(1.4, false).timeout.connect(queue_free)
