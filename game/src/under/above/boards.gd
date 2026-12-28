extends RefCounted
## The boards of the sky give way below a foot, and gape where a face is pressed onto them. The mesh of shell_sky.gd stays as it is: here its material gets a few more lines at the end of vertex(), so all marks and the dust stay in place.
##   press(0, at, 0.12)   a foot (0 or 1) stands there and presses the board down by so many metres. 0 lifts it
##   gape(x, z, 0.6)      a crack opens by so many metres to each side

const Close := preload("res://src/under/close.gd")
const ROW := 3.2                 ## width of a board
const LONG := 5.5                ## so far to each side a board bends

const HEAD := """
uniform vec4 above_foot[2];
uniform vec4 above_gape = vec4(0.0);
"""
const MOVE := """
	{
		float row = floor(old_place.z / 3.2 + 0.0001);
		for (int i = 0; i < 2; i++) {
			vec4 f = above_foot[i];
			float far = abs(old_place.x - f.x) / 5.5;
			float same = max(1.0 - abs(row + 0.5 - f.z / 3.2) / 0.75, 0.0);
			float bend = f.w * same * exp(-far * far * 2.2);
			VERTEX.y -= bend;
		}
		float dz = old_place.z - above_gape.y, dx = (old_place.x - above_gape.x) / 1.75;
		VERTEX.z += sign(dz) * above_gape.z * exp(-dx * dx) * smoothstep(1.7, 0.35, abs(dz));
	}
"""

static var _moving := {}          ## shader of boards that lie still -> the same for boards that give way

var _m: ShaderMaterial
var _boards: MeshInstance3D
var _foot := [Vector4.ZERO, Vector4.ZERO]
var _want := PackedFloat32Array([0.0, 0.0])
var _speed := PackedFloat32Array([0.0, 0.0])
var _gape := 0.0
var _gape_want := 0.0
var _gape_at := Vector2.ZERO


func build(shell: Node, under: Node3D) -> void:
	_boards = shell.get_node_or_null(^"Boards") as MeshInstance3D if shell else null
	if _boards == null or _boards.mesh.get_surface_count() == 0: return
	var old := _boards.mesh.surface_get_material(0) as ShaderMaterial
	if old == null: return
	var s := moving(old.shader)
	if s == null: return
	await under.call(&"aside", func() -> void: s.get_rid())
	_m = old.duplicate() as ShaderMaterial
	_m.shader = s
	for p: Dictionary in old.shader.get_shader_uniform_list():
		var value: Variant = old.get_shader_parameter(p.name)
		if value != null: _m.set_shader_parameter(p.name, value)
	_boards.set_surface_override_material(0, _m)
	_tell()


## The shader of the boards with the lines above in it. The engine needs 50 ms to read it, so reader.gd asks for it while the program loads.
static func moving(old: Shader) -> Shader:
	if _moving.has(old): return _moving[old]
	var code := old.code
	if not code.contains("old_place"): return null
	var v := code.find("void vertex()")
	var s := Shader.new()
	code = code.insert(Close._end_of(code, v), MOVE)
	s.code = code.insert(v, HEAD)
	_moving[old] = s
	return s


func moves() -> bool: return _m != null


func press(i: int, at: Vector3, deep: float) -> void:
	if deep > 0.0: _foot[i] = Vector4(at.x, 0.0, at.z, _foot[i].w if Vector2(_foot[i].x, _foot[i].z).distance_to(Vector2(at.x, at.z)) < 0.5 else 0.0)
	_want[i] = deep


func gape(x: float, z: float, much: float) -> void:
	if much > 0.0: _gape_at = Vector2(x, z)
	_gape_want = much


func bend(i: int) -> float: return _foot[i].w


func gaping() -> float: return _gape


func tick(dt: float) -> void:
	var busy := absf(_gape - _gape_want) > 0.0005
	for i in 2:
		busy = busy or absf(_foot[i].w - _want[i]) > 0.0005 or absf(_speed[i]) > 0.001
		_speed[i] += ((_want[i] - _foot[i].w) * 260.0 - _speed[i] * 17.0) * dt          # old wood: it swings back once
		_foot[i].w += _speed[i] * dt
	if not busy: return
	_gape = lerpf(_gape, _gape_want, 1.0 - exp(-dt * 3.2))
	_tell()


func rest() -> void:
	for i in 2:
		_foot[i] = Vector4.ZERO
		_want[i] = 0.0
		_speed[i] = 0.0
	_gape = 0.0
	_gape_want = 0.0
	_tell()


func _tell() -> void:
	if _m == null: return
	_m.set_shader_parameter("above_foot", _foot)
	_m.set_shader_parameter("above_gape", Vector4(_gape_at.x, _gape_at.y, _gape, 0.0))
