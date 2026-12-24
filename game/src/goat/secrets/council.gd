class_name Council
extends Node
## Five gifts on the wool of the living room at night (22 to 5 o'clock): something that shines, something soft, something stolen, something that rolls, something to eat. Each one that counts is answered at once with
## a short purr out of the dark and a ring in the wool. With the fifth one the lamps go down, eyes open all around, and the council decides. Until sunrise every point of the day counts twice, the cat wears a crown,
## and Robin bows.
##   Council.now.gifts() -> {idea: Prop}   convene()   is_on()   crowned   hint(): a line for the diary

const IDEAS := {
	"shines": [&"coin", &"keys", &"bell", &"spoon", &"bauble", &"tree_star", &"snow_globe", &"wine_glass", &"spring", &"catnip_tin"],
	"soft": [&"toy_mouse", &"sock", &"yarn_ball", &"feather", &"glove", &"hair_tie", &"sponge", &"catnip_bag", &"slipper", &"hat", &"scarf", &"cushion", &"hand_towel"],
	"stolen": [&"glasses", &"keys", &"letter", &"toothbrush", &"comb", &"hand_cream", &"lip_balm", &"nail_polish", &"pen", &"phone", &"remote", &"sticky_notes", &"sock", &"slipper", &"tape"],
	"rolls": [&"ball", &"bouncy_ball", &"pen", &"lip_balm", &"bauble", &"apple", &"orange", &"tape", &"dice", &"paper_roll", &"egg", &"bottle"],
	"eats": [&"bread", &"cucumber", &"apple", &"orange", &"egg", &"roast_chicken", &"chicken_bones", &"milk_carton", &"cereal_box"],
}
const WHO := &"council"
const LONG := 21.0
const NEAR := 0.16               ## gifts must lie this far from each other
const RING := 0.80
const EYE := 1.9                 ## bigger than life, else nobody sees them from the middle of the room
const HINT := ["The old cats say: five gifts on the wool, at night. One that shines, one that is soft, one that is stolen, one that rolls, one that can be eaten. Then they come."]

static var now: Council

var crowned := false             ## until sunrise
var held := 0                    ## councils so far
var _day_of := -1
var _t := -1.0                   ## seconds since it began, -1 = no council
var _given := {}                 ## idea -> thing that was answered
var _look := 0.0
var _rug: LivingRug
var _things: Array[Prop] = []
var _from: Array[Transform3D] = []
var _eyes: Array[Node3D] = []
var _glow: MeshInstance3D
var _purr := -1
var _moon: Node3D
var _words := 0
var _moonlight := 0.0            ## seconds that the moon stays on the wool afterwards


static func steps() -> Array:
	return [{"at": 750, "name": "Inviting the old cats", "run": func() -> void:
		if World.cat == null or World.props == null or Secrets.me == null or World.house == null: return
		var rug := World.house.find_child("Rug", true, false) as LivingRug
		if rug == null: return
		HumanMind.add_scene(&"council_bow", bow_scene)
		HumanMind.add_scene(&"council_visit", visit_scene)
		var c := Council.new()
		c._rug = rug
		Secrets.me.add_child(c)}]


func _init() -> void:
	name = "Council"
	now = self


func _ready() -> void:
	process_physics_priority = 24
	Bus.spells_end.connect(func(_why: StringName) -> void: _break_off())
	Bus.morning.connect(func(_d: int) -> void: _dethrone())
	Bus.cat_meowed.connect(_on_meow)
	Secrets.keep("council", self)
	_make()


func _exit_tree() -> void:
	if now == self: now = null


func is_on() -> bool: return _t >= 0.0


## A sentence for the diary, from the third bell or the third night on, until it was found.
static func hint() -> String:
	if now == null or Secrets.me == null or Secrets.me.found.has("council"): return ""
	var bells: Array = Tricks.count_of("charms")
	if (World.clock.day if World.clock else 1) >= 3 or not bells.is_empty() and int(bells[0]) >= 3: return HINT[0]
	return ""


