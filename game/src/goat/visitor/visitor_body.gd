class_name VisitorBody
extends HumanBody
## The looks of the man in the chimney: a HumanBody with meshes of its own (VisitorMake). The face moves like Robin's.
##   soot    0 clean .. 1 black from the chimney         capped   is the cap on his head? cap_node is the cap itself, it can be shown elsewhere
##   swing   how far the bobble hangs behind, it follows the head like a weight on a spring

var soot := 0.0
var capped := true:
	set(v):
		capped = v
		if cap_node: cap_node.visible = v
var cap_node: Node3D
var cap_mesh: MeshInstance3D
var fuzz: MeshInstance3D
var cap_fuzz: MeshInstance3D
var cap_tilt := 0.0              ## 1: it has slipped over his eyes
var _bob := Vector3.ZERO
var _bob_speed := Vector3.ZERO
var _bob_was := Vector3.INF
var _frizz := 0.0                ## seconds that the beard stands on end

static var _parts := {}          ## name -> ArrayMesh


static func meshes() -> Dictionary:
	if _parts.is_empty():
		var p := VisitorMake.parts()
		for k: String in p: _parts[k] = HumanMake.mesh(p[k])
	return _parts


func build() -> void:
	for c in get_children(): c.free()
	skel = HumanBones.build()
	add_child(skel)
	_head = HumanBones.id("head")
	var p := meshes()
	skin = _instance("Skin", p.skin, "skin")
	clothes = _instance("Clothes", p.wear, "cloth")
	clothes.material_override = cloth_mat()
	hair = _instance("Hair", p.hair, "hair")
	fuzz = _instance("Fuzz", p.fuzz, "hair")
	extras = _instance("Extras", p.extras, "extras")
	eyes = _instance("Eyes", p.eyes, "eye")
	glass = _instance("Glass", p.glass, "glass")
	shade = _instance("Shade", p.shade, "shadow")
	shade.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	cap_node = Node3D.new()
	cap_node.name = "Cap"
	add_child(cap_node)
	cap_mesh = _plain("CapFelt", p.cap, cloth_mat())
	cap_fuzz = _plain("CapFuzz", p.cap_fuzz, null)
	for h: MeshInstance3D in [hair, fuzz, cap_fuzz]: _white(h.material_override as ShaderMaterial)
	var s := skin.material_override as ShaderMaterial
	s.set_shader_parameter("skin_tone", Color(0.86, 0.62, 0.52))
	s.set_shader_parameter("blush", Color(0.86, 0.24, 0.19))
	s.set_shader_parameter("freckles", 0.0)
	s.set_shader_parameter("hair_tone", (Color(0.86, 0.62, 0.52).srgb_to_linear() * 2.0).linear_to_srgb())          # a bald head has the colour of skin
	_last.clear()
	_gaze = Vector2.INF
	_nails()
	for m: MeshInstance3D in [extras, glass]: _give(m, {"glasses_on": 1.0, "watch_on": 0.0})
	outfit = "robe"                              # so that the hands rest higher on a lap: the belly and the skirt are thick
	smile = 0.3
	_process(0.0)


static func cloth_mat() -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/goat/visitor.gdshader")
	return m


static func _white(m: ShaderMaterial) -> void:
	m.set_shader_parameter("dark", Color(0.80, 0.785, 0.75))
	m.set_shader_parameter("tips", Color(0.97, 0.955, 0.92))
	m.set_shader_parameter("brow_tone", Color(0.84, 0.82, 0.78))


func _plain(title: String, what: ArrayMesh, mat: ShaderMaterial) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = title
	mi.mesh = what
	mi.extra_cull_margin = 0.05
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if mat == null:
		mat = ShaderMaterial.new()
		mat.shader = load("res://shaders/human/hair.gdshader")
	mi.material_override = mat
	cap_node.add_child(mi)
	return mi


func wear(_what: String) -> void: pass
func _hard() -> void: pass


func _process(delta: float) -> void:
	super(delta)
	var h := skel.get_bone_global_pose(_head)
	_give(clothes, {"soot": soot})
	_give(fuzz, {"sway": _sway * 0.4})
	if _frizz > 0.0:
		_frizz -= delta
		var e := smoothstep(0.0, 1.5, _frizz)
		var z := Time.get_ticks_msec() * 0.001
		_give(hair, {"sway": Vector3(0.012 * sin(z * 31.0), 0.11 + 0.01 * sin(z * 23.0), -0.10) * e})
	if not capped: return
	var at := Transform3D(h.basis * Basis(Vector3.RIGHT, -0.34 * cap_tilt), h.origin + h.basis * (Vector3(0.0, 0.006, 0.002) + Vector3(0.0, -0.036, -0.012) * cap_tilt))
	if cap_node.transform != at: cap_node.transform = at
	_swing(h, delta)
	_give(cap_mesh, {"soot": soot * 0.9, "swing": _bob})
	_give(cap_fuzz, {"sway": _bob})


## Static: every hair of the beard wants to be somewhere else.
func frizz(seconds: float) -> void: _frizz = seconds


## The bobble is a weight on a soft spring.
func _swing(h: Transform3D, delta: float) -> void:
	var at := skel.global_transform * h * Vector3(0.11, 0.10, 0.11)
	if delta <= 0.0 or not _bob_was.is_finite() or at.distance_to(_bob_was) > 0.4:
		_bob_was = at
		_bob = Vector3.ZERO
		_bob_speed = Vector3.ZERO
		return
	var dt := minf(delta, 0.033)
	var v := (at - _bob_was) / delta
	_bob_was = at
	var goal := cap_node.global_basis.inverse() * -v * 0.05
	_bob_speed += ((goal - _bob) * 130.0 - _bob_speed * 6.0) * dt
	_bob = (_bob + _bob_speed * dt).limit_length(0.065)
