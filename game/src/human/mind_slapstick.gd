class_name MindSlapstick
extends RefCounted
## The scenes of the nonsense, written like those of MindActs: what Robin does after they have lost their balance, when the cat hangs on their trousers or sits on their head, when it has done something impossible,
## and when it runs away with the chicken. HumanMind starts them by name: mind.want(&"chase", HumanMind.STERN, thing, 6.0)

const ALL: Array[StringName] = [&"pratfall", &"flinch"]

var mind: HumanMind
var human: Human


func _init(of: HumanMind) -> void:
	mind = of
	human = of.human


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
	_next_chore()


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
	await s.wait(1.15)
	if s.over: return
	if here:
		s.look(c)
		await s.wait(1.35)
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
		await s.say(&"slip_again" if a.count > 1 and randf() < 0.75 else &"slip_seen" if watched else &"slip")
	if s.over: return
	human.motion.face.pace = 6.6
	s.look(null)
	await s.order(human.stand, 6.0)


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
