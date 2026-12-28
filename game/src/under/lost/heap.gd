extends Node3D
## What the cat has pushed off a table in the house falls through a knothole in the sky, ten times as big, and stays. A life leaves its own hill.
## At most five fall in one visit: the first one at once, the others wait until the cat is near enough to stand below them. At the next visit they lie in the round room of the spire.
## Every new shape is worked out beside the game before it is needed (breath and aside, the same names as in under.gd, so Giant.prepare works with this node).
const Giant := preload("res://src/under/giant.gd")
const Work := preload("res://src/under/shell_work.gd")
const Pieces := preload("res://src/under/lost/pieces.gd")
const Letters := preload("res://src/under/spire/letters.gd")
const PAD := Vector3(30.50, 0.94, 5.85)
const DOOR := Vector3(32.6, 0.5, 3.4)          ## of the round room
const INWARD := Vector3(0.70710678, 0, -0.70710678)
const MAX_PENDING := 24
const MAX_HEAP := 40
const MAX_FALL := 5
const HIGH := 21.8
const NEAR := 8.5                              ## metres from the cushion: whoever is here has come for it
const PATIENCE := 40.0                         ## seconds. After that the next one falls for nobody
const SEEN := 16                               ## so many lie on top, older ones have sunk in
const DARK := 300                              ## milliseconds. So much longer the eyes may stay shut for new forms
const WORDS := ["WORLDS", "OKAYEST", "HUMAN"]
const NOT_KEPT: Array[String] = ["hanging", "hook", "inner_floor", "stands"]          ## how it was fixed in the house

var falling: Prop
var drops := 0
var stacked := 0                               ## of the things of earlier visits lie there now
var _after := 0.0
var _waits := 0.0
var _wind := false
var _shadow: Decal
var _last := {}
var _more: Array = []
var _next: Variant = null                      ## this one is ready to fall
var _landed: Array[Prop] = []
var _flying: Array[RigidBody3D] = []           ## pieces that are not at rest yet
var _pile: Node3D
var _fragments: Node3D
var _lost: Array = []
var _tops: Array[Vector2] = []                 ## each of the sixteen places: how high it is, and how wide its top
var _change := true
var _round := 0                                ## work that began in an earlier visit stops when it sees another number
var _under: Node3D
var _picture := 0                              ## in which this work goes on, and since when
var _since := 0
var _label: ArrayMesh


## A single impact can emit both signals. Upgrading the same entry also keeps bounces from filling the heap.
func note(d: Dictionary, p: Prop, broken: bool) -> void:
	var pending: Array = d.get_or_add("pending", [])
	var key := p.get_instance_id()
	if _last.has(key) and pending.has(_last[key]):
		if broken: _last[key].broken = true
		return
	var keep := {}
	for n: Variant in p.options:
		if not String(n) in NOT_KEPT and typeof(p.options[n]) in [TYPE_BOOL, TYPE_INT, TYPE_FLOAT, TYPE_STRING, TYPE_COLOR, TYPE_VECTOR3]: keep[String(n)] = p.options[n]
	# as text: JSON would make other numbers of them, and the same thing would be drawn a second time
	var item := {"kind": String(p.kind), "title": p.title, "broken": broken, "o": var_to_str(keep)}
	_last[key] = item
	pending.append(item)
	if pending.size() > MAX_PENDING:
		var oldest: Dictionary = pending.pop_front()
		for old: int in _last:
			if is_same(oldest, _last[old]):
				_last.erase(old)
				break


## The same options as in the house, so its looks are there already.
static func _options(item: Dictionary) -> Dictionary:
	if item.has("o"):
		var kept: Variant = str_to_var(String(item.o))
		return kept if kept is Dictionary else {}
	# a life of the first Windows build
	var o := {"title": item.get("title", ""), "color": Color.from_string(item.get("color", ""), Color.WHITE)}
	for attr: String in ["text", "edition", "motif", "picture", "side", "show_six", "upright", "size"]:
		if item.has(attr): o[attr] = item[attr]
	if o.get("size") is Array: o.size = Vector3(o.size[0], o.size[1], o.size[2])
	if o.has("motif"): o.motif = int(o.motif)
	return o