static func is_night() -> bool:
	var h: float = World.clock.hour if World.clock else 12.0
	return h >= 22.0 or h < 5.0


# =====================================================================  the gifts

func _on_wool(p: Prop) -> bool:
	var q := _rug.global_transform.affine_inverse() * p.center()
	return absf(q.x) < LivingRug.SIZE.x * 0.5 + 0.03 and absf(q.z) < LivingRug.SIZE.y * 0.5 + 0.03 and q.y > -0.01 and q.y < 0.24


## Which thing stands for which idea. Everything that was found is used, also when one thing could be two ideas.
func gifts() -> Dictionary:
	var list: Array[Prop] = []
	for p in Props.near(_rug.global_position, 1.9):
		if p.carried or p.is_broken or not _on_wool(p): continue
		if list.any(func(o: Prop) -> bool: return o.center().distance_to(p.center()) < NEAR and o.kind == p.kind): continue          # a heap of ducks is one gift
		list.append(p)
	var of := {}                                     # thing -> idea
	for idea: String in IDEAS: _give(idea, list, of, {})
	var out := {}
	for p: Prop in of: out[of[p]] = p
	return out


## Finds a thing for an idea, and moves others to a second idea when that helps.
func _give(idea: String, list: Array[Prop], of: Dictionary, tried: Dictionary) -> bool:
	for p in list:
		if tried.has(p) or not p.kind in IDEAS[idea]: continue
		tried[p] = true
		if not of.has(p) or _give(of[p], list, of, tried):
			of[p] = idea
			return true
	return false


func _physics_process(dt: float) -> void:
	if _t >= 0.0:
		_hold(dt)
		return
	if _moonlight > 0.0:
		_moonlight -= dt
		if _moonlight <= 0.0 and World.light and _t < 0.0:
			World.light.switch(WHO, false)
			World.light.mood(WHO, Color.WHITE, 0.0, 0.0)
	_look -= dt
	if _look > 0.0: return
	_look = 0.4
	if crowned and World.clock and not is_night() and World.clock.hour > 6.5: _dethrone()
	if World.state != &"playing" or not is_night() or _day_of == _night(): return
	var cat := World.cat as Cat
	if cat.global_position.distance_to(_rug.global_position) > 4.0:
		return
	var g := gifts()
	for idea: String in _given.keys(): if not g.has(idea): _given.erase(idea)
	for idea: String in g:
		if _given.has(idea): continue
		_given[idea] = g[idea]
		_answer(g[idea], _given.size())
	if _given.size() == IDEAS.size() and cat.holding == null: convene()


## The night belongs to the day before it.
func _night() -> int: return (World.clock.day - (1 if World.clock.hour < 12.0 else 0)) if World.clock else 0


## Yes. This one.
func _answer(p: Prop, many: int) -> void:
	var at := p.center()
	for i in 14: _rug.stamp(at + Vector3(cos(i * TAU / 14.0), 0, sin(i * TAU / 14.0)) * 0.105, 0.024, 1.0)
	var far := _rug.global_position + Vector3(cos(many * 2.2), 0.1, sin(many * 2.2)) * 2.0
	Sfx.play(&"purr_deep", far, 8.0, 0.8)
	var h := Sfx.loop_at(&"purr_deep", far, 12.0, 0.75 + many * 0.04)
	get_tree().create_timer(1.1, false).timeout.connect(func() -> void: Sfx.stop(h, 0.4))
	Sfx.note("vibes", [62, 65, 69, 72, 74][clampi(many - 1, 0, 4)], at, 2.0)


# =====================================================================  the council

