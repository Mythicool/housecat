extends Charm
## Thunder meow. The cat breathes in, and everything loose before it flies away. Doors and cupboards spring open, curtains blow, the tree rattles, glass close by cracks, Robin ducks. And it pushes back:
## on the floor half a metre, in the air upwards, limp through a door.
## use(o): reach, wide (cosine of the half angle), breath (seconds), force, from (Vector3) and way (Vector3): somewhere else than the mouth, push false: the cat stays where it is

signal roared(from: Vector3, way: Vector3)

const REACH := 3.0
const BATH := 4.5                ## it echoes there
const PAUSE := 2.5
const BREATH := 0.35
const MOST := 18
const WIDE := 0.60               ## cosine: 53 degrees to each side
const GLASS := [&"glass", &"wine_glass", &"bauble", &"cotton_jar", &"snow_globe", &"jar"]

var _in := -1.0                  ## seconds that it breathes in already, -1 = no
var _long := BREATH
var _o := {}
var _open := 0.0                 ## seconds that the mouth stays open
var _leaves: Array = []
var _doors: Array = []
var _found := false


func setup(of: Cat) -> void:
	super(of)
	title = "Thunder meow"
	words = "Say it once, but loud."
	note = [&"meow_demand", 0.75, 2.0]
	ShockRing.make(World.stage)


func use(o := {}) -> bool:
	if rest > 0.0 or _in >= 0.0: return false
	_o = o
	_long = o.get("breath", BREATH)
	_in = 0.0
	now_on(true)
	cat.look(&"thunder", {"puff": 0.35, "pupil": 0.05, "breath": 1.0, "jaw": 0.12})
	if cat.mode == Cat.Mode.GROUND: cat.acts.stop()
	Sfx.play(&"sniff", middle(), 8.0, 0.55)
	return true


## The voice is gone. What comes out is a rubber duck.
func tired() -> void:
	if on: return
	cat.look(&"hoarse", {"jaw": 0.7})
	Sfx.play(&"squeak", middle(), 4.0, randf_range(1.25, 1.5))
	get_tree().create_timer(0.2).timeout.connect(func() -> void: cat.look(&"hoarse", {}))


func end(_why: StringName) -> void:
	if not on and _open <= 0.0: return
	_in = -1.0
	_open = 0.0
	cat.look(&"thunder", {})
	now_on(false)


func tick(dt: float) -> void:
	if _open > 0.0:
		_open -= dt
		if _open <= 0.0: end(&"")
	if _in < 0.0: return
	_in += dt
	if cat.mode == Cat.Mode.GROUND and not _o.has("way"):          # the chest turns to where the player looks
		var v := cat.view_dir()
		cat.yaw = rotate_toward(cat.yaw, atan2(-v.x, -v.z), 11.0 * dt)
	if _in >= _long: _roar()


## Where it goes: to where the player looks. On the floor flat, in the air also down.
func _way() -> Vector3:
	if _o.has("way"): return (_o.way as Vector3).normalized()
	var v := cat.view_dir()
	if cat.mode in [Cat.Mode.GROUND, Cat.Mode.RIDE, Cat.Mode.CARRIED]: return Vector3(v.x, clampf(v.y + 0.12, -0.12, 0.7), v.z).normalized()
	if cat.mode == Cat.Mode.FLOP: return Vector3(v.x, clampf(v.y, -0.25, 0.4), v.z).normalized()
	return Vector3(v.x, clampf(v.y - 0.25, -1.0, 0.7), v.z).normalized() if v.y > -0.80 else Vector3.DOWN


