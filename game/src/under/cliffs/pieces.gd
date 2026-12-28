extends Node
## Everything on the cliffs that wants to be pushed: 28 pieces of porcelain, glass and heavy books. One stands at the end of each book above the pans, half a centimetre from its edge.
## They come back while nobody looks. What is broken and stood above a pan is replaced after half a minute, so the scale never runs out of weights. All others stand there again at the next visit.
## An orange ball of wool lies in the south pan for as long as nobody sleeps there (T7).

const Giant := preload("res://src/under/giant.gd")
const Case := preload("res://src/under/cliffs/case.gd")
const Work := preload("res://src/under/shell_work.gd")
const Flock := preload("res://src/under/cliffs/flock.gd")
const Village := preload("res://src/under/cliffs/village.gd")
const ChinaCat := preload("res://src/under/cliffs/china_cat.gd")

const EDGE := 0.005
const BACK_AFTER := 14.0                       ## seconds that a thing lies somewhere else
const NEW_AFTER := 28.0                        ## seconds until there is a new one above the pans
const NEAR := 3.0                              ## the cat is so near: it would notice
const SEEN := 30.0
const OVER := Vector2(0.10, 0.95)              ## metres farther away, and how steep the lens looks down at the end of a book. The usual view shows neither the jar nor the pan
const COBALT := Color(0.10, 0.20, 0.50)
const CREAM := Color(0.93, 0.90, 0.82)

## kind, times, options. In the order of Case.BOARDS: what falls into the north pan, then into the south pan
const ABOVE: Array[Array] = [
	[&"mug", 2.2, {"color": Color(0.70, 0.22, 0.15)}], [&"vase", 1.9, {"color": CREAM, "motif": 1}], [&"vase", 2.3, {"color": COBALT}], [&"book", 2.2, {"title": "Encyclopaedia of Falling", "color": Color(0.33, 0.10, 0.09)}],
	[&"jar", 1.8, {"holds": "buttons"}], [&"figure", 2.4, {"title": "china hen"}], [&"vase", 2.2, {"color": Color(0.16, 0.36, 0.34), "motif": 2}], [&"jar", 2.4, {"holds": "honey"}], [&"snow_globe", 2.4, {"scene_id": 2}]]
## shelf, z along its front edge, kind, times, options. Never at the end where the stairs come up: shelves 0, 2, 4 south of 5.9, shelves 1, 3, 5 north of -5.9
const ALONG: Array[Array] = [
	[0, -7.6, &"plate", 1.8, {}], [0, -4.4, &"figure", 2.2, {"title": "china shepherd"}], [0, 0.4, &"bottle", 1.6, {"color": Color(0.20, 0.36, 0.22)}], [0, 4.0, &"mug", 2.0, {"color": Color(0.24, 0.36, 0.52)}],
	[1, 7.5, &"figure", 2.3, {"title": "china sheep"}], [1, -1.2, &"wine_glass", 1.7, {}], [1, 0.9, &"wine_glass", 1.7, {}], [1, 5.2, &"vase", 1.7, {"color": Color(0.58, 0.62, 0.66), "motif": 1}],
	[2, -7.2, &"jar", 2.0, {"holds": "shells"}], [2, 1.9, &"figure", 2.4, {"title": "china duck"}], [2, 4.7, &"bowl", 1.8, {"color": COBALT}],
	[3, 7.5, &"plant_pot", 1.7, {}], [3, -0.2, &"figure", 2.6, {"title": "the gray china cat"}], [3, 5.4, &"mug", 2.3, {"color": CREAM}],
	[4, -1.6, &"bottle", 1.8, {"color": Color(0.38, 0.22, 0.10)}], [4, -7.4, &"vase", 2.1, {"color": Color(0.62, 0.24, 0.17)}],
	[5, -5.2, &"figure", 2.5, {"title": "china house"}], [5, 0.2, &"snow_globe", 2.6, {"scene_id": 1}], [5, 6.8, &"plate", 2.2, {}]]


class Piece:
	var kind: StringName
	var o := {}
	var home := Transform3D.IDENTITY
	var thing: Prop
	var above := false                         ## it stands over a pan
	var away := 0.0                            ## seconds
	var foot := -1
	var bounds := Rect2()
	var extent := Vector2.ZERO
	var long_axis := Vector2.RIGHT
	var last := Vector3.INF
	var pressure := -1.0
	var figure: ArrayMesh


var all: Array[Piece] = []
var wool: Piece
var _scale: Node3D
var _china: ShaderMaterial
var _train: ArrayMesh
var _feet: MultiMesh
var _turn := 0
var _shards := 0.0
var _over := false                             ## the view of the cat is ours


