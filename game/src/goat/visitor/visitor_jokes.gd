class_name VisitorJokes
extends RefCounted
## What the cat can do with him while he works: steal the cap, ride in the sack, eat his biscuit, run away with his list. And what he leaves for it.
##   VisitorNight.now.jokes      thief: the cap is away and he wants it back      cap: the Prop      was_good()   the end of the list

const CHASE := 26.0              ## seconds, then he gives up
const GIFT_SPOT := Vector3(-2.2, 0.0, 3.3)          ## when he had no time to lay it down himself
const TOYS := [&"ball", &"spring", &"toy_mouse", &"yarn_ball", &"coin"]

var n: VisitorNight
var thief := false
var cap: Prop
var cap_back := false            ## given back by the cat
var brought := false             ## the cat has laid something at his feet
var ate := 0                     ## biscuits that were missing
var list: VisitorList
var torn := false                ## the cat ran away with the list
var gift: Prop                   ## a parcel for the cat, or a lump of coal
var gift_kind := ""              ## "hat", "coal", "" when nothing is there or it was opened
var gift_done := false           ## in this night the cat has got something
var dressed := false             ## it has opened the parcel in this night. Robin has not seen the cap yet
var _seat: SackSeat
var _wall: StaticBody3D            ## the sack for paws and for the camera
var _said_heavy := false
var _spill := 0.0
var _spilled: Array[Prop] = []   ## what has rolled out of the sack: he wants it back
var _lost := 0
var _rest := 0.0                 ## seconds in which the cap is safe
var _dot := 0.0
var _shocks := 0.0
var _mark := Vector3.INF


func _init(of: VisitorNight) -> void:
	n = of
	var mouth := World.cat.get_node_or_null(^"Mouth") as CatMouth
	if mouth: mouth.dropped.connect(_on_drop)


## A new night.
func begin() -> void:
	thief = false
	cap_back = false
	gift_done = false
	brought = false
	torn = false
	ate = 0
	_said_heavy = false
	_lost = 0
	_spilled.clear()
	_rest = 0.0
	_dot = 0.0
	if VisitorSnack.plate == null or not is_instance_valid(VisitorSnack.plate): VisitorSnack.serve()


## He is gone. The cap stays where it is, like everything that was forgotten.
func finish() -> void:
	thief = false
	_get_out(Vector3.ZERO)
	drop_list()


func what_gift() -> String: return "hat" if was_good() else "coal"


func was_good() -> bool: return cap_back or brought or n.shushed <= 3 and ate == 0 and not torn and not thief


func tick(dt: float) -> void:
	_rest = maxf(_rest - dt, 0.0)
	_dot = maxf(_dot - dt, 0.0)
	_shocks = maxf(_shocks - dt, 0.0)
	_tick_sack(dt)
	if is_instance_valid(n.he):
		_tick_list()
		if n.stage == &"work": _tick_shocks()


## Also while he is not there: a parcel that is touched is a parcel that is open, and coal leaves marks.
func idle() -> void:
	if gift_kind == "" or not is_instance_valid(gift): return
	if gift_kind == "hat":
		if gift.by_cat() or gift.is_broken: _open()
	elif gift.linear_velocity.length() > 0.25 and gift.global_position.y < 0.12 and gift.global_position.distance_to(_mark) > 0.13:
		_mark = gift.global_position
		n.soot.smudge(Vector3(_mark.x, 0.0, _mark.z), 0.5 + 0.5 * randf())


func _cat() -> Cat: return World.cat as Cat


# =====================================================================  the cap

func cap_at() -> Vector3:
	var b := n.he.look_of()
	return b.cap_node.global_transform * Vector3(0.0, 0.10, 0.03)


func find(bite: CatBite, nose: Vector3, reach: float) -> Array:
	if not is_instance_valid(n.he): return []
	var out := []
	if n.stage in [&"work", &"shh"] and n.he.look_of().capped and _rest <= 0.0:
		var d := cap_at().distance_to(nose)
		if d < reach + (0.48 if bite.cat.mode != Cat.Mode.GROUND else 0.16):          # in the air nobody can aim
			var g := CapGrip.new()
			g.body = n.he.look_of().cap_node
			out.append([g, clampf(d - 0.45, 0.0, reach - 0.02) * 0.3])
	if is_instance_valid(list):
		var f := Vector3(nose.x, 0.02, nose.z)
		var d2 := list.foot.distance_to(f)
		if d2 < 0.75 and nose.y < 0.35:
			var l := ListGrip.new()
			l.body = list
			out.append([l, clampf(d2 - 0.5, 0.0, reach - 0.02) * 0.5])
	return out