func _make() -> void:
	# a ring of light on the wool, and eight pairs of eyes. Both are drawn once now and then wait
	var k := Kit.new()
	var ring := []
	for i in 65: ring.append(Vector3(cos(i * TAU / 64.0) * RING, 0.034, sin(i * TAU / 64.0) * RING))
	k.tube(ring, 0.0045, Kit.HERE, Fixtures.glow_mat(Color(1.0, 0.78, 0.36)), true, 0, 6)
	for i in 5:
		var a := i * TAU / 5.0
		var b := (i + 2) * TAU / 5.0
		k.tube([Vector3(cos(a) * RING, 0.034, sin(a) * RING), Vector3(cos(b) * RING, 0.034, sin(b) * RING)], 0.0022, Kit.HERE, Fixtures.glow_mat(Color(1.0, 0.78, 0.36)), false, 0, 5)
	_glow = k.build(_rug, "Circle", Kit.HERE, false)
	_glow.visible = false
	_moon = Node3D.new()                             # what falls onto the wool from nowhere. It throws no shadow
	_rug.add_child(_moon)
	if World.light:
		World.light.add_lamp(WHO, _moon, Color(0.86, 0.86, 1.0), 0.42, 4.5, Vector3(0, 1.75, 0))
		(World.light.lamps[WHO].light as Light3D).shadow_enabled = false
		(World.light.lamps[WHO].light as Light3D).light_specular = 0.2
	for i in 8:
		var e := Node3D.new()
		World.stage.add_child(e)
		var q := Kit.new()
		var light := Fixtures.glow_mat([Color(0.62, 1.0, 0.30), Color(1.0, 0.80, 0.22), Color(0.45, 0.95, 0.75)][i % 3])
		for s: float in [-1.0, 1.0]:
			q.sphere(Vector3(0.0125, 0.0105, 0.004), Vector3(s * 0.024, 0, 0), light, 14)
			q.sphere(Vector3(0.0022, 0.0090, 0.0050), Vector3(s * 0.024, 0, -0.0006), Mats.plain(Color(0.004, 0.004, 0.004), 0.6), 10)
		q.build(e, "Eyes", Kit.HERE, false)
		e.visible = false
		_eyes.append(e)


func convene() -> void:
	var g := gifts()
	if is_on() or g.size() < IDEAS.size(): return
	var cat := World.cat as Cat
	if not cat.float_on({"who": WHO, "kind": &"hang", "height": 0.95, "speed": 0.15, "rise": 0.32, "pose": &"sit", "on_key": func(_k: StringName) -> bool: return true, "on_end": _cat_gone}): return
	_t = 0.0
	_words = 0
	_day_of = _night()
	held += 1
	_things.clear()
	_from.clear()
	for idea: String in IDEAS:
		var p: Prop = g[idea]
		if not p.claim(WHO): continue
		p.freeze_mode = RigidBody3D.FREEZE_MODE_KINEMATIC
		p.freeze = true
		_things.append(p)
		_from.append(p.global_transform)
	_glow.visible = true
	_purr = Sfx.loop_at(&"crowd_purr" if Sfx.find(&"crowd_purr") != &"" else &"purr_deep", _rug.global_position + Vector3.UP * 0.3, 4.0)
	_lamps(false)
	Toys.sound(&"gong", &"church_bell", _rug.global_position + Vector3.UP, 6.0)
	var n := 0
	for i in 8:
		var a := (i + 0.35) * TAU / 8.0
		var way := Vector3(cos(a), 0, sin(a))
		var from := _rug.global_position + Vector3.UP * 0.75
		var to := from + way * (2.3 + 0.3 * (i % 3))
		var h := World.ray(from, to)
		var at: Vector3 = to if h.is_empty() else (h.position as Vector3) - way * 0.10
		var low := World.ray(Vector3(at.x, 1.3, at.z), Vector3(at.x, -0.1, at.z))
		at.y = (float((low.position as Vector3).y) if not low.is_empty() else 0.0) + 0.24
		_eyes[i].global_position = at
		_eyes[i].look_at(_rug.global_position + Vector3.UP * 0.7)
		_eyes[i].reset_physics_interpolation()
		_eyes[i].scale = Vector3(EYE, 0.02, EYE)
		_eyes[i].visible = true
		n += 1


