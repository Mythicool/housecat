class_name RoomShadows
extends Node
## Makes the shadows of the house cheap. The picture stays the same. A light draws every thing on its own in every pass, and the sun has four passes, a lamp six.
##  1. gather(): fixed furniture shares one plain shadow mesh per room, split into floor cells in detailed rooms (ShadowCells). Scripted pieces keep their own. Doors, drawers and lids share one while they stand still (LeafShadows).
##     The walls with their windows, casings, radiators and lamps have one, too.
##  2. Every room has a picture layer (BIT). A room into which the sun or the moon does not shine throws no shadow for them. Rays from the windows through arches and doors find that out.
##     In the same way a lamp throws no shadow for rooms that its light cannot reach through arches and open doors.
##     A loose thing keeps its looks separate from its moving or resting shadow (StirLamps).
##  3. The loose things of a room that lie still throw one shadow together, see RestingShadows. Others that are awake but do not move (new ones, or ones from another room) hold their shadow still:
##     a lamp draws everything again as soon as one shadow in its reach moves, be it by a thousandth of a millimetre.
##     A thing that really moves has its shadow on a layer that only the lamps have which light it, see StirLamps.
##  4. What stands in the garden beyond the reach of every lamp of the house is on layer FAR, and these lamps leave it out.

const BIT := {&"kitchen": 1 << 2, &"utility": 1 << 3, &"bath": 1 << 4, &"office": 1 << 5, &"hall": 1 << 6, &"entry": 1 << 6, &"living": 1 << 7, &"bedroom": 1 << 8}
const ROOMS := 0x1FC             ## all of these layers
const FAR := 1 << 9              ## things of the garden that no lamp of the house reaches
const GROVES := [1 << 1, 1 << 18]  ## independent layers for large groups of garden instances
const REACH := 0.9               ## of the range of a lamp. In the last tenth less than a hundredth of its light is left
const EVERYTHING := 0xFFFFFFFF
const TURNED := 0.012            ## the sun has to move this much (radians) before the windows are asked again
const LEAP := 0.10               ## more than that is a jump of the clock: all windows are asked at once
const ROWS := 5                  ## rays per window: rows, columns, and directions side by side, so that no narrow beam is missed
const COLUMNS := 8
const FAN := [0.0, -0.045, 0.045]
const STEPS := 15                ## ROWS times FAN: 8 rays in one picture

var on := true: set = _set_on    ## false: every room throws all shadows, for comparison
var lit := [EVERYTHING, EVERYTHING]        ## layers of the rooms that sun and moon reach

var stirs := StirLamps.new()     ## the loose things that move

var _loose: Array[RigidBody3D] = []        ## things that belong to a room while they rest
var _bits := {}                  ## thing -> [layer of its room, layer now]
var _next := 0
var _laid := false
var _held := {}                  ## awake things whose shadow stands still -> {at, parts: [[mesh, its place], ...]}
var _windows: Array[Dictionary] = []
var _boxes := {}                 ## layer of a room -> its boxes
var _asked := [Vector3.ZERO, Vector3.ZERO]
var _row := [-1, -1]             ## which row of rays is next, -1 = done
var _found := [0, 0]
var _before := [0, 0]
var _lamp := 0
var _gone := 0                   ## room layers no longer seen by the camera
var _groves := {}                ## layer -> world boxes of the individual trees


