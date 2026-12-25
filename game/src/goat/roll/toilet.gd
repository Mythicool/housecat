class_name ToiletJoke
extends Node3D
## The lever of the toilet. Water turns round and round, and a cat has to look. Again. And again.
##   lever    the key "use" (from the floor the cat hops onto the rim first), or a paw that hits it. While it looks: paw = once more, groom or the stick = enough
##   shower   while Robin stands under the shower: COLD! COLD!
##   geyser   something lies in it (a sock, a duck, the toilet paper; what a cat drops from its mouth near the bowl goes in by itself): 2.8 seconds of rumbling, and then everything that is in it or on it goes to the ceiling on a column of water, and Robin comes with the plunger
## The origin is that of the toilet (BathParts.TOILET): +z points into the room, the bowl is at z = 0.36.
##   ToiletJoke.now   flush(by), clog(), things() (what lies in the bowl), state (STILL SPIN RUMBLE BLAST), blast()

enum { STILL, SPIN, RUMBLE, BLAST }

const BOWL := Vector3(0, 0.276, 0.36)
const TURNS := 5.2               ## seconds of one flush
const WARN := 2.8                ## seconds of rumbling
const SPOUT := 1.7               ## seconds of the column
const STROKE := 0.62             ## seconds of one stroke with the plunger
const RIM := Vector3(-0.158, 0.437, 0.34)          ## here a cat can stand and reach the lever
const COLD := ["COLD! COLD! WHO IS THAT?", "COLD! That is COLD! WHO flushed?", "AAH! Not AGAIN! COLD!", "I am IN here! COLD!"]
const NOBODY := ["Hello? ... Is somebody in there?", "I live alone. Who is on the toilet?", "It did it again. By itself.", "... That was the toilet. I am here. Who is there?"]
const MY_BATH := [["My bathroom. MY BATHROOM.", &"surprised"], ["It is raining. Inside.", &"surprised"], ["Water goes DOWN. It has ONE job.", &"scold"]]
const FOUND := ["%s. This does not belong in there.", "How does a %s even get in there?", "A %s. Of course. A %s."]

static var now: ToiletJoke

var state := STILL
var time := 0.0                  ## seconds of this state
var spin := 0.0                  ## 0 .. 1
var flushes := 0                 ## for the tests
var blasts := 0
var top := 0.0                   ## height of the ceiling over the bowl, seen from the toilet
var lid: Leaf
var plunger: Plunger
var _turned := 0.0
var _boil := 0.0
var _level := 0.0
var _lever: Node3D
var _water: MeshInstance3D
var _mat: ShaderMaterial
var _pull := 1.0                 ## seconds since the lever went down
var _jet := MeshInstance3D.new()
var _jet_mat := ShaderMaterial.new()
var _key := Lever.new()
var _wants := 0.0                ## seconds that a cat on its way up still wants the lever
var _stare := false
var _row := 0                    ## flushes while nobody is seen near it
var _hello := -99.0
var _cold := -99.0
var _by_cat := false
var _shot := false
var _full := false                ## something still has to fly
var _held := 0.0
var _spray := 0.0
var _what := ""                  ## what was in it, for Robin
var _shook := 0.0
var _asked := 0
var _work := -1.0                 ## seconds that Robin works with the plunger, -1 = not
var _plunged := true


