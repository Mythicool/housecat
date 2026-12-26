class_name PaneFog
extends MeshInstance3D
## A patch of breath on a window pane. It is there at once and dries from the rim within some seconds.

const DRY := 4.5

static var _mesh: QuadMesh
var _m := ShaderMaterial.new()
var _left := 0.0
var _much := 0.0


func _init() -> void:
	name = "PaneFog"
	if _mesh == null:
		_mesh = QuadMesh.new()
		_mesh.size = Vector2.ONE
	mesh = _mesh
	_m.shader = load("res://shaders/goat/pane_fog.gdshader")
	_m.render_priority = 1
	material_override = _m
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	visible = false
	set_process(false)


func is_free() -> bool: return _left <= 0.0


func wipe() -> void:
	_left = 0.0
	visible = false
	set_process(false)


## into: the way into the room.
func breathe(at: Vector3, into: Vector3, much: float, wide: float) -> void:
	_left = DRY
	_much = much
	global_transform = Transform3D(Basis(Vector3.UP.cross(into), Vector3.UP, into) * Basis.from_scale(Vector3(wide * 2.4, wide * 2.0, 1.0)), at)
	_m.set_shader_parameter("seed", randf() * 40.0)
	visible = true
	set_process(true)
	_process(0.0)


func _process(dt: float) -> void:
	_left -= dt
	_m.set_shader_parameter("much", _much * smoothstep(0.0, 1.0, _left / DRY))
	if _left <= 0.0: wipe()