class CapGrip extends CatGrips.Grip:
	func begin(b: CatBite) -> void:
		super(b)
		if VisitorNight.now: VisitorNight.now.jokes.steal.call_deferred()
	func at() -> Vector3: return VisitorNight.now.jokes.cap_at() if VisitorNight.now and is_instance_valid(VisitorNight.now.he) else bite.mouth_at()
	func words() -> String: return "Cap"
	func give(_n: Vector3) -> float: return 20.0
	func is_heavy() -> bool: return false
	func is_soft() -> bool: return true
	func surf() -> StringName: return &"fabric"


func steal() -> void:
	var c := _cat()
	if not is_instance_valid(n.he) or not n.he.look_of().capped: return
	var at := cap_at()
	if c.bite.on: c.bite.let_go(&"gone")
	n.he.look_of().capped = false
	cap = VisitorThings.cap(Transform3D(Basis(Vector3.UP, n.he.yaw), at))
	cap.touch(&"cat")
	cap.global_position = c.bite.mouth_at()          # the teeth have it already, however far away his head was
	(c.get_node(^"Mouth") as CatMouth)._grab(cap)
	Sfx.play(&"whoosh_flip", at, -4.0, 1.3)
	Bus.moment.emit(0.8, at)
	Toys.trick(&"cap", "Cap thief", 50, at)
	thief = true


## Cold up there. Then after it, on tiptoe, with big slow steps, and without a sound.
func chase(r: int) -> void:
	var he := n.he
	n._go(&"chase")
	n._let_catch_go()
	n._put_sack_down()
	he.stop_play()
	n.free_hands()
	he.stop()
	he.my().stunt = &"holds_head"
	he.look(cap)
	he.mood(&"oh")
	n._quiet_music(1.2)
	if not await n.step(1.0, r): return
	he.say(["My cap!", "No. No no. My cap."].pick_random())
	if not await n.step(0.7, r): return
	he.my().stunt = &"reach_out"
	he.pace = 2.4
	var end := n._time + CHASE
	var last := Vector3.INF
	while n._may(r) and thief and n._time < end and not n.alarm:
		if not is_instance_valid(cap): break
		var c := _cat()
		var has := c.holding == cap
		var to: Vector3 = c.global_position if has else cap.global_position
		var flat := Vector2(to.x - he.global_position.x, to.z - he.global_position.z).length()
		if flat < 0.78 and to.y < 1.9 and not cap.carried or has and flat < 0.72 and to.y < 1.3 and c.speed < 1.2:
			last = Vector3.INF
			if await _grab_cap(r): break
		else:
			if last.distance_to(to) > 0.35 or not he.busy():          # each order begins with a breath: not more of them than needed
				last = to
				he.go_to(n._beside(to, 0.5), &"tiptoe")
			he.look(cap)
			if not await n.step(0.45, r): break
	if r != n._run or not is_instance_valid(n.he): return
	he.pace = 1.0
	he.stop()
	if n.alarm: return                           # somebody is getting up. The cap has to wait
	if thief:
		thief = false
		he.my().stunt = &"holds_head"
		he.look(_cat())
		he.say("Keep it. My ears are cold, but keep it.", &"sigh")
		await n.step(2.2, r)
	if r != n._run or not is_instance_valid(n.he): return
	he.my().stunt = &""
	he.look(null)
	he.mood(&"rest")


