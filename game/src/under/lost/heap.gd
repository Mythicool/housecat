extends Node3D
## A life leaves its own hill. The five latest arrivals have real weight on their first visit.
## After that the room of books holds them as scenery. The oldest layers sink into its floor.
const Giant := preload("res://src/under/giant.gd")
const Work := preload("res://src/under/shell_work.gd")
const PAD := Vector3(30.50, 0.94, 5.85)
const MAX_PENDING := 24
const MAX_HEAP := 40
const MAX_FALL := 5
const HIGH := 21.8

var falling: Prop
var drops := 0
var _after := 0.0
var _wind := false
var _shadow: Decal
var _last := {}
var _more: Array = []
var _landed: Array[Prop] = []
var _pile: Node3D
var _fragments: Node3D
var _lost: Array = []
var _stack := 0
var _levels := PackedFloat32Array()
var _change := true


## A single impact can emit both signals. Upgrading the same entry also keeps bounces from filling the heap.
func note(d: Dictionary, p: Prop, broken: bool) -> void:
	var pending: Array = d.get_or_add("pending", [])
	var key := p.get_instance_id()
	if _last.has(key) and pending.has(_last[key]):
		if broken: _last[key].broken = true
		return
	var colour: Color = p.options.get("color", Color("e4dbcc"))
	var item := {"kind": String(p.kind), "title": p.title, "color": colour.to_html(), "broken": broken}
	for attr: String in ["text", "edition", "motif", "picture", "side", "show_six", "upright"]:
		if p.options.has(attr) and typeof(p.options[attr]) in [TYPE_STRING, TYPE_INT, TYPE_BOOL]: item[attr] = p.options[attr]
	var size: Variant = p.options.get("size")
	if size is Vector3: item.size = [size.x, size.y, size.z]
	elif size is float or size is int: item.size = size
	_last[key] = item
	pending.append(item)
	if pending.size() > MAX_PENDING:
		var oldest: Dictionary = pending.pop_front()
		for old: int in _last:
			if is_same(oldest, _last[old]):
				_last.erase(old)
				break


static func _options(item: Dictionary) -> Dictionary:
	var o := {"title": item.title, "color": Color.from_string(item.color, Color.WHITE)}
	for attr: String in ["text", "edition", "motif", "picture", "side", "show_six", "upright", "size"]:
		if item.has(attr): o[attr] = item[attr]
	if o.get("size") is Array: o.size = Vector3(o.size[0], o.size[1], o.size[2])
	if o.has("motif"): o.motif = int(o.motif)
	return o


## A tall vase can still pass through the knothole. Broad things like a box shrink to fit it first.
static func _times(item: Dictionary, o: Dictionary) -> float:
	var size := PropLooks.of(StringName(item.kind), o).box.size
	return minf(10.0, 1.96 / maxf(size.x, maxf(size.y, size.z)))


