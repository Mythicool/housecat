class_name Puddle
extends MeshInstance3D
## A liquid on the ground (group "mess"). It grows, shines, dries in some minutes, and can be wiped away with clean(share).

const SHADER := preload("res://shaders/props/puddle.gdshader")       ## held for ever, or the first spill builds it again

var kind: StringName
var surf: StringName = &"wood"
var liters := 0.0
var _blobs: Array[Vector4] = []            ## x, z, final radius, seconds until it starts to grow
var _time := 0.0
var _dry := 0.0
var _long := 200.0
var _mat := ShaderMaterial.new()


func begin(at: Vector3, on: StringName) -> void:
	surf = on
	var k: Array = Spills.LIQUIDS[kind]
	var p := PlaneMesh.new()
	p.size = Vector2(1.5, 1.5)
	mesh = p
	_mat.shader = SHADER
	_mat.set_shader_parameter("liquid", k[0])
	_mat.set_shader_parameter("murk", k[1])
	_mat.set_shader_parameter("soak", 1.0 if surf in [&"carpet", &"fabric"] else 0.0)
	custom_aabb = AABB(Vector3(-0.75, -0.01, -0.75), Vector3(1.5, 0.02, 1.5))
	material_override = _mat
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	visibility_range_end = 11.0
	_long = k[2]
	global_position = at + Vector3.UP * 0.0016
	add_to_group(&"mess")


## Fresh liquid runs into it: only its share of the old puddle stays dry, and at once it is a wet place again.
func wet(more: float) -> void:
	_dry = minf(_dry * liters / maxf(liters + more, 0.0001), 0.5)
	liters += more


func add(at: Vector3, radius: float, wait: float) -> void:
	if _blobs.size() >= 16:
		var i := randi() % 16
		_blobs[i].z = minf(_blobs[i].z * 1.12, 0.30)
		return
	_blobs.append(Vector4(at.x, at.z, radius, _time + wait))


## The yolk of an egg swims in the middle.
func yolk(at: Vector3) -> void:
	var k := Kit.new()
	k.sphere(Vector3(0.0185, 0.0085, 0.0185), Vector3(0, 0.0045, 0), Mats.of("gloss", Color(0.95, 0.50, 0.05)), 20)
	var y := k.build(self, "Yolk")
	y.global_position = at + Vector3(randf_range(-0.01, 0.01), 0.0, randf_range(-0.01, 0.01))
	y.scale = Vector3(0.4, 1.6, 0.4)
	create_tween().tween_property(y, "scale", Vector3(randf_range(0.95, 1.12), 1.0, randf_range(0.95, 1.12)), 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## Is this place wet?
func covers(p: Vector3) -> bool:
	if absf(p.y - global_position.y) > 0.03 or _dry > 0.6: return false
	var s := 0.0
	for b in _blobs:
		var r := b.z * smoothstep(0.0, 1.3, _time - b.w)
		if r > 0.0: s += exp(-(Vector2(p.x - b.x, p.z - b.y).length_squared()) / (r * r) * 1.35)
	return s > 0.38 + _dry * 0.75


## The wet place that is nearest to a point.
func nearest(p: Vector3) -> Vector3:
	var best := global_position
	var least := INF
	for b in _blobs:
		var d := Vector2(p.x - b.x, p.z - b.y).length() - b.z * 0.5
		if d < least and _time > b.w + 0.3:
			least = d
			best = Vector3(b.x, global_position.y, b.y)
	return best


func clean(share := 0.34) -> bool:
	_dry += share
	return _dry >= 1.0


func _process(delta: float) -> void:
	_time += delta
	_dry += delta / _long
	if _dry >= 1.0:
		queue_free()
		return
	var list := PackedVector4Array()
	for b in _blobs: list.append(Vector4(b.x, b.y, b.z * smoothstep(0.0, 1.3, _time - b.w) * (0.92 + 0.08 * minf((_time - b.w) / 6.0, 1.0)), 0))
	while list.size() < 16: list.append(Vector4(0, 0, 0, 0))
	_mat.set_shader_parameter("blob", list)
	_mat.set_shader_parameter("blobs", _blobs.size())
	_mat.set_shader_parameter("dry", _dry)