func _ready() -> void:
	name = "RoomShadows"
	process_priority = 91
	# A later sibling of Stage exits before the whole branch, including props added after boot.
	var cleanup := Node.new()
	cleanup.tree_exiting.connect(_release_pairs)
	World.main.add_child(cleanup, false, Node.INTERNAL_MODE_BACK)
	World.booted.connect(func() -> void:
		for i in 2: await get_tree().physics_frame                 # Props.calm lays everything to rest at the same signal
		gather_loose(), CONNECT_ONE_SHOT)
	for r: StringName in BIT:
		var on_floor: Rect2 = Plan.ROOMS[r]
		_boxes.get_or_add(BIT[r], []).append(AABB(Vector3(on_floor.position.x, -9.0, on_floor.position.y), Vector3(on_floor.size.x, 30.0, on_floor.size.y)))
	for n: StringName in Plan.OPENINGS:
		var o: Dictionary = Plan.OPENINGS[n]
		if Shell.is_outer(o): _windows.append({"frame": Shell.frame(o), "wide": Shell.width(o) + 0.06, "sill": o.sill, "head": o.head})


## Forward+ checks the current layers when unpairing. A loose body can have joined a
## room after a lamp dropped it, leaving a pair that no longer matches either mask.
## Reindex those pairs after the last picture, while both ends still have a scenario.
func _release_pairs() -> void:
	if not is_instance_valid(World.light): return
	var dropped := 0
	for id: StringName in World.light.lamps:
		var lamp: Light3D = World.light.lamps[id].light
		if not is_instance_valid(lamp) or not lamp.is_inside_tree(): continue
		var missing := ROOMS & ~lamp.light_cull_mask
		if not missing: continue
		dropped |= missing
		lamp.light_cull_mask |= missing
		if not lamp.is_visible_in_tree(): RenderingServer.instance_set_visible(lamp.get_instance(), true)
	if not dropped: return
	for body in _loose:
		if not is_instance_valid(body) or not body.is_inside_tree(): continue
		for g: GeometryInstance3D in body.find_children("*", "GeometryInstance3D", true, false):
			if g.layers & dropped and not g.is_visible_in_tree():
				RenderingServer.instance_set_visible(g.get_instance(), true)
	# A spatial query flushes the changed pairs without drawing another frame.
	RenderingServer.instances_cull_aabb(AABB(), World.stage.get_world_3d().scenario)


# =====================================================================  one mesh for a room
## Kit.keep must be on while the rooms are built, so that the points are still at hand. Reading them back from the graphics card would take seconds.
func gather() -> void:
	Kit.keep = false
	var jobs: Array[Dictionary] = []
	for room: StringName in VisibleRooms.NODES:
		var root := World.house.get_node_or_null(NodePath(VisibleRooms.NODES[room])) as Node3D
		if root == null or root.has_meta(&"gathered"): continue
		root.set_meta(&"gathered", true)
		jobs.append(_gather([root], root, BIT[room]))
		_gather_leaves(root.find_children("*", "Leaf", true, false), root, BIT[room])
	var rest: Array[Node] = []
	for n in World.house.get_children():
		if n is Node3D and n != World.house.garden and not n is Door and not n.has_meta(&"gathered"): rest.append(n)
	jobs.append(_gather(rest, World.house, 1))
	_gather_leaves(World.house.get_children().filter(func(n: Node) -> bool: return n is Door), World.house, 1)
	var all := WorkerThreadPool.add_group_task(func(i: int) -> void: jobs[i].parts = _parts(jobs[i].v, jobs[i].tri), jobs.size(), -1, true)
	WorkerThreadPool.wait_for_group_task_completion(all)
	for j in jobs:
		for p: Array in j.parts:
			var i := ShadowCells.caster(p[0], p[1], j.bit)
			i.name = "RoomShadow"
			(j.home as Node3D).add_child(i, true)
	if World.house.garden: for m: MeshInstance3D in World.house.garden.find_children("*", "MeshInstance3D", true, false): _one_shadow(m)
	for g: MeshInstance3D in World.house.find_children("*", "MeshInstance3D", true, false):
		# Rigid parts below a scripted assembly (such as the bar pendants)
		# follow their parent with a single local caster. Leave direct script
		# children alone: their mesh may be replaced or skinned after boot.
		if g.layers & ROOMS and g.has_meta(&"kit") and not g.has_meta(&"leaf_shadow") and g.get_parent().get_script() == null:
			_one_shadow(g)
		if g.has_meta(&"kit"): g.remove_meta(&"kit")
		if g.has_meta(&"dark"): g.remove_meta(&"dark")