## He bends down, very slowly. A cat that walks away now keeps it.
func _grab_cap(r: int) -> bool:
	var he := n.he
	he.stop()
	he.my().stunt = &""
	he.look(cap)
	he.crouch(38.0, 0.35)
	he.reach("l", cap, &"down")
	var ok := await n.step(0.55, r)
	if ok and is_instance_valid(cap):
		var c := _cat()
		var held := c.holding == cap
		var near := Vector2(cap.global_position.x - he.global_position.x, cap.global_position.z - he.global_position.z).length() < 0.95
		if near and not (held and c.speed > 1.0) and not (cap.carried and not held):
			if held: (c.get_node(^"Mouth") as CatMouth).drop()
			Secrets.away(cap)
			cap = null
			thief = false
			_rest = 9.0
			he.let_go("l")
			he.crouch(0.0, 0.0)
			var up := Node3D.new()
			he.add_child(up)
			up.position = Vector3(-0.08, 1.80, -0.04)
			he.reach("l", up, &"side")
			if await n.step(0.45, r): pass
			if is_instance_valid(he) and r == n._run:
				he.look_of().capped = true
				he.look_of().cap_tilt = 0.35
				he.create_tween().tween_property(he.look_of(), ^"cap_tilt", 0.0, 0.8).set_trans(Tween.TRANS_BACK)
				he.look(c)
				he.say("Thank you. Good KITTY." if cap_back else "Mine. Shh.")
				await n.step(1.0, r)
				if is_instance_valid(he) and r == n._run: he.let_go("l")
			up.queue_free()
			return true
	if is_instance_valid(he) and r == n._run:
		he.let_go("l")
		he.crouch(0.0, 0.0)
		he.my().stunt = &"reach_out"
	return false


## The cat has opened its mouth. Beside him that is a gift.
func _on_drop(p: Prop, at: Vector3) -> void:
	if not n.is_on() or not is_instance_valid(n.he) or not is_instance_valid(p): return
	if n.stage not in [&"work", &"chase", &"shh"] or at.distance_to(n.he.global_position) > 1.5: return
	if p == cap:
		cap_back = true
		return
	if brought or p.kind == &"button": return
	brought = true
	n.he.look(p)
	n.he.hold_up(1.6)
	n.he.say("For me? Ho. Oh. Thank you.")
	Toys.trick(&"shh", "A present for him", 20, at)
	Bus.cute.emit(&"gift", at, 0.7)


# =====================================================================  the sack

class SackSeat extends Node3D:
	var jokes: VisitorJokes
	func steer(_cat: Cat, _stick: Vector2, _dt: float) -> void: pass
	func ride_words() -> String: return "Jump out"
	func get_off(cat: Cat) -> Vector3:
		cat.launch(cat.ahead() * 1.5 + Vector3.UP * 3.2, &"")
		if jokes: jokes._rest = maxf(jokes._rest, 0.8)
		return Vector3.ZERO


func in_sack() -> bool:
	var c := _cat()
	return is_instance_valid(_seat) and c.mode == Cat.Mode.RIDE and c.stunt.on == _seat


func _tick_sack(dt: float) -> void:
	if not is_instance_valid(n.sack): return
	if not is_instance_valid(_seat):
		_seat = SackSeat.new()
		_seat.name = "Seat"
		_seat.jokes = self
		n.sack.add_child(_seat)
		_seat.position = Vector3(0.0, 0.50, 0.0)
	var c := _cat()
	if not is_instance_valid(_wall):
		_wall = Kit.solid(n.sack, Vector3(0.50, 0.46, 0.50), Vector3(0.0, 0.23, 0.0), &"fabric", null, 0)
	_wall.collision_layer = 0 if n._on_back or in_sack() or Vector2(c.global_position.x - n.sack.global_position.x, c.global_position.z - n.sack.global_position.z).length() < 0.42 and c.global_position.y < 0.40 else World.L_FURNITURE | World.L_CAMERA          # never closes around a cat
	if in_sack():
		if not n._on_back: return
		if not _said_heavy:
			_said_heavy = true
			_spill = 2.0
			n.he.say("Hnng. Heavy this year.")
			Toys.trick(&"sack", "Passenger", 40, _seat.global_position)
			Bus.moment.emit(0.6, _seat.global_position)
		var eye := c.camera
		if eye and eye._quiet > 1.2:             # behind him: from there one sees both ends of the joke
			eye.yaw = lerp_angle(eye.yaw, n.he.yaw - 0.85, 1.0 - exp(-2.2 * dt))
			eye.pitch = lerpf(eye.pitch, 0.12, 1.0 - exp(-2.2 * dt))
		_spill -= dt
		if _spill < 0.0 and _lost < 6 and n.he.speed > 0.1:
			_spill = randf_range(1.4, 2.4)
			_lost += 1
			var p := Props.make(TOYS.pick_random(), Transform3D(Basis(), n.sack.global_transform * Vector3(0.24, 0.60, 0.1)), {}, false)
			if p:
				p.touch(&"")
				p.linear_velocity = Vector3(randf_range(-0.6, 0.6), 0.9, randf_range(-0.6, 0.6))
				_spilled.append(p)
				if not n.todo.has(&"tidy"): n.todo.insert(mini(1, n.todo.size()), &"tidy")
		return
	if _rest > 0.0 or c.mode not in [Cat.Mode.GROUND, Cat.Mode.LEAP, Cat.Mode.FALL] or c.velocity.y > 0.6: return
	var at := c.global_position - n.sack.global_transform * Vector3(0.0, 0.56, 0.0)
	if Vector2(at.x, at.z).length() < 0.30 and absf(at.y) < 0.24:
		_rest = 0.5
		_said_heavy = false
		Sfx.play(&"sack_drop", _seat.global_position, -4.0, 1.4)
		c.ride(_seat, Transform3D(Basis(Vector3.UP, PI), Vector3.ZERO), &"sit")


