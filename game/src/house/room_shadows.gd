class_name RoomShadows
extends Node
## Makes the shadows of the house cheap. The picture stays the same. A light draws every thing on its own in every pass, and the sun has four passes, a lamp six.
##  1. gather(): all furniture of a room that never moves throws its shadow with one plain mesh. Parts of a Leaf, nodes with a script and lamp shades keep their own.
##     The walls with their windows, casings, radiators and lamps have one, too.
##  2. Every room has a picture layer (BIT). A room into which the sun or the moon does not shine throws no shadow for them. Rays from the windows through arches and doors find that out.
##     A loose thing is on the layer of its room while it sleeps. Whatever moves or is new is on layer 1 and always throws its shadow.
##  3. The loose things of a room that lie still throw one shadow together, see RestingShadows.

const BIT := {&"kitchen": 1 << 2, &"utility": 1 << 3, &"bath": 1 << 4, &"office": 1 << 5, &"hall": 1 << 6, &"entry": 1 << 6, &"living": 1 << 7, &"bedroom": 1 << 8}
const ROOMS := 0x1FC             ## all of these layers
const EVERYTHING := 0xFFFFFFFF
const TURNED := 0.012            ## the sun has to move this much (radians) before the windows are asked again
const LEAP := 0.10               ## more than that is a jump of the clock: all windows are asked at once
const ROWS := 5                  ## rays per window: rows, columns, and directions side by side, so that no narrow beam is missed
const COLUMNS := 8
const FAN := [0.0, -0.045, 0.045]

var on := true: set = _set_on    ## false: every room throws all shadows, for comparison
var lit := [EVERYTHING, EVERYTHING]        ## layers of the rooms that sun and moon reach

var _loose: Array[RigidBody3D] = []        ## things that belong to a room while they rest
var _bits := {}                  ## thing -> [layer of its room, layer now]
var _next := 0
var _windows: Array[Dictionary] = []
var _asked := [Vector3.ZERO, Vector3.ZERO]
var _row := [-1, -1]             ## which row of rays is next, -1 = done
var _found := [0, 0]
var _before := [0, 0]


func _ready() -> void:
	name = "RoomShadows"
	process_priority = 91
	World.booted.connect(func() -> void:
		for i in 2: await get_tree().physics_frame                 # Props.calm lays everything to rest at the same signal
		gather_loose(), CONNECT_ONE_SHOT)
	for n: StringName in Plan.OPENINGS:
		var o: Dictionary = Plan.OPENINGS[n]
		if Shell.is_outer(o): _windows.append({"frame": Shell.frame(o), "wide": Shell.width(o) + 0.06, "sill": o.sill, "head": o.head})


# =====================================================================  one mesh for a room
## Kit.keep must be on while the rooms are built, so that the points are still at hand. Reading them back from the graphics card would take seconds.
func gather() -> void:
	Kit.keep = false
	for room: StringName in VisibleRooms.NODES:
		var root := World.house.get_node_or_null(NodePath(VisibleRooms.NODES[room])) as Node3D
		if root == null or root.has_meta(&"gathered"): continue
		root.set_meta(&"gathered", true)
		_gather([root], root, BIT[room])
	var rest: Array[Node] = []
	for n in World.house.get_children():
		if n is Node3D and n != World.house.garden and not n is Door and not n.has_meta(&"gathered"): rest.append(n)
	_gather(rest, World.house, 1)
	for g: Node in World.house.find_children("*", "MeshInstance3D", true, false):
		if g.has_meta(&"kit"): g.remove_meta(&"kit")
		if g.has_meta(&"dark"): g.remove_meta(&"dark")


## roots: where to look. home: the node that gets the new mesh.
func _gather(roots: Array[Node], home: Node3D, bit: int) -> void:
	var v := PackedVector3Array()
	var tri := PackedVector3Array()
	var back := home.global_transform.affine_inverse()
	var list: Array[Node] = []
	for r in roots: list.append_array(([r] if r is MeshInstance3D else []) + r.find_children("*", "MeshInstance3D", true, false))
	for m: MeshInstance3D in list:
		if m.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF or m.layers != 1 or not m.is_visible_in_tree() or _moves(m, home): continue
		var x := back * m.global_transform
		if m.has_meta(&"dark"):
			var d: Array = m.get_meta(&"dark")
			tri.append_array(_shift(_triples(d[1]) if m.mesh.surface_get_material(0) == null else both_sides(_triples(d[1])), v.size()))
			v.append_array(x * (d[0] as PackedVector3Array))
		elif m.has_meta(&"kit"):
			var k: Kit = m.get_meta(&"kit")
			for mat: Material in k._bufs:
				if _is_clear(mat): continue
				var b: Kit.Buf = k._bufs[mat]
				tri.append_array(_shift(both_sides(b.tri) if is_two_sided(mat) else b.tri, v.size()))
				v.append_array(x * b.v)
		else: continue
		if m.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY: m.queue_free()
		else: m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if home != World.house: paint(home, bit)
	if v.is_empty(): return
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = v
	a[Mesh.ARRAY_INDEX] = PackedInt32Array(Array(tri.to_byte_array().to_float32_array()))
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	var i := MeshInstance3D.new()
	i.name = "RoomShadow"
	i.mesh = mesh
	i.layers = bit
	i.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	i.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	home.add_child(i)


## Cloth and leaves throw a shadow from both sides, all other things only from the side that one sees: a lamp shines out through its own housing.
static func is_two_sided(mat: Material) -> bool:
	if mat is ShaderMaterial and (mat as ShaderMaterial).shader: return (mat as ShaderMaterial).shader.code.contains("cull_disabled")
	return mat is BaseMaterial3D and (mat as BaseMaterial3D).cull_mode == BaseMaterial3D.CULL_DISABLED