## Nothing is in it any more.
static func _empty(item: Dictionary) -> Dictionary:
	var o := _options(item)
	o.erase("holds")
	return o


## A tall vase can still pass through the knothole. Broad things like a box shrink to fit it first.
static func _times(item: Dictionary, o: Dictionary) -> float:
	return minf(10.0, 1.96 / PropLooks.of(StringName(item.kind), o).box.get_longest_axis_size())


# --- work beside the game ---

## Waits for the next picture when two milliseconds of this one are used.
func breath() -> void:
	if Engine.get_process_frames() == _picture and Time.get_ticks_usec() - _since < 2000: return
	await get_tree().process_frame
	_picture = Engine.get_process_frames()
	_since = Time.get_ticks_usec()


## The place collects it also when the game ends meanwhile. Only waiting here would never end when the work asks the card for the points of a piece.
func aside(work: Callable) -> void: await _under.call(&"aside", work)


func _exit_tree() -> void: _round += 1


func build(under: Node3D, d: Dictionary) -> void:
	name = "LostHeap"
	_under = under
	_pile = Node3D.new()
	_fragments = Node3D.new()
	add_child(_pile)
	add_child(_fragments)
	under.connect(&"storm", _storm)
	var fabric := Giant.old("velvet", Color("375e5e"), 2.0)
	var trim := Giant.old("cotton", Color("ca9249"), 1.5)
	var wood := Giant.old("walnut", Color("aa794c"), 2.2)
	var day := StandardMaterial3D.new()          # the bright room above, as in the cracks, only smaller
	day.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	day.albedo_color = Color(7.0, 5.4, 3.4)
	await under.call(&"breath")
	Work.show(self, "TheCatch", await Work.mesh(under, func(k: Kit) -> void:
		k.pillow(Vector3(2.76, 0.51, 2.45), PAD - Vector3.UP * 0.245, fabric, 0.032, 0.0, 1.0, trim)
		k.frame = Kit.put(PAD.x, 23.92, PAD.z)
		k.cylinder(1.30, 0.032, Kit.HERE, day, 0.0)
		k.lathe([[1.30, 0.02], [1.30, -0.05], [1.39, -0.02], [1.48, 0.09]], Kit.HERE, wood, 0.02, 64)
		for i in 3:
			var ring := []
			for j in 49:
				var a := TAU * j / 48.0
				ring.append(Vector3(cos(a), 0, sin(a)) * (1.52 + 0.092 * i + sin(5 * a + i) * 0.028))
			k.tube(ring, 0.011, Kit.put(0, 0.062, 0), wood, false, 0, 6)))
	Giant.block(self, Vector3(2.36, 0.44, 2.04), PAD - Vector3.UP * 0.22, &"fabric").set_meta(&"bounce", 0.56)
	_shadow = Decal.new()
	var g := GradientTexture2D.new()
	g.fill = GradientTexture2D.FILL_RADIAL
	g.fill_from = Vector2(0.5, 0.5)
	g.fill_to = Vector2(0.5, 0.0)
	g.gradient = Gradient.new()
	g.gradient.colors = PackedColorArray([Color(0.05, 0.03, 0.02, 0.68), Color(0.05, 0.03, 0.02, 0)])
	_shadow.texture_albedo = g
	_shadow.position = PAD
	_shadow.visible = false
	add_child(_shadow)
	var ink := Giant.old("gloss", Color("2b2f3a"), 1.0, {"dust": 0.1})
	_label = await Work.mesh(under, func(k: Kit) -> void:
		for i in WORDS.size():
			for side: float in [0.0, PI]:
				Letters.write(k, WORDS[i], 0.115, ink, func(q: Vector2) -> Vector3:
					var a := side + q.x / 0.41
					return Vector3(sin(a), 0.0, cos(a)) * 0.408 + Vector3.UP * (0.60 - i * 0.155 + q.y)))


func _storm(on: bool, _nozzle: Node3D) -> void: _wind = on


func reset() -> void:
	_last.clear()
	_change = true


