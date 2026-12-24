class_name ShockRing
extends MeshInstance3D
## A ring of pressed air that flies away from a mouth and grows (thunder meow, a landing of forty kilograms). It is made once and used again.
##   ShockRing.send(from, way, 3.0, 1.5)      so far in metres, and so wide in the end      ShockRing.flat(at, 1.8)    a ring that grows on the floor

const COUNT := 4
static var _all: Array[ShockRing] = []
static var _next := 0

var _from := Vector3.ZERO
var _way := Vector3.ZERO
var _t := 1.0
var _long := 0.34
var _small := 0.1
var _wide := 1.5


static func make(parent: Node) -> void:
	_all.clear()
	var q := QuadMesh.new()
	q.size = Vector2(2, 2)
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/goat/shock.gdshader")
	for i in COUNT:
		var r := ShockRing.new()
		r.name = "ShockRing%d" % i
		r.mesh = q
		r.material_override = m
		r.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		r.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
		r.visible = false
		r.set_process(false)
		parent.add_child(r)
		_all.append(r)


func _exit_tree() -> void: _all.erase(self)


static func send(from: Vector3, way: Vector3, far := 3.0, wide := 1.5, power := 1.0, seconds := 0.34, small := 0.10) -> void:
	if _all.is_empty(): return
	_next = (_next + 1) % _all.size()
	_all[_next]._go(from, way.normalized() * far, wide, power, seconds, small)


static func flat(at: Vector3, wide := 1.8, power := 1.0) -> void: send(at + Vector3.UP * 0.035, Vector3.UP, 0.04, wide, power, 0.42, 0.15)


func _go(from: Vector3, way: Vector3, wide: float, power: float, seconds: float, small: float) -> void:
	_from = from
	_way = way
	_t = 0.0
	_long = seconds
	_wide = wide
	_small = small
	set_instance_shader_parameter(&"power", power)
	visible = true
	set_process(true)
	_pose()


func _process(dt: float) -> void:
	_t += dt / _long
	if _t >= 1.0:
		visible = false
		set_process(false)
		return
	_pose()


func _pose() -> void:
	var u := 1.0 - pow(1.0 - _t, 1.7)
	var n := _way.normalized()
	var b := Basis.looking_at(-n, Vector3.UP if absf(n.y) < 0.95 else Vector3.RIGHT)
	var s := lerpf(_small, _wide, u)
	global_transform = Transform3D(b.scaled_local(Vector3(s, s, 1.0)), _from + _way * u)
	set_instance_shader_parameter(&"age", _t)


## Draws it once, so that the first meow does not wait for the graphics card.
static func warm(cam: Camera3D) -> void:
	if _all.is_empty() or cam == null: return
	var r := _all[0]
	r.global_transform = cam.global_transform * Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * 0.05), Vector3(0, 0, -0.5))
	r.set_instance_shader_parameter(&"age", 0.98)
	r.visible = true


static func warmed() -> void: for r in _all: r.visible = false