## The same triangles once more, turned around.
static func both_sides(tri: PackedVector3Array) -> PackedVector3Array:
	return tri + Transform3D(Basis(Vector3(0, 0, 1), Vector3(0, 1, 0), Vector3(1, 0, 0)), Vector3.ZERO) * tri


## When the loose things have come to rest (Props.calm), every room gets one shadow for all of them.
func gather_loose() -> void:
	if World.props == null: return
	var by_room := {}
	for p in Props.all:
		if is_instance_valid(p) and p.rests() and VisibleRooms.NODES.has(p.room): by_room.get_or_add(p.room, [] as Array[Prop]).append(p)
	for r: StringName in by_room:
		var n := RestingShadows.of(r, by_room[r], BIT[r])
		World.house.add_child(n)
		World.house.view.attach(r, n)


static func _shift(tri: PackedVector3Array, by: int) -> PackedVector3Array:
	return Transform3D(Basis.IDENTITY, Vector3.ONE * by) * tri


static func _triples(index: PackedInt32Array) -> PackedVector3Array:
	return PackedFloat32Array(Array(index)).to_byte_array().to_vector3_array()


static func _moves(n: Node, root: Node) -> bool:
	while n != root:
		if n is AnimatableBody3D or n is RigidBody3D or n.get_script() != null: return true
		n = n.get_parent()
	return false


## Glass lets the light through.
static func _is_clear(mat: Material) -> bool:
	if mat is ShaderMaterial and (mat as ShaderMaterial).shader: return (mat as ShaderMaterial).shader.resource_path.ends_with("glass.gdshader")
	return mat is BaseMaterial3D and (mat as BaseMaterial3D).transparency != BaseMaterial3D.TRANSPARENCY_DISABLED


# =====================================================================  the layer of a room
## Puts the looks of a node on a layer: that of a room, or 1. Things with a layer of their own (lamp shades, cat, human) keep it.
static func paint(n: Node, bit: int) -> void:
	for g: Node in [n] + n.find_children("*", "GeometryInstance3D", true, false):
		if g is GeometryInstance3D and ((g as GeometryInstance3D).layers & ~(ROOMS | 1)) == 0: (g as GeometryInstance3D).layers = bit


## A loose thing belongs to its room while it rests.
func follow(body: RigidBody3D, room: StringName) -> void:
	if not _bits.has(body): _loose.append(body)
	_bits[body] = [BIT.get(room, 1), _bits[body][1] if _bits.has(body) else 1]


## A few things in every picture: whatever has begun to move goes to layer 1, whatever rests goes back to its room. All of them take half a second.
func _look_after(count: int) -> void:
	for k in mini(count, _loose.size()):
		if _loose.is_empty(): return
		_next = (_next + 1) % _loose.size()
		var body: Variant = _loose[_next]
		if not is_instance_valid(body):
			_loose.remove_at(_next)
			_bits.erase(body)
			continue
		var b: Array = _bits[body]
		var want: int = b[0] if on and (body.sleeping or body.freeze) and not body.get(&"carried") else 1
		if b[1] == want: continue
		b[1] = want
		paint(body, want)


func _set_on(yes: bool) -> void:
	on = yes
	_asked = [Vector3.ZERO, Vector3.ZERO]
	_row = [-1, -1]
	if not yes and World.light:
		for l: DirectionalLight3D in [World.light.sun, World.light.moon]: l.shadow_caster_mask = EVERYTHING


# =====================================================================  where sun and moon shine
func _process(_delta: float) -> void:
	_look_after(12)
	if not on or World.light == null: return
	_ask(0, World.light.sun)
	_ask(1, World.light.moon)


func _ask(i: int, light: DirectionalLight3D) -> void:
	if not light.visible: return
	var to := light.global_basis.z
	var turn := to.angle_to(_asked[i]) if _asked[i] != Vector3.ZERO else PI
	var all := turn > LEAP
	if _row[i] < 0 or all:
		if turn < TURNED: return
		_asked[i] = to
		_row[i] = 0
		_found[i] = 0
		if all: _before[i] = 0
	var n := _windows.size() * ROWS
	while _row[i] < n:
		var w := _windows[_row[i] / ROWS]
		if (w.frame as Transform3D).basis.z.dot(to) > -0.01:       # the sun stands behind this wall
			_row[i] = (_row[i] / ROWS + 1) * ROWS
			continue
		_found[i] |= _shine(w, _row[i] % ROWS, _asked[i])
		_row[i] += 1
		if not all: break
	if _row[i] >= n:
		_row[i] = -1
		lit[i] = _found[i] | _before[i]                            # a room gets dark after two rounds have found nothing
		_before[i] = _found[i]
	else: lit[i] |= _found[i]
	var mask: int = EVERYTHING & ~(ROOMS & ~lit[i])
	if light.shadow_caster_mask != mask: light.shadow_caster_mask = mask


## The rooms that one row of rays goes through. Doors count as open.
func _shine(w: Dictionary, row: int, to: Vector3) -> int:
	var rooms := 0
	var f: Transform3D = w.frame
	for c in COLUMNS:
		var p := f * Vector3((c / (COLUMNS - 1.0) - 0.5) * w.wide, lerpf(w.sill + 0.02, w.head, row / (ROWS - 1.0)), 0.02)
		for side: float in FAN:
			var way := -to.rotated(Vector3.UP, side)
			var hit := World.ray(p, p + way * 15.0, World.L_WORLD)
			var long := 15.0 if hit.is_empty() else p.distance_to(hit.position)
			var s := 0.0
			while s < long + 0.2:
				rooms |= BIT.get(Plan.room_at(p + way * minf(s, long)), 0)
				s += 0.2
	return rooms
