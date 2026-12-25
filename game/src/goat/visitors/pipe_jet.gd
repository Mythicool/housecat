class_name PipeJet
extends Node3D
## Water that comes out of an open pipe: a fan of bright drops to the front, and a hiss. stop() lets the last drops fall.

var _drops: GPUParticles3D
var _hum := -1

func _ready() -> void:
	_drops = GPUParticles3D.new()
	_drops.name = "Drops"
	_drops.amount = 260
	_drops.lifetime = 0.75
	_drops.randomness = 0.4
	_drops.local_coords = false
	_drops.visibility_aabb = AABB(Vector3(-1.4, -0.9, -0.8), Vector3(2.8, 1.8, 3.0))
	var m := ParticleProcessMaterial.new()
	m.direction = Vector3(0.0, 0.10, 1.0)
	m.spread = 34.0
	m.initial_velocity_min = 1.5
	m.initial_velocity_max = 3.6
	m.gravity = Vector3(0.0, -9.8, 0.0)
	m.scale_min = 0.5
	m.scale_max = 1.35
	m.particle_flag_align_y = true
	_drops.process_material = m
	var q := QuadMesh.new()
	q.size = Vector2(0.0055, 0.042)
	var w := StandardMaterial3D.new()
	w.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	w.albedo_color = Color(0.86, 0.93, 1.0, 0.50)
	w.roughness = 0.08
	w.metallic_specular = 0.8
	w.cull_mode = BaseMaterial3D.CULL_DISABLED
	w.billboard_mode = BaseMaterial3D.BILLBOARD_DISABLED
	w.emission_enabled = true
	w.emission = Color(0.55, 0.65, 0.75)
	w.emission_energy_multiplier = 0.10
	q.material = w
	_drops.draw_pass_1 = q
	_drops.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_drops)
	Sfx.play(&"geyser", global_position, -8.0, 1.25)


func stop() -> void:
	if not is_instance_valid(_drops): return
	_drops.emitting = false
	get_tree().create_timer(1.4, false).timeout.connect(queue_free)