## roots: where to look. home: the node that gets the new meshes. Returns what is to be cut into cells.
func _gather(roots: Array[Node], home: Node3D, bit: int) -> Dictionary:
	var v := PackedVector3Array()
	var tri := PackedVector3Array()
	var back := home.global_transform.affine_inverse()
	var list: Array[Node] = []
	for r in roots: list.append_array(([r] if r is MeshInstance3D else []) + r.find_children("*", "MeshInstance3D", true, false))
	for m: MeshInstance3D in list:
		if m.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF or m.layers != 1 or not m.is_visible_in_tree() or _moves(m, home): continue
		var p := _points(m)
		if p.is_empty(): continue
		tri.append_array(_shift(p[1], v.size()))
		v.append_array(back * m.global_transform * (p[0] as PackedVector3Array))
		if m.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY: m.queue_free()
		else: m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if home != World.house: paint(home, bit)
	return {"home": home, "bit": bit, "v": v, "tri": tri, "parts": []}


## Detailed rooms benefit from tight cells. The shell and small rooms have
## few triangles spread over many cells. Submit the same faces together.
static func _parts(v: PackedVector3Array, tri: PackedVector3Array) -> Array:
	if tri.is_empty(): return []
	if tri.size() > 32768: return ShadowCells.cut(v, tri)
	return [[v, PackedInt32Array(Array(tri.to_byte_array().to_float32_array()))]]


## Every material of a mesh is a draw of its own in every direction of every lamp. Its shadow needs no materials: the roof with its five cost 30 draws for a lamp in the living room.
static func _one_shadow(m: MeshInstance3D) -> void:
	if m.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_ON or m.mesh == null or m.mesh.get_surface_count() < 2: return
	var p := _points(m)
	if p.is_empty() or (p[1] as PackedVector3Array).is_empty(): return
	var s := ShadowCells.caster(p[0], PackedInt32Array(Array((p[1] as PackedVector3Array).to_byte_array().to_float32_array())), m.layers)
	s.name = "OneShadow"
	m.add_child(s)
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## Points and triangles of the shadow of a mesh in its own space. Empty when it was not built with a Kit.
static func _points(m: MeshInstance3D) -> Array:
	if m.has_meta(&"dark"):
		var d: Array = m.get_meta(&"dark")
		return [d[0], _triples(d[1]) if m.mesh.surface_get_material(0) == null else both_sides(_triples(d[1]))]
	if not m.has_meta(&"kit"): return []
	var k: Kit = m.get_meta(&"kit")
	var v := PackedVector3Array()
	var tri := PackedVector3Array()
	for mat: Material in k._bufs:
		if _is_clear(mat): continue
		var b: Kit.Buf = k._bufs[mat]
		tri.append_array(_shift(both_sides(b.tri) if is_two_sided(mat) else b.tri, v.size()))
		v.append_array(b.v)
	return [v, tri]


## Doors, drawers and lids of a room share a shadow while they stand still, see LeafShadows.
func _gather_leaves(leaves: Array[Node], home: Node3D, bit: int) -> void:
	var things: Array[Array] = []
	for leaf: Node3D in leaves:
		var own: Array[MeshInstance3D] = []
		var v := PackedVector3Array()
		var tri := PackedVector3Array()
		for m: MeshInstance3D in leaf.find_children("*", "MeshInstance3D", true, false):
			if m.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF or (m.layers & ~(ROOMS | 1)) != 0 or not m.is_visible_in_tree() or _moves(m, leaf): continue
			var p := _points(m)
			if p.is_empty(): continue
			tri.append_array(_shift(p[1], v.size()))
			v.append_array(leaf.global_transform.affine_inverse() * m.global_transform * (p[0] as PackedVector3Array))
			if m.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY: m.set_meta(&"only_shadow", true)
			m.set_meta(&"leaf_shadow", true)
			own.append(m)
		if not v.is_empty(): things.append([leaf, own, v, tri])
	if things: LeafShadows.of(things, home, bit)


