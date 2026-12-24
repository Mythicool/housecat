class_name OrderShop
extends Node
## The cat orders things. Whoever walks over Robin's keys (desk or laptop) a second time does not find the letter but a shop. The keyboard has three zones and the page a card for each. A front paw chooses the card,
## and staying there (or stepping again) presses the big button until it is green. Less than a minute later the bell rings, and Robin carries in a parcel that they did not order. What is in it: goods.gd
##   left: ducks, balls, confetti     middle: cucumbers, polystyrene     right: balloons, trampoline.     Nothing comes twice before everything was there once: a zone can be sold out for a while.
##   OrderShop.now.order(&"ducks", at)     coming: what is on its way     deliver(what)     used, today, visits

## nr: picture in set_screen.gdshader
const GOODS := {
	&"ducks": {"nr": 1, "words": "39 x rubber duck"}, &"balls": {"nr": 2, "words": "60 x bouncy ball"}, &"confetti": {"nr": 3, "words": "3 x confetti cannon"},
	&"cucumbers": {"nr": 4, "words": "12 x cucumber, large"}, &"chips": {"nr": 5, "words": "only the packing foam"},
	&"balloons": {"nr": 6, "words": "7 x balloon, very gas"}, &"trampoline": {"nr": 7, "words": "1 x trampoline, indoor"},
}
const ZONES := [[&"ducks", &"balls", &"confetti"], [&"cucumbers", &"chips"], [&"balloons", &"trampoline"]]
const MOST := 3                  ## on their way and unopened, together
const WAIT := [45.0, 75.0]       ## seconds from the order to the bell
const OPEN := [7.4, 21.4]        ## hours in which somebody rings
const DOOR := Vector3(1.40, 0.0, 3.55)          ## behind the front door
const PLACES := [Vector3(1.40, 0.0, 2.35), Vector3(1.05, 0.0, 1.85), Vector3(1.75, 0.0, 1.70)]
const LINES := {
	"mail": [["surprised", "Thank you for your order? WHAT order?"], ["worried", "Your parcel is on its way. Is it?"], ["sigh", "Dear customer. Smokey? I am not a customer."]],
	"door": [["surprised", "A parcel? For me? I did NOT order this."], ["worried", "I did not order this. I did NOT order this."], ["sigh", "Again? Who is ordering this?"], ["surprised", "It says: for Smokey. That is a cat."]],
	"password": [["scold", "That is it. I am changing my password."]], "password2": [["happy", "There. Nobody will guess Smokey one two three."]],
}

static var now: OrderShop

var visits := 0                  ## how often a cat came to the keys. The first one belongs to the letter
var used := {}                   ## what has been ordered since everything was there once
var today := 0
var coming: Array[Dictionary] = []          ## {what, left (seconds)}
var parcels: Array[Prop] = []
var pages: Array[Leaflet] = []
var delivered := 0
var _tries := 0
var _again := 0.0
var _said := {}


static func steps() -> Array:
	return [{"at": 742, "name": "Forgetting to log out", "run": func() -> void:
		if TypingCat.now == null and TypingCat.laptop == null or World.props == null or Secrets.me == null: return
		HumanMind.add_scene(&"order_mail", mail)
		HumanMind.add_scene(&"order_parcel", deliver_scene)
		HumanMind.add_scene(&"order_password", password)
		Secrets.me.add_child(OrderShop.new())}]