func _get_out(v: Vector3) -> void: if in_sack(): _cat().stunt.get_off(v if v != Vector3.ZERO else Vector3.UP * 2.6, &"")


## His hand goes into the sack and comes out with something that is warm.
func instead_of_present(r: int) -> bool:
	if not in_sack(): return true
	n.he.look(_cat())
	n.he.mood(&"oh")
	if not await n.step(1.1, r): return false
	n.he.say("That is no train.")
	if not await n.step(1.3, r): return false
	_get_out(n.he.global_basis.x * -1.6 + Vector3.UP * 2.8)
	_rest = 3.0
	Toys.trick(&"sack", "Not a train", 20, n.sack.global_position)
	return await n.step(0.8, r)


## On his way he has lost toys. He picks them up, at most four, and a cat that takes the next one away has understood the game.
func tidy(r: int) -> bool:
	var he := n.he
	he.my().stunt = &"back"
	for i in 4:
		_spilled.assign(_spilled.filter(func(p: Variant) -> bool: return is_instance_valid(p) and not p.is_broken and not p.carried and p.global_position.y < 0.15))
		if _spilled.is_empty(): break
		_spilled.sort_custom(func(a: Prop, b: Prop) -> bool: return a.global_position.distance_to(he.global_position) < b.global_position.distance_to(he.global_position))
		var p := _spilled[0]
		he.look(p)
		if i == 0: he.say("Oh. The toys.")
		if not await n.order(he.go_to.bind(n._beside(p.global_position, 0.42), &"tiptoe"), r, 15.0) and not n._may(r): return false
		if not is_instance_valid(p) or p.carried or Vector2(p.global_position.x - he.global_position.x, p.global_position.z - he.global_position.z).length() > 0.9:
			if is_instance_valid(p) and p.carried:
				he.look(_cat())
				he.say("That is for a child in Oslo.")
				if not await n.step(1.4, r): return false
			_spilled.erase(p)
			continue
		he.my().stunt = &""
		he.crouch(50.0, 0.5)
		he.reach("l", p, &"down")
		if not await n.step(0.75, r): return false
		if is_instance_valid(p) and not p.carried and p.global_position.distance_to(he.motion.hand_at(0)) < 0.7:
			Secrets.away(p)
			Sfx.play(&"cloth", he.motion.hand_at(0), -4.0)
		_spilled.erase(p)
		he.reach("l", he.global_transform * Vector3(-0.24, 0.92, -0.18), &"side")
		he.crouch(0.0, 0.0)
		if not await n.step(0.6, r): return false
		he.let_go("l")
	_spilled.clear()
	he.look(null)
	return n._may(r)


# =====================================================================  biscuit and milk