## Cloth and leaves throw a shadow from both sides, all other things only from the side that one sees: a lamp shines out through its own housing.
static func is_two_sided(mat: Material) -> bool:
	if mat is ShaderMaterial and (mat as ShaderMaterial).shader: return (mat as ShaderMaterial).shader.code.contains("cull_disabled")
	return mat is BaseMaterial3D and (mat as BaseMaterial3D).cull_mode == BaseMaterial3D.CULL_DISABLED


## The same triangles once more, turned around.
static func both_sides(tri: PackedVector3Array) -> PackedVector3Array:
	return tri + Transform3D(Basis(Vector3(0, 0, 1), Vector3(0, 1, 0), Vector3(1, 0, 0)), Vector3.ZERO) * tri


## When the loose things have come to rest (Props.calm), every room gets one shadow for all of them.
func gather_loose() -> void:
	_laid = true
	if World.light and on: stirs.begin()
	_far_garden()
	if World.props == null: return
	var by_room := {}
	for p in Props.all:
		if is_instance_valid(p) and p.rests() and VisibleRooms.NODES.has(p.room): by_room.get_or_add(p.room, [] as Array[Prop]).append(p)
	for r: StringName in by_room:
		var n := RestingShadows.of(r, by_room[r], BIT[r])
		World.house.add_child(n)
		World.house.view.attach(r, n)


## All pieces of a MultiMesh share one box. That of the fence or of the firs is as big as the garden, so every lamp in the house drew all of them in all six directions: a million triangles, and not one of them in its light.
## What hangs higher than the highest lamp (the snow on the roof) throws its shadow from there only into the sky.
func _far_garden() -> void:
	if World.light == null or World.house.garden == null or World.house.view == null: return
	var lamps: Array[OmniLight3D] = []
	for id: StringName in World.light.lamps:
		var l := World.light.lamps[id].light as OmniLight3D
		if l and not World.house.view.reached(l.global_position).is_empty(): lamps.append(l)
	if lamps.is_empty(): return
	var top: float = lamps.map(func(l: OmniLight3D) -> float: return l.global_position.y).max() + 0.1
	var broad: Array[MultiMeshInstance3D] = []
	for g: GeometryInstance3D in World.house.garden.find_children("*", "GeometryInstance3D", true, false):
		if g.layers != 1 or g.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF: continue
		if g is MultiMeshInstance3D:
			if not g.multimesh or not g.multimesh.mesh: continue
			if not _in_reach(g, lamps): g.layers = FAR
			elif g.get_aabb().size.length() > Plan.BOUNDS.size.length(): broad.append(g)
		elif g is MeshInstance3D and g.mesh and (g.global_transform * g.get_aabb()).position.y > top: g.layers = FAR
	# One tree near one window otherwise makes every lamp draw the whole
	# wood six times. Use full range plus sway for the per-lamp test.
	broad.sort_custom(func(a: MultiMeshInstance3D, b: MultiMeshInstance3D) -> bool: return a.get_aabb().get_volume() > b.get_aabb().get_volume())
	for i in mini(broad.size(), GROVES.size()):
		var g := broad[i]
		var boxes: Array[AABB] = []
		for j in g.multimesh.instance_count:
			var b := g.global_transform * g.multimesh.get_instance_transform(j) * g.multimesh.mesh.get_aabb()
			boxes.append(b.grow(0.25))
		g.layers = GROVES[i]
		_groves[g.layers] = boxes
	if on: for lamp in lamps: _reach(lamp)