func build(under: Node3D, scale: Node3D) -> void:
	name = "Pieces"
	_scale = scale
	for i in ABOVE.size():
		var b: Array = Case.BOARDS[i]
		var p := _piece(ABOVE[i][0], ABOVE[i][1], ABOVE[i][2])
		p.above = true
		await _stand(p, Vector3(b[2], Case.TOPS[b[0]] + Case.BOARD.y, b[1]), under)
	# The rounded moulding projects towards the room but has no top to stand on.
	# Seat the foot behind the bevel. Only the weights above the pans overhang.
	for a in ALONG: await _stand(_piece(a[2], a[3], a[4]), Vector3(Case.FRONT + 0.03, Case.TOPS[a[0]], a[1]), under, a[0])
	_seats()


func _piece(kind: StringName, times: float, o: Dictionary) -> Piece:
	var p := Piece.new()
	p.kind = kind
	p.o = o.duplicate()
	p.o["times"] = times
	all.append(p)
	return p


## edge: the point of the edge in front of it. The thing looks to the hall.
func _stand(p: Piece, edge: Vector3, under: Node3D, shelf := -1) -> void:
	p.home = Transform3D(Basis(Vector3.UP, PI * 0.5), edge)
	if p.above:
		p.bounds = Rect2(edge.x, edge.z - Case.BOARD.z * 0.5, Case.BOARD.x, Case.BOARD.z).grow(-0.012)
	else:
		var left := -Case.HALF if Case.stairs(shelf - 1) > 0.0 else -Case.HOLE
		p.bounds = Rect2(Case.FRONT, left, Case.BACK - Case.FRONT, Case.HALF + Case.HOLE).grow(-0.032)
	await _grow(p, under)
	if p.kind == &"figure":
		p.figure = await Work.mesh(under, _sculpt.bind(p.o.title, Mats.of(&"glazed_ceramic")))
	_make(p)
	var box: AABB = Transform3D(p.home.basis, Vector3.ZERO) * p.thing.look.box
	p.home.origin.x = edge.x + EDGE - box.position.x
	_put(p)
	await under.call(&"breath")


static func _sculpt(k: Kit, title: String, glaze: Material) -> void:
	match title:
		"the gray china cat": ChinaCat.draw(k, glaze)
		"china shepherd", "china house": Village.draw(k, title, glaze)
		_: Flock.draw(k, title, glaze)


## One small contact batch for the round feet. Read the actual base
## profile, since the handle of a cup throws off its bounding box.
func _seats() -> void:
	var count := 0
	for p in all:
		if p.kind == &"book": continue
		p.foot = count
		count += 1
		if not p.figure:
			var fit := p.thing.look.fit
			var w := PropWalls.of(p.kind, p.o)
			var profile: Array = w.keep if p.kind in [&"snow_globe", &"wine_glass"] else w.out
			var radius: float = profile[1][0]
			p.extent = Vector2(fit.z, fit.x) * radius * 1.9
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://src/under/cliffs/piece_feet.gdshader")
	_feet = MultiMesh.new()
	_feet.transform_format = MultiMesh.TRANSFORM_3D
	_feet.use_colors = true
	_feet.use_custom_data = true
	_feet.mesh = PlaneMesh.new()
	_feet.instance_count = count
	var marks := MultiMeshInstance3D.new()
	marks.name = "PorcelainFeet"
	marks.multimesh = _feet
	marks.material_override = mat
	marks.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	marks.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	marks.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(marks)
	_process(0.0)


## Follow a slide across the cover. A lift, tip, break or a claim must
## leave no mark. Resting pieces don't touch the instance buffer.
func _process(_dt: float) -> void:
	if not _feet: return
	for p in all:
		if p.foot < 0: continue
		var at := p.home.origin
		var strength := 0.0
		var axis := Vector2.RIGHT
		if lives(p) and not p.thing.carried and p.thing.visible:
			var pos := p.thing.global_position
			var lift := absf(pos.y - at.y)
			if lift < 0.04:
				var turn := p.thing.global_basis
				strength = (1.0 - smoothstep(0.004, 0.04, lift)) * smoothstep(0.93, 0.999, turn.y.y)
				if p.figure: axis = Vector2(turn.z.x, turn.z.z).normalized()
				at.x = pos.x
				at.z = pos.z
		if is_equal_approx(strength, p.pressure) and (strength == 0.0 or (at == p.last and axis == p.long_axis)): continue
		p.last = at
		p.pressure = strength
		p.long_axis = axis
		var r := maxf(p.extent.x, p.extent.y)
		var centre := Vector2(at.x, at.z)
		var lo := ((p.bounds.position - centre) / r).clampf(-1, 1)
		var hi := ((p.bounds.end - centre) / r).clampf(-1, 1)
		_feet.set_instance_transform(p.foot, Transform3D(Basis.from_scale(Vector3(r, 1.0, r)), at + Vector3.UP * 0.001))
		_feet.set_instance_custom_data(p.foot, Color(lo.x, lo.y, hi.x, hi.y))
		_feet.set_instance_color(p.foot, Color(0.5 * axis.x + 0.5, 0.5 * axis.y + 0.5, p.extent.y / r, strength))


