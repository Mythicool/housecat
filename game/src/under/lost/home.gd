extends Node3D
## Everything returned stays in its own spot, even when Robin tidies up or a new day starts.

const Relics := preload("res://src/under/lost/relics.gd")
const Living := preload("res://src/house/rooms/living.gd")
const Lines := {
	"sock": "I've been wearing two LEFT socks.",
	"puzzle": "The SKY. You found the last bit of sky!",
	"key": "The SPARE. We changed the lock.",
	"ring": "It still FITS.",
	"letter": "I know that WRITING.",
}
const BED := Vector3(-2.03, LivingRug.TOP, 1.77)

var gifts := {}
var bed: Uses.Nest
var _waiting := {}       # An offered prop is no longer loose. It stays in view until Robin notices.


func remember(id: String) -> void:
	if gifts.has(id): return
	var node := Node3D.new()
	node.name = id.capitalize()
	add_child(node)
	gifts[id] = node
	var k := Kit.new()
	match id:
		"sock":
			node.transform = Kit.put(-6.49, 0.581, 0.78)
			var sock := PropLooks.of(&"sock", Relics.options(id))
			for side: float in [-1, 1]:
				var m := MeshInstance3D.new()
				m.mesh = sock.mesh
				m.transform = Kit.put(0, 0, side * 0.065, 90 + side * 4)
				m.visibility_range_end = 12.0
				node.add_child(m)
			return
		"key":
			# The third of the four numbered brass hooks in the entrance hall.
			node.transform = Kit.put(2.325, 0, 3.72, -90) * Kit.put(0.04, 1.390, 0.044, 0, 90)
			Relics.spare(k)
		"ring":
			node.transform = Living.place(&"side") * Kit.put(-0.11, LivingTables.SIDE_H - 0.003, -0.1)
			k.lathe([[0, 0.0], [0.024, 0.0], [0.046, 0.011], [0.045, 0.014], [0.024, 0.003], [0, 0.003]], Kit.HERE, Mats.of("glazed_ceramic", Relics.BLUE), 0.001, 32)
			k.frame = Kit.put(0.004, 0.003, 0.001, 24)
			Relics.ring(k)
		"puzzle":
			# Between the stack of books and the candle, clear of the large salad bowl on the right.
			node.transform = Living.place(&"coffee") * Kit.put(-0.232, LivingTables.COFFEE.y + 0.0004, -0.205, -1).scaled_local(Vector3.ONE * 0.70)
			_puzzle(k)
		"letter":
			node.transform = Kit.put(4.62, OfficeParts.TOP + 0.0045, -4.32, -6)
			_letter(k)
	k.build(node, "Found").visibility_range_end = 12.0


func _puzzle(k: Kit) -> void:
	var colours := [Relics.BLUE, Color("7eafba"), Color("f4d69e"), Color("ce9b66")]
	var bits := []
	for c: Color in colours:
		var part := Kit.new()
		Relics.piece(part, c)
		bits.append(part.mesh())
	for j in 4:
		for i in 6:
			k.add(bits[j], Kit.put((i - 2.5) * 0.04, 0, (j - 1.5) * 0.04))
	k.cylinder(0.024, 0.0004, Vector3(-0.053, 0.00415, -0.035), Mats.of("paper", Color("f4c36c")))
	# A small house with a brick red roof on the shore.
	k.extrude([[-0.039, 0], [0.0, 0.035], [0.039, 0]], 0.00035, Kit.put(0.041, 0.0042, 0.016, 0, -90), Mats.of("paper", Relics.BRICK), 0.0)
	k.box(Vector3(0.058, 0.0004, 0.04), Vector3(0.041, 0.0042, 0.036), Mats.of("paper", Color("fff2d2")), 0.0)
	k.box(Vector3(0.014, 0.0004, 0.026), Vector3(0.041, 0.00445, 0.043), Mats.of("paper", Relics.BLUE), 0.0)