## The key "use" at the lever. The cat stays and looks for as long as the water turns.
class Lever extends Interact:
	var of: ToiletJoke
	var place := Transform3D.IDENTITY
	var again := false
	func can(cat: Cat) -> bool:
		if of.state == ToiletJoke.RUMBLE or of.state == ToiletJoke.BLAST: return false
		var q := of.global_transform.affine_inverse() * cat.global_position
		var up := of._is_up(q)
		if not up and (q.y > 0.3 or q.y < -0.2 or Vector2(q.x, q.z - 0.36).length() > 0.85): return false
		prompt = "Flush"
		place = of._place_of(q)
		if not up: place = Transform3D(Basis(Vector3.UP, cat.yaw), cat.global_position)
		var close := Vector2(place.origin.x - cat.global_position.x, place.origin.z - cat.global_position.z).length() < 0.24
		spot = place if not close else Transform3D(place.basis if not up else Basis(Vector3.UP, cat.yaw), cat.global_position)          # on the rim nobody walks: it turns where it is, and slides over (tick)
		pose = &"swat" if up else &""
		return true
	func begin(cat: Cat) -> void:
		time = 0.0
		again = false
		var up := of._is_up(of.global_transform.affine_inverse() * cat.global_position)
		pose = &"swat" if up else &""
		if up: cat.get_node("Motion").set(&"paw_target", of._lever.global_transform * Vector3(-0.06, 0.0, 0.02))
		else: of.hop_up.call_deferred(cat)
	func tick(cat: Cat, dt: float) -> bool:
		if pose == &"": return false
		time += dt
		if Input.is_action_just_pressed(&"groom") and cat.listening():          # it can end it, but only by washing a paw
			of._no_stare()
			cat.acts.groom.call_deferred()
			return false
		if time > 0.5: place = of._place_of(of.global_transform.affine_inverse() * spot.origin)          # the lever is down: now it turns to the water
		spot = spot.interpolate_with(place, 1.0 - exp(-12.0 * dt))
		if time > 0.10 and Input.is_action_just_pressed(&"paw") and cat.listening(): again = true          # also while the lever is still down
		if time - dt < 0.17 and time >= 0.17: of.flush(&"cat")
		if again and time > 0.32: begin(cat)
		if time > 0.45:
			if pose != &"sit": cat.get_node("Motion").set(&"paw_target", null)
			pose = &"sit"
		return time < 0.6 or of.state == ToiletJoke.SPIN
	func end(cat: Cat) -> void:
		cat.get_node("Motion").set(&"paw_target", null)
		if pose == &"sit" and Input.is_action_just_pressed(&"use") and cat.listening(): cat.do_verb.call_deferred(verb, self)          # once more
		pose = &"swat"


static func steps() -> Array:
	return [{"at": 731, "name": "Teaching a cat to flush", "run": func() -> void:
		var works := World.get_tree().get_first_node_in_group(&"toilet_works") as Node3D
		if works == null or World.cat == null or World.props == null: return
		var t := ToiletJoke.new()
		works.add_child(t)
		if World.scenes is Dictionary: HumanMind.add_scene(&"toilet_plunger", _plunger_scene)}]


func _init() -> void:
	now = self
	name = "ToiletJoke"


func _exit_tree() -> void:
	if now == self: now = null


func _ready() -> void:
	var works := get_parent() as Node3D
	_lever = works.get_node("Lever")
	_water = works.get_node("Water")
	_mat = _water.material_override
	lid = works.get_parent().get_node_or_null("ToiletLid") as Leaf
	var h := World.ray(to_global(BOWL + Vector3.UP * 0.4), to_global(BOWL + Vector3.UP * 4.0), World.L_WORLD)
	top = (h.position as Vector3).y - global_position.y if not h.is_empty() else 2.5
	_key.of = self
	_key.verb = &"watch"
	_key.rank = 1.25
	_key.put_on(self, Vector3(-0.10, 0.46, 0.30), 0.45)
	_jet.mesh = _column()
	_jet_mat.shader = load("res://shaders/goat/geyser.gdshader")
	_jet_mat.set_shader_parameter("tall", top - BOWL.y)
	_jet.material_override = _jet_mat
	_jet.position = BOWL
	_jet.custom_aabb = AABB(Vector3(-0.7, -0.1, -0.7), Vector3(1.4, 2.8, 1.4))
	_jet.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_jet_mat.set_shader_parameter("up", 0.001)
	_jet.visible = not World.is_booted                                        # drawn once behind the loading screen
	if not World.is_booted: World.booted.connect(func() -> void: _jet.visible = state == BLAST, CONNECT_ONE_SHOT)
	add_child(_jet)
	var cat := World.cat as Cat
	var paw := cat.get_node_or_null("Paw") as CatPaw
	if paw: paw.swatted.connect(func(_w: Node, at: Vector3) -> void: if at.distance_to(_lever.global_transform * Vector3(-0.05, 0, 0.01)) < 0.13: flush(&"cat"))
	var mouth := cat.get_node_or_null("Mouth") as CatMouth
	if mouth: mouth.dropped.connect(_into)
	Bus.spells_end.connect(func(_why: StringName) -> void: if state >= RUMBLE: calm())
	Bus.state_changed.connect(func(s: StringName) -> void: if s == &"title": calm())
	plunger = Plunger.now
	set_process(false)
	set_physics_process(false)