## A china figure takes up to 50 ms to draw, and Props would draw it a second time for the other size. It is the same mesh, only larger, so PropLooks finds it finished here.
func _grow(p: Piece, under: Node3D) -> void:
	var o := p.o.duplicate()
	o.erase("times")
	var times: float = p.o.times
	var small := PropLooks.of(p.kind, o)
	await under.call(&"breath")
	if p.kind == &"book": return               # its cover and pages are drawn for its size
	o["size"] = small.box.size * times
	var looks := {}
	for n: Variant in o: if not String(n) in PropLooks.NOT_LOOKS or n == "title" and p.kind in PropLooks.NAMED: looks[n] = o[n]
	var key := "%s|%s" % [p.kind, looks]
	if PropLooks._made.has(key): return
	var big := PropLooks.Look.new()
	for what: StringName in [&"mesh", &"fill", &"shade", &"fill_shade", &"dark_v", &"dark_tri", &"dark_body"]: big.set(what, small.get(what))
	big.fit = small.fit * times
	big.box = AABB(small.box.position * times, small.box.size * times)
	big.sight = clampf(big.box.get_longest_axis_size() * 90.0, 3.5, 16.0)
	for s: Array in small.shapes: big.shapes.append([Giant._shape(s[0], times), Transform3D((s[1] as Transform3D).basis, (s[1] as Transform3D).origin * times)])
	PropLooks._made[key] = big


func _make(p: Piece) -> void:
	p.thing = Giant.thing(p.kind, p.home, p.o)
	p.away = 0.0
	for c in p.thing.get_children():
		if not c is MeshInstance3D: continue
		c.visibility_range_end = 60.0          # one has to see the blue jar from the bridge
		# Reuse the local casting on replacement. The shared house look
		# still supplies the weight, bounds and original collision shapes.
		if p.figure and c.mesh == p.thing.look.mesh:
			c.mesh = p.figure
			_fit_figure(p, c)
			for shadow in c.get_children():
				if shadow is MeshInstance3D and shadow.mesh == p.thing.look.shade: shadow.mesh = p.figure
		if p.kind == &"mug" and c.mesh == p.thing.look.mesh: _decorate(c)
		if p.kind == &"snow_globe" and p.o.get("scene_id") == 2 and c.mesh == p.thing.look.fill:
			if not _train: _train = _north_line(c.mesh)
			c.mesh = _train


## Keep the original height limit and the full bearing ring on the flat
## wood. The old toes were sometimes shorter than the new oval plinth.
## Scale the drawing and its shadow together, leaving the body untouched.
static func _fit_figure(p: Piece, cast: MeshInstance3D) -> void:
	var box := p.thing.look.box
	var fit := cast.scale
	fit *= minf(1.0, box.size.y / (p.figure.get_aabb().end.y * fit.y))
	var foot := Vector2(0.019 * 1.26, 0.019)
	match p.o.title:
		"the gray china cat": foot = Vector2(0.022 * 1.25, 0.022)
		"china shepherd", "china house": foot = Vector2(0.021 * 1.26, 0.021)
	var bevel := 0.012 if p.above else 0.002
	fit.z = minf(fit.z, (-box.position.z + EDGE - bevel - 0.001) / foot.x)
	cast.scale = fit
	p.extent = foot * Vector2(fit.z, fit.x) * 1.9


## Only these three cups have the matching transfers. Reuse the
## house glaze maps and keep the shared prop mesh intact.
func _decorate(cup: MeshInstance3D) -> void:
	if not _china:
		var glaze := Mats.of(&"glazed_ceramic") as ShaderMaterial
		_china = ShaderMaterial.new()
		_china.shader = preload("res://src/under/cliffs/china.gdshader")
		for key: StringName in [&"tex_col", &"tex_relief", &"tile", &"gain"]:
			_china.set_shader_parameter(key, glaze.get_shader_parameter(key))
	for i in cup.mesh.get_surface_count():
		if cup.mesh.surface_get_material(i) == Mats.of(&"glazed_ceramic"):
			cup.set_surface_override_material(i, _china)