func snack(r: int) -> bool:
	var he := n.he
	he.my().stunt = &"back"
	var to := VisitorSnack.TABLE + Vector3(-0.30, 0.0, 0.10)
	if not await n.order(he.go_to.bind(n._beside(to, 0.62), &"tiptoe"), r, 25.0) and not n._may(r): return false
	he.my().stunt = &""
	he.look(VisitorSnack.biscuit_at())
	if VisitorSnack.biscuit():
		he.say("Oh! For me.")
		if not await n.step(0.8, r): return false
		for i in 2:
			if not VisitorSnack.biscuit(): break
			he.reach("l", VisitorSnack.biscuit_at(), &"down")
			if not await n.step(0.7, r): return false
			var b := VisitorSnack._first()
			if b == null: break                      # a cat was faster
			he.hands.grab(0, b)
			he.reach("l", he.mouth, &"up")
			if not await n.step(0.75, r):
				if is_instance_valid(he) and he.held("l") == b: he.hands.let_fall(0)
				return false
			if he.held("l") == b: he.hands.let_fall(0)
			Grains.burst(&"crumbs", he.mouth.global_position, 10, 0.4)
			Secrets.away(b)
			Sfx.play(&"crunch", he.mouth.global_position, 0.0, 0.85)
			he.let_go("l")
			if not await n.step(0.6, r): return false
		he.say("Mmmm.", &"happy")
		if not await n.step(0.9, r): return false
	else: await _nothing(r)
	if not n._may(r): return false
	return await _milk(r)


func _milk(r: int) -> bool:
	var he := n.he
	var g := VisitorSnack.glass
	if not is_instance_valid(g) or g.is_broken or g.carried or absf(g.global_position.y - VisitorSnack.high()) > 0.05 or g.global_basis.y.y < 0.9: return true
	he.look(g)
	he.reach("l", g.center(), &"side")
	if not await n.step(0.7, r): return false
	if not is_instance_valid(g) or g.carried: return true
	var home := g.global_transform
	he.hands.grab(0, g)
	he.reach("l", he.mouth, &"side")
	var drank := await n.step(0.8, r)
	if drank:
		Sfx.play(&"lap", he.mouth.global_position, 2.0, 0.6)
		g.empty()
		drank = await n.step(0.9, r)
	if not drank:                                # a glass that nobody lets go would hang in the air for ever
		if is_instance_valid(he) and he.held("l") == g: he.hands.let_fall(0)
		return false
	var ok: bool = await n.order(he.put_down.bind("l", home), r, 6.0)
	if not ok and is_instance_valid(he) and he.held("l") == g: he.hands.let_fall(0)
	return n._may(r)


## An empty plate. He looks at it for two seconds, and then he looks at the cat for two seconds.
func _nothing(r: int) -> void:
	ate += 1
	var he := n.he
	n._quiet_music(5.0)
	he.look(VisitorSnack.TABLE + Vector3(-0.24, VisitorSnack.high(), 0.16))
	if not await n.step(2.0, r): return
	he.look(_cat())
	he.mood(&"angry")
	if not await n.step(2.0, r): return
	he.say("Hm.")
	Toys.trick(&"shh", "Crumbs on your chin", 20, he.global_position + Vector3.UP * 1.5)
	if not await n.step(1.0, r): return
	he.look(null)
	he.mood(&"rest")


# =====================================================================  the list

func read_list(r: int) -> bool:
	var he := n.he
	he.my().stunt = &""
	var to := Vector3(-3.70, 0.0, 3.40)
	if n.he.map and not n.he.map.can_stand(to): to = n._beside(to, 0.3).origin
	if not await n.order(he.go_to.bind(Transform3D(Basis(Vector3.UP, -PI * 0.5), to), &"tiptoe"), r, 20.0) and not n._may(r): return false
	he.reach("l", he.global_transform * Vector3(-0.22, 0.95, -0.15), &"side")
	if not await n.step(0.5, r): return false
	var hold := Node3D.new()
	hold.name = "ListHand"
	he.add_child(hold)
	hold.position = Vector3(-0.10, 1.26, -0.40)
	he.reach("l", hold, &"side")
	he.grip("l", 0.7)
	list = VisitorList.new()
	World.stage.add_child(list)
	var way := he.global_basis * Vector3(0.15, 0.0, -1.0)
	Sfx.play(&"paper", he.global_position + Vector3.UP, 2.0, 0.7)
	var long := 0.9
	var from := n._time
	while n._time - from < long:
		if is_instance_valid(list): list.unroll(he.motion.hand_at(0), way, smoothstep(0.0, 1.0, (n._time - from) / long))
		if not await n.step(0.03, r): return false
	he.look(hold)
	if not await n.step(1.4, r): return false
	he.say("Ada. Ben. SMOKEY... SMOKEY?")
	if not await n.step(2.0, r): return false
	he.look(_cat())
	he.mood(&"angry" if not was_good() else &"rest")
	if not await n.step(1.4, r): return false
	he.look(null)
	return true


func _tick_list() -> void:
	if not is_instance_valid(list) or torn: return
	if n.stage != &"work": drop_list()