func build(under: Node3D, d: Dictionary) -> void:
	name = "LostHeap"
	_pile = Node3D.new()
	_fragments = Node3D.new()
	add_child(_pile)
	add_child(_fragments)
	under.connect(&"storm", _storm)
	var fabric := Giant.old("velvet", Color("375e5e"), 2.0)
	var trim := Giant.old("cotton", Color("ca9249"), 1.5)
	var wood := Giant.old("walnut", Color("aa794c"), 2.2)
	var dark := Mats.plain(Color("120c09"))
	await under.call(&"breath")
	Work.show(self, "TheCatch", await Work.mesh(under, func(k: Kit) -> void:
		k.pillow(Vector3(2.76, 0.51, 2.45), PAD - Vector3.UP * 0.245, fabric, 0.032, 0.0, 1.0, trim)
		k.frame = Kit.put(PAD.x, 23.92, PAD.z)
		k.cylinder(1.30, 0.032, Kit.HERE, dark, 0.0)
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
	# Work already known when the game starts can be prepared a little at a time.
	var pending: Array = d.get("pending", [])
	for item: Dictionary in pending.slice(-MAX_FALL):
		var o := _options(item)
		await Giant.prepare(under, StringName(item.kind), _times(item, o), o)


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
	if _change or not pending.is_empty():
		for c in _pile.get_children(): c.queue_free()
		_lost = pile.slice(0, pile.size() - _more.size())
		_stack = 0
		_levels.resize(16)
		_levels.fill(0.50)
		_change = false
	pending.clear()
	_last.clear()
	drops = 0
	_after = 1.0


func sleep() -> void:
	for p: Prop in _landed: if is_instance_valid(p): _remove(p)
	_landed.clear()
	for c in _fragments.get_children(): c.queue_free()
	falling = null
	_shadow.visible = false
	_change = _change or not _more.is_empty() or drops > 0
	_more.clear()
	_wind = false


func _remove(p: Prop) -> void:
	Props.all.erase(p)
	Props.leave_room(p)
	p.queue_free()


## One body per tick. The spiral-looking order is a permutation of the sixteen slots.
func _stack_one() -> void:
	var n := _stack
	var item: Dictionary = _lost[n]
	_stack += 1
	var slot := (n * 7 + 5) % 16
	var at := Vector3(34.50 + slot % 4, _levels[slot], -1.50 + floorf(slot / 4.0))
	var o := _options(item)
	var kind := StringName(item.kind)
	var look := PropLooks.of(kind, o)
	var buried := _lost.size() - n > 16
	var scale_by := minf(10.0, 0.93 / look.box.get_longest_axis_size())
	var size := look.box.size * scale_by
	if buried: at.y -= size.y * 0.46
	_levels[slot] = at.y + size.y
	if item.broken:
		_levels[slot] = at.y + 0.18
		at.y = maxf(0.5, at.y)
		_shards(_pile, at, o.color, 0.45, buried)
		return
	var t := Transform3D(Basis(Vector3.UP, 0.28 * sin(n * 7.5)), at)
	t = t.translated_local(Vector3(0, 0.0, 0) - look.box.position * scale_by - Vector3(size.x, 0, size.z) * 0.5)
	var m := Work.show(_pile, "Lost", look.mesh)
	m.transform = t.scaled_local(look.fit * scale_by)
	m.visibility_range_end = 13.0
	if not buried:
		var body := Giant.block(_pile, size.max(Vector3.ONE * 0.018), t * Transform3D(Basis.IDENTITY, look.box.get_center() * scale_by), StringName(PropKinds.of(kind)[1]), true)
		body.set_meta(&"dust", 0.55)


## Big folded sections of the rim, with their pale fracture edges. The same pieces are footholds.
func _shards(root: Node3D, at: Vector3, tint: Color, radius: float, buried := false) -> void:
	var glaze := Mats.of("glazed_ceramic", tint)
	var raw := Mats.of("plaster")
	for i in 3:
		var angle := TAU * i / 3.0
		var width := radius * (0.87 + i * 0.09)
		var k := Kit.new()
		var outline := [[-0.50, -0.29], [0.06, -0.4], [0.49, -0.20], [0.33, 0.15], [0.13, 0.37], [-0.04, 0.18], [-0.13, 0.28]]
		k.extrude(outline, 0.093, Kit.HERE, raw, 0.003)
		k.extrude(outline, 0.009, Kit.put(0, 0, 0.048), glaze, 0.002)
		var b := Basis(Vector3.UP, angle) * Basis(Vector3.RIGHT, -PI * 0.5 + (i - 1) * 0.28)
		var t := Transform3D(b, at + Vector3(sin(angle) * 0.51, 0.16, cos(angle) * 0.51) * width)
		var m := k.build(root, "Rim", t.scaled_local(Vector3.ONE * width))
		m.visibility_range_end = 13.0
		if not buried:
			Giant.block(root, Vector3(0.74, 0.47, 0.10) * width, t, &"ceramic", true)


func _drop(item: Dictionary) -> void:
	var o := _options(item)
	var where := Kit.put(PAD.x + sin(drops * 2.8) * 0.36, HIGH, PAD.z, 24.0 + drops * 81.0)
	var p := Giant.loose(self, StringName(item.kind), _times(item, o), where, o) as Prop
	Props.leave_room(p)
	p.visible = true
	p.set_meta(&"lost_broken", item.broken)
	p.sleeping = false
	p.angular_velocity = Vector3(0.04, 0.22, 0.04)
	p.add_collision_exception_with(World.cat)
	p.linear_velocity = Vector3.DOWN * 0.4
	p.start_again()
	_landed.append(p)
	falling = p
	drops += 1
	_after = 5.0


func _land(p: Prop) -> void:
	var cat := World.cat as Cat
	var diff := p.center() - cat.global_position
	if Vector2(diff.x, diff.z).length() < maxf(0.26, p.look.box.get_longest_axis_size() * 0.4) and absf(diff.y) < 1.45:
		cat.flop()
		if cat.camera: cat.camera.kick(0.22)
		Bus.trick.emit(&"under_flat", "Flat", 20, cat.global_position)
	p.remove_collision_exception_with(cat)
	_shadow.visible = false
	falling = null
	_after = 0.92
	if p.get_meta(&"lost_broken"):
		_shards(_fragments, Vector3(p.global_position.x, PAD.y, p.global_position.z), p.options.color, 0.77)
		Sfx.play(&"break_ceramic", p.global_position)
		_landed.erase(p)
		_remove(p)


func tick(dt: float) -> void:
	if _stack < _lost.size(): _stack_one()
	if _wind: return
	_after -= dt
	if not is_instance_valid(falling):
		_shadow.visible = false
		if _after < 0.0 and not _more.is_empty(): _drop(_more.pop_front())
		return
	var height := falling.global_position.y - PAD.y
	var width := lerpf(2.7, 0.3, clampf(height / (HIGH - PAD.y), 0.0, 1.0))
	_shadow.size = Vector3(width, 0.45, width)
	_shadow.visible = true
	if height < 0.16 or _after < 0.0 or falling.sleeping: _land(falling)