## Two walls, one in the other: clear outside, white inside.
static func _column() -> ArrayMesh:
	var v := PackedVector3Array()
	var u := PackedVector2Array()
	var u2 := PackedVector2Array()
	var t := PackedInt32Array()
	for ring in 2:
		var first := v.size()
		for y in 41: for a in 33:
			v.append(Vector3(0.1, y / 40.0, 0.0))
			u.append(Vector2(a / 32.0, y / 40.0))
			u2.append(Vector2(1.0 - ring, 0.0))
		for y in 40: for a in 32:
			var i := first + y * 33 + a
			t.append_array([i, i + 33, i + 1, i + 1, i + 33, i + 34])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = v
	arrays[Mesh.ARRAY_TEX_UV] = u
	arrays[Mesh.ARRAY_TEX_UV2] = u2
	arrays[Mesh.ARRAY_INDEX] = t
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return m


# =====================================================================  the cat gets there

## On the rim, on the lid, in the bowl or on the tank.
func _is_up(q: Vector3) -> bool: return absf(q.x) < 0.26 and q.z > -0.02 and q.z < 0.66 and q.y > 0.2 and q.y < 1.0


func _place_of(q: Vector3) -> Transform3D:
	if q.y > 0.7: return global_transform * Transform3D(Basis(Vector3.UP, PI * 0.92), Vector3(clampf(q.x, -0.12, 0.1), q.y, 0.05))                 # from the tank it looks down over the edge
	if lid and lid.amount < 0.3 and lid._goal < 0.5: return global_transform * Transform3D(Basis(Vector3.UP, 0.35), Vector3(-0.06, 0.466, 0.33))
	return global_transform * Transform3D(Basis(Vector3.UP, 0.0 if state != SPIN else -1.05), RIM)


## From the floor to the rim. The lever goes down as soon as it is there.
func hop_up(cat: Cat) -> void:
	if cat.mode != Cat.Mode.GROUND: return
	_lid_up()
	var to := _place_of(Vector3(0, 0.4, 0)).origin + Vector3.UP * 0.01
	var arc := CatArc.make(cat.global_position, to, 0.18)
	var v := (to - cat.global_position) * Vector3(1, 0, 1) / arc.time + Vector3.UP * arc.rise
	cat.acts.stop()
	cat.yaw = atan2(-v.x, -v.z)
	cat.basis = Basis(Vector3.UP, cat.yaw)
	cat.leap.fall(v, v.y)
	Sfx.play(&"jump", cat.global_position)
	Bus.cat_did.emit(&"jump", null)
	_wants = arc.time + 0.5
	set_physics_process(true)


## Always the whole pose: the lid takes what is written to it at the next physics step only, so its place alone would bring back an old angle, and the lid lay shut in front of the water.
func _lid_at(off: Vector3) -> void:
	var t: Transform3D = lid._pose(lid.value)
	lid.transform = Transform3D(t.basis, t.origin + off)


## A paw has it open, and it stays open: there is something to see.
func _lid_up() -> void: if lid: lid.open(1.0, 11.0)          # also when it is open: open() holds it, and nobody who bumps into it shuts it


# =====================================================================  the lever

func flush(by: StringName = &"cat") -> void:
	_pull = 0.0
	_by_cat = by == &"cat"
	Sfx.play(&"lamp_creak", _lever.global_position, -4.0, 1.7)
	set_process(true)
	set_physics_process(true)
	if state >= RUMBLE: return
	flushes += 1
	if not things().is_empty():
		clog()
		return
	state = SPIN
	time = 0.0
	Sfx.play(&"flush", to_global(BOWL), 3.0)
	World.noise(global_position, 0.5, &"flush", self)
	_look_at_it()
	_robin_hears()