func _hold(dt: float) -> void:
	_t += dt
	var up := smoothstep(1.0, 4.5, _t) * smoothstep(LONG, LONG - 3.5, _t)
	for i in _things.size():
		var p := _things[i]
		if not is_instance_valid(p) or p.is_broken or p.claimed_by != WHO: continue
		var f := _from[i]
		var off := f.origin - _rug.global_position
		var a := atan2(off.z, off.x) + maxf(_t - 1.0, 0.0) * 0.42 * up
		var r := lerpf(Vector2(off.x, off.z).length(), RING, up)
		var at := _rug.global_position + Vector3(cos(a) * r, lerpf(off.y, 0.95 + 0.10 * sin(_t * 1.3 + i * 1.3), up), sin(a) * r)
		p.global_transform = Transform3D(Basis(Vector3.UP, _t * 1.1 * up) * f.basis, at)
	_glow.set_instance_shader_parameter(&"on", smoothstep(0.5, 3.0, _t) * smoothstep(LONG + 1.0, LONG - 2.0, _t) * (0.40 + 0.08 * sin(_t * 1.7)))
	if World.light: World.light.switch(WHO, true, maxf(snappedf(smoothstep(0.3, 4.0, _t) * smoothstep(LONG + 0.4, LONG - 2.5, _t), 0.02), 0.02))
	for i in _eyes.size():
		var born := 3.2 + i * 0.42
		var open := smoothstep(born, born + 0.35, _t) * smoothstep(LONG - 1.4 + i * 0.12, LONG - 1.7 + i * 0.12, _t)
		var blink := absf(sin(_t * 0.55 + i * 1.7))
		open *= smoothstep(0.02, 0.07, blink)
		_eyes[i].scale.y = maxf(open * EYE, 0.02)
		var m := _eyes[i].get_child(0) as MeshInstance3D
		m.visible = open > 0.03
		m.set_instance_shader_parameter(&"on", open * 2.4)          # they shine through the dark tint of the room
	var cat := World.cat as Cat
	if _words == 0 and _t > 8.0:
		_words = 1
		_crown(true)
		Toys.sound(&"gong", &"church_bell", cat.global_position, 2.0, 1.3)
	elif _words == 1 and _t > 9.5:
		_words = 2
		for i in 2: Voice.say("the council has decided." if i == 0 else "the council has decided", &"calm", _eyes[i * 3], 4.0, {"size": 0.80 + i * 0.1, "base": 88.0 + i * 41.0, "room": 0.6, "throat": {"vib": 0.0}})
		Bus.human_said.emit("The council has decided.", &"calm", _rug.global_position)
	elif _words == 2 and _t > 13.0:
		_words = 3
		for i in 2: Voice.say("YOU are allowed EVERYTHING", &"calm", _eyes[i * 3 + 1], 4.0, {"size": 0.80 + i * 0.1, "base": 88.0 + i * 41.0, "room": 0.6, "throat": {"vib": 0.0}})
		Bus.human_said.emit("You are allowed everything.", &"calm", _rug.global_position)
		Secrets.find("council", cat.global_position)
		Toys.trick(&"council", "The council of cats", 200, cat.global_position)
	if not cat.floating.how.is_empty() and _t < LONG - 4.0:          # into the middle, also from under the sofa
		var way := (_rug.global_position - cat.global_position) * Vector3(1, 0, 1)
		cat.floating.v += way.limit_length(0.6) * 1.6 * dt
	if _t > LONG - 4.0 and not cat.floating.how.is_empty(): cat.floating.how.height = 0.0
	if _t > LONG + 0.6: _over()


## Put down, thrown, picked up: without the cat there is no council. What has been decided stays.
func _cat_gone() -> void: if _t >= 0.0 and _t < LONG: _break_off()


func _break_off() -> void:
	if _t < 0.0: return
	if _words < 3: _day_of = -1                      # nothing was decided, so they may be asked again
	if _words < 3 and crowned: _crown(false)
	_over()