func wake(d: Dictionary) -> void:
	var pending: Array = d.get_or_add("pending", [])
	var pile: Array = d.get_or_add("heap", [])
	_more = pending.slice(-MAX_FALL)
	pile.append_array(pending)
	if pile.size() > MAX_HEAP:
		pile = pile.slice(-MAX_HEAP)
		d.heap = pile
	_round += 1
	if _change or not pending.is_empty():
		for c in _pile.get_children(): c.queue_free()
		_lost = pile.slice(0, pile.size() - _more.size())
		_change = false
		_stack()
	pending.clear()
	_last.clear()
	drops = 0
	_next = null
	_after = 1.0
	_waits = 0.0
	_draw_in_the_dark()
	_get_ready()


## The eyes are shut now, and nobody sees the picture stand still. Later each new form would stop it for 10 to 50 ms, right when the thing falls.
func _draw_in_the_dark() -> void:
	var from := Time.get_ticks_msec()
	for item: Dictionary in _more:
		if Time.get_ticks_msec() - from > DARK: return
		var o := _empty(item)
		Giant.begin(StringName(item.kind), _times(item, o), o)
	if stacked == _lost.size(): return
	for item: Dictionary in _lost:
		if Time.get_ticks_msec() - from > DARK: return
		PropLooks.of(StringName(item.kind), _options(item))


func sleep() -> void:
	for p: Prop in _landed: if is_instance_valid(p): _remove(p)
	_landed.clear()
	for c in _fragments.get_children(): c.queue_free()
	_flying.clear()
	falling = null
	_shadow.visible = false
	_change = _change or not _more.is_empty() or drops > 0 or stacked < _lost.size()
	_more.clear()
	_round += 1
	_wind = false


func _remove(p: Prop) -> void:
	Props.all.erase(p)
	Props.leave_room(p)
	p.queue_free()


# --- the hill in the round room ---

func _stack() -> void:
	var mine := _round
	stacked = 0
	_tops.clear()
	for i in 16: _tops.append(Vector2(0.5, 9.0))
	for n in _lost.size():
		await breath()
		if mine != _round: return
		await _lay(_lost[n], n, _lost.size() - n > SEEN, mine)
		if mine != _round: return
		stacked += 1


## The lowest place that carries it. Nothing broad stands on a candle.
func _slot(n: int, wide: float) -> int:
	var best := 0
	var least := INF
	for i in 16:
		var s := (n * 7 + 5 + i * 3) % 16
		var cost := _tops[s].x + (0.0 if _tops[s].y > wide * 0.7 else 0.8)
		if cost < least - 0.02:
			least = cost
			best = s
	return best


func _lay(item: Dictionary, n: int, sunk: bool, mine: int) -> void:
	var kind := StringName(item.kind)
	var o := _options(item)
	var look := PropLooks.of(kind, o)
	var times := minf(10.0, 0.93 / look.box.get_longest_axis_size())
	var size := look.box.size * times
	if item.broken:
		await Pieces.prepare(self, kind, o)
		if mine != _round: return
		if not Pieces.of(kind, o).is_empty():
			await _lay_pieces(item, o, times, n, sunk, mine)
			return
	var slot := _slot(n, minf(size.x, size.z))
	var at := Vector3(34.50 + slot % 4, _tops[slot].x, -1.50 + floorf(slot / 4.0))
	if sunk:
		at = Vector3(at.x + sin(n * 5.1) * 0.35, 0.5 - size.y * 0.46, at.z + cos(n * 3.7) * 0.35)
		_tops[slot] = Vector2(maxf(_tops[slot].x, at.y + size.y), minf(_tops[slot].y, minf(size.x, size.z)))
	else: _tops[slot] = Vector2(at.y + size.y, minf(size.x, size.z))
	var x := Transform3D(Basis(Vector3.UP, 0.5 * sin(n * 7.5) + floorf(sin(n * 2.3) * 2.0) * PI * 0.5), at)
	var b := look.box
	x = x.translated_local(-Vector3(b.get_center().x, b.position.y, b.get_center().z) * times)
	var skin := {"dust": 0.75 if sunk else 0.45}
	await Giant.age(self, range(look.mesh.get_surface_count()).map(look.mesh.surface_get_material), skin)
	if mine != _round: return
	var m := Work.show(_pile, "Lost", look.mesh, false)          # no lamp with a shadow shines in here
	m.transform = x.scaled_local(look.fit * times)
	m.visibility_range_end = 13.0
	for i in look.mesh.get_surface_count(): m.set_surface_override_material(i, Giant.old(look.mesh.surface_get_material(i), Color.WHITE, 1.0, skin))
	if kind == &"mug": _write_on(m, 0.1, o)
	if not sunk: Giant.block(_pile, size.max(Vector3.ONE * 0.018), x * Transform3D(Basis.IDENTITY, b.get_center() * times), StringName(PropKinds.of(kind)[1]), true).set_meta(&"dust", 0.55)