## This globe sits in the bright shaft of light above the pan. Use
## colder snow and deeper stains on the viaduct. Alpha selects the
## original finishes, including the windows and flecks of glitter.
static func _north_line(source: ArrayMesh) -> ArrayMesh:
	var painted := ArrayMesh.new()
	for i in source.get_surface_count():
		var arrays := source.surface_get_arrays(i)
		var colors: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
		for j in colors.size():
			if colors[j].a < 0.63: continue
			colors[j] *= Color(0.53, 0.60, 0.68) if colors[j].a < 0.88 else Color(0.77, 0.75, 0.74)
		arrays[Mesh.ARRAY_COLOR] = colors
		painted.add_surface_from_arrays(source.surface_get_primitive_type(i), arrays)
		painted.surface_set_material(i, source.surface_get_material(i))
	return painted


func _put(p: Piece) -> void:
	var t := p.thing
	t.home = p.home
	t.global_transform = p.home
	t.linear_velocity = Vector3.ZERO
	t.angular_velocity = Vector3.ZERO
	t.reset_physics_interpolation()
	t.start_again()
	t.sleeping = true
	p.away = 0.0


## The wool in the pan. It counts as a sleeper: whoever flies with it has made a double launch.
func lay_wool() -> void:
	if wool == null:
		wool = _piece(&"yarn_ball", 2.5, {"color": Color(0.86, 0.42, 0.10)})
		wool.home = Transform3D(Basis(Vector3.UP, 0.6), _scale.call(&"spot", 1) + Vector3(0.30, 0.002, 0.18))
		_make(wool)
		wool.thing.set_meta(&"sleeps", true)


func take_wool() -> void:
	if wool == null: return
	if lives(wool): wool.thing.queue_free()
	all.erase(wool)
	wool = null


static func lives(p: Piece) -> bool: return is_instance_valid(p.thing) and not p.thing.is_broken and not p.thing.is_queued_for_deletion()


func is_home(p: Piece) -> bool:
	return lives(p) and p.thing.global_position.distance_to(p.home.origin) < (0.6 if p == wool else 0.12) and p.thing.global_basis.y.dot(p.home.basis.y) > (-2.0 if p == wool else 0.9)


## Everything stands in its place, for the next visit. What the cat has taken home stays there, and a new one takes its place.
func tidy() -> void:
	_look_up(World.cat as Cat)
	for p in all:
		if lives(p) and p.thing.carried: p.thing = null
		if not lives(p): _make(p)
		elif not is_home(p): _put(p)
		if p == wool: p.thing.set_meta(&"sleeps", true)


func _physics_process(dt: float) -> void:
	if all.is_empty(): return
	_turn = (_turn + 1) % all.size()
	_look_after(all[_turn], dt * all.size())
	_shards -= dt
	if _shards < 0.0:
		_shards = 6.0
		_sweep()
	_look_over(World.cat as Cat)


## Whoever stands at the end of a book over the pans looks down: at the jar, at the pan, and then at the jar in the pan.
func _look_over(cat: Cat) -> void:
	var there := cat.mode == Cat.Mode.GROUND and _is_at_an_end(cat.global_position)
	if there == _over: return
	if there: cat.set_meta(&"taste", OVER)
	else: _look_up(cat)
	_over = there


func _look_up(cat: Cat) -> void:
	if _over and cat.get_meta(&"taste", Vector2.ZERO) == OVER: cat.remove_meta(&"taste")
	_over = false


static func _is_at_an_end(at: Vector3) -> bool:
	if at.x < 42.6 or at.x > 44.6: return false
	for b: Array in Case.BOARDS:
		if absf(at.z - float(b[1])) < 0.5 and at.x < float(b[2]) + 1.3 and absf(at.y - Case.TOPS[b[0]] - Case.BOARD.y) < 0.25: return true
	return false


func _look_after(p: Piece, dt: float) -> void:
	if lives(p):
		if p.thing.carried or is_home(p):
			p.away = 0.0
			return
		p.away += dt
		if p.away > BACK_AFTER and not seen(p.thing.global_position) and not seen(p.home.origin): _put(p)
	elif p.above:
		p.away += dt
		if p.away > NEW_AFTER and not seen(p.home.origin): _make(p)


static func seen(at: Vector3) -> bool:
	if World.cat and World.cat.global_position.distance_to(at) < NEAR: return true
	return World.cam != null and World.cam.is_position_in_frustum(at) and World.cam.global_position.distance_to(at) < SEEN


## Shards that lie at the foot of the cliffs are swept away, a few at a time, when nobody looks.
func _sweep() -> void:
	var few := 25
	for s: Node in get_tree().get_nodes_in_group(&"shard"):
		var at := (s as Node3D).global_position
		if at.x < 38.0 or absf(at.z) > 12.0 or not s is RigidBody3D or not (s as RigidBody3D).sleeping and not (s as RigidBody3D).freeze or seen(at): continue
		s.queue_free()
		few -= 1
		if few == 0: return