## A cat near it has to look. It cannot help it.
func _look_at_it() -> void:
	var cat := World.cat as Cat
	if cat == null or not _by_cat or cat.mode != Cat.Mode.GROUND or cat.global_position.distance_to(to_global(BOWL)) > 1.7: return
	_stare = true
	_held = 0.0
	cat.look(&"flush", {"pupil": 1.0})


func _no_stare() -> void:
	if not _stare: return
	_stare = false
	var cat := World.cat as Cat
	if cat == null: return
	cat.attention = null
	cat.look(&"flush", {})


func _robin_hears() -> void:
	var h := World.human as Human
	if h == null or h.mind == null or h.mind.scene == null: return
	if h.mind.scene.id == &"shower" and h.motion.posture == &"stand" and Plan.room_at(h.global_position) == &"bath":
		if World.props == null or Props.now() - _cold < 9.0: return
		_cold = Props.now()
		get_tree().create_timer(0.75, false).timeout.connect(func() -> void:
			if not is_instance_valid(h) or h.mind.scene == null or h.mind.scene.id != &"shower" or h.fall.holds(): return
			h.say(COLD[randi() % COLD.size()], &"scold")
			if ShowerBox.now and ShowerBox.now.inside: ShowerBox.now.cold()
			else: h.play(&"flinch")
			h.mood(&"oh")
			h.mind.lose(0.05)
			Toys.trick(&"cold", "Who is that", 50, h.global_position)
			Bus.moment.emit(0.5, h.global_position)
			var t := get_tree().create_timer(1.3, false)
			t.timeout.connect(func() -> void:
				if is_instance_valid(h) and h.mind.scene and h.mind.scene.id == &"shower":
					h.stop_play()
					if World.cat and h.mind.senses.seen: h.look(World.cat)))
		return
	if h.motion.face.asleep or Plan.room_at(h.global_position) == &"bath" or h.mind.senses.seen: return
	_row += 1
	if _row < 2 or Props.now() - _hello < 60.0 or h.mind.scene.level >= HumanMind.REACT: return
	_hello = Props.now()
	_row = 0
	get_tree().create_timer(1.6, false).timeout.connect(func() -> void: if is_instance_valid(h): h.say(NOBODY[randi() % NOBODY.size()], &"worried"))


# =====================================================================  the wrong things

## Loose things in the bowl.
func things() -> Array[Prop]:
	var l: Array[Prop] = []
	for p in Props.near(to_global(BOWL + Vector3.UP * 0.05), 0.32):
		if p.carried or p.is_broken: continue
		var q := global_transform.affine_inverse() * p.center()
		if absf(q.x) < 0.17 and q.z > 0.17 and q.z < 0.56 and q.y > 0.18 and q.y < 0.46: l.append(p)
	return l


## What a cat lets go of before the bowl goes in, in a high arc: nobody would believe that it was an accident.
func _into(p: Prop, _at: Vector3) -> void:
	var cat := World.cat as Cat
	if state >= RUMBLE or p.mass > 0.9 or cat.mode != Cat.Mode.GROUND: return
	var to := to_global(BOWL + Vector3(0, 0.10, 0.0))
	var way := (to - p.center()) * Vector3(1, 0, 1)
	if way.length() > 0.95 or p.center().y > 0.95 or way.length() > 0.2 and way.normalized().dot(cat.ahead()) < 0.35: return
	_lid_up()
	var high := maxf(p.center().y, global_position.y + 0.50) + 0.16
	var up := sqrt(2.0 * 9.8 * (high - p.center().y))
	var time_ := up / 9.8 + sqrt(2.0 * (high - to.y) / 9.8)
	p.linear_velocity = way / time_ + Vector3.UP * up
	Sfx.play(&"whoosh_flip", p.center(), -9.0, 1.4)
	await get_tree().create_timer(time_, false).timeout
	if is_instance_valid(p) and p in things():
		Sfx.play(&"plop", to, 3.0)
		Grains.burst(&"splash", to, 16, 1.1)


