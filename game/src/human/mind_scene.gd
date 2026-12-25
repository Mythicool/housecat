class_name MindScene
extends RefCounted
## One thing that Robin does from the beginning to the end: a part of the day, a chore, a reaction. A scene is written as a function that waits for its own steps:
##   func no(s: MindScene) -> void:
##       await s.look_at_cat()
##       await s.say(&"no")
## Every step returns at once and does nothing as soon as the scene is over, so a scene can be broken off at any moment and needs no way out of its own. Steps that wait return true when all went well.
## Only effects on other things have to ask first: if s.over: return

var mind: HumanMind
var human: Human
var id: StringName               ## name of the function
var level := 0                   ## see HumanMind.DAY ..: a higher one breaks off a lower one
var about: Variant = null        ## what it is about: a thing, a finding, or nothing
var over := false
var lost := false                ## the last order of the body did not work
var again := false               ## a part of the day that was broken off and begins again
var lasts := false               ## it goes on until the next part of the day
var born := 0.0
var most := 75.0                 ## seconds. No scene lasts longer
var other: StringName = &""      ## the last place belongs to somebody else, and Robin does it in another way there: floor (sits on it), stand, edge (of the bed). See use()
var instead := Callable()        ## func(s): what the hands do there now, one round of it (a dinner on two feet)


func _init(of: HumanMind, what: StringName, how: int, thing: Variant) -> void:
	mind = of
	human = of.human
	id = what
	level = how
	about = thing
	born = of.time


func age() -> float: return mind.time - born


## The thing of the scene, or null when it is gone.
func thing() -> Node3D:
	var t: Variant = about.get("what") if about is Dictionary else about
	return t as Node3D if is_instance_valid(t) else null


# --- to wait ---

## A part of the day that lasts until the next one begins (it has asked HumanMind.stays) does not finish its break first.
func wait(seconds: float) -> bool:
	await until(func() -> bool: return lasts and not mind.stays_now(), seconds)
	return not over


## Waits until something is true. False when it takes too long.
func until(test: Callable, longest := 30.0) -> bool:
	var end := mind.time + longest
	while not over:
		if test.call(): return true
		if mind.time >= end: return false
		await mind.beat
	return false


## Gives an order of Human and waits until it is done. False: Robin could not do it. each: called again and again meanwhile.
func order(give: Callable, longest := 40.0, each := Callable()) -> bool:
	if over: return false
	lost = false
	give.call()
	if not over: await mind.beat                 # a refusal comes a moment later
	var done: bool = await until(func() -> bool:
		if each.is_valid(): each.call()
		return lost or not human.busy(), longest)
	if not over and not done: human.stop()
	return done and not lost and not over


# --- to go ---

## where: a station, a point, or a Transform3D. how: walk tired hurry tiptoe, or nothing: as Robin feels.
func go(where: Variant, how: StringName = &"") -> bool:
	if over: return false
	human.stop_play()
	return await order(human.go_to.bind(where, _walk(how)), 50.0)


## Sits, lies or stands at a station. The furniture may belong to somebody else: World.scenes["house_law"] is asked first, func(s, station, how) -> null (nobody objects)
## or true and false: Robin got there in another way, or not (src/goat/deed/house_law.gd). For the day it is the same: this place was reached.
func use(station: StringName, how: StringName = &"") -> bool:
	if over or not Plan.stations.has(station): return false
	human.stop_play()
	other = &""
	instead = Callable()
	var law: Callable = World.scenes.get(&"house_law", Callable())
	var there: Variant = await law.call(self, station, _walk(how)) if law.is_valid() else null
	if there == null: there = await order(human.use.bind(station, _walk(how)), 55.0)
	if there and level == HumanMind.DAY and not over: mind.reached[mind.row] = true
	return there and not over


## Somebody may lay down how Robin has to walk: World.scenes["house_walk"], func(how) -> how.
func _walk(how: StringName) -> StringName:
	var way := how if how != &"" else mind.walk_style()
	var rule: Callable = World.scenes.get(&"house_walk", Callable())
	return rule.call(way) if rule.is_valid() else way