func _roar() -> void:
	_in = -1.0
	_open = 0.55
	rest = float(_o.get("pause", PAUSE))
	var way := _way()
	var m := motion()
	var from: Vector3 = _o.get("from", m.mouth().origin if m else middle())
	var room := Plan.room_at(from)
	var reach: float = _o.get("reach", BATH if room == &"bath" else REACH)
	cat.look(&"thunder", {"puff": 0.75, "pupil": 0.05, "jaw": 1.0, "breath": 0.0})
	Bus.cat_meowed.emit(&"thunder", from)
	Toys.sound(&"sonic_meow", &"meow_yowl", from, 8.0 if Sfx.find(&"sonic_meow") == &"" else 0.0, 0.8 if Sfx.find(&"sonic_meow") == &"" else 1.0)
	World.noise(from, 0.95, &"meow", cat)
	if room == &"bath":
		for i in 3: get_tree().create_timer(0.24 * (i + 1), false).timeout.connect(func() -> void: Sfx.play(&"meow_yowl", from, 2.0 - 7.0 * i, 0.78))
	ShockRing.send(from, way, reach * 0.8, reach * 0.55)
	ShockRing.send(from, way, reach * 0.45, reach * 0.42, 0.7, 0.42)
	if cat.camera: cat.camera.kick(0.5)
	trick(_o.get("trick", "THUNDER MEOW"), 30)
	roared.emit(from, way)
	blow(from, way, reach, float(_o.get("wide", WIDE)), float(_o.get("force", 1.0)))
	if _o.get("push", true): _recoil(way)


# --- what it does to the house ---

## Everything loose, everything that opens, cloth, tree, paper and people in a cone.
func blow(from: Vector3, way: Vector3, reach: float, wide: float, force := 1.0) -> int:
	var hit := 0
	var cracked := 0
	for p in Props.near(from, reach):
		if hit >= MOST: break
		if p.carried or p.is_broken: continue
		var d := p.center() - from
		var far := d.length()
		if far > 0.25 and d.normalized().dot(way) < wide or not _hears(from, p.center()): continue
		hit += 1
		p.touch(&"cat")
		if p.breaks_at > 0.0 and p.kind in GLASS and far < 1.3 and cracked < 3:
			cracked += 1
			World.props.smash(p, p.center(), -way, 3.0)
			continue
		var near := 1.0 - 0.55 * far / reach
		var v := (d.normalized() * 0.55 + way * 0.6).normalized() * lerpf(3.0, 7.0, near) * force * clampf(1.15 - p.mass * 0.35, 0.35, 1.1)
		v.y = maxf(v.y, 0.0) + 1.6 * near + 0.5
		p.shove(p.center() + Vector3(randf_range(-1, 1), randf_range(0, 1), randf_range(-1, 1)) * p.look.box.size * 0.25, v.limit_length(11.0) * p.mass)
	_spring_open(from, way, reach, wide)
	for c in Curtain.all:
		if not is_instance_valid(c): continue
		var at := (c as Node3D).global_position + Vector3.DOWN * c.high * 0.55
		if _in_cone(from, way, at, reach + 0.5, wide): for i in 3: c.shove(at + c.global_basis.x * (i - 1) * c.wide * 0.33, way * 1.5 * force)
	var t := FirTree.now
	if t and not t.is_down() and _in_cone(from, way, t.global_position + Vector3.UP * 0.8, reach, wide): t.shove(t.global_position + Vector3.UP * 1.3, way * 2.1 * force)
	var roll := PaperRoll.now
	if roll and _in_cone(from, way, roll.global_position, reach, 0.2): roll.pull(5.0)
	_people(from, way, reach, wide)
	return hit


## Only walls keep it back, and doors that are shut. Tables do not.
func _hears(from: Vector3, to: Vector3) -> bool:
	if not cat.ray(from, to, World.L_WORLD).is_empty(): return false
	var h := cat.ray(from, to, World.L_FURNITURE)
	return h.is_empty() or not h.collider is Door


static func _in_cone(from: Vector3, way: Vector3, at: Vector3, reach: float, wide: float) -> bool:
	var d := at - from
	return d.length() < reach and d.normalized().dot(way) > wide


func _look_for() -> void:
	_found = true
	_doors = World.house.find_children("*", "Door", true, false) if World.house else []
	_leaves = World.house.find_children("*", "Leaf", true, false) if World.house else []