func clog() -> void:
	if state >= RUMBLE: return
	state = RUMBLE
	time = 0.0
	_shot = false
	_no_stare()
	var l := things()
	_what = l[0].title if not l.is_empty() else ""
	Sfx.play(&"pipe_rumble", to_global(BOWL), 3.0)
	World.noise(global_position, 0.6, &"rumble", self)
	set_process(true)
	set_physics_process(true)


## Up with everything.
func blast() -> void:
	state = BLAST
	time = 0.0
	blasts += 1
	_shot = false
	_spray = 0.0
	_jet.visible = true
	var at := to_global(BOWL)
	Sfx.play(&"geyser", at, 4.0)
	World.noise(at, 1.0, &"geyser", self)
	Bus.moment.emit(0.8, at)
	if lid:
		if lid.amount < 0.7: lid.place(0.7)                   # not with open() alone: a lid is gentle with a cat that stands beside it, water is not
		lid.open(1.0, 14.0)
	_full = true
	for p in Props.near(at + Vector3.UP * 0.5, 0.45):                            # what stands on the lid and on the tank
		if p.carried or p.linear_velocity.y > 2.0: continue
		p.touch(&"cat" if _by_cat else &"")
		p.apply_central_impulse((Vector3.UP * randf_range(1.6, 3.0) + (p.center() - at) * 1.5) * p.mass)
	Grains.burst(&"splash", at + Vector3.UP * 0.2, 60, 2.2)
	if BathFlood.now: BathFlood.now.pour(at, _by_cat)
	_throw_cat()
	var h := World.human as Human
	if h and h.mind and h.mind.events and (World.cat as Cat).global_position.distance_to(at) < 0.9: h.mind.events.wet = 1.0


## What was in it. A shut lid has to be out of the way first.
func _toss() -> void:
	_full = false
	for p in things():
		p.touch(&"cat" if _by_cat else &"")
		p.add_collision_exception_with(World.cat)                            # they fly faster than the cat, and it is above them
		var id := p.get_instance_id()                                        # it may break up there
		get_tree().create_timer(1.2, false).timeout.connect(func() -> void:
			var q := instance_from_id(id) as Prop
			if q: q.remove_collision_exception_with(World.cat))
		p.linear_velocity = Vector3(randf_range(-0.5, 0.5), sqrt(2.0 * 9.8 * maxf(top - 0.5, 0.3)) * randf_range(0.85, 1.0), randf_range(-0.5, 0.5)) + global_basis.z * randf_range(0.3, 1.0)
		p.angular_velocity = Vector3(randf(), randf(), randf()) * 14.0


## Whoever stands there now.
func _throw_cat() -> void:
	var cat := World.cat as Cat
	if cat == null or cat.mode == Cat.Mode.CARRIED: return
	var q := global_transform.affine_inverse() * cat.global_position
	var flat := Vector2(q.x, q.z - BOWL.z).length()
	if flat < 0.36 and q.y > 0.2 and q.y < 1.2:
		_shot = true
		_held = 0.0
		if lid:                                          # the lid flies open below the cat, not into it
			var l := lid
			cat.add_collision_exception_with(l)
			get_tree().create_timer(0.7, false).timeout.connect(func() -> void: cat.remove_collision_exception_with(l))
		var free := maxf(top - q.y - 0.34, 0.2)
		var mid := (to_global(BOWL) - cat.global_position) * Vector3(1, 0, 1)
		cat.launch(mid * 1.6 + Vector3.UP * (sqrt(2.0 * CatArc.G * free) + 0.4), &"geyser", Vector2(0.0, 0.0))
		cat.look(&"geyser", {"puff": 1.0, "pupil": 1.0})
		Toys.trick(&"geyser", "Fountain", 80, cat.global_position)
	elif flat < 1.0 and q.y < 0.9 and cat.mode == Cat.Mode.GROUND:              # wet, and offended
		var away := (cat.global_position - to_global(BOWL)) * Vector3(1, 0, 1)
		cat.launch(away.normalized() * 1.7 + Vector3.UP * 2.7, &"")
		cat.look(&"geyser", {"puff": 1.0, "pupil": 1.0})
		_shot = false
	get_tree().create_timer(2.2, false).timeout.connect(func() -> void: if is_instance_valid(cat): cat.look(&"geyser", {}))


