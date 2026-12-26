extends Node3D
## Four warm columns of air. An open tap sends one up from its nozzle in the wool: whoever jumps into it floats up, as high as the tap is open. The stick swims, and who leaves the column keeps its speed.
## Jump or flop let go. Then the air takes the cat again only after a moment, so one can fall through on purpose.

const Close := preload("res://src/under/close.gd")
const TOPS := [0.0, 5.0, 8.5, 12.0, 15.5]      ## world height of the air for each quarter
const WIDE := 0.95                             ## metres from the middle in which the air carries
const LIFT := 2.2                              ## metres per second
const AGAIN := 0.9
const LINT := 420                              ## bits of lint in each column

var spots: Array[Vector3] = []                 ## the nozzles
var highs := PackedFloat32Array([0, 0, 0, 0])  ## metres above the nozzle, as they are now
var carries := -1                              ## the column that has the cat, or -1
var _mats: Array[ShaderMaterial] = []
var _free := 0.0
var _now := 0.0
var _time := 0.0


func build(under: Node3D, at: Array[Vector3], mats: Array[ShaderMaterial]) -> void:
	name = "Plumes"
	spots = at
	_mats = mats
	var made: Array[ArrayMesh] = []
	await under.call(&"aside", func() -> void:
		made.append(_strips())
		made.append(_lint()))
	for i in 2:
		var m := MeshInstance3D.new()
		m.name = ["Air", "Lint"][i]
		m.mesh = made[i]
		m.material_override = mats[i]
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		m.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
		m.custom_aabb = AABB(Vector3(22, 0, -25), Vector3(23, 19, 19))
		m.sorting_offset = i
		add_child(m)


func _strips() -> ArrayMesh:
	var b := _Sheet.new()
	for i in 4:
		for j in 28:
			for q: Vector2 in [Vector2(0, j), Vector2(1, j), Vector2(1, j + 1), Vector2(0, j + 1)]: b.point(spots[i], Color(i / 8.0, 0, 0), Vector2(q.x, q.y / 28.0))
			b.square()
	return b.mesh()


func _lint() -> ArrayMesh:
	var b := _Sheet.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = 12
	for i in 4:
		for k in LINT:
			var c := Color(i / 8.0, rng.randf(), rng.randf(), rng.randf())
			for q: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]: b.point(spots[i], c, q)
			b.square()
	return b.mesh()


class _Sheet:
	var v := PackedVector3Array()
	var c := PackedColorArray()
	var uv := PackedVector2Array()
	var idx := PackedInt32Array()

	func point(p: Vector3, color: Color, at: Vector2) -> void:
		v.append(p)
		c.append(color)
		uv.append(at)

	func square() -> void:
		var a := v.size() - 4
		idx.append_array([a, a + 1, a + 2, a, a + 2, a + 3])

	func mesh() -> ArrayMesh:
		var r := []
		r.resize(Mesh.ARRAY_MAX)
		r[Mesh.ARRAY_VERTEX] = v
		r[Mesh.ARRAY_COLOR] = c
		r[Mesh.ARRAY_TEX_UV] = uv
		r[Mesh.ARRAY_INDEX] = idx
		var m := ArrayMesh.new()
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, r)
		return m


## The column at a place, or -1.
func at_place(p: Vector3, wide := WIDE) -> int:
	for i in spots.size():
		if highs[i] > 0.5 and Vector2(p.x - spots[i].x, p.z - spots[i].z).length() < wide and p.y > spots[i].y - 0.2 and p.y < spots[i].y + highs[i] + 0.3: return i
	return -1


func tick(cat: Cat, open: PackedInt32Array, swell: float, calm: float, dt: float) -> void:
	_now += dt * lerpf(1.0, 0.12, calm)
	for i in 4:
		var want := maxf(float(TOPS[open[i]]) - spots[i].y, 0.0) if open[i] > 0 else 0.0
		highs[i] = move_toward(highs[i], want, dt * (4.5 if want > highs[i] else 7.0))
	for m in _mats:
		m.set_shader_parameter("now", _now)
		m.set_shader_parameter("highs", highs)
		m.set_shader_parameter("swell", swell)
	_free = maxf(_free - dt, 0.0)
	if carries >= 0: _carry(cat, dt)
	elif _free <= 0.0 and cat.mode in [Cat.Mode.FALL, Cat.Mode.LEAP, Cat.Mode.FLOP]:
		var i := at_place(cat.global_position)
		if i >= 0 and cat.global_position.y < spots[i].y + highs[i] - 0.2: _take(cat, i)


func _take(cat: Cat, i: int) -> void:
	if not cat.float_on({"who": &"warm_air", "kind": &"free", "speed": 2.7, "grip": 2.4, "on_end": _lost}): return
	carries = i
	_time = 0.0
	Sfx.play(&"whoosh_flip", cat.global_position, -9.0, 0.6)


## Whatever has ended it: a key, a sneeze, the way home.
func _lost() -> void:
	carries = -1
	_free = AGAIN


func _carry(cat: Cat, dt: float) -> void:
	if cat.mode != Cat.Mode.FLOAT:
		_lost()
		return
	_time += dt
	var air := cat.floating
	var at := spots[carries]
	var off := Vector2(cat.global_position.x - at.x, cat.global_position.z - at.z)
	var top := at.y + highs[carries]
	if off.length() > WIDE + 0.25 or highs[carries] < 0.6:
		var v := air.v
		cat.float_off(Vector3(v.x * 1.7, maxf(v.y, 0.0) + 1.6, v.z * 1.7))          # the edge of the air gives a last push
		return
	var up := clampf((top - 0.4 - cat.global_position.y) * 1.2, -1.2, LIFT) + 0.16 * sin(_time * 1.9)
	air.v.y = lerpf(air.v.y, up, 1.0 - exp(-dt * 5.0))
	if cat.stick.length() < 0.15:
		air.v.x = lerpf(air.v.x, -off.x * 0.9 + 0.25 * sin(_time * 0.7), 1.0 - exp(-dt * 2.0))
		air.v.z = lerpf(air.v.z, -off.y * 0.9 + 0.25 * cos(_time * 0.7), 1.0 - exp(-dt * 2.0))


func let_go(cat: Cat) -> void:
	if carries >= 0: cat.float_off()
	carries = -1
	highs.fill(0.0)