static func _in_reach(m: MultiMeshInstance3D, lamps: Array[OmniLight3D]) -> bool:
	var box := m.multimesh.mesh.get_aabb()
	for i in m.multimesh.instance_count:
		var b := m.global_transform * m.multimesh.get_instance_transform(i) * box
		for l in lamps:
			var p := l.global_position
			if p.distance_to(p.clamp(b.position, b.end)) < l.omni_range * REACH: return true
	return false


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


## Puts looks on a layer that not every lamp has. The engine keeps a list of the lamps around each thing, and a new layer alone does not change that list: lamps without the layer would still draw again whenever the thing moves.
## Hidden for a moment, the thing leaves all lists and comes back into the right ones. Nobody sees that.
static func to_layer(g: VisualInstance3D, layer: int) -> void:
	if g.layers == layer: return
	var it := g.get_instance()
	RenderingServer.instance_set_visible(it, false)
	g.layers = layer
	RenderingServer.instance_set_visible(it, g.is_visible_in_tree())


## A loose thing belongs to its room while it rests.
func follow(body: RigidBody3D, room: StringName) -> void:
	if not _bits.has(body):
		_loose.append(body)
		if body is Prop:
			body.sleeping_state_changed.connect(_tell.bind(body), CONNECT_DEFERRED)
			body.carried_changed.connect(_tell.bind(body), CONNECT_DEFERRED)  # a hand can move a frozen thing without waking it
	_bits[body] = [BIT.get(room, 1), _bits[body][1] if _bits.has(body) else 1, {}]
	if body is Prop: _tell(body)


## A thing is new or has woken up. It counts from this picture on. While the house is built everything falls into place, nobody asks then.
func _tell(p: Prop) -> void:
	if not on or not _laid or World.light == null or not is_instance_valid(p) or not p._throws_now or not p.is_inside_tree(): return
	if p.rests(): stirs.lay(p)
	else: stirs.add(p, true)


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
		if body is Prop and not _held.has(body): _hold(body, b)
		var lies: bool = (body.sleeping or body.freeze) and not body.get(&"carried")
		if body is Prop:
			if not on or lies and not body._throws_now: stirs.remove(body)
			elif lies: stirs.lay(body)
			else: stirs.add(body)
		var want: int = b[0] if on and lies else 1
		if b[1] == want: continue
		b[1] = want
		paint(body, want)


## Awake, but it has not moved for a while: its shadow stays where it is until the thing has really moved.
func _hold(p: Prop, b: Array) -> void:
	if not on or p.rests() or not p._throws_now or p._throws.is_empty() or not RestingShadows.calm(p, b[2]): return
	var parts := []
	for m in p._throws:
		parts.append([m, m.transform])
		m.top_level = true
	_held[p] = {"at": p.global_transform, "parts": parts}


func _let_go() -> void:
	for p: Variant in _held.keys():
		if is_instance_valid(p) and on and not p.rests() and p._throws_now and RestingShadows.still(p, _held[p].at): continue
		for m: Array in _held[p].parts:
			if not is_instance_valid(m[0]): continue
			m[0].top_level = false
			m[0].transform = m[1]
		_held.erase(p)


func _set_on(yes: bool) -> void:
	on = yes
	_asked = [Vector3.ZERO, Vector3.ZERO]
	_row = [-1, -1]
	if not yes and World.light:
		stirs.clear()
		for l: DirectionalLight3D in [World.light.sun, World.light.moon]: l.shadow_caster_mask = EVERYTHING
		for id: StringName in World.light.lamps:
			var lamp: Light3D = World.light.lamps[id].light
			lamp.shadow_caster_mask |= ROOMS | FAR
			for bit: int in _groves: lamp.shadow_caster_mask |= bit


# =====================================================================  where sun and moon shine
func _process(_delta: float) -> void:
	_let_go()
	_look_after(12)
	if on and World.light: stirs.step()
	if not on or World.light == null: return
	_ask_lamp()
	_ask(0, World.light.sun)
	_ask(1, World.light.moon)


