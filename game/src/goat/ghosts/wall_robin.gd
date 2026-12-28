class_name WallRobin
extends RefCounted
## Robin and the things in the walls. Robin sees a cat that stares at a bare wall and jumps at nothing. So they knock at the wall themselves, the way everybody knocks. The wall knows how that goes on.
## After that Robin switches on every lamp, room by room, and says that there is NOTHING. The lamps burn as long as the hunt does (HouseLight.keep_lit).

const ID := &"ghosts_nothing"
const HAIRCUT := [0.36, 0.18, 0.18, 0.36, 0.42]          ## seconds after each of the five knocks. The two that are missing come from inside
const BITS := [0.34]
const NOT_NOW: Array[StringName] = [&"shower", &"bath_day", &"call"]
const NO_LAMP: Array[StringName] = [&"fridge", &"tv", &"fire", &"street", &"council"]
const ASK := ["What is THERE, SMOKEY?", "SMOKEY? What do you SEE?", "What are you LOOKING at?"]
const SURE := ["See? It is a WALL.", "It is a WALL, SMOKEY. Listen."]
const NOTHING := ["SMOKEY. There is NOTHING there.", "There is NOTHING there. NOTHING."]
const LIGHT := ["LIGHT. I want LIGHT.", "I am NOT afraid. I just like LIGHT."]
const END := ["NOTHING. See? Only a CAT.", "NOTHING at all. I will leave them ON."]


static func add() -> void: HumanMind.add_scene(ID, _play)


## Robin can come now: awake, not in the shower, not in the middle of something that matters more.
static func can_come() -> bool:
	var r := World.human as Human
	if r == null or r.mind == null or r.motion.face.asleep or r.motion.posture == &"lie" or Plan.room_at(r.global_position) == &"outside": return false
	return not r.mind.activity in NOT_NOW and (r.mind.scene == null or r.mind.scene.level < HumanMind.REACT)


static func call_them() -> void: (World.human as Human).mind.want(ID, HumanMind.REACT, null, 5.0)


static func _say(s: MindScene, all: Array, mood: StringName) -> void:
	if s.over: return
	await s.wait(s.human.say(String(all[randi() % all.size()]).replace("SMOKEY", str(Cfg.v("game/cat_name")).to_upper()), mood) + 0.15)


static func _on() -> bool: return Ghosts.me != null and Ghosts.me.walls.on


static func _play(s: MindScene) -> void:
	if not _on(): return
	Ghosts.me.walls._asked = INF                 # they come once
	s.most = 80.0
	var c := World.cat as Cat
	s.tell(&"notice")
	await s.near(c.global_position, 1.25)
	if s.over: return
	s.look(Ghosts.me.walls._eye)                 # where the cat looks
	await _say(s, ASK, &"surprised")
	if s.human.hands.broom or s.human.hands.held[1]: await s.empty_hands()
	if not s.over and _on(): await _knock(s)
	if not s.over and _on(): await _every_lamp(s)
	if s.over: return
	s.look(c)
	await s.play(&"hips", 0.8)
	await _say(s, END, &"worried")


# --- shave and a haircut ---