## The shop on one screen.
class Leaflet:
	const AWAY := 2.5            ## seconds without a paw, then the next one is a new visit
	const HOLD := 1.0            ## seconds that a paw presses the button until it is done
	const STEP := 0.22           ## and so much for each step

	var kb: TypingCat
	var on := false
	var pick := -1
	var fill := 0.0
	var thanks := 0.0            ## seconds that the thank-you stays
	var note := 0.0              ## seconds that the page only says something
	var _away := 99.0
	var _down := [false, false, false, false]
	var _quiet := 0.0
	var _img := Image.create(26, 2, false, Image.FORMAT_R8)
	var _tex: ImageTexture

	func _init(of: TypingCat) -> void:
		kb = of
		_tex = ImageTexture.create_from_image(_img)
		kb._mat.set_shader_parameter("words", _tex)

	## x: -1 .. 1 along the keys. True: the shop has used the step, so it is no letter.
	func paw(i: int, x: float) -> bool:
		_down[i] = true
		var shop := OrderShop.now
		if shop == null: return false
		if _away > AWAY:
			shop.visits += 1
			if shop.visits >= 2: open()
		_away = 0.0
		_quiet = 0.0
		if not on: return false
		if thanks > 0.0 or note > 0.0 or i & 1 == 0 and pick >= 0: return true          # the hind paws come along, the front ones choose
		var z := clampi(int((x + 1.0) * 1.5), 0, 2)
		if z != pick:
			pick = z
			fill = 0.0
			show_card()
		elif goods_of(z) != &"": fill += STEP
		return true

	func lift(i: int) -> void: _down[i] = false

	func goods_of(z: int) -> StringName: return OrderShop.now.next_of(z)

	func open() -> void:
		on = true
		pick = -1
		fill = 0.0
		thanks = 0.0
		note = 0.0
		_tell("goods", Vector3(nr(0), nr(1), nr(2)))
		_tell("shop", 1.0)
		_tell("thanks", 0.0)
		_tell("pick", -1.0)
		_tell("fill", 0.0)
		if OrderShop.now.is_full():
			say("your parcels are coming.", "one paw at a time, please!")
			note = 3.0
		else: say("welcome back, robin!", "what does kitty want?")

	func shut() -> void:
		if not on: return
		on = false
		_tell("shop", 0.0)

	func nr(z: int) -> float:
		var g := goods_of(z)
		return float(GOODS[g].nr) if g != &"" else 0.0

	func show_card() -> void:
		var g := goods_of(pick)
		Sfx.play(&"mouse_click", kb.global_position, 4.0)
		_tell("pick", float(pick))
		_tell("fill", 0.0)
		if g == &"": say("sold out.", "somebody bought it all.")
		else: say(GOODS[g].words, "order? [y]")

	func say(a: String, b: String) -> void:
		_img.fill(Color(0, 0, 0))
		for row in 2:
			var line: String = [a, b][row]
			for k in mini(line.length(), 26): _img.set_pixel(k + (26 - mini(line.length(), 26)) / 2, row, Color8(maxi(TypingCat.LETTERS.find(line[k]), 0), 0, 0))
		_tex.update(_img)

	func _tell(what: String, to: Variant) -> void: kb._mat.set_shader_parameter(what, to)

	## True while the shop has the screen.
	func tick(dt: float) -> bool:
		var paws := _down.has(true)
		_away = 0.0 if paws else _away + dt
		if not on: return false
		_quiet = 0.0 if paws else _quiet + dt
		if thanks > 0.0:
			thanks -= dt
			_tell("thanks", smoothstep(0.0, 0.25, thanks))
			if thanks <= 0.0: shut()
			return true
		if note > 0.0:
			note -= dt
			if note <= 0.0: shut()
			return true
		if _quiet > 14.0:                # nobody buys anything
			shut()
			return true
		if pick < 0 or goods_of(pick) == &"": return true
		if _down[1] or _down[3]: fill += dt / HOLD
		_tell("fill", clampf(fill, 0.0, 1.0))
		if fill >= 1.0:
			var g := goods_of(pick)
			thanks = 3.2
			say("thank you for your order!", GOODS[g].words)
			OrderShop.now.order(g, kb.global_position)
		return true


func _init() -> void:
	name = "Shop"
	now = self


func _ready() -> void:
	for t: TypingCat in [TypingCat.now, TypingCat.laptop]:
		if t == null: continue
		t.page = Leaflet.new(t)
		pages.append(t.page)
	Bus.morning.connect(func(_d: int) -> void: today = 0)
	Bus.state_changed.connect(func(s: StringName) -> void: if s == &"title": for p in pages: p.shut())
	Secrets.keep("order", self)