func _letter(k: Kit) -> void:
	var paper := Mats.of("paper", Color("f7e6c7"))
	var ink := Mats.plain(Color("353155"))
	k.box(Vector3(0.155, 0.001, 0.225), Vector3(0, 0.0005, 0), paper, 0.00025)
	for z: float in [-0.038, 0.038]:
		k.rod(Vector3(-0.076, 0.001, z), Vector3(0.076, 0.001, z), 0.00049, paper)
	for i in 14:
		if i in [1, 7, 12]: continue
		var z := -0.09 + i * 0.013
		var pts := []
		for j in (18 if i in [0, 13] else 54 - i % 9):
			pts.append(Vector3(-0.058 + j * 0.002, 0.0011, z + 0.0015 * sin(j * 2.7 + i) + 0.001 * cos(j * 5.0)))
		k.tube(pts, 0.00035, Kit.HERE, ink, false, 0, 4)


func cushion() -> void:
	if bed: return
	var k := Kit.new()
	k.pillow(Vector3(0.54, 0.107, 0.40), Vector3(0, 0.044, 0), Mats.of("velvet", Relics.BLUE), 0.005, 0.012, 1.0, Mats.of("cotton", Color("eed9ad")))
	var at := Transform3D(Basis(Vector3.UP, -0.16), BED)
	k.build(self, "ForYou", at)
	var body := Kit.solid(self, Vector3(0.47, 0.089, 0.339), at * Kit.put(0, 0.0445, 0), &"fabric")
	body.set_meta(&"warm", true)
	bed = Uses.Nest.new()
	bed.prompt = "Curl up"
	bed.rank = 2.0
	bed.spot = at * Kit.put(0, 0.089, 0, 35)
	bed.put_on(self, bed.spot.origin, 0.21)


func offer(id: String, p: Prop, where: Vector3) -> void:
	remember(id)
	_waiting[id] = p
	p.claim(&"found")
	p.freeze = true
	p.collision_layer = 0
	p.collision_mask = 0
	var hit := World.ray(where + Vector3.UP * 0.04, where + Vector3.DOWN, World.SOLID)
	if not hit.is_empty(): p.global_transform = Transform3D(Basis.IDENTITY, hit.position)
	p.reset_physics_interpolation()
	gifts[id].visible = false
	var robin := World.human as Human
	if robin == null or robin.mind == null:
		place(id)
		return
	# An ordinary gift reaction is also queued on this tick. Let the remembered object win.
	robin.mind.want(&"under_found", HumanMind.STARE, {"id": id, "at": p.global_position}, 18.0)
	# If a more urgent scene interrupts Robin the delivery must still be kept.
	get_tree().create_timer(25.0, false).timeout.connect(place.bind(id))


func place(id: String) -> void:
	if not _waiting.has(id): return
	var p: Prop = _waiting[id]
	if is_instance_valid(p):
		Props.all.erase(p)
		Props.leave_room(p)
		p.queue_free()
	_waiting.erase(id)
	gifts[id].visible = true


func settle() -> void:
	for id: String in _waiting.keys(): place(id)


func scene(s: MindScene) -> void:
	var id: String = s.about.id
	var at: Vector3 = s.about.at
	if not _waiting.has(id): return
	s.look(at)
	s.mood(&"oh")
	await s.near(at, 0.58)
	if s.over or not _waiting.has(id): return
	if id in ["sock", "key", "puzzle"]: await s.play(&"point", 0.7, at)
	if not await s.wait(1.95 if id == "ring" else 0.58): return
	place(id)
	s.mind.gain(0.04)
	s.mood(&"rest" if id in ["ring", "letter"] else &"happy")
	s.look(Vector3(-1.20, 0.1, 2.50) if id in ["ring", "letter"] else World.cat)
	if not await s.wait(1.75 if id == "ring" else 0.32): return
	await s.wait(s.human.say(Lines[id], &"calm" if id in ["ring", "letter"] else &"happy"))
	s.look(World.cat)
	if id == "ring" and await s.wait(1.25): await s.wait(s.human.say("THANK YOU.", &"calm"))