func drop_list() -> void:
	if is_instance_valid(list): list.queue_free()
	list = null
	if is_instance_valid(n.he):
		var hold := n.he.get_node_or_null(^"ListHand")
		if hold:
			hold.queue_free()
			n.he.let_go("l")
			n.he.grip("l", -1.0)


## The end of the list. It runs well.
class ListGrip extends CatGrips.Grip:
	var trail: PaperTrail
	func begin(b: CatBite) -> void:
		super(b)
		trail = PaperTrail.begin((body as VisitorList).foot, at())
		body = trail
		b.what = trail                           # his end of the list may go, this end belongs to the cat
		Sfx.play(&"paper", at())
		if VisitorNight.now: VisitorNight.now.jokes.tear.call_deferred()
	func at() -> Vector3: return bite.mouth_at() if bite else (body as VisitorList).foot
	func at_now() -> Vector3:
		var m := bite.cat.get_node_or_null(^"Motion") as CatMotion
		return m.mouth().origin if m else at()
	func tick(_dt: float) -> void:
		if not is_instance_valid(trail) or trail.long > 12.0:
			bite.let_go(&"gone")
			return
		trail.follow(at_now())
	func end(_why: StringName) -> void: if is_instance_valid(trail): trail.drop()
	func give(_n: Vector3) -> float: return 20.0
	func is_heavy() -> bool: return false
	func is_soft() -> bool: return true
	func words() -> String: return "The list"
	func surf() -> StringName: return &"paper"


func tear() -> void:
	if torn or not is_instance_valid(n.he): return
	torn = true
	Toys.trick(&"list", "All the names", 40, n.he.global_position + Vector3.UP)
	n.he.look(_cat())
	n.he.mood(&"oh")
	n.he.hold_up(2.0)
	n.he.say("That is... I need that. Until six.")


# =====================================================================  what he leaves for the cat

## He looks at the list, at the cat, at the room.
func give(r: int) -> bool:
	var he := n.he
	var good := was_good()
	var c := _cat()
	he.look(c)
	if is_instance_valid(list) and not torn:
		he.look(he.get_node_or_null(^"ListHand") as Node3D)
		if not await n.step(1.0, r): return false
		if good:
			he.reach("r", he.motion.hand_at(0) + he.global_basis * Vector3(0.06, -0.10, 0.02), &"side")
			if not await n.step(0.5, r): return false
			Sfx.play(&"pen", he.motion.hand_at(1), 0.0)
			list.strike_out()
			if not await n.step(0.7, r): return false
			he.let_go("r")
	drop_list()
	he.say("Hm. You know what? Good." if good else "Hm. You know what you did.")
	he.look(c)
	if not await n.step(1.4, r): return false
	var at := he.global_transform * Vector3(0.12, 0.0, -0.62)
	at.y = 0.0
	he.reach("r", at + Vector3.UP * 0.14, &"down")
	he.crouch(55.0, 0.6)
	if not await n.step(0.9, r):
		lay_gift("hat" if good else "coal", at)
		return false
	lay_gift("hat" if good else "coal", at)
	Bus.moment.emit(0.7, at)
	Sfx.play(&"sack_drop", at, -12.0, 1.8)
	he.let_go("r")
	await n.order(he.crouch.bind(0.0, 0.0), r, 3.0)
	return n._may(r)


func lay_gift(what: String, at: Vector3) -> void:
	if is_instance_valid(gift): Secrets.away(gift)
	gift_done = true
	gift_kind = what
	gift = VisitorThings.present(Transform3D(Basis(Vector3.UP, 0.4), at), 3) if what == "hat" else VisitorThings.coal(Transform3D(Basis(), at + Vector3.UP * 0.035))
	gift.who = &""
	gift.who_time = -100.0


