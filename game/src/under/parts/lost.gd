extends Node3D
## What fell off a table grows in the room of books. Five older losses can travel the other way.
## count() -> [things Robin has found, 5]. Things brought up but not offered wait by the rug after a reload.
const ORDER := 88
const Relics := preload("res://src/under/lost/relics.gd")
const Home := preload("res://src/under/lost/home.gd")
const Heap := preload("res://src/under/lost/heap.gd")
const Giant := preload("res://src/under/giant.gd")

var heap := Heap.new()
var relics := {}          # id -> ordinary prop, wherever it is
var displays: Home
var _under: Node3D
var _places := {}
var _light := {}
var _contact := {}
var _time := 0.0


func _data() -> Dictionary: return _under.call(&"kept", &"lost")


func count() -> Array:
	var have := 0
	for id: String in Relics.IDS:
		if _data().get(id) == "found": have += 1
	return [have, Relics.IDS.size()]


func at_home(under: Node3D) -> void:
	_under = under
	add_child(heap)
	under.connect(&"restored", _restore)
	Bus.prop_fell.connect(_fell)
	Bus.prop_broke.connect(_broke)
	var mouth := World.cat.get_node_or_null(^"Mouth") as CatMouth
	if mouth: mouth.dropped.connect(_offered)
	HumanMind.add_scene(&"under_found", _scene)
	_restore()


func _restore() -> void:
	heap.reset()
	if displays:
		displays.settle()
		displays.queue_free()
	for p: Prop in relics.values():
		if not is_instance_valid(p): continue
		if World.cat.holding == p: World.cat.holding = null
		Props.all.erase(p)
		Props.leave_room(p)
		p.queue_free()
	relics.clear()
	displays = Home.new()
	displays.name = "Found"
	if World.house: World.house.add_child(displays)
	else: _under.add_child(displays)
	var d := _data()
	for id: String in Relics.IDS:
		if d.get(id) == "found": displays.remember(id)
		elif d.get(id) == "home":
			var n := Relics.IDS.find(id)
			relics[id] = Relics.make(id, Kit.put(-2.35, LivingRug.TOP + 0.004, 0.7 + n * 0.20, 90), false)
	if count()[0] == Relics.IDS.size(): displays.cushion()


func _exit_tree() -> void:
	if World.scenes.get(&"under_found") == _scene: World.scenes.erase(&"under_found")
	if is_instance_valid(displays) and not displays.is_queued_for_deletion(): displays.queue_free()


func _fell(p: Node, _speed: float, by_cat: bool) -> void:
	if by_cat and p is Prop: _record(p, false)


func _broke(p: Node, _at: Vector3, by_cat: bool) -> void:
	if by_cat and p is Prop: _record(p, true)


func _record(p: Prop, broken: bool) -> void:
	if _under.inside or p.has_meta(&"lost") or not Props.INSIDE.has_point(p.global_position): return
	heap.note(_data(), p, broken)


func build(under: Node3D) -> void:
	await heap.build(under, _data())
	await Giant.prepare(under, &"coin", 10.0)
	await Giant.prepare(under, &"book", 3.6, Relics.BOOK)
	_places = Relics.places(under)
	for id: String in Relics.IDS:
		_light[id] = Relics.glint(self)
		if id in ["key", "ring"]: _contact[id] = Relics.contact(self, id)
		var opts := Relics.options(id)
		PropLooks.of(Relics.KINDS[Relics.IDS.find(id)], opts)
		await under.call(&"breath")


func wake() -> void:
	displays.settle()
	heap.wake(_data())
	for id: String in Relics.IDS:
		if _data().get(id) in ["home", "found"]: continue
		var p: Prop = relics.get(id)
		if not is_instance_valid(p):
			p = Relics.make(id, _places[id], true)
			relics[id] = p
		elif not p.carried:
			p.global_transform = _places[id]
			p.linear_velocity = Vector3.ZERO
			p.angular_velocity = Vector3.ZERO
			p.sleeping = true
			p.reset_physics_interpolation()
			p.start_again()
	_time = 0.0


func sleep() -> void:
	# The slide out can be interrupted after the crossing, before Under emits left.
	var p := World.cat.holding as Prop if is_instance_valid(World.cat.holding) else null
	if p and p.has_meta(&"lost"):
		var id: String = p.get_meta(&"lost")
		if relics.get(id) == p: _data()[id] = "home"
	heap.sleep()
	for m: MeshInstance3D in _light.values(): m.visible = false
	for d: Decal in _contact.values(): d.visible = false


func _physics_process(dt: float) -> void:
	if _under.is_travelling or World.state != &"playing": return
	heap.tick(dt)
	_time += dt
	var sense := Input.is_action_pressed(&"sense")
	for id: String in _light:
		var m: MeshInstance3D = _light[id]
		var p: Prop = relics.get(id)
		var d: Decal = _contact.get(id)
		if d:
			d.visible = is_instance_valid(p) and not p.carried and p.global_basis.y.y > 0.94 and _under.is_in(p.global_position)
			if d.visible:
				d.global_transform = p.global_transform.translated(Vector3.DOWN * 0.004)
		m.visible = sense and is_instance_valid(p) and not p.carried and _under.is_in(p.global_position)
		if m.visible:
			m.global_position = p.center() + Vector3.UP * 0.055
			m.scale = Vector3.ONE * (0.7 + 0.32 * sin(_time * 7.2))


func _offered(p: Prop, where: Vector3) -> void:
	if _under.inside or not p.has_meta(&"lost") or not Props.INSIDE.has_point(where): return
	var id: String = p.get_meta(&"lost")
	if _data().get(id) == "found" or relics.get(id) != p: return
	_data()[id] = "home"
	var close := World.human != null and World.human.global_position.distance_to(where) < 1.3
	var rug := World.ray(where + Vector3.UP * 0.03, where + Vector3.DOWN * 0.55, World.SOLID)
	if not close and (rug.is_empty() or World.surface(rug.collider) != &"carpet"): return
	if not p.claim(&"found"): return
	_data()[id] = "found"
	relics.erase(id)
	displays.offer(id, p, where)
	Bus.trick.emit(&"under_found", "There it is", 60, where)
	if count()[0] == Relics.IDS.size():
		displays.cushion()
		Bus.trick.emit(&"under_all_home", "All of it", 100, where)


func _scene(s: MindScene) -> void:
	await displays.scene(s)