## Local lamps keep their physical casters when the camera leaves a room. Their
## maps stay valid through a turn or a doorway. The sun and moon redraw every
## frame and can still skip those rooms, even while the clock is stopped.
func show_room(room: StringName, yes: bool) -> void:
	if yes: _gone &= ~BIT[room]
	else: _gone |= BIT[room]
	if on and World.light:
		_sky_mask(0, World.light.sun)
		_sky_mask(1, World.light.moon)


## A lamp draws no shadow for things in a room that its light cannot reach. One lamp in every picture: a door that has just begun to open lets nearly nothing through.
func _ask_lamp() -> void:
	var ids: Array = World.light.lamps.keys()
	if ids.is_empty() or World.house.view == null: return
	_lamp = (_lamp + 1) % ids.size()
	var light: Light3D = World.light.lamps[ids[_lamp]].light
	if light.visible and light is OmniLight3D: _reach(light)


func _reach(light: OmniLight3D) -> void:
	var rooms := 0
	for r: StringName in World.house.view.reached(light.global_position): rooms |= BIT[r]
	var mask := light.shadow_caster_mask | ROOMS | FAR                  # the other layers are not ours: LivingShade takes the shades out
	if rooms: mask &= ~(ROOMS & ~rooms | FAR)
	var at := light.global_position
	var radius2 := light.omni_range * light.omni_range
	for bit: int in _groves:
		mask &= ~bit
		for box: AABB in _groves[bit]:
			if at.distance_squared_to(at.clamp(box.position, box.end)) <= radius2:
				mask |= bit
				break
	if light.shadow_caster_mask != mask: light.shadow_caster_mask = mask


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
	var n := _windows.size() * STEPS
	while _row[i] < n:
		var w := _windows[_row[i] / STEPS]
		if (w.frame as Transform3D).basis.z.dot(to) > -0.01:       # the sun stands behind this wall
			_row[i] = (_row[i] / STEPS + 1) * STEPS
			continue
		_found[i] = _shine(w, _row[i] % STEPS, _asked[i], _found[i])
		_row[i] += 1
		if not all: break
	if _row[i] >= n:
		_row[i] = -1
		lit[i] = _found[i] | _before[i]                            # a room gets dark after two rounds have found nothing
		_before[i] = _found[i]
	else: lit[i] |= _found[i]
	_sky_mask(i, light)


func _sky_mask(i: int, light: DirectionalLight3D) -> void:
	var mask: int = EVERYTHING & ~(ROOMS & ~lit[i] | _gone)
	if light.shadow_caster_mask != mask: light.shadow_caster_mask = mask


## The rooms that a few rays go through: one row of the window, one of the directions side by side. Doors count as open.
## Carry only this sweep's hits across rows. Even when every room is lit, _ask keeps its usual timing.
func _shine(w: Dictionary, step: int, to: Vector3, rooms: int = 0) -> int:
	if rooms == ROOMS: return rooms
	var f: Transform3D = w.frame
	var high := lerpf(w.sill + 0.02, w.head, (step / FAN.size()) / (ROWS - 1.0))
	var way := -to.rotated(Vector3.UP, FAN[step % FAN.size()])
	for c in COLUMNS:
		var p := f * Vector3((c / (COLUMNS - 1.0) - 0.5) * w.wide, high, 0.02)
		var hit := World.ray(p, p + way * 15.0, World.L_WORLD)
		var end: Vector3 = p + way * 15.0 if hit.is_empty() else hit.position
		for bit: int in _boxes:
			if rooms & bit == 0 and _touches(_boxes[bit], p, end):
				rooms |= bit
				if rooms == ROOMS: return rooms
	return rooms


static func _touches(boxes: Array, from: Vector3, to: Vector3) -> bool:
	for b: AABB in boxes: if b.intersects_segment(from, to): return true
	return false