## Shards lie on the floor between the others, whatever stands there.
func _lay_pieces(item: Dictionary, o: Dictionary, times: float, n: int, sunk: bool, mine: int) -> void:
	var slot := (n * 7 + 5) % 16
	var at := Vector3(34.65 + (slot % 4) * 0.9, 0.5 - (0.07 if sunk else 0.0), -1.35 + floorf(slot / 4.0) * 0.9)
	var body: StaticBody3D = null
	if not sunk:
		body = StaticBody3D.new()
		body.name = "Shards"
		body.collision_layer = World.L_FURNITURE
		body.collision_mask = 0
		body.set_meta(&"dust", 0.55)
		body.add_to_group(&"climbable")
		Kit.mark(body, StringName(PropKinds.of(StringName(item.kind))[1]))
	var k := Kit.new()
	await Pieces.lay(self, k, body, StringName(item.kind), o, times, at, 0.52, n * 1.3)
	if mine != _round:
		if body: body.free()
		return
	if body: _pile.add_child(body)
	Work.show(_pile, "Broken", k.mesh(), false).visibility_range_end = 13.0


## Somebody gave it to Robin. times: of its parent, compared with the ten of the letters.
func _write_on(to: Node3D, times: float, o: Dictionary) -> void:
	if o.get("size") is Vector3: return
	var m := Work.show(to, "Words", _label, false)
	m.scale = Vector3.ONE * times
	m.visibility_range_end = 22.0


# --- out of the sky ---

## The next one is drawn while the last one still falls.
func _get_ready() -> void:
	if _more.is_empty(): return
	var mine := _round
	var item: Dictionary = _more[0]
	var kind := StringName(item.kind)
	var o := _empty(item)
	await breath()
	var times := _times(item, o)
	await Giant.prepare(self, kind, times, o)
	if item.broken: await Pieces.prepare(self, kind, o)
	if mine == _round: _next = item


func _drop(item: Dictionary) -> void:
	var o := _empty(item)
	var kind := StringName(item.kind)
	var times := _times(item, o)
	# Props.make would send a thing of this size to the saw of the house, and nothing down here breaks that way
	var never: Array[PropShards.Piece] = []
	PropShards._made.get_or_add("%s %s" % [kind, Giant.look(kind, times, o).box.size.snappedf(0.002)], never)
	var where := Kit.put(PAD.x + sin(drops * 2.8) * 0.36, HIGH, PAD.z, 24.0 + drops * 81.0)
	var p := Giant.loose(self, kind, times, where, o) as Prop
	Props.leave_room(p)
	p.visible = true
	p.set_meta(&"lost_item", item)
	p.sleeping = false
	p.angular_velocity = Vector3(0.04, 0.22, 0.04)
	p.add_collision_exception_with(World.cat)
	p.linear_velocity = Vector3.DOWN * 0.4
	p.start_again()
	if kind == &"mug": _write_on(p, times / 10.0, o)
	_landed.append(p)
	falling = p
	drops += 1
	_after = 5.0
	_waits = 0.0
	_next = null
	_get_ready()