static func _knock(s: MindScene) -> void:
	var w := bare_place(s.human)
	if w.is_empty(): return
	var ring: WallRing = w[0]
	var p: Vector2 = w[1]
	var at := ring.place(p)
	var out := ring.out(p.x)
	if not await s.go(Transform3D(Basis(Vector3.UP, atan2(out.x, out.z)), Vector3(at.x, 0.0, at.z) + out * 0.42)): return
	await _say(s, SURE, &"calm")
	if s.over or not _on(): return
	var h := s.human
	var hand := Node3D.new()                     # the knuckles follow this
	World.stage.add_child(hand)
	hand.global_position = at + out * 0.10
	s.look(at)
	h.grip("r", 1.0)
	h.reach("r", hand, &"ahead")
	await s.wait(0.55)
	for gap: float in HAIRCUT:
		if s.over: break
		var t := hand.create_tween()
		t.tween_property(hand, ^"global_position", at + out * 0.035, 0.06)
		t.tween_callback(func() -> void: Sfx.play(&"wall_knock", at, 0.0, 1.32))
		t.tween_property(hand, ^"global_position", at + out * 0.10, 0.10)
		await s.wait(gap)
	if not s.over and _on():                     # and the wall ends the song
		s.mood(&"happy")
		await s.wait(0.25)
		if not s.over: Ghosts.me.walls.signs.knock(at, out, 2, 4.0, BITS)
		await s.wait(0.65)
		s.mood(&"oh")
		await s.wait(1.0)
	hand.queue_free()
	if not is_instance_valid(h): return
	h.grip("r", -1.0)                           # Cancellation wakes this wait before the next scene takes the hand.
	if s.over: return
	h.let_go("r")
	s.sound(&"gasp")
	await s.play(&"flinch", 1.1)
	if s.over: return
	Bus.trick.emit(&"believe", "Two bits", 40, at)
	s.look(World.cat)
	await _say(s, NOTHING, &"worried")


## A wall near Robin at which they can stand and knock: [WallRing, place], or [].
static func bare_place(h: Human) -> Array:
	var ring := WallRing.of(Plan.room_at(h.global_position))
	if ring == null: return []
	var best := []
	var least := INF
	for i in int(ring.long / 0.25):
		var p := Vector2(i * 0.25, 1.36)
		var at := ring.place(p)
		var foot := Vector3(at.x, 0.0, at.z) + ring.out(p.x) * 0.42
		var far := foot.distance_to(h.global_position)
		if far >= least or not ring.hole(p).is_empty() or not ring.hole(Vector2(p.x, 0.3)).is_empty() or not h.map.can_stand(foot): continue
		var hit := World.ray(at + ring.out(p.x) * 0.5, at - ring.out(p.x) * 0.2, World.SOLID)
		if hit.is_empty() or (hit.position as Vector3).distance_to(at) > WallRing.OUT + 0.04: continue           # a picture, a shelf, a cupboard
		least = far
		best = [ring, p]
	return best


# --- light ---

static func lamps_in(room: StringName) -> Array:
	return World.light.lamps.keys().filter(func(id: StringName) -> bool: return not id in NO_LAMP and (room == &"" or Plan.room_at((World.light.lamps[id].node as Node3D).global_position) == room))


## The nearest three switches, one after the other and faster and faster. Then all the others at once.
static func _every_lamp(s: MindScene) -> void:
	await _say(s, LIGHT, &"whisper")
	var lit := []
	var left := Plan.SWITCHES.duplicate()
	for i in 3:
		if s.over or not _on(): return
		var here := s.human.global_position
		left.sort_custom(func(a: Array, b: Array) -> bool: return here.distance_to(a[0]) < here.distance_to(b[0]))
		var one: Array = left.pop_front()
		var at: Vector3 = one[0] + Vector3.UP * 1.12
		var out := Vector3(0, 0, -1).rotated(Vector3.UP, deg_to_rad(one[1]))
		if not await s.go(Transform3D(Basis(Vector3.UP, atan2(out.x, out.z)), (one[0] as Vector3) + out * 0.42), &"walk" if i == 0 else &"hurry"): continue
		s.human.reach("r", at + out * 0.05, &"ahead")
		await s.wait(0.45)
		if s.over or not _on(): return
		lit += lamps_in(Plan.room_at((one[0] as Vector3) + out * 0.3)).filter(func(id: StringName) -> bool: return not id in lit)
		light(lit, at)
		await s.wait(0.25)
		s.human.let_go("r")
	if s.over or not _on(): return
	light(lamps_in(&""), s.human.global_position + Vector3.UP)


static func light(ids: Array, at: Vector3) -> void:
	World.light.keep_lit(WallHunt.WHO, ids)
	Sfx.play(&"switch", at, 3.0)