## The cat dances on the top of the column for as long as there is one.
func _hold_cat(dt: float) -> void:
	var cat := World.cat as Cat
	if not _shot or cat == null: return
	if cat.mode == Cat.Mode.FLOAT and cat.floating.how.get("who") == &"geyser":
		_held += dt
		cat.floating.how.height = lerpf(0.98, 1.10, 0.5 + 0.5 * sin(time * 13.0))
		if time > SPOUT - 0.25 or Vector2(cat.global_position.x - global_transform.origin.x, 0).length() > 3.0: _let_cat_go()
		return
	if _held > 0.0:                                      # it has gone its own way
		_shot = false
		return
	if cat.mode != Cat.Mode.FALL:
		if time > 0.5: _shot = false
		return
	var q := global_transform.affine_inverse() * cat.global_position
	if Vector2(q.x, q.z - BOWL.z).length() < 0.4 and cat.velocity.y < 0.8 and q.y > 1.0 and time < SPOUT - 0.35:
		cat.float_on({"who": &"geyser", "kind": &"hover", "height": 1.05, "speed": 0.5, "rise": 3.5, "grip": 3.0, "roll": 7.0, "pose": &"fall"})


func _let_cat_go() -> void:
	_shot = false
	var cat := World.cat as Cat
	if cat and cat.mode == Cat.Mode.FLOAT and cat.floating.how.get("who") == &"geyser": cat.float_off(cat.wish * 1.6 + global_basis.z * 0.9 + Vector3.UP * 0.6)


## Clean water comes down again. The floor belongs to BathFlood.
func _rain() -> void:
	var a := randf() * TAU
	var r := randf_range(0.28, 1.05)
	var p := to_global(BOWL + Vector3(cos(a) * r, 0.9, absf(sin(a)) * r + 0.1))
	if Plan.room_at(p) != &"bath": return
	Grains.burst(&"splash", p - Vector3.UP * 0.6, 8, 0.8)


## It is quiet at once: the game is paused, the life ends, a hand has the cat.
func calm() -> void:
	_let_cat_go()
	_no_stare()
	if state == RUMBLE and World.cat: (World.cat as Cat).attention = null
	state = STILL
	time = 0.0
	spin = 0.0
	_boil = 0.0
	_level = 0.0
	_jet.visible = false
	_wants = 0.0
	if World.cat: (World.cat as Cat).look(&"geyser", {})
	if lid: _lid_at(Vector3.ZERO)
	set_process(true)


# =====================================================================  every tick

func _physics_process(dt: float) -> void:
	time += dt
	var cat := World.cat as Cat
	if _wants > 0.0:
		_wants -= dt
		var rim := _place_of(global_transform.affine_inverse() * cat.global_position)
		if cat.mode == Cat.Mode.FALL and cat.velocity.y < 0.0 and cat.global_position.distance_to(rim.origin) < 0.15:          # the rim is as narrow as a paw: four paws find it, a ball would roll off
			var fall := -cat.velocity.y
			cat.global_position = rim.origin
			cat.leap.touch_down(fall, 0.2)
			_lid_up()
		if cat.mode == Cat.Mode.GROUND and not cat.acts.is_busy() and _is_up(global_transform.affine_inverse() * cat.global_position):
			_wants = 0.0
			if _key.can(cat): cat.do_verb(_key.verb, _key)
	if _work >= 0.0: _plunge(dt)
	match state:
		SPIN:
			if _stare: _follow(cat, dt)
			if time > TURNS:
				if _stare and _held > TURNS * 0.55: Toys.trick(&"flush", "Hypnosis", 10, cat.global_position)
				_no_stare()
				state = STILL
				time = 0.0
		RUMBLE:
			if Engine.get_physics_frames() % 14 == 0:
				Grains.burst(&"drops", to_global(BOWL + Vector3(randf_range(-0.06, 0.06), 0.05, randf_range(-0.08, 0.08))), 5, 0.4 + time * 0.3)
				var stay := things()
				for p in Props.near(to_global(BOWL + Vector3.UP * 0.4), 0.42): if not p.carried and not p in stay: p.shove(p.center(), Vector3(randf() - 0.5, 0.35, randf() - 0.5) * p.mass * 0.5 * time / WARN, &"")
			if cat and cat.camera and cat.global_position.distance_to(global_position) < 2.5 and Engine.get_physics_frames() % 9 == 0: cat.camera.kick(0.03 + 0.05 * time / WARN)
			if cat and cat.mode == Cat.Mode.GROUND and cat.global_position.distance_to(to_global(BOWL)) < 1.7: cat.attention = to_global(BOWL + Vector3(0, 0.03, 0))          # what is it doing in there?
			if time > WARN:
				if cat: cat.attention = null
				if things().is_empty() and _what == "" : calm()
				else: blast()
		BLAST:
			_hold_cat(dt)
			if _full and (lid == null or lid.amount > 0.96 or time > 0.35): _toss()
			_spray -= dt
			if _spray <= 0.0 and time > 0.25:
				_spray = 0.24
				_rain()
			if time > SPOUT:
				_let_cat_go()
				state = STILL
				time = 0.0
				_jet.visible = false
				_asked = 0
				_plunged = false
				_ask_robin()
		STILL: if _wants <= 0.0 and _work < 0.0: set_physics_process(false)