func _land(p: Prop) -> void:
	var cat := World.cat as Cat
	var diff := p.center() - cat.global_position
	if Vector2(diff.x, diff.z).length() < maxf(0.26, p.look.box.get_longest_axis_size() * 0.4) and absf(diff.y) < 1.45:
		cat.flop()
		if cat.camera: cat.camera.kick(0.22)
		Bus.trick.emit(&"under_flat", "Flat", 20, cat.global_position)
	p.remove_collision_exception_with(cat)
	p.angular_damp = 2.6          # a cushion does not let go of what lies in it
	_shadow.visible = false
	falling = null
	_after = 1.4
	var item: Dictionary = p.get_meta(&"lost_item")
	if not item.broken: return
	var kind := StringName(item.kind)
	var o := _empty(item)
	if Pieces.of(kind, o).is_empty(): return
	_flying.append_array(Pieces.fling(_fragments, kind, o, _times(item, o), p.global_transform))
	Sfx.play(&"break_ceramic", p.global_position)
	World.noise(p.global_position, 0.6, &"break", p)
	_landed.erase(p)
	_remove(p)


## Is somebody there to see it?
func _is_wanted() -> bool:
	var d := World.cat.global_position - PAD
	return drops == 0 or _waits > PATIENCE or Vector2(d.x, d.z).length() < NEAR


func tick(dt: float) -> void:
	if _wind: return
	_after -= dt
	_waits += dt
	_keep_door_free()
	for b: RigidBody3D in _flying.duplicate():
		if is_instance_valid(b) and not b.sleeping and _after > -4.0:
			# Broken pieces have no collision layer until they become steps.
			# Slow the ones skating towards the entrance while they can roll.
			var d := (b.global_position - DOOR) * Vector3(1, 0, 1)
			if d.length_squared() < 4.0 and b.linear_velocity.dot(INWARD) > 0.0:
				b.apply_central_force(-INWARD * b.mass * (2.0 - d.length()) * 10.0)
			continue
		_flying.erase(b)
		if is_instance_valid(b):
			_clear_threshold(b)
			Pieces.settle(b)
	if not is_instance_valid(falling):
		_shadow.visible = false
		if _after < 0.0 and not _more.is_empty() and is_same(_next, _more[0]) and _is_wanted(): _drop(_more.pop_front())
		return
	var height := falling.global_position.y - PAD.y
	var width := lerpf(2.7, 0.3, clampf(height / (HIGH - PAD.y), 0.0, 1.0))
	_shadow.size = Vector3(width, 0.45, width)
	_shadow.visible = true
	if height < 0.16 or _after < 0.0 or falling.sleeping: _land(falling)


## The outermost edge of a tilted shard can still cross the threshold when
## its centre is clear. Slide it only as far as needed before it freezes.
func _clear_threshold(b: RigidBody3D) -> void:
	if ((b.global_position - DOOR) * Vector3(1, 0, 1)).length_squared() > 9.0: return
	var shape := b.get_child(0) as CollisionShape3D
	var across := Vector3(-INWARD.z, 0, INWARD.x)
	var front := -INF
	var back := INF
	var left := INF
	var right := -INF
	var frame := shape.global_transform
	for point: Vector3 in (shape.shape as ConvexPolygonShape3D).points:
		var d := frame * point - DOOR
		front = maxf(front, d.dot(INWARD))
		back = minf(back, d.dot(INWARD))
		left = minf(left, d.dot(across))
		right = maxf(right, d.dot(across))
	# One metre outside and 1.42 inside, plus the cat and the collision margin.
	# Take the shortest way out, including for a piece already past the sill.
	if front <= -1.24 or back >= 1.66 or left >= 0.30 or right <= -0.30: return
	var along := -(front + 1.24) if front + 1.24 < 1.66 - back else 1.66 - back
	var side := -(right + 0.30) if right + 0.30 < 0.30 - left else 0.30 - left
	b.global_position += INWARD * along if absf(along) < absf(side) else across * side


## A mug rolled in front of the only door to the hill once, and stuck there.
func _keep_door_free() -> void:
	for p in _landed:
		if not is_instance_valid(p) or p == falling or p.sleeping or p.carried: continue
		var away := (p.global_position - DOOR) * Vector3(1, 0, 1)
		if away.length() < 2.1: p.apply_central_force((away.normalized() + Vector3(-0.6, 0.0, 0.6)) * p.mass * 5.0 * (2.1 - away.length()))
