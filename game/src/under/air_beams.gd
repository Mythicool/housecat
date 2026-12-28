extends Node3D
## The sheets of light below the cracks, one plain box for each (shaders/under/air_beams.gdshader works out the rest).
## The light ends where something stands in it. Rays that go the way of the sun tell the shader how deep it falls at 96 x 4 places of each crack, a few of them in every picture, so whatever comes to stand in the light throws its shade within two seconds.

const DEEP := 23.5                             ## from the boards to the floor
const HALF := 0.74                             ## as in the shader
const LONG := 96
const WIDE := 4
const BELOW := 2.8                             ## the rays begin below the beams of wood, the shader knows those
const RAYS := 10                               ## in each picture
const RAYS_FIRST := 128                        ## in the first pictures of a visit

var _lines: Array[Vector4] = []
var _fall := Vector3.DOWN                      ## the way of the sun for each metre down
var _sky := 24.0                               ## the under side of the boards
var _ends := PackedFloat32Array()
var _map: ImageTexture
var _next := 0
var _is_new := false                           ## some light falls to another depth than the map says
var _since := 0                                ## pictures since the map was sent to the card
var _hurry := 0


## lines, fall and sky as in air.gd. dust: see clouds(), made on another core.
func build(lines: Array[Vector4], fall: Vector3, sky: float, dust: Array[Image]) -> void:
	name = "Shafts"
	_lines = lines
	_fall = fall
	_sky = sky
	_ends.resize(LONG * WIDE * lines.size())
	_ends.fill(DEEP)
	_map = ImageTexture.create_from_image(_picture())
	var veil := ImageTexture3D.new()
	veil.create(dust[0].get_format(), dust[0].get_width(), dust[0].get_height(), dust.size(), false, dust)
	for i in lines.size():
		var m := ShaderMaterial.new()
		m.shader = load("res://shaders/under/air_beams.gdshader")
		m.set_shader_parameter("number", i)
		m.set_shader_parameter("veil", veil)
		m.set_shader_parameter("ends", _map)
		m.render_priority = 20          # after everything else that one can look through
		var s := MeshInstance3D.new()
		s.name = "Shaft%d" % i
		s.mesh = _box(lines[i])
		s.material_override = m
		s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		s.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
		add_child(s)


## Soft clouds that repeat in all three ways.
static func clouds() -> Array[Image]:
	var n := FastNoiseLite.new()
	n.seed = 11
	n.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	n.frequency = 0.11
	n.fractal_octaves = 2
	var list := n.get_seamless_image_3d(32, 32, 32)
	for i in list: i.convert(Image.FORMAT_L8)
	return list


func _box(l: Vector4) -> ArrayMesh:
	var p := PackedVector3Array()
	for i in 8:
		var down := DEEP if i & 2 else 0.0
		p.append(Vector3(l.y + 0.25 if i & 1 else l.x - 0.25, _sky, l.z + 0.0825 + (HALF if i & 4 else -HALF)) + _fall * down)
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = p
	a[Mesh.ARRAY_INDEX] = PackedInt32Array([0, 1, 3, 0, 3, 2, 5, 4, 6, 5, 6, 7, 4, 0, 2, 4, 2, 6, 1, 5, 7, 1, 7, 3, 4, 5, 1, 4, 1, 0, 2, 3, 7, 2, 7, 6])
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	return m


func _picture() -> Image: return Image.create_from_data(LONG, WIDE * _lines.size(), false, Image.FORMAT_RF, _ends.to_byte_array())


## The cat has come: everything may stand somewhere else now, so look at all of it at once. The bodies of the place need some ticks until a ray finds them.
func wake() -> void: _hurry = 6 + _ends.size() / RAYS_FIRST


func _process(_delta: float) -> void:
	var many := RAYS
	if _hurry > 0:
		_hurry -= 1
		many = RAYS_FIRST if _hurry <= _ends.size() / RAYS_FIRST else 0
	for i in many:
		_look(_next)
		_next = (_next + 1) % _ends.size()
	_since += 1
	if _is_new and (_since > 5 or _hurry > 0):
		_map.update(_picture())
		_is_new = false
		_since = 0


func _look(i: int) -> void:
	var l := _lines[i / (LONG * WIDE)]
	var top := Vector3(lerpf(l.x - 0.3, l.y + 0.3, (i % LONG + 0.5) / LONG), _sky, l.z + 0.0825 + HALF * ((i / LONG % WIDE + 0.5) / WIDE * 2.0 - 1.0) * 0.75)
	var hit := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(top + _fall * BELOW, top + _fall * DEEP, World.L_WORLD | World.L_FURNITURE))
	var deep := DEEP if hit.is_empty() else _sky - (hit.position as Vector3).y
	if absf(deep - _ends[i]) < 0.04: return
	_ends[i] = deep
	_is_new = true