func _over() -> void:
	_t = -1.0
	_given.clear()
	_look = 3.0
	for i in _things.size():
		var p := _things[i]
		if not is_instance_valid(p) or p.claimed_by != WHO: continue
		p.unclaim(WHO)
		p.start_again()
	_things.clear()
	_glow.visible = false
	for e in _eyes: e.visible = false
	Sfx.stop(_purr, 0.8)
	_purr = -1
	_lamps(true)
	var cat := World.cat as Cat
	if not cat.floating.how.is_empty() and cat.floating.how.get("who") == WHO: cat.float_off()
	var r := World.human as Human
	if crowned and r and r.mind:
		r.mind.want(&"council_visit", HumanMind.STARE, null, 12.0)          # before everything that lies about
		_moonlight = 50.0                        # so that one sees who comes, and what they do
		World.light.switch(WHO, true, 0.35)
		World.light.mood(WHO, Color(0.42, 0.50, 0.80), 0.75, 0.0)


## The lamps go down, and the moon has the room for itself. on: as the hour wants it.
func _lamps(on: bool) -> void:
	if World.light: World.light.switch(WHO, false)
	Secrets.dark(WHO, not on)
	if World.light: World.light.mood(WHO, Color.WHITE if on else Color(0.36, 0.44, 0.74), 0.0 if on else 0.8, 0.0)          # dark, or nobody sees the eyes


# =====================================================================  until sunrise

func _crown(on: bool) -> void:
	crowned = on
	var sim := World.sim as Sim
	if sim: sim.mischief.twice = on
	if on: Gifts.dress(StringName(sim.wear.collar) if sim else &"red", &"crown")
	elif sim: sim.dress()
	else: Gifts.dress(&"red", &"none")


func _dethrone() -> void:
	if crowned: _crown(false)


func _on_meow(_kind: StringName, at: Vector3) -> void:
	var r := World.human as Human
	if not crowned or is_on() or r == null or r.mind == null or r.motion.face.asleep: return
	if r.global_position.distance_to(at) < 5.0 and r.sees(World.cat) and r.mind.cool(&"council_bow", 7.0): r.mind.want(&"council_bow", HumanMind.STERN, World.cat, 2.0)


static func bow_scene(s: MindScene) -> void:
	s.most = 9.0
	s.human.stop()
	s.look(World.cat)
	await s.face(World.cat.global_position)
	await _bow(s)


static func _bow(s: MindScene) -> void:
	if s.human.motion.posture != &"stand": return
	await s.order(s.human.crouch.bind(44.0, 0.12), 2.5)
	await s.wait(0.7)
	await s.order(s.human.crouch.bind(0.0, 0.0), 2.5)


## In pyjamas, because of the light under the door. Bows, says nothing, goes back to bed.
static func visit_scene(s: MindScene) -> void:
	s.most = 60.0
	s.human.sleep(false)
	await s.wait(1.5)
	var c := World.cat
	if s.over or c == null: return
	var hall := Vector3(0.6, 0.0, 0.9)           # the way from the bed is long, and nobody sees it
	if s.human.global_position.distance_to(c.global_position) > 5.0 and s.mind.unseen(s.human.global_position) and s.mind.unseen(hall): s.human.teleport(hall, PI * 0.5)
	if not await s.near(c.global_position, 1.5) and not await s.near(now._rug.global_position if now else c.global_position, 1.6): return
	if s.over: return
	s.look(c)
	s.mood(&"oh")
	await s.wait(1.4)
	await _bow(s)
	s.look(null)
	await s.wait(0.3)
	if now: now._moonlight = 6.0


func pack() -> Dictionary: return {"night": _day_of, "crowned": crowned, "held": held}


func unpack(d: Dictionary) -> void:
	_break_off()
	if _moonlight > 0.0: _moonlight = 0.01
	_given.clear()
	_day_of = int(d.get("night", -1))
	held = int(d.get("held", 0))
	var on: bool = d.get("crowned", false) and _day_of == _night() and (is_night() or World.clock and World.clock.hour < 6.5)
	if on != crowned: _crown(on)