func _spring_open(from: Vector3, way: Vector3, reach: float, wide: float) -> void:
	if not _found: _look_for()
	for d: Variant in _doors:
		if not is_instance_valid(d) or (d as Door).locked: continue
		var door := d as Door
		var mid := door.global_transform * Vector3(door.wide * 0.5, 0.9, 0.0)
		if not _in_cone(from, way, mid, reach, wide * 0.8): continue
		var out := door.pose_at(door.angle + 0.1) * Vector3(door.wide, 0.9, 0.0) - door.global_transform * Vector3(door.wide, 0.9, 0.0)
		door._goal = -1.0
		door.speed = 4.6 if out.dot(way) > 0.0 or door.angle < 0.25 else -4.6
	var many := 0
	for l: Variant in _leaves:
		if many >= 8 or not is_instance_valid(l): continue
		var leaf := l as Leaf
		if leaf.locked or leaf.amount > 0.5: continue
		var at := leaf.global_transform * leaf.handle
		if not _in_cone(from, way, at, reach * 0.8, wide) or not _hears(from, at): continue
		many += 1
		leaf.open(randf_range(0.55, 0.95), 1.5 if leaf.slides else 4.4)
		leaf.last_touch = &"cat"


## Robin ducks, and their hair flies.
func _people(from: Vector3, way: Vector3, reach: float, wide: float) -> void:
	var h := World.human as Human
	if h == null: return
	if cat.mode == Cat.Mode.CARRIED and h.hands.cat_on_arm:
		h.hands.free_cat(-way * 1.6 + Vector3.UP * 2.2)
		h.slip(&"cat", way * 1.2)
		return
	if not _in_cone(from, way, h.motion.chest_at(), reach + 0.6, wide * 0.7) or not _hears(from, h.motion.chest_at()): return
	h.body._speed += h.body.skel.global_basis.inverse() * (way * 2.4 + Vector3.UP * 0.9)
	if h.mind and not h.motion.face.asleep: h.mind.want(&"thunder", HumanMind.STERN, cat, 1.5)
	elif h.mind == null: h.play(&"flinch")


# --- what it does to the cat ---

func _recoil(way: Vector3) -> void:
	var back := Vector3(-way.x, 0.0, -way.z)
	match cat.mode:
		Cat.Mode.GROUND:
			cat.ground_move.start_with(back * 2.3, true)
		Cat.Mode.FLOP:
			_clear_way(back)
			cat.launch(back.normalized() * 8.6 + Vector3.UP * 2.0, &"charm")
		Cat.Mode.RIDE:
			var on := cat.stunt.on
			if on is RigidBody3D:
				if on.has_method(&"wake"): on.call(&"wake")
				(on as RigidBody3D).apply_central_impulse(back.normalized() * (on as RigidBody3D).mass * 3.0)
		Cat.Mode.FLOAT:
			cat.floating.v += back * 5.0
		Cat.Mode.LEAP, Cat.Mode.FALL, Cat.Mode.GLIDE, Cat.Mode.CLIMB:
			var v := cat.velocity
			var up := 5.6 if way.y < -0.75 else 4.3                       # straight down it lifts the most
			cat.launch(Vector3(v.x, 0.0, v.z) * 0.8 + back * 2.6 + Vector3.UP * (maxf(v.y, 0.0) * 0.6 + up), &"charm")


## A rocket needs open doors.
func _clear_way(back: Vector3) -> void:
	if not _found: _look_for()
	for d: Variant in _doors:
		if not is_instance_valid(d) or (d as Door).locked: continue
		var door := d as Door
		var mid := door.global_transform * Vector3(door.wide * 0.5, 0.1, 0.0)
		var to := mid - middle()
		to.y = 0.0
		if to.length() < 6.0 and to.normalized().dot(back.normalized()) > 0.85: door.open_to(100.0, 7.0)
