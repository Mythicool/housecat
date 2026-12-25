class_name CopyScenes
extends Node
## Robin finds a photocopy of the cat: picks it up, holds it before the face, does not understand it, turns it round, understands it, and hangs it at the refrigerator, beside the shopping list. The next morning it hangs there.
## A storm of paper brings Robin at a run, over the paper.
##   CopyScenes.me.gallery       the copies at the refrigerator, at most ROOM, the oldest one goes

const ROOM := 3
const PLACES := [[0.235, 0.300, -3.0], [0.420, 0.225, 4.5], [0.300, 0.140, -6.0]]          ## on the freezer door: x, y, turn
const FIRST := ["WHAT... is THIS?", "What is THAT? A... CLOUD?", "Hm. HMMM. A potato?"]
const TURNED := ["Oh. OH. It is a BELLY.", "That is the CAT. From BELOW.", "Oh. HELLO, SMOKEY."]
const PAW := ["One PAW. SIGNED: the CAT.", "It has left a SIGNATURE."]
const EMPTY := ["NOTHING. It has copied... NOTHING.", "Very DARK. Very MODERN."]
const STORM := ["NO. No no no. STOP. STOP IT!", "Who is PRINTING? WHO is PRINTING?!", "The PRINTER! NOT the PRINTER!"]
const MANY := ["TWENTY. TWENTY BELLIES.", "I am paying for that INK.", "WHY are there TWENTY of you?"]
const HANG := ["There. ART.", "This one is GOOD. This one STAYS.", "MY CAT made this."]

static var me: CopyScenes

var gallery: Array = []          ## [CatCopy, Node3D]
var found := 0
var _next := 0.0
var _again := 0.0
var _door: Leaf


static func steps() -> Array:
	return [{"at": 745, "name": "Finding magnets", "run": func() -> void:
		if Copier.now == null: return
		HumanMind.add_scene(&"copy_found", _found)
		HumanMind.add_scene(&"copy_storm", _stormed)
		Office.me.add_child(CopyScenes.new())}]


func _init() -> void:
	name = "CopyScenes"
	me = self


func _ready() -> void:
	_door = World.house.find_child("FreezerDoor", true, false) as Leaf
	Copier.now.stormed.connect(func() -> void:
		var r := Office.robin()
		if r and not r.motion.face.asleep and not r.mind.activity in [&"shower"]: r.mind.want(&"copy_storm", HumanMind.STERN, null, 5.0))
	Office.keep("copies", self)


func _exit_tree() -> void:
	if me == self: me = null


func _physics_process(dt: float) -> void:
	_again -= dt
	_next -= dt
	if _next > 0.0 or World.state != &"playing": return
	_next = 0.5
	for p in Copier.now.sheets:                  # a sheet that was let go lies as its shape lies
		if is_instance_valid(p) and not p.carried: _turn(p, 0.0)
	var r := Office.robin()
	if _again > 0.0 or r == null or r.motion.face.asleep or Copier.now.storm > 0 or r.mind.activity in [&"shower", &"call"] or r.mind.scene and r.mind.scene.level >= HumanMind.REACT: return
	var p := _nearest(r, 5.0)
	if p == null or not r.sees(p, 5.0): return
	_again = 70.0
	r.mind.want(&"copy_found", HumanMind.REACT, p, 6.0)


static func _nearest(r: Human, reach: float) -> Prop:
	var best: Prop = null
	for p in Copier.now.sheets:
		if not is_instance_valid(p) or p.carried or p.linear_velocity.length() > 0.3: continue
		var d := p.global_position.distance_to(r.global_position)
		if d < reach:
			reach = d
			best = p
	return best


static func _turn(p: Prop, to: float) -> void:
	var m := p.get_node_or_null(^"Copy") as Node3D
	if m: m.rotation.y = to


# =====================================================================  the scenes

static func _stormed(s: MindScene) -> void:
	s.most = 70.0
	s.mood(&"oh")
	Office.line(s, STORM, &"scold")
	await s.near(Copier.now.global_position + Vector3(0.1, 0, 0), 0.85, &"hurry")
	if s.over or Copier.now == null: return
	s.look(Copier.now.global_position + Vector3.UP * 0.2)
	if Copier.now.storm > 0:                     # there is a button that helps. It does not help
		s.human.reach("r", Copier.now.to_global(Vector3(0.16, 0.24, 0.15)), &"down")
		await s.wait(0.6)
		if s.over or Copier.now == null: return
		Sfx.play(&"mouse_click", Copier.now.global_position, 6.0)
		if Copier.now.storm > 0:
			Copier.now.storm = maxi(Copier.now.storm, 9)
			Copier.now.angry = true
			await s.until(func() -> bool: return Copier.now == null or Copier.now.storm == 0, 6.0)
		if s.over: return
		s.human.let_go("r")
	await s.wait(0.6)
	await s.play(&"hips", 1.2)
	if s.over: return
	s.human.stop_play()
	await s.wait(Office.line(s, MANY, &"sigh") + 0.2)
	var p := _nearest(s.human, 4.0)
	if p and not s.over: await _look_at_it(s, p)


