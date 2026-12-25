class_name ZapFlash
extends MeshInstance3D
## A spark: thin blue zigzags from one place to others for a tenth of a second, and a short light without a shadow.
## Bright in the middle with a blue skin round it that is not added to the picture, or nobody would see it on a floor in the sun.
##   ZapFlash.now.zap(from, [places or things], 1.0)      ZapFlash.now.tickle(at)     one tiny spark

static var now: ZapFlash

var _light := OmniLight3D.new()
var _mesh := ImmediateMesh.new()
var _from := Vector3.ZERO
var _to: Array = []
var _left := 0.0
var _long := 0.16
var _bright := 1.0


static func make(parent: Node) -> void:
	now = ZapFlash.new()
	parent.add_child(now)


func _init() -> void:
	name = "ZapFlash"
	mesh = _mesh
	cast_shadow = SHADOW_CASTING_SETTING_OFF
	gi_mode = GI_MODE_DISABLED
	top_level = true
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.blend_mode = BaseMaterial3D.BLEND_MODE_MIX
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.vertex_color_use_as_albedo = true
	m.albedo_color = Color(2.8, 2.8, 2.8)
	material_override = m
	extra_cull_margin = 3.0
	_light.light_color = Color(0.45, 0.62, 1.0)
	_light.omni_range = 2.2
	_light.shadow_enabled = false
	_light.light_energy = 0.0
	_light.visible = false
	add_child(_light)
	set_process(false)


func _exit_tree() -> void: if now == self: now = null


func zap(from: Vector3, to: Array, bright := 1.0, seconds := 0.16) -> void:
	_from = from
	_to = to
	_left = seconds
	_long = seconds
	_bright = bright
	_light.global_position = from
	_light.visible = bright > 0.5
	visible = true
	set_process(true)
	_draw()


func tickle(at: Vector3) -> void:
	if _left > 0.0: return
	zap(at, [at + Vector3(randf_range(-1, 1), randf_range(-0.2, 1), randf_range(-1, 1)).normalized() * 0.055], 0.35, 0.07)


func _process(dt: float) -> void:
	_left -= dt
	if _left <= 0.0:
		_mesh.clear_surfaces()
		visible = false
		_light.visible = false
		set_process(false)
		return
	_draw()


func _draw() -> void:
	_mesh.clear_surfaces()
	_light.light_energy = 3.0 * _bright * _left / _long
	var goals: Array[Vector3] = []
	for goal: Variant in _to:                    # the spark holds on to what flies away, and lets go of what is broken by now ("is" fails on a thing that is gone, so typeof)
		if typeof(goal) == TYPE_VECTOR3: goals.append(goal)
		elif is_instance_valid(goal): goals.append((goal as Prop).center())
	goals = goals.filter(func(t: Vector3) -> bool: return t.distance_to(_from) <= 1.9)
	if goals.is_empty(): return
	var cam := World.cam.global_position if World.cam else _from + Vector3.BACK
	_mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	var there := clampf(_left / _long * 1.4, 0.0, 1.0)
	for t in goals:
		var far := t.distance_to(_from)
		var n := clampi(int(far / 0.06), 3, 14)
		var a := _from
		for i in n:
			var b := _from.lerp(t, (i + 1.0) / n)
			if i < n - 1: b += Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1)) * minf(far * 0.10, 0.055)
			var side := (b - a).cross(cam - a).normalized() * (0.0014 + 0.0020 * _bright) * (1.0 - 0.5 * i / n)
			var to_eye := (cam - a).normalized() * 0.004
			for k in 3:                          # a wide pale skin, a narrow blue one, a white core
				_mesh.surface_set_color([Color(0.03, 0.05, 0.42, 0.30 * there), Color(0.05, 0.10, 0.75, 0.75 * there), Color(0.85, 0.92, 1.0, there)][k])
				var w: Vector3 = side * [5.0, 2.4, 1.0][k]
				var o: Vector3 = to_eye * k
				for v: Vector3 in [a - w, a + w, b + w, a - w, b + w, b - w]: _mesh.surface_add_vertex(v + o)
			a = b
	_mesh.surface_end()
