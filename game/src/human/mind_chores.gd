class_name MindChores
extends RefCounted
## What Robin does to put things right again: sweep, wipe, put back, raise the tree, shut the tap ... The thing of the scene (s.about) is a finding of MindSenses. A chore is done when MindSenses.done() says so,
## and Robin tries each of them three times at most.

const NAMES := {&"broke": &"sweep", &"spilled": &"wipe", &"fell": &"put_back", &"tree_down": &"raise_tree", &"tap_on": &"shut_tap", &"flood": &"shut_tap", &"tv_on": &"tv_off", &"record_on": &"record_off", &"record_hangs": &"record_off",
	&"curtain_down": &"hang_curtain", &"paper_all": &"new_paper", &"robot_sock": &"help_robot", &"opened": &"close_leaf", &"letter_sent": &"read_letter"}

var mind: HumanMind
var human: Human


func _init(of: HumanMind) -> void:
	mind = of
	human = of.human


func name_of(f: Dictionary) -> StringName:
	if f.kind == &"spilled" and mind.senses.mess_at(f.pos, 1.0) is Grains: return &"sweep"
	return NAMES.get(f.kind, &"put_back")


## Too much has fallen down: a part of it stays there for a while.
func _too_much() -> bool:
	var n := 0
	for f in mind.senses.findings:
		if f.seen and f.kind == &"fell": n += 1
	return n > 5


## Shards and heaps, with the broom.
func sweep(s: MindScene) -> void:
	s.most = 110.0
	var f: Dictionary = s.about
	var floor_at := Vector3(f.pos.x, 0.0, f.pos.z)
	var bits := PropShards.near(f.pos, 1.8)
	if not bits.is_empty(): floor_at = Vector3(bits[0].global_position.x, 0.0, bits[0].global_position.z)
	if human.hands.held[0] or human.hands.held[1] or human.hands.cat_on_arm: await s.empty_hands()
	var at: Variant = mind.place_before(floor_at, 0.50)
	if s.over: return
	if at == null:
		_clean(f.pos, 1.0)
		return
	s.tell(&"clean")
	if mind.cool(&"clean", 40.0): s.say(&"clean", false)
	var next := [0.0]
	var work := func() -> void:
		if human.playing() != &"sweep" or mind.time < next[0]: return
		next[0] = mind.time + 0.65
		Sfx.play(&"sweep", floor_at)
		_clean(f.pos, 0.16)
	human._style(&"hurry")
	await s.order(human.sweep.bind(at, 6.5), 70.0, work)
	if s.over: return
	_clean(f.pos, 1.0)
	for other in mind.senses.findings:
		if other != f and other.seen and other.kind in [&"broke", &"spilled"] and name_of(other) == &"sweep": return       # the broom is needed again
	await s.order(human.put_broom, 40.0)


## A share of all shards and heaps around a place goes away.
func _clean(p: Vector3, share: float) -> void:
	var bits := PropShards.near(p, 1.8)
	for i in maxi(ceili(bits.size() * share), 1 if not bits.is_empty() else 0):
		var b := bits[i]
		b.remove_from_group(&"shard")
		var t := b.create_tween()
		t.tween_property(b, "scale", Vector3.ONE * 0.05, 0.25)
		t.tween_callback(b.queue_free)
	for n: Node in human.get_tree().get_nodes_in_group(&"mess"):
		if n is Grains and (n as Node3D).global_position.distance_to(p) < 1.8 and not n.is_queued_for_deletion(): (n as Grains).clean(share)


func wipe(s: MindScene) -> void:
	var f: Dictionary = s.about
	var m := mind.senses.mess_at(f.pos, 1.0)
	if m == null: return
	var p := m.global_position
	await s.empty_hands()
	if s.over or not is_instance_valid(m) or m.is_queued_for_deletion(): return      # it has dried up meanwhile
	if not await s.near(p, 0.52) or s.over: return
	s.tell(&"clean")
	if mind.cool(&"clean", 40.0): s.say(&"clean", false)
	var it: WeakRef = weakref(m)                         # it may dry up under the cloth
	await s.rub(p, 7.0, &"cloth", func() -> bool:
		Sfx.play(&"cloth", p, -4.0)
		var left: Node = it.get_ref()
		return left == null or left.is_queued_for_deletion() or left.call(&"clean", 0.17))
	if s.over: return
	if is_instance_valid(m) and not m.is_queued_for_deletion(): m.call(&"clean", 1.0)


func put_back(s: MindScene) -> void:
	var f: Dictionary = s.about
	var p := s.thing() as Prop
	if p == null: return
	if _too_much() and mind.cool(&"too_much", 150.0):
		for o in mind.senses.findings:
			if o.kind == &"fell": o.later = mind.time + 60.0 + randf() * 60.0
		mind.want(&"resign", mind.REACT, null)
		return
	if human.hands.broom or human.hands.held[1]: await s.empty_hands()
	if not await s.order(human.pick_up.bind(p, "r"), 30.0) or human.held("r") != p: return
	await s.wait(0.2)
	if randf() < 0.3: await s.say(&"sigh")
	if FirTree.now and p in FirTree.now.loose_balls():
		await _hang(s, p)
		return
	if await s.order(human.put_back.bind("r"), 40.0):
		if mind.cool(&"put_back", 25.0): await s.say(&"put_back")
	elif not s.over and human.held("r") == p:    # nobody gets to that place: it stays somewhere near
		var at: Variant = mind.surface_near(p)
		if at == null: human.drop("r")
		else: await s.order(human.put_down.bind("r", at), 14.0)
		if is_instance_valid(p): p.home = p.global_transform
	f.kind = &"fell"


