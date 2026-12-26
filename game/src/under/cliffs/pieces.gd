extends Node
## Everything on the cliffs that wants to be pushed: 28 pieces of porcelain, glass and heavy books. One stands at the end of each book above the pans, half a centimetre from its edge.
## They come back while nobody looks. What is broken and stood above a pan is replaced after half a minute, so the scale never runs out of weights. All others stand there again at the next visit.
## An orange ball of wool lies in the south pan for as long as nobody sleeps there (T7).

const Giant := preload("res://src/under/giant.gd")
const Case := preload("res://src/under/cliffs/case.gd")

const EDGE := 0.005
const BACK_AFTER := 14.0                       ## seconds that a thing lies somewhere else
const NEW_AFTER := 28.0                        ## seconds until there is a new one above the pans
const NEAR := 3.0                              ## the cat is so near: it would notice
const SEEN := 30.0
const COBALT := Color(0.10, 0.20, 0.50)
const CREAM := Color(0.93, 0.90, 0.82)

## kind, times, options. In the order of Case.BOARDS: what falls into the north pan, then into the south pan
const ABOVE: Array[Array] = [
	[&"mug", 2.2, {"color": Color(0.70, 0.22, 0.15)}], [&"vase", 1.9, {"color": CREAM, "motif": 1}], [&"vase", 2.3, {"color": COBALT}], [&"book", 2.2, {"title": "Encyclopaedia of Falling", "color": Color(0.33, 0.10, 0.09)}],
	[&"jar", 1.8, {"holds": "buttons"}], [&"figure", 2.4, {"title": "china hen"}], [&"vase", 2.2, {"color": Color(0.16, 0.36, 0.34), "motif": 2}], [&"jar", 2.4, {"holds": "honey"}], [&"snow_globe", 2.4, {}]]
## shelf, z along its front edge, kind, times, options. Never at the end where the stairs come up: shelves 0, 2, 4 south of 5.9, shelves 1, 3, 5 north of -5.9
const ALONG: Array[Array] = [
	[0, -7.6, &"plate", 1.8, {}], [0, -4.4, &"figure", 2.2, {"title": "china shepherd"}], [0, 0.4, &"bottle", 1.6, {"color": Color(0.20, 0.36, 0.22)}], [0, 4.0, &"mug", 2.0, {"color": Color(0.24, 0.36, 0.52)}],
	[1, 7.5, &"figure", 2.3, {"title": "china sheep"}], [1, -1.2, &"wine_glass", 1.7, {}], [1, 0.9, &"wine_glass", 1.7, {}], [1, 5.2, &"vase", 1.7, {"color": Color(0.58, 0.62, 0.66), "motif": 1}],
	[2, -7.2, &"jar", 2.0, {"holds": "shells"}], [2, 1.9, &"figure", 2.4, {"title": "china duck"}], [2, 4.7, &"bowl", 1.8, {"color": COBALT}],
	[3, 7.5, &"plant_pot", 1.7, {}], [3, -0.2, &"figure", 2.6, {"title": "the gray china cat"}], [3, 5.4, &"mug", 2.3, {"color": CREAM}],
	[4, -1.6, &"bottle", 1.8, {"color": Color(0.38, 0.22, 0.10)}], [4, -7.4, &"vase", 2.1, {"color": Color(0.62, 0.24, 0.17)}],
	[5, -5.2, &"figure", 2.5, {"title": "china house"}], [5, 0.2, &"snow_globe", 2.6, {}], [5, 6.8, &"plate", 2.2, {}]]


class Piece:
	var kind: StringName
	var o := {}
	var home := Transform3D.IDENTITY
	var thing: Prop
	var above := false                         ## it stands over a pan
	var away := 0.0                            ## seconds


var all: Array[Piece] = []
var wool: Piece
var _scale: Node3D
var _turn := 0
var _shards := 0.0


func build(under: Node3D, scale: Node3D) -> void:
	name = "Pieces"
	_scale = scale
	for i in ABOVE.size():
		var b: Array = Case.BOARDS[i]
		var p := _piece(ABOVE[i][0], ABOVE[i][1], ABOVE[i][2])
		p.above = true
		await _stand(p, Vector3(b[2], Case.TOPS[b[0]] + Case.BOARD.y, b[1]), under)
	for a in ALONG: await _stand(_piece(a[2], a[3], a[4]), Vector3(Case.FRONT - 0.05, Case.TOPS[a[0]], a[1]), under)


func _piece(kind: StringName, times: float, o: Dictionary) -> Piece:
	var p := Piece.new()
	p.kind = kind
	p.o = o.duplicate()
	p.o["times"] = times
	all.append(p)
	return p


## edge: the point of the edge in front of it. The thing looks to the hall.
func _stand(p: Piece, edge: Vector3, under: Node3D) -> void:
	p.home = Transform3D(Basis(Vector3.UP, PI * 0.5), edge)
	await _grow(p, under)
	_make(p)
	var box: AABB = Transform3D(p.home.basis, Vector3.ZERO) * p.thing.look.box
	p.home.origin.x = edge.x + EDGE - box.position.x
	_put(p)
	await under.call(&"breath")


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
	for c in p.thing.get_children(): if c is MeshInstance3D: (c as MeshInstance3D).visibility_range_end = 60.0          # one has to see the blue jar from the bridge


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