## Head and eyes go round with the water, a little faster than is good for them.
func _follow(cat: Cat, dt: float) -> void:
	if cat == null or cat.mode != Cat.Mode.GROUND or cat.pose == &"groom" or cat.speed > 0.6 or cat.global_position.distance_to(to_global(BOWL)) > 2.0:
		_no_stare()
		return
	_held += dt
	var r := 0.17 * smoothstep(0.0, 0.8, time) * smoothstep(TURNS, TURNS - 1.4, time)
	cat.attention = to_global(BOWL + Vector3(cos(_turned * 0.5) * r, 0.03, sin(_turned * 0.5) * r * 1.2))


func _process(dt: float) -> void:
	_pull += dt
	var d := smoothstep(0.0, 0.07, _pull) * (1.0 - smoothstep(0.35, 0.62, _pull))
	_lever.rotation.z = 0.62 * d
	var to_spin := 0.0
	var to_boil := 0.0
	var to_level := 0.0
	match state:
		SPIN:
			to_spin = smoothstep(0.0, 0.5, time) * smoothstep(TURNS, TURNS - 1.7, time)
			to_level = 0.030 * sin(clampf(time / 0.9, 0.0, 1.0) * PI) - 0.022 * smoothstep(0.9, 2.5, time) * smoothstep(TURNS + 0.3, TURNS - 1.4, time)
		RUMBLE:
			to_spin = 0.35 * smoothstep(1.2, 0.0, time)
			to_boil = smoothstep(0.3, WARN, time)
			to_level = 0.055 * smoothstep(0.0, 1.6, time)
		BLAST:
			to_boil = 1.0
			to_level = -0.01
			_jet_mat.set_shader_parameter("up", clampf(time / 0.13, 0.02, 1.0))
			_jet_mat.set_shader_parameter("force", smoothstep(SPOUT, SPOUT - 0.45, time))
	spin = lerpf(spin, to_spin, 1.0 - exp(-9.0 * dt))
	_boil = lerpf(_boil, to_boil, 1.0 - exp(-7.0 * dt))
	_level = lerpf(_level, to_level, 1.0 - exp(-6.0 * dt))
	_turned = fposmod(_turned + spin * 8.5 * dt, TAU * 2.0)
	_mat.set_shader_parameter("spin", spin)
	_mat.set_shader_parameter("turned", _turned)
	_mat.set_shader_parameter("boil", _boil)
	_water.position.y = BOWL.y + _level
	_mat.set_shader_parameter("size", Vector2(0.20, 0.26) * (1.0 + maxf(_level, 0.0) * 3.0))
	(_water.mesh as PlaneMesh).size = Vector2(0.20, 0.26) * (1.0 + maxf(_level, 0.0) * 3.0)
	if lid and state == RUMBLE and lid.speed == 0.0:                       # the lid trembles
		_shook = 0.004 * smoothstep(0.4, WARN, time)
		_lid_at(Vector3(randf() - 0.5, randf() * 0.9, randf() - 0.5) * _shook * 2.0)
	elif lid and _shook > 0.0:
		_shook = 0.0
		_lid_at(Vector3.ZERO)
	if state == STILL and spin < 0.002 and _boil < 0.002 and absf(_level) < 0.0005 and _pull > 0.7:
		_mat.set_shader_parameter("spin", 0.0)
		_mat.set_shader_parameter("boil", 0.0)
		_water.position.y = BOWL.y
		set_process(false)