func _exit_tree() -> void:
	if now == self: now = null
	for p in pages: if is_instance_valid(p.kb): p.kb.page = null


func is_full() -> bool:
	parcels = parcels.filter(func(p: Variant) -> bool: return is_instance_valid(p))
	return coming.size() + parcels.size() >= MOST


## What the card of a zone offers: the first thing that was not there since everything was there. Nothing: sold out.
func next_of(zone: int) -> StringName:
	for g: StringName in ZONES[zone]: if not used.has(g): return g
	return &""


## by_paw: false when somebody else has ordered it: a loudspeaker.
func order(what: StringName, at: Vector3, by_paw := true) -> void:
	used[what] = true
	if used.size() >= GOODS.size(): used.clear()
	if not by_paw:
		coming.append({"what": what, "left": randf_range(WAIT[0], WAIT[1])})
		return
	today += 1
	coming.append({"what": what, "left": randf_range(WAIT[0], WAIT[1])})
	Toys.sound(&"ding", &"robot_chime", at, 0.0, 1.5)
	Bus.mischief.emit(&"order", TypingCat.now, 12, at)
	var r := World.human as Human
	if r == null or r.motion.face.asleep: return
	Sfx.play(&"phone_buzz", r.global_position + Vector3.UP * 0.9, 4.0)
	if r.mind: r.mind.want(&"order_password" if today == 3 else &"order_mail", HumanMind.REACT, null, 6.0)


func _process(dt: float) -> void:
	if World.state != &"playing" or coming.is_empty(): return
	var first: Dictionary = coming[0]
	first.left -= dt * (World.clock.speed if World.clock else 1.0)
	_again -= dt
	if first.left > 0.0 or _again > 0.0: return
	var h: float = World.clock.hour if World.clock else 12.0
	if h < OPEN[0] or h > OPEN[1]: return
	_again = 12.0
	var r := World.human as Human
	if r and r.mind and r.mind.scene and r.mind.scene.id == &"order_parcel": return          # Robin is at the door, so nobody else brings it
	if r and r.mind and not r.motion.face.asleep and _tries < 4:
		_tries += 1
		r.mind.want(&"order_parcel", HumanMind.REACT, null, 10.0)
		return
	Sfx.play(&"doorbell", Vector3(1.4, 1.8, 4.9))          # nobody opens: the postman has a key, all postmen do
	Sfx.play(&"door_front", Vector3(1.4, 1.0, 5.0))
	arrive(DOOR)


## The first parcel that is on its way is in the house now.
func arrive(at: Vector3) -> Prop:
	if coming.is_empty(): return null
	var c: Dictionary = coming.pop_front()
	_tries = 0
	_again = 4.0
	return parcel(c.what, Transform3D(Basis(Vector3.UP, 0.4), at))


func parcel(what: StringName, at: Transform3D) -> Prop:
	delivered += 1
	var p := Props.make(&"parcel", at, {"size": Vector3(0.36, 0.26, 0.30), "title": "parcel for %s" % _cat_name()}, false)
	p.add_child(OrderGoods.Wrap.new(p, what))
	parcels.append(p)
	return p


static func _cat_name() -> String: return str(Cfg.v("game/cat_name"))


# =====================================================================  Robin

static func _line(s: MindScene, which: String) -> float:
	var all: Array = LINES[which]
	var k: int = now._said.get(which, randi()) % all.size() if now else 0
	if now: now._said[which] = k + 1
	return s.human.say(String(all[k][1]).replace("Smokey", _cat_name()), StringName(all[k][0]))


static func mail(s: MindScene) -> void:
	s.most = 14.0
	if s.human.motion.posture == &"stand" and not s.human.hands.holds(1): s.play(&"phone")
	await s.wait(1.1)
	if s.over: return
	s.mood(&"oh")
	await s.wait(_line(s, "mail") + 0.4)
	if not s.over: s.human.stop_play()


