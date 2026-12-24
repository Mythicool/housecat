class_name MindSlapstick
extends RefCounted
## The scenes of the nonsense, written like those of MindActs: what Robin does after they have lost their balance, when the cat hangs on their trousers or sits on their head, when it has done something impossible,
## and when it runs away with the chicken. HumanMind starts them by name: mind.want(&"chase", HumanMind.STERN, thing, 6.0)

const ALL: Array[StringName] = [&"pratfall", &"flinch", &"claws", &"rodeo", &"stunt", &"chase"]
const WOW := 150                 ## points of a run: from here a look and a word,
const CLAP := 400                ## from here applause or a photo,
const LEGEND := 1000             ## and from here both arms go up
const EACH := 25.0               ## seconds between two of them
const CHASE := 25.0              ## seconds, then Robin is out of breath


var mind: HumanMind
var human: Human
var chased: Variant = null       ## what the cat ran away with, as long as Robin wants it back
var chase_ends := 0.0


func _init(of: HumanMind) -> void:
	mind = of
	human = of.human
	Bus.run_banked.connect(_on_run)


func cat() -> Cat: return World.cat as Cat


## The pause is the joke. Robin sits, says nothing, and then the head turns to the cat, slowly.
func pratfall(s: MindScene) -> void:
	s.most = 12.0
	var a: Dictionary = s.about
	var f := human.fall
	s.mood(&"oh")
	await s.until(func() -> bool: return not f.holds(), 4.0)
	if s.over: return
	var c := cat()
	var here := c != null and c.global_position.distance_to(human.global_position) < 7.0 and Plan.room_at(c.global_position) == Plan.room_at(human.global_position)
	mind.lose(0.03 if a.blame else 0.0)
	if a.kind == &"windmill" or not f.is_down():
		await _saved(s, c, here)
	else:
		await _on_the_floor(s, a, c, here)
	human.motion.face.pace = 6.6
	if s.over: return
	s.look(null)
	s.mood(&"rest")
	if is_instance_valid(chased) and mind.time < chase_ends - 3.0: mind.want(&"chase", mind.STERN, chased, 3.0)          # and after it again!
	else: _next_chore()


func _saved(s: MindScene, c: Cat, here: bool) -> void:
	human.motion.face.pace = 4.0
	var side := human.global_basis.x
	s.look(human.motion.head_at() + side * 2.0 - human.global_basis.z * 0.8)          # has anybody seen that?
	await s.wait(0.55)
	s.look(human.motion.head_at() - side * 2.0 - human.global_basis.z * 0.8)
	await s.wait(0.65)
	if s.over: return
	if here: s.look(c)
	s.mood(&"rest")
	await s.wait(0.35)
	await s.say(&"slip_saved")


func _on_the_floor(s: MindScene, a: Dictionary, c: Cat, here: bool) -> void:
	human.motion.face.pace = 2.3
	s.mood(&"rest")
	s.look(human.global_transform * Vector3(0.0, 0.75, -4.0))                         # straight ahead, into nothing
	var bang := func(p: Node, _at: Vector3, _by: bool) -> void:                       # there is the mug
		if not s.over and p in a.dropped:
			human.motion.falls.jolt = 0.55
			human.motion.face._blink = 0.17
	Bus.prop_broke.connect(bang)
	await s.wait(0.90)
	Bus.prop_broke.disconnect(bang)
	if s.over: return
	if here:
		s.look(c)
		await s.wait(1.0)
	var watched := here and mind.senses.seen and c.pose in [&"sit", &"loaf", &"lie"]
	if s.over: return
	s.tell(&"slip")
	if mind.love > 0.62 and mind.cross() < 0.5 and randf() < 0.7:
		s.mood(&"laugh")
		s.sound(&"laugh")
		s.play(&"laugh")
		await s.wait(1.1)
		await s.say(&"slip_laugh")
		if not s.over: human.stop_play()
	else:
		if mind.cross() > 0.55: s.sound(&"sigh")
		s.say(&"slip_again" if a.count > 1 and randf() < 0.75 else &"slip_seen" if watched else &"slip", false)
		await s.wait(0.85)                       # the last words come on the way up
	if s.over: return
	human.motion.face.pace = 6.6
	s.look(null)
	await s.order(human.stand, 6.0)
	if not s.over and human.motion.posture == &"stand" and randf() < 0.5: await s.play(&"ouch", 1.3)