# =====================================================================  Robin

func _ask_robin() -> void:
	var h := World.human as Human
	if h == null or h.mind == null or plunger == null: return
	h.mind.want(&"toilet_plunger", HumanMind.REACT, self, 25.0)
	_asked += 1
	_remind()


## Who slips on the way there has to be asked again.
func _remind() -> void:
	await get_tree().create_timer(8.0, false).timeout
	var h := World.human as Human
	if _plunged or state != STILL or _asked >= 9 or not is_instance_valid(h): return
	if h.fall.holds() or h.mind.scene and h.mind.scene.id == &"toilet_plunger": _remind()
	else: _ask_robin()


## Down with all the weight, and up with that noise. Robin's hand holds the stick (Human.reach).
func _plunge(dt: float) -> void:
	var was := fposmod(_work / STROKE, 1.0)
	_work += dt
	var u := fposmod(_work / STROKE, 1.0)
	var bowl := to_global(BOWL + Vector3(0, 0.02, 0.05))
	plunger.hold_at(bowl + Vector3.UP * 0.17 * (0.5 + 0.5 * cos(minf(u / 0.62, 1.0) * PI) if u < 0.62 else 0.5 - 0.5 * cos((u - 0.62) / 0.38 * PI)))
	if was < 0.55 and u >= 0.55:
		Sfx.play(&"plunger", bowl, 2.0, 0.78 + 0.05 * _work / STROKE)
		Grains.burst(&"drops", bowl + Vector3.UP * 0.12, 9, 1.0)


static func _plunger_scene(s: MindScene) -> void:
	var t := s.thing() as ToiletJoke
	if t == null or t.plunger == null: return
	s.most = 45.0
	s.mood(&"oh")
	if not await s.empty_hands() or s.over: return
	var at := t.to_global(Vector3(0.05, 0, 1.02))
	if not await s.go(at, &"hurry") or s.over: return
	await s.face(t.to_global(BOWL))
	s.look(t.to_global(BOWL + Vector3.UP * 1.6))
	await s.wait(0.7)
	var line: Array = MY_BATH[randi() % MY_BATH.size()]
	await s.wait(s.human.say(line[0], line[1]) + 0.2)
	if s.over or not t.plunger.take(): return
	var h := s.human
	var bowl := t.to_global(Vector3(0, 0.30, 0.42))
	await s.order(h.crouch.bind(24.0, 0.35), 3.0)
	h.reach("r", t.plunger.grip(), &"down")
	s.look(bowl)
	t._lid_up()
	t._work = 0.0
	t.set_physics_process(true)
	await s.until(func() -> bool: return t._work < 0.0 or t._work > STROKE * 6.0, 8.0)
	t._work = -1.0
	h.let_go("r")
	if not s.over: await s.order(h.crouch.bind(0.0, 0.0), 3.0)
	t.plunger.put_down(t.to_global(Vector3(0.44, 0.0, 0.80)))
	if s.over: return
	t._plunged = true
	if BathFlood.now: BathFlood.now.drain(3.5)                    # there it goes
	Sfx.play(&"flush", bowl, 0.0, 0.8)
	s.tell(&"clean")
	s.look(World.cat)
	if t._what != "": await s.wait(h.say((FOUND[randi() % FOUND.size()] as String).replace("%s", t._what.capitalize().to_lower() if true else ""), &"sigh") + 0.4)
	t._what = ""
