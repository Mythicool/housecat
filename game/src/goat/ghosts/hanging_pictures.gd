class_name HangingPictures
extends Node3D
## The pictures on the walls can tremble. The rooms build all pictures of a wall as one mesh (a small number of draws), so take() cuts them apart when the game starts: every piece hangs on a nail of its own then.
##   shake(at, how)   everything that hangs near a knock      brush(at)   something has run past below the glass
## Without a graphics card (tests without a window) meshes may be empty, then nothing is cut and nothing trembles.

const NAMES := ["Pictures", "ThreeWinterPrints", "FixedWoodcutPictures"]
const GAP := 0.03                ## parts that are nearer to each other than this belong to one picture
const SPRING := 95.0             ## 1/s²: it swings one and a half times in a second
const DAMP := 2.6
const MOST := 0.09               ## radians

var all: Array[Dictionary] = []  ## {node, box (in the world), out, angle, speed}
var _awake := 0.0


func _init() -> void:
	name = "HangingPictures"
	set_process(false)


func take() -> void:
	if World.house == null: return
	for n: String in NAMES:
		var m := World.house.find_child(n, true, false) as MeshInstance3D
		if m: _cut(m)


## Every triangle joins the picture whose box it touches.
func _cut(from: MeshInstance3D) -> void:
	var boxes: Array[AABB] = []
	var parts := []                      # surface -> which picture each of its triangles belongs to
	for s in from.mesh.get_surface_count():
		var a := from.mesh.surface_get_arrays(s)
		if a.is_empty() or a[Mesh.ARRAY_VERTEX] == null or a[Mesh.ARRAY_INDEX] == null: return
		var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var tri: PackedInt32Array = a[Mesh.ARRAY_INDEX]
		var mine := PackedInt32Array()
		mine.resize(tri.size() / 3)
		var last := 0
		for t in mine.size():
			var box := AABB(v[tri[t * 3]], Vector3.ZERO).expand(v[tri[t * 3 + 1]]).expand(v[tri[t * 3 + 2]])
			if last >= boxes.size() or not boxes[last].encloses(box): last = _join(boxes, box)
			mine[t] = last
		parts.append([a, mine])
	var same := _merge(boxes)
	for i in boxes.size(): if same[i] == i: _hang(from, parts, same, i, boxes[i])
	from.visible = false
	from.mesh = null


func _join(boxes: Array[AABB], box: AABB) -> int:
	for i in boxes.size():
		if not boxes[i].grow(GAP).intersects(box): continue
		boxes[i] = boxes[i].merge(box)
		return i
	boxes.append(box)
	return boxes.size() - 1


## Two halves of one picture that met later. Returns for each box the number of the one that it is part of.
func _merge(boxes: Array[AABB]) -> PackedInt32Array:
	var same := PackedInt32Array(range(boxes.size()))
	var again := true
	while again:
		again = false
		for i in boxes.size():
			for j in i:
				if same[i] == same[j] or not boxes[same[j]].grow(GAP).intersects(boxes[same[i]]): continue
				var gone := same[i]
				boxes[same[j]] = boxes[same[j]].merge(boxes[gone])
				for k in same.size(): if same[k] == gone: same[k] = same[j]
				again = true
	return same


func _hang(from: MeshInstance3D, parts: Array, same: PackedInt32Array, nr: int, box: AABB) -> void:
	var mesh := ArrayMesh.new()
	for s in parts.size():
		var a := _pick(parts[s][0], parts[s][1], same, nr)
		if a.is_empty(): continue
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
		mesh.surface_set_material(mesh.get_surface_count() - 1, from.get_active_material(s))
	var nail := Node3D.new()
	nail.position = box.get_center() + Vector3.UP * box.size.y * 0.42
	from.get_parent().add_child(nail)
	nail.transform = from.transform * nail.transform
	var m := MeshInstance3D.new()
	m.mesh = mesh
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF          # the room keeps the shadow of the whole wall
	m.position = -(box.get_center() + Vector3.UP * box.size.y * 0.42)
	nail.add_child(m)
	var in_world := from.global_transform * box
	all.append({"node": nail, "box": in_world, "out": Vector3.RIGHT if in_world.size.x < in_world.size.z else Vector3.BACK, "turn": nail.quaternion, "angle": 0.0, "speed": 0.0})


## The triangles of one picture with their own points.
static func _pick(a: Array, mine: PackedInt32Array, same: PackedInt32Array, nr: int) -> Array:
	var tri: PackedInt32Array = a[Mesh.ARRAY_INDEX]
	var place := {}                      # old number of a point -> new number
	var old := PackedInt32Array()
	var index := PackedInt32Array()
	for t in mine.size():
		if same[mine[t]] != nr: continue
		for k in 3:
			var v := tri[t * 3 + k]
			if not place.has(v):
				place[v] = old.size()
				old.append(v)
			index.append(place[v])
	if index.is_empty(): return []
	var out := []
	out.resize(Mesh.ARRAY_MAX)
	for what in Mesh.ARRAY_MAX:
		if a[what] == null or what == Mesh.ARRAY_INDEX: continue
		var from: Variant = a[what]
		var wide: int = from.size() / (a[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()          # a tangent has four numbers
		var to: Variant = from.slice(0, 0)
		for v in old: for w in wide: to.append(from[v * wide + w])
		out[what] = to
	out[Mesh.ARRAY_INDEX] = index
	return out


# --- they tremble ---

func shake(at: Vector3, how := 1.0) -> void:
	for p in all:
		var far := (p.box as AABB).get_center().distance_to(at)
		if far < 1.6: _push(p, how * (1.0 - far / 1.6))


func brush(at: Vector3) -> void:
	for p in all: if (p.box as AABB).grow(0.10).has_point(at): _push(p, 0.45)


func _push(p: Dictionary, speed: float) -> void:
	p.speed += speed * (1.0 if randf() < 0.5 else -1.0)
	_awake = 2.5
	set_process(true)


func _process(dt: float) -> void:
	_awake -= dt
	var d := minf(dt, 0.03)
	for p in all:
		p.speed += (-SPRING * p.angle - DAMP * p.speed) * d
		p.angle = clampf(p.angle + p.speed * d, -MOST, MOST)
		if _awake <= 0.0: p.angle = 0.0
		(p.node as Node3D).quaternion = Quaternion(p.out, p.angle) * (p.turn as Quaternion)
	if _awake <= 0.0:
		for p in all: p.speed = 0.0
		set_process(false)