## The puddle that did it comes next.
func _next_chore() -> void:
	var p: Puddle = human.fall.last_puddle.get_ref() if human.fall.last_puddle else null
	human.fall.last_puddle = null
	if p == null or p.is_queued_for_deletion(): return
	var f := mind.senses.add(&"spilled", null, 6, p.global_position, true)
	f.seen = true
	f.later = 0.0
	f.tries = 0


## A thing has hit Robin.
func flinch(s: MindScene) -> void:
	s.mood(&"oh")
	s.play(&"flinch")
	await s.wait(0.55)
	s.look(s.thing() if s.thing() else s.about.pos)
	await s.wait(0.5)
	if mind.senses.near_cat(8.0): s.look(cat())
	await s.say(&"hey")
	await s.wait(0.4)


# =====================================================================  the cat goes up

## It hangs on the trousers. Robin does not dare to move.
func claws(s: MindScene) -> void:
	s.most = 9.0
	var c := cat()
	human.stop()
	s.look(c)
	s.mood(&"oh")
	s.sound(&"gasp", null, -3.0)
	s.play(&"claws")
	if mind.cool(&"claws_said", 6.0): s.say(&"claws", false)
	await s.until(func() -> bool: return not human.rodeo.climbs, 6.5)
	if s.over: return
	human.stop_play()
	s.mood(&"rest")
	await s.wait(0.5)
	if mind.cool(&"claws_after", 40.0): await s.say(&"sigh")


## The cat sits on their head and drives. HumanRodeo walks, here Robin only talks.
func rodeo(s: MindScene) -> void:
	s.most = 25.0
	var r := human.rodeo
	var by := [&""]
	var hear := func(how: StringName) -> void: by[0] = how
	r.ended.connect(hear)
	s.tell(&"rodeo")
	mind.gain(0.02)
	s.play(&"blind")
	s.say(&"on_head", false)
	var next := mind.time + 3.4
	var bumps := 0
	while not s.over and r.on:
		await mind.beat
		if r.bumps > bumps and mind.cool(&"bonk", 2.5):
			bumps = r.bumps
			mind.speak(&"bonk")
			next = mind.time + 2.8
		elif mind.time > next:
			next = mind.time + randf_range(2.6, 3.6)
			mind.speak(&"blind")
	r.ended.disconnect(hear)
	if s.over: return
	if by[0] == &"down":
		s.say(&"head_off", false)
		await s.until(func() -> bool: return not human.busy(), 8.0)
	else:
		s.look(cat())
		await s.wait(0.6)
	s.look(cat())
	await s.wait(0.5)
	if by[0] != &"down": await s.say(&"head_off" if randf() < 0.5 else &"resign")
	if mind.love > 0.6: await s.play(&"laugh", 1.8)


# =====================================================================  the audience

func _on_run(points: int, list: Array, _room: StringName) -> void:
	if points < WOW or cat() == null or human.motion.face.asleep or human.rodeo.on: return
	if not mind.senses.seen and mind.senses.unseen_for > 2.5: return
	if not mind.cool(&"stunt", EACH): return
	mind.want(&"stunt", mind.REACT, {"what": cat(), "points": points, "list": list}, 3.0)


func stunt(s: MindScene) -> void:
	var points: int = s.about.points
	s.look(cat())
	s.mood(&"oh")
	await s.wait(0.45)
	if s.over: return
	mind.gain(clampf(points / 20000.0, 0.01, 0.06))
	if points >= LEGEND:
		s.tell(&"applause")
		s.sound(&"gasp")
		s.play(&"cheer")
		await s.wait(0.3)
		await s.say(&"legend")
		await _clap(s, 2.2)
	elif points >= CLAP:
		if mind.love > 0.5 and randf() < 0.35 and mind.senses.near_cat(4.0) and cat().mode == Cat.Mode.GROUND:
			await s.say(&"wow")
			if not s.over: await mind.acts.photo(s)
			return
		s.tell(&"applause")
		s.mood(&"happy")
		s.say(&"applause", false)
		await _clap(s, 2.6)
	else:
		s.tell(&"notice")
		await s.say(&"wow")
		await s.wait(0.6)


func _clap(s: MindScene, seconds: float) -> void:
	if s.over: return
	s.play(&"clap")
	var end := mind.time + seconds
	while not s.over and mind.time < end:
		Sfx.play(&"thud_fabric", human.motion.hand_at(0), 1.0, randf_range(2.1, 2.5))
		World.noise(human.global_position, 0.2, &"clap", human)
		await s.wait(0.385)
	if not s.over: human.stop_play()


# =====================================================================  the chase