static func _found(s: MindScene) -> void:
	s.most = 70.0
	var p := s.thing() as Prop
	if p: await _look_at_it(s, p)


static func _look_at_it(s: MindScene, p: Prop) -> void:
	var h := s.human
	if me: me._again = 70.0
	if h.hands.broom or h.hands.held[1]: await s.empty_hands()
	if s.over or not is_instance_valid(p) or p.carried: return
	if not await s.order(h.pick_up.bind(p, "r"), 30.0) or s.over or not is_instance_valid(p) or h.held("r") != p: return
	var copy := p.get_meta("cat_copy") as CatCopy
	if me: me.found += 1
	_turn(p, -PI * 0.5)                          # upside down, of course
	var up := h.global_transform * Vector3(0.10, 1.62, -0.46)
	h.reach("r", up, &"side")
	s.look(p)
	s.mood(&"oh")
	await s.wait(1.1)
	if s.over: return
	await s.wait(Office.line(s, FIRST, &"surprised") + 0.5)
	if s.over or not is_instance_valid(p) or h.held("r") != p: return
	Sfx.play(&"page", p.global_position, 4.0)
	var m := p.get_node_or_null(^"Copy") as Node3D
	if m: m.create_tween().tween_property(m, "rotation:y", PI * 0.5, 0.55).set_trans(Tween.TRANS_SINE)
	await s.wait(1.2)
	if s.over: return
	s.mood(&"happy")
	var words: Array = EMPTY if copy and copy.pose == &"nothing" else PAW if copy and copy.pose == &"paw" else TURNED
	await s.wait(Office.line(s, words, &"laugh") + 0.2)
	if s.over or not is_instance_valid(p) or me == null or me._door == null: return
	if copy and copy.pose == &"nothing":
		h.drop("r")
		return
	h.let_go("r")
	var spot := me._door.global_transform * Vector3(0.35, 0.24, 0.0)
	if not await s.near(spot, 0.62) or s.over or not is_instance_valid(p) or h.held("r") != p: return
	h.reach("r", spot + me._door.global_basis.z * 0.05 + Vector3.UP * 0.08, &"ahead")
	s.look(spot)
	await s.wait(0.9)
	if s.over or me == null or not is_instance_valid(p) or h.held("r") != p: return
	Secrets.away(p)
	me.hang(copy)
	Sfx.play(&"page", spot, 2.0)
	await s.wait(0.25)
	if s.over: return
	h.let_go("r")
	await s.wait(0.5)
	await s.play(&"hips", 0.8)
	await s.wait(Office.line(s, HANG, &"happy") + 0.4)
	if not s.over: h.stop_play()


# =====================================================================  the gallery

func hang(copy: CatCopy) -> void:
	if _door == null or copy == null: return
	if gallery.size() >= ROOM:
		var old: Array = gallery.pop_front()
		(old[1] as Node).queue_free()
	var used := gallery.map(func(g: Array) -> int: return g[2])
	var k := 0
	while k in used: k += 1
	var a: Array = PLACES[k]
	var n := Node3D.new()
	n.name = "CatArt%d" % k
	_door.add_child(n)
	n.transform = Kit.put(a[0], a[1], 0.0014 + 0.0022 * gallery.size(), 0, 0, a[2])
	var m := copy.look()
	n.add_child(m)
	m.transform = Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3.ZERO)
	m.scale = Vector3(1.0, 0.35, 1.0)
	var kit := Kit.new()
	for x: float in [-0.11, 0.11]: kit.cylinder(0.011, 0.006, Kit.put(x, 0.088, 0.006, 0, 90), KitchenParts.m(kit, &"gloss", [Color(0.80, 0.2, 0.16), Color(0.93, 0.74, 0.2), Color(0.2, 0.42, 0.62)][k]))
	kit.build(n, "Magnets")
	gallery.append([copy, n, k])


func pack() -> Dictionary: return {"found": found, "gallery": gallery.map(func(g: Array) -> Array: return (g[0] as CatCopy).pack())}


func unpack(d: Dictionary) -> void:
	for g: Array in gallery: if is_instance_valid(g[1]): (g[1] as Node).queue_free()
	gallery.clear()
	_again = 0.0
	found = int(d.get("found", 0))
	for l: Variant in d.get("gallery", []):
		if not l is Array or l.is_empty(): continue
		var c := CatCopy.from(l)
		hang(c)
		c.develop(self)