## Goes to a free place at this distance from a point and looks at it.
func near(point: Vector3, gap := 0.65, how: StringName = &"") -> bool:
	if over: return false
	var here := Vector3(point.x, 0.0, point.z)
	var far := human.global_position.distance_to(here)
	if far < gap + 0.15 and far > gap * 0.55 and human.motion.posture == &"stand": return await face(point)
	var at: Variant = mind.place_before(point, gap)
	if at == null: return false
	return await go(at, how)


func face(point: Vector3) -> bool:
	if over: return false
	var to := point - human.global_position
	to.y = 0.0
	if human.motion.posture != &"stand" or to.length() < 0.05 or absf(angle_difference(human.yaw, atan2(-to.x, -to.z))) < 0.25: return true
	return await order(human.face.bind(to), 4.0)


# --- face, voice, hands ---

func look(at: Variant) -> void:
	if not over: human.look(at)


func mood(what: StringName) -> void:
	if not over: human.mood(what)


## Says a line of this situation and waits until it is said (wait_for = false: goes on at once).
func say(situation: StringName, wait_for := true) -> bool:
	if over: return false
	var long := mind.speak(situation)
	return await wait(long + 0.15) if wait_for else true


func play(what: StringName, seconds := 0.0, spot: Variant = null) -> bool:
	if over: return false
	human.play(what, spot)
	if seconds <= 0.0: return true
	await wait(seconds)
	if not over and HumanMotionPlays.LONG[what] == 0.0: human.stop_play()
	return not over


func sound(what: StringName, at: Variant = null, db := 0.0) -> void:
	if not over: Sfx.play(what, at if at is Vector3 else human.motion.head_at(), db)


## Tells the others what Robin does now: notice, scold, shoo, pick_up, put_down, pet, feed, clean, laugh, photo ...
func tell(kind: StringName) -> void:
	if over: return
	mind.told[kind] = int(mind.told.get(kind, 0)) + 1
	Bus.human_reacted.emit(kind, thing())


## Bends down to a point on the floor and rubs there with a cloth, or works with the hand. each: called about every 0.6 s until it returns true.
func rub(point: Vector3, seconds: float, held: StringName = &"cloth", each := Callable()) -> bool:
	if over: return false
	mind.things.give(held, 1)
	human.look(point)
	if point.y > 0.35:                           # on a table: no need to bend down
		human.play(&"wipe", point)
		await until(func() -> bool: return each.is_valid() and mind.cool(&"rub", 0.6) and each.call(), seconds)
		if over: return false
		human.stop_play()
		mind.things.give(&"", 1)
		return true
	mind.things.rub(point)
	await order(human.crouch.bind(34.0, 0.92), 3.0)
	if over: return false
	human.reach("r", mind.things.rubber, &"down")
	var end := mind.time + seconds
	var next := mind.time + 0.8
	while not over and mind.time < end:
		if mind.time > next and each.is_valid():
			next = mind.time + 0.6
			if each.call(): break
		await mind.beat
	if over: return false
	human.let_go("r")
	mind.things.give(&"", 1)
	human.look(null)
	return await order(human.crouch.bind(0.0, 0.0), 3.0)


## Both hands are free afterwards. What is in them is put down, or falls when it has to be quick.
func empty_hands() -> bool:
	if over: return false
	if human.hands.cat_on_arm: await order(human.put_cat, 8.0)
	if over: return false
	if human.hands.broom: await order(human.put_broom, 40.0)
	if over: return false
	if human.hands.broom: human.hands.take_broom(false)
	for side: String in ["l", "r"]:
		var p := human.held(side)
		if over or p == null: continue
		var at: Variant = mind.surface_near(p)
		if at != null: await order(human.put_down.bind(side, at), 14.0)
		if not over and human.held(side): human.drop(side)
	return not over