## Robin runs after a cat that has something in its mouth. mind.want(&"chase", HumanMind.STERN, thing, 6.0). about: the thing, or nothing: whatever the cat holds.
## It ends when the cat lets go of it (Robin takes it back), when it is eaten, or after CHASE seconds. A slip breaks it off, and afterwards it goes on.
func chase(s: MindScene) -> void:
	var c := cat()
	if c == null: return
	var p: Prop = (s.thing() as Prop) if s.thing() is Prop else c.holding as Prop
	var again: bool = p != null and is_instance_valid(chased) and chased == p and mind.time < chase_ends
	if not again: chase_ends = mind.time + CHASE
	chased = p
	s.most = CHASE + 25.0
	s.tell(&"chase")
	s.look(c)
	s.mood(&"angry" if mind.cross() > 0.4 else &"oh")
	if not again:
		s.sound(&"gasp")
		s.say(&"chase", false)
		await s.wait(0.55)
	var next := 0.0
	var talk := mind.time + 3.5
	var near := 0.0
	var was := c.global_position
	var then := mind.time
	var goal := Vector3.INF
	while not s.over and mind.time < chase_ends:
		if p and (not is_instance_valid(p) or p.is_broken or c.holding != p): break
		if p == null and c.holding == null and mind.time > chase_ends - CHASE + 1.0: break
		var far := Vector2(c.global_position.x - human.global_position.x, c.global_position.z - human.global_position.z).length()
		var dt := mind.time - then               # beats do not come evenly
		then = mind.time
		if far < 0.85 and c.global_position.y < 1.3 and c.global_position.distance_to(was) < 0.6 * dt + 0.005: near += dt
		elif dt > 0.0: near = 0.0
		was = c.global_position
		if near > 0.9:                           # it does not even run away
			await _snatch(s, c)
			near = 0.0
			goal = Vector3.INF
			continue                             # when it still has the thing, on we go
		if mind.time > next and far > 0.60:
			next = mind.time + 0.45
			var to := _behind_cat(c)
			if to != Vector3.INF and (to.distance_to(goal) > 0.35 or not human.busy()):
				goal = to
				human.go_to(to, &"chase")
				human.look(c)
		if mind.time > talk:
			talk = mind.time + randf_range(3.0, 4.5)
			mind.speak(&"chase_on")
		await mind.beat
	if s.over: return
	human.stop()
	human.motion.face.effort = 1.0
	human.get_tree().create_timer(14.0, false, true).timeout.connect(func() -> void: if is_instance_valid(human): human.motion.face.effort = 0.0)
	chased = null
	await s.until(func() -> bool: return human.way == null, 2.0)
	if p and is_instance_valid(p) and not p.is_broken and c.holding != p:
		await _won(s, p)
		return
	s.mood(&"sad")
	s.play(&"pant")
	await s.wait(1.6)
	await s.say(&"chase_off")
	await s.wait(1.4)
	if s.over: return
	human.stop_play()
	s.sound(&"sigh")
	await s.wait(0.7)


## Where Robin can stand next to the cat, wherever it is.
func _behind_cat(c: Cat) -> Vector3:
	if human.map == null: return Vector3.INF
	var ahead := c.global_position + Vector3(c.velocity.x, 0.0, c.velocity.z).limit_length(2.0) * 0.35
	for q: Vector3 in [ahead, c.global_position]:
		var to := human.map.near(Vector3(q.x, human.global_position.y, q.z), 1.4)
		if to != Vector3.INF: return to
	return Vector3.INF


func _snatch(s: MindScene, c: Cat) -> void:
	human.stop()
	await s.face(c.global_position)
	if s.over or c.global_position.distance_to(human.global_position) > 1.4: return
	human.reach("r", c.global_position + Vector3.UP * 0.18, &"down")
	await s.wait(0.65)
	if s.over: return
	var mouth := c.get_node_or_null(^"Mouth")
	if c.holding and c.global_position.distance_to(human.motion.hand_at(1)) < 0.8 and mouth and mouth.has_method(&"drop"): mouth.call(&"drop")
	human.let_go("r")
	await s.wait(0.3)


func _won(s: MindScene, p: Prop) -> void:
	if not await s.order(human.pick_up.bind(p, "r"), 12.0) or human.held("r") != p:
		if not s.over: await s.say(&"sigh")
		return
	s.mood(&"happy")
	s.tell(&"pick_up")
	await s.say(&"chase_won")
	await s.wait(0.4)
	if not s.over: await s.order(human.put_back.bind("r"), 40.0)