## Paper flies, and the cat has a red cap with a bobble. It can wear it from now on.
func _open() -> void:
	var at := gift.global_position
	gift_kind = ""
	dressed = true
	if _cat().holding == gift: (_cat().get_node(^"Mouth") as CatMouth).drop()
	Secrets.away(gift)
	gift = null
	Sfx.play(&"paper", at, 6.0)
	Grains.toss(&"confetti", at + Vector3.UP * 0.05, Vector3.UP * 1.3, 40, 0.10, Color(0.18, 0.24, 0.42))
	var s := World.sim as Sim
	if s:
		if not s.unlocked.has("hat"): s.unlocked.append("hat")
		s.wear.head = "hat"
		s.dress()
		var hud: Variant = World.ui.get("hud") if World.ui else null
		if hud and hud.get("_news") is Array: hud._news.append(["For you", "a cap like his. It fits"])          # not from Robin
	else: Gifts.dress(&"none", &"hat")
	_cat().acts.stop()
	Toys.trick(&"cap", "One of your own", 50, at)
	Bus.moment.emit(0.8, at)


# =====================================================================  static, the red dot and a cucumber

func _tick_shocks() -> void:
	if _shocks > 0.0: return
	var he := n.he
	var here := he.global_position
	if Charms.me:
		var z: Charm = Charms.me.all.get(&"static")
		if z and z.on and _cat().global_position.distance_to(here) < 1.9:
			_shocks = 12.0
			he.look_of().frizz(6.0)
			he.my().fear = 1.0
			he.hold_up(1.2)
			he.say("Oooh. That tickles.")
			Toys.trick(&"shh", "A beard like a dandelion", 30, here + Vector3.UP * 1.7)
			return
	for p in Props.near(here + Vector3.UP * 0.1, 1.5):
		if p.kind != &"cucumber" or p.is_broken: continue
		_shocks = 25.0
		he.look(p)
		he.my().fear = 1.0
		he.hold_up(2.2)
		he.mood(&"oh")
		he.say("AAH!", &"surprised")
		he.get_tree().create_timer(0.7, false).timeout.connect(func() -> void:
			if is_instance_valid(he) and he == n.he: n._shh("Shh. Me too. Shh.", n._run, 1.0))
		Toys.trick(&"shh", "He shushed himself", 30, here + Vector3.UP * 1.7)
		return


## The dot. He knows that he should not.
func wants_dot() -> bool: return _dot <= 0.0 and _spot() != Vector3.INF


func _spot() -> Vector3:
	if Charms.me == null: return Vector3.INF
	var d: Charm = Charms.me.all.get(&"dot")
	return d.get(&"spot") if d and d.on and (d.get(&"spot") as Vector3).distance_to(n.he.global_position) < 5.0 else Vector3.INF


func dot(r: int) -> bool:
	var he := n.he
	_dot = 40.0
	he.hold_up(0.1)
	he.say("Ooh.")
	he.my().stunt = &"reach_out"
	he.pace = 1.5
	Toys.trick(&"shh", "Him too", 30, he.global_position + Vector3.UP * 1.6)
	n.free_hands()
	var last := Vector3.INF
	for i in 16:
		var s := _spot()
		if s == Vector3.INF: break
		he.look(s)
		if last.distance_to(s) > 0.35 or not he.busy():
			last = s
			he.go_to(n._beside(s, 0.45), &"tiptoe")
		if not await n.step(0.5, r): break
	if r != n._run or not is_instance_valid(n.he): return false
	he.pace = 1.0
	he.stop()
	he.my().stunt = &""
	he.look(null)
	he.say("I am at work.")
	return await n.step(0.8, r)


# =====================================================================  in the life of the cat

func pack() -> Dictionary:
	var d := {}
	if gift_kind != "" and is_instance_valid(gift): d.gift = [gift_kind, gift.global_position.x, gift.global_position.y, gift.global_position.z]
	elif n.is_on() and not gift_done and n.stage not in [&"sky", &"stuck", &"out"]: d.gift = [what_gift(), GIFT_SPOT.x, GIFT_SPOT.y, GIFT_SPOT.z]
	if is_instance_valid(cap): d.cap = [cap.global_position.x, cap.global_position.y, cap.global_position.z]          # he went home without it
	return d


func unpack(v: Variant) -> void:
	if is_instance_valid(gift): Secrets.away(gift)
	gift = null
	gift_kind = ""
	if is_instance_valid(cap): Secrets.away(cap)
	cap = null
	thief = false
	if not v is Dictionary: return
	var g: Variant = v.get("gift")
	if g is Array and g.size() == 4: lay_gift(String(g[0]), Vector3(g[1], g[2], g[3]))
	var c: Variant = v.get("cap")
	if c is Array and c.size() == 3: cap = VisitorThings.cap(Transform3D(Basis(), Vector3(c[0], c[1], c[2])))
