class_name Suds
extends MultiMeshInstance3D
## White suds that slick paws and a shot piece of soap leave on the floor, so that everybody sees why the cat slides. One mesh for all, the oldest go first. They pop by themselves.
##   Suds.drop(place on the floor, 6)

const MOST := 420
const LONG := 3.6

static var now: Suds
var _next := 0
var _born := PackedFloat32Array()
var _oldest := 0
var _alive := 0


static func drop(at: Vector3, count := 5, wide := 0.05) -> void:
	if World.stage == null: return
	if not is_instance_valid(now):
		now = Suds.new()
		World.stage.add_child(now)
	now._add(at, count, wide)


func _init() -> void:
	name = "Suds"
	cast_shadow = SHADOW_CASTING_SETTING_OFF
	gi_mode = GI_MODE_DISABLED
	var s := SphereMesh.new()
	s.radius = 1.0
	s.height = 2.0
	s.radial_segments = 10
	s.rings = 5
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/goat/suds.gdshader")
	s.material = m
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_custom_data = true
	multimesh.mesh = s
	multimesh.instance_count = MOST
	_born.resize(MOST)
	custom_aabb = AABB(Vector3(-20, -1, -20), Vector3(40, 6, 40))
	for i in MOST: multimesh.set_instance_transform(i, Transform3D(Basis.IDENTITY.scaled(Vector3.ZERO), Vector3.ZERO))


## Takes away those that have popped, or they would come back a minute later.
func _process(_dt: float) -> void:
	while _alive > 0 and World._time - _born[_oldest] > LONG:
		multimesh.set_instance_transform(_oldest, Transform3D(Basis.IDENTITY.scaled(Vector3.ZERO), Vector3.ZERO))
		_oldest = (_oldest + 1) % MOST
		_alive -= 1
	if _alive == 0:
		visible = false
		set_process(false)


func _exit_tree() -> void: if now == self: now = null


func _add(at: Vector3, count: int, wide: float) -> void:
	visible = true
	set_process(true)
	for i in count:
		var a := randf() * TAU
		var far := sqrt(randf()) * wide
		var r := randf_range(0.004, 0.013) * (1.0 - 0.4 * far / maxf(wide, 0.001))
		var b := Basis.IDENTITY.scaled(Vector3(r, r * 0.75, r))
		multimesh.set_instance_transform(_next, Transform3D(b, at + Vector3(cos(a) * far, r * 0.25, sin(a) * far)))
		multimesh.set_instance_custom_data(_next, Color(fmod(World._time, 60.0), LONG * randf_range(0.6, 1.0), randf(), 0.0))
		_born[_next] = World._time
		_next = (_next + 1) % MOST
		if _alive == MOST: _oldest = _next
		else: _alive += 1
