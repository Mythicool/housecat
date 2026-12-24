class_name Whereabouts
extends RefCounted
## Where a wish can come true: the places that the nose of the cat knows (key "sense", drawn by scents.gd). find("m:broke:mug", {}) -> [[place in the world, one word], ...], the nearest first.
## An empty list means: no special place (zoomies, washing, a nap anywhere).

const MOST := 3                  ## more marks than that help nobody
const GOODS := ["m", "m:broke", "m:fell", "m:spilled"]
## The beginning of an event -> how the prompt of the thing to use begins (small letters), and the word on the mark
const USES := {"m:drank": ["drink from the glass", "a glass"], "m:paper": ["unroll", "paper"], "m:paper_all": ["unroll", "paper"], "d:drink:water": ["drink the tree", "water"], "d:litter": ["use the litter", "sand"], "d:eat": ["eat", "food"], "m:opened": ["open", ""], "c:knead": ["curl up on the bed", "something soft"],
	"nap:bed.": ["curl up in your bed", "your bed"], "nap:bed": ["curl up on the bed", "the bed"], "nap:box": ["get in the box", "a box"], "nap:basin": ["curl up in the basin", "the basin"], "nap:towels": ["curl up on the warm", "warm towels"],
	"nap:window": ["curl up by the window", "winter"], "nap:armchair": ["curl up in the armchair", "the chair"], "nap": ["curl up", "a soft place"], "d:drink": ["drink", "water"], "sec:warm": ["curl up on the warm", "warm"]}


static func find(event: String, when := {}) -> Array:
	var l := _all(event, when)
	var cat := World.cat as Node3D
	if cat: l.sort_custom(func(a: Array, b: Array) -> bool: return (a[0] as Vector3).distance_squared_to(cat.global_position) < (b[0] as Vector3).distance_squared_to(cat.global_position))
	return l.slice(0, MOST)


static func _all(event: String, when: Dictionary) -> Array:
	var p := event.split(":")
	var room := StringName(when.get("room", ""))
	if event in GOODS or p[0] in ["chain", "points"]: return _things(&"", room, event == "m:broke", event == "m:spilled", 1.1 if when.get("tag", "") == "high" else 0.25)
	if p[0] in ["fell", "carry", "drop"] or p[0] == "m" and p[1] == "broke": return _things(StringName(p[-1] if p[0] == "m" else (p[1] if p.size() > 1 else "")), &"", false, false, 0.25 if p[0] in ["m", "fell"] else -1.0)
	if p[0] == "slip" or event == "t:shoulder": return _node(World.human, "")
	if event == "launch:cucumber": return _things(&"cucumber", &"", false, false, -1.0)
	if event == "launch:toaster": return _node(Toaster.now, "the hot box") if is_instance_valid(Toaster.now) else _room(&"kitchen")
	if event == "t:bounce":
		var soft := []
		for n: StringName in [&"sofa", &"bed_edge"]: if Plan.stations.has(n): soft.append([(Plan.stations[n].at as Transform3D).origin, "something soft"])
		return soft
	if event == "bell": return []                 # its mark is always there, see Scents
	if event == "t:chair": return _room(&"office")
	if event == "t:sled": return _uses("get in the box", "a box")
	if p[0] in ["t", "launch", "run", "wash", "dare", "secret"]: return []
	if p[0] in ["m", "c"]:
		match p[1]:
			"ride": return _node(RobotVac.now, "the round animal")
			"tv_on": return _things(&"remote", &"", false, false, -1.0) + _node(Television.now, "bird window")
			"tv_paw": return _node(Television.now, "bird window")
			"record_on", "scratch": return _node(RecordPlayer.now, "music")
			"typing", "letter_sent": return _node(TypingCat.now, "letters")
			"tree_shake", "tree_down": return _node(FirTree.now, "the tree")
			"scratched": return _claws(false)
			"scratch_post": return _claws(true)
			"tap_on": return _taps()
			"curtain_claws", "curtain_ring", "curtain_down": return _curtains()
			"piano":
				for l in PawPlaces._list: if is_instance_valid(l.node) and l.node is LivingPiano: return [[(l.node as Node3D).global_transform * (l.box as AABB).get_center(), "teeth"]]
	if event == "d:tap_drink": return _taps()
	if p[0] == "meow" and room == &"" and p.size() > 1: room = StringName(p[1])
	if p[0] == "meow" and room != &"": return _room(room)
	if p[0] == "hr" or event in ["sec:near", "sec:eyes", "c:gift", "c:purr"] or when.has("activity"): return _node(World.human, "")
	var key := ""
	for k: String in USES: if (event == k or event.begins_with(k + ":")) and k.length() > key.length(): key = k
	if key == "": return []
	var words: String = USES[key][0]
	if key == "m:opened" and p.size() > 2: words = "open the " + p[2]
	return _uses(words, USES[key][1])


static func _node(n: Node3D, word: String) -> Array:
	if not is_instance_valid(n) or not n.is_inside_tree(): return []
	return [[n.global_position + Vector3.UP * (1.5 if n == World.human else 0.12), word]]


static func _room(id: StringName) -> Array:
	if not Plan.ROOMS.has(id): return []
	var r: Rect2 = Plan.ROOMS[id]
	return [[Vector3(r.get_center().x, 0.3, r.get_center().y), String(id)]]


static func _things(kind: StringName, room: StringName, breaks: bool, holds: bool, least: float) -> Array:
	var l := []
	for p in Props.all:
		if not is_instance_valid(p) or not p.is_inside_tree() or p.is_broken or p.carried or kind != &"" and p.kind != kind: continue
		var at := p.global_position
		if at.y < least or at.y > 1.75 or room != &"" and Plan.room_at(at) != room: continue
		if breaks and p.breaks_at <= 0.0 or holds and p.holds == "" or kind == &"" and p.mass > 0.8: continue
		l.append([at, p.title.to_lower() if p.title != "" else String(p.kind).replace("_", " ")])
	return l


static func _uses(words: String, word: String) -> Array:
	var l := []
	for n in World.stage.find_children("*", "Area3D", true, false):
		var i := n as Interact
		if i == null or not i.prompt.to_lower().begins_with(words) or i.get_parent() is CatUse: continue
		if i is Uses.Open and ((i as Uses.Open).leaf.amount > 0.05 or (i as Uses.Open).leaf.locked or i.global_position.y > 1.0): continue
		l.append([i.global_position, word if word != "" else i.prompt.to_lower().trim_prefix("open the ")])
	return l


## Sofas and chairs with marks for claws, or what a cat may scratch (post).
static func _claws(post: bool) -> Array:
	var l := []
	for n in World.stage.find_children("*", "CollisionObject3D", true, false):
		var b := n as CollisionObject3D
		if b is Prop or b.is_in_group(&"climbable") != post or Interact.marked(b, &"scratch") == null or b.get_shape_owners().is_empty(): continue
		var at := (b.shape_owner_get_owner(b.get_shape_owners()[0]) as Node3D).global_position
		if l.all(func(a: Array) -> bool: return at.distance_to(a[0]) > 0.9): l.append([at, "claws"])
	return l


static func _taps() -> Array:
	var l := []
	for x in RunningTap.all: if is_instance_valid(x) and not x.is_bed: l.append([x.global_position, "water"])
	return l


static func _curtains() -> Array:
	var l := []
	for n in World.stage.get_tree().get_nodes_in_group(&"climbable"):
		if n is Node3D and str(n.get_path()).to_lower().contains("curtain"): l.append([(n as Node3D).global_position, "curtain"])
	return l
