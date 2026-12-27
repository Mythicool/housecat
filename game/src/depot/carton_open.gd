extends Node3D
## A carton with walls, a bottom and four flaps that move, see Carton.open.

const Steel := preload("res://src/depot/steel.gd")
const Shape := preload("res://src/depot/carton_shape.gd")
const WALL := 0.012                        ## the bodies are thicker than the board, or a fast paw goes through
var size := Vector3.ONE
var share := 0.0
var body: StaticBody3D
var look: MeshInstance3D
var _lid: CollisionShape3D


func setup(s: Vector3, p: Dictionary) -> void:
	size = s
	look = MeshInstance3D.new()
	look.mesh = _mesh(p)
	look.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	look.custom_aabb = AABB(Vector3(-s.x, 0, -s.z), Vector3(s.x * 2.0, s.y + s.z * 0.5, s.z * 2.0))
	add_child(look)
	if p.words != "": Steel.sign(self, p.words, Transform3D(Basis.IDENTITY, Vector3(0, s.y * 0.5, s.z * 0.5 + 0.0015)), Vector2(s.x * 0.72, s.y * 0.34), Shape.INK, Color.TRANSPARENT)
	body = StaticBody3D.new()
	body.collision_layer = World.L_FURNITURE
	body.collision_mask = 0
	add_child(body)
	Kit.mark(body, &"paper", null, s)
	var h := s.y - 0.006
	_wall(Vector3(s.x, WALL, s.z), Vector3(0, WALL * 0.5, 0))
	for side: float in [-1.0, 1.0]:
		_wall(Vector3(s.x, h, WALL), Vector3(0, h * 0.5, side * (s.z - WALL) * 0.5))
		_wall(Vector3(WALL, h, s.z), Vector3(side * (s.x - WALL) * 0.5, h * 0.5, 0))
	_lid = _wall(Vector3(s.x, WALL, s.z), Vector3(0, s.y - WALL * 0.5, 0))
	flaps(0.0)


func _wall(s: Vector3, at: Vector3) -> CollisionShape3D:
	var c := CollisionShape3D.new()
	var b := BoxShape3D.new()
	b.size = s
	c.shape = b
	c.position = at
	body.add_child(c)
	return c


## 0 shut, 1 open. The lid is solid only while it is nearly shut.
func flaps(to: float) -> void:
	share = clampf(to, 0.0, 1.0)
	look.set_instance_shader_parameter(&"flaps", share)
	var shut := share < 0.12
	if _lid.disabled == shut: _lid.set_deferred(&"disabled", not shut)


func _mesh(p: Dictionary) -> ArrayMesh:
	var s := Shape.Sheets.new()
	var high := size.y - 2.0 * Shape.BOARD
	var whole := p.duplicate()          # the hand holes are only in the short walls, also from inside
	whole.hole = false
	var add := func(mid: Vector3, right: Vector3, up: Vector3, face: int, flap := 0, at := Vector3.ZERO) -> void:
		s.face(mid, right, up, Shape.code(Vector2(right.length(), up.length()), face, p if absf(right.x) < 0.001 else whole))
		s.hinge(at, flap)
	for side: float in [1.0, -1.0]:
		var right := Vector3(size.x * side, 0, 0)
		var up := Vector3(0, high, 0)
		add.call(Vector3(0, high * 0.5, side * size.z * 0.5), right, up, Shape.Face.LONG)
		add.call(Vector3(0, high * 0.5, side * (size.z * 0.5 - Shape.BOARD)), -right, up, Shape.Face.INSIDE)
		right = Vector3(0, 0, -size.z * side)
		add.call(Vector3(side * size.x * 0.5, high * 0.5, 0), right, up, Shape.Face.SHORT)
		add.call(Vector3(side * (size.x * 0.5 - Shape.BOARD), high * 0.5, 0), -right, up, Shape.Face.INSIDE)
		# flaps in their shut place. The short ones lie below the long ones
		var deep := size.z * 0.5 - 0.0015
		_flap(add, Vector3(0, size.y, side * size.z * 0.5), Vector3(size.x * side, 0, 0), Vector3(0, 0, -side * deep), 1 if side > 0.0 else 2)
		_flap(add, Vector3(side * size.x * 0.5, size.y - Shape.BOARD, 0), Vector3(0, 0, -side * (size.z - 0.012)), Vector3(-side * minf(deep, size.x * 0.48), 0, 0), 3 if side > 0.0 else 4)
	var x := Vector3(size.x, 0, 0)
	add.call(Vector3(0, 0, 0), x, Vector3(0, 0, size.z), Shape.Face.BOTTOM)
	add.call(Vector3(0, Shape.BOARD, 0), x, Vector3(0, 0, -size.z), Shape.Face.FLAP_INSIDE)
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = s.v
	a[Mesh.ARRAY_NORMAL] = s.n
	a[Mesh.ARRAY_TANGENT] = s.t.to_byte_array().to_float32_array()
	a[Mesh.ARRAY_TEX_UV] = s.uv
	var dye := PackedColorArray()
	dye.resize(s.v.size())
	dye.fill(Color(p.tint, p.seed / 255.0))
	a[Mesh.ARRAY_COLOR] = dye
	a[Mesh.ARRAY_CUSTOM0] = s.hinges
	a[Mesh.ARRAY_INDEX] = PackedInt32Array(Array(s.tri.to_byte_array().to_float32_array()))
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
	m.surface_set_material(0, Shape.board("carton_open"))
	return m


## Both papers of a flap and its three cut edges. at: the middle of its hinge, long: along the hinge as seen from outside with `inward` up.
func _flap(add: Callable, at: Vector3, long: Vector3, inward: Vector3, nr: int) -> void:
	var mid := at + inward * 0.5
	var down := Vector3(0, -Shape.BOARD, 0)
	add.call(mid, long, inward, Shape.Face.FLAP, nr, at)
	add.call(mid + down, -long, inward, Shape.Face.FLAP_INSIDE, nr, at)
	add.call(at + inward + down * 0.5, long, down, Shape.Face.EDGE, nr, at)
	var l := long * 0.5
	add.call(mid + l + down * 0.5, -inward, down, Shape.Face.EDGE, nr, at)
	add.call(mid - l + down * 0.5, inward, down, Shape.Face.EDGE, nr, at)