func _hang(s: MindScene, ball: Prop) -> void:
	var t := FirTree.now
	if t.is_down() or not await s.near(t.global_position, 0.85) or s.over: return
	human.reach("l", t.global_position + Vector3.UP * 1.2, &"ahead")
	await s.wait(0.9)
	if s.over or human.held("r") != ball: return
	human.drop("r")
	t.hang(ball)
	s.sound(&"baubles", ball.global_position, -4.0)
	human.let_go("l")


func raise_tree(s: MindScene) -> void:
	s.most = 120.0
	var t := FirTree.now
	if t == null: return
	await s.empty_hands()
	await s.near(t.global_position, 0.75)
	if s.over: return
	s.tell(&"clean")
	await s.play(&"hips", 1.6)
	await s.order(human.crouch.bind(30.0, 0.7), 3.0)
	if s.over: return
	var stem := Vector3(0.0, 0.95, 0.0)
	human.hands.follow(0, t.trunk, stem + Vector3.UP * 0.14, &"ahead", 0.6)
	human.hands.follow(1, t.trunk, stem - Vector3.UP * 0.10, &"ahead", 0.6)
	await s.wait(0.8)
	s.say(&"tree_up", false)
	if s.over: return
	t.raise(4.2)
	human.motion.crouch = Vector2.ZERO           # Robin comes up together with the tree, the hands stay at the trunk
	await s.until(func() -> bool: return t.state == FirTree.STAND, 7.0)
	if s.over: return
	for i in 2: human.hands.unfollow(i)
	for side: String in ["l", "r"]: human.let_go(side)
	await s.play(&"hips", 2.4)
	for ball in t.loose_balls(): mind.senses.add(&"fell", ball, 1, ball.global_position, ball.global_position.distance_to(human.global_position) < 4.0)
	mind.senses.add(&"spilled", null, 5, t.global_position, true)               # needles


func shut_tap(s: MindScene) -> void:
	var f: Dictionary = s.about
	var t := s.thing() as RunningTap
	if t == null: return
	await s.go(&"sink" if Plan.room_at(t.global_position) == &"kitchen" else &"basin", &"hurry" if f.kind == &"flood" else &"")
	if s.over: return
	if t.is_on:
		s.look(t)
		human.reach("r", t.global_position + Vector3.UP * 0.06, &"down")
		await s.wait(1.0)
		if s.over: return
		t.shut()
		s.tell(&"clean")
		await s.wait(0.4)
		if not s.over: human.let_go("r")
		await s.say(&"tap")
	var m := mind.senses.mess_at(f.pos, 1.6)
	if m and not s.over: mind.senses.add(&"spilled", null, 5, m.global_position, true)


func tv_off(s: MindScene) -> void:
	if Television.now == null: return
	await s.use(&"tv")
	if s.over: return
	human.reach("r", Television.now.global_position, &"ahead")
	await s.wait(0.7)
	if s.over: return
	Television.now.switch(false, &"human")
	human.let_go("r")
	await s.wait(0.5)


func record_off(s: MindScene) -> void:
	var r := RecordPlayer.now
	if r == null: return
	await s.use(&"records")
	if s.over: return
	human.reach("r", r.global_position + Vector3.UP * 0.08, &"down")
	await s.wait(1.0)
	if s.over: return
	r.stop()
	human.let_go("r")
	await s.say(&"record")


func hang_curtain(s: MindScene) -> void:
	var c := s.thing() as Curtain
	if c == null: return
	await s.empty_hands()
	var p := Vector3(c.global_position.x, 0.0, c.global_position.z)
	if not await s.near(p, 0.55) or s.over: return
	s.look(p + Vector3.UP * 1.9)
	for i in 2: human.reach(["l", "r"][i], human.global_transform * Vector3(-0.22 + 0.44 * i, 1.78, -0.36), &"ahead")
	await s.wait(1.6)
	if s.over: return
	c.hang_up()
	s.sound(&"curtain", p + Vector3.UP * 1.9)
	await s.wait(0.8)
	if s.over: return
	for side: String in ["l", "r"]: human.let_go(side)
	s.tell(&"clean")
	await s.say(&"put_back")


func new_paper(s: MindScene) -> void:
	var r := PaperRoll.now
	if r == null: return
	await s.empty_hands()
	if not await s.near(r.global_position, 0.60) or s.over: return
	s.tell(&"clean")
	if r.heap:
		var p := Vector3(r.global_position.x, 0.02, r.global_position.z).lerp(Vector3(human.global_position.x, 0.02, human.global_position.z), 0.35)
		await s.rub(p, 3.0, &"", func() -> bool:
			Sfx.play(&"paper", p)
			return r.heap.clean(0.25))
	if s.over: return
	human.reach("r", r.global_position, &"ahead")
	await s.wait(1.0)
	if s.over: return
	r.replace()
	human.let_go("r")
	await s.say(&"put_back")


func help_robot(s: MindScene) -> void:
	var r := RobotVac.now
	if r == null or not r.is_stuck(): return
	await s.empty_hands()
	if not await s.near(r.global_position, 0.55) or s.over: return
	await s.say(&"robot", false)
	await s.rub(r.global_position + Vector3.UP * 0.06, 2.4, &"")
	if s.over: return
	r.help()
	s.tell(&"clean")


func close_leaf(s: MindScene) -> void:
	var l := s.thing() as Leaf
	if l == null: return
	if not await s.order(human.close.bind(l), 20.0) and not s.over: l.close()


## Somebody has written to somebody.
func read_letter(s: MindScene) -> void:
	await s.use(&"desk")
	await s.wait(1.2)
	s.mood(&"oh")
	await s.say(&"letter")
	await s.play(&"facepalm", 3.2)
	if TypingCat.now and not s.over: TypingCat.now.clear()
	if s.about is Dictionary: s.about.tries = 5