static func password(s: MindScene) -> void:
	s.most = 45.0
	await s.wait(0.8)
	if s.over: return
	s.mood(&"angry")
	await s.wait(_line(s, "password"))
	if not await s.use(&"desk", &"hurry") or s.over: return
	var t := TypingCat.now
	if t: s.human.play(&"type", t.global_position)
	for i in 9:
		await s.wait(0.24)
		if s.over: return
		if t: Sfx.play(&"key", t.global_position)
	s.human.stop_play()
	if t and t.page and not t.page.on:
		t.page.open()
		t.page.say("new password: *********", "welcome back, kitty!")
		t.page.note = 5.0
	await s.wait(_line(s, "password2"))


static func deliver_scene(s: MindScene) -> void:
	s.most = 70.0
	var shop := now
	if shop == null or shop.coming.is_empty(): return
	var bell := Vector3(1.4, 1.8, 4.9)
	s.sound(&"doorbell", bell)
	s.look(Vector3(1.4, 1.4, 4.9))
	await s.say(&"bell", false)
	await s.empty_hands()
	if not await s.use(&"front_door", &"hurry") or s.over: return
	var d: Door = s.human.doors.get(&"front")
	if d:
		s.mind.things.block_door(true)
		s.sound(&"door_latch", d.global_position)
		s.human.reach("r", s.mind.day._ahead(0.55, 1.0), &"ahead")
		await s.wait(0.5)
		if s.over:
			s.mind.things.block_door(false)
			return
		d.open_to(34.0, 1.2)
	await s.wait(0.7)
	if not s.over: s.human.let_go("r")
	await s.wait(0.3)
	var box: Prop = null
	if not s.over and is_instance_valid(shop) and not s.human.hands.holds(1):
		box = shop.arrive(DOOR)
	if box:
		box.global_position = s.mind.day._ahead(0.45, 0.85)
		box.carried = true
		box.freeze = true
		s.human.hands.grab(1, box)
		s.human.hands.take_up(1)
	if d:
		await s.wait(0.5)
		d.close()
		s.mind.things.block_door(false)
	if s.over or box == null: return
	s.look(box)
	s.mood(&"oh")
	await s.wait(_line(s, "door") + 0.2)
	if s.over or not is_instance_valid(box) or s.human.held("r") != box: return
	await s.order(s.human.put_down.bind("r", Transform3D(Basis(Vector3.UP, 0.4), _free_place())), 14.0)
	if not s.over and is_instance_valid(box) and s.human.held("r") == box: s.human.drop("r")
	if s.over: return
	s.look(World.cat)
	await s.wait(1.6)


static func _free_place() -> Vector3:
	for p: Vector3 in PLACES:
		if Props.near(p + Vector3.UP * 0.1, 0.35).is_empty() and (World.cat == null or World.cat.global_position.distance_to(p) > 0.4): return p
	return PLACES[0]


# =====================================================================  the save

func pack() -> Dictionary:
	var list := []
	for p in parcels:
		if is_instance_valid(p) and not p.is_queued_for_deletion(): list.append([String(p.get_node(^"Wrap").what), p.global_position.x, p.global_position.z])
	return {"visits": visits, "used": used.keys().map(func(k: StringName) -> String: return String(k)), "today": today, "coming": coming.map(func(c: Dictionary) -> Array: return [String(c.what), c.left]), "here": list}


func unpack(d: Dictionary) -> void:
	for p in parcels: Secrets.away(p)
	parcels.clear()
	for p in pages: p.shut()
	visits = int(d.get("visits", 0))
	today = int(d.get("today", 0))
	_tries = 0
	used = {}
	for k: Variant in d.get("used", []): if GOODS.has(StringName(str(k))): used[StringName(str(k))] = true
	coming = []
	for c: Array in d.get("coming", []): if GOODS.has(StringName(str(c[0]))): coming.append({"what": StringName(str(c[0])), "left": float(c[1])})
	for c: Array in d.get("here", []): if GOODS.has(StringName(str(c[0]))): parcel(StringName(str(c[0])), Transform3D(Basis(Vector3.UP, 0.4), Vector3(float(c[1]), 0.02, float(c[2]))))
