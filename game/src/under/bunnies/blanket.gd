extends RefCounted
## The cat lies down, and after a while it has a blanket: the bravest bunny comes, then more, up to seven, on the back and between the ears. Get up slowly and they slide off, jump and they fly.

const Bunny := preload("res://src/under/bunnies/bunny.gd")
const RESTS: Array[StringName] = [&"loaf", &"sleep", &"lie"]
const FIRST := 2.6                               ## seconds of peace before the first one dares
const NEXT := 0.95
const FAR := 3.2                                 ## who is further away goes to pieces there and gathers here
const FIVE := 5
## bone, a place on the skin in the rest pose, how far it leans to the side
const SEATS := [["spine2", Vector3(0.004, 0.236, 0.030), 0.0], ["head", Vector3(0.0, 0.318, -0.196), 0.0], ["chest", Vector3(0.0, 0.252, -0.070), 0.0], ["hips", Vector3(0.0, 0.240, 0.125), 0.0],
	["spine2", Vector3(0.050, 0.205, -0.020), 0.75], ["spine2", Vector3(-0.050, 0.205, 0.045), -0.75], ["spine2", Vector3(0.0, 0.300, -0.018), 0.0]]

var herd: Node3D
var seated: Array = []                           ## Bunny or null for each seat
var paid := false
var most := 0

var _peace := 0.0
var _next := 0.0
var _loose := 0.0                                ## seconds since the cat got up with somebody on it
var _slides := 0.0


func _init(of: Node3D) -> void:
	herd = of
	seated.resize(SEATS.size())


func count() -> int:
	var n := 0
	for b: Variant in seated: n += int(b != null and (b as Bunny).state == Bunny.SEAT)
	return n


func clear() -> void:
	seated.fill(null)
	_peace = 0.0
	paid = false
	_loose = 0.0


## This one is on its way to the cat, or stays near it.
func wants(b: Bunny) -> bool: return seated.has(b)


func place_of(no: int) -> Transform3D:
	var body := World.cat.get_meta("body") as CatBody
	var s: Array = SEATS[no]
	var sk := body.skel
	var i := sk.find_bone(s[0])
	var bone := sk.global_transform * sk.get_bone_global_pose(i)
	var p := bone * ((s[1] as Vector3) - CatBodyBones.joint(s[0]))
	var side := body.global_basis.x.normalized()
	var up := Vector3.UP.rotated(body.global_basis.z.normalized(), -float(s[2]))
	if no == 6 and seated[0] == null: p.y -= 0.05          # nobody is below the one on top
	return Transform3D(Basis(side, up, side.cross(up)), p - up * 0.012)


func tick(cat: Cat, dt: float) -> void:
	for i in seated.size():
		var b: Bunny = seated[i]
		if b != null and (b.state == Bunny.DUST or b.state in [Bunny.FLY, Bunny.ROLL]): seated[i] = null
	if cat.mode == Cat.Mode.GROUND and cat.acts.rest in RESTS and cat.speed < 0.1:
		_peace += dt
		_loose = 0.0
		_call(cat, dt)
		_settle()
		return
	_peace = 0.0
	paid = false
	if seated.count(null) == seated.size(): return
	_loose += dt
	var v := cat.velocity
	if cat.mode != Cat.Mode.GROUND or v.length() > 1.6 or cat.jump.has("kind"):
		_throw(cat)
		return
	if _loose < 0.30: return                         # it may still be the beginning of a jump
	_slides -= dt
	if _slides > 0.0: return
	_slides = 0.16
	for i: int in [6, 4, 5, 3, 0, 2, 1]:             # the one between the ears stays longest
		if seated[i] == null: continue
		_slide(i, cat)
		return


func _call(cat: Cat, dt: float) -> void:
	if _peace < FIRST: return
	_next -= dt
	if _next > 0.0: return
	_next = NEXT * randf_range(0.7, 1.3)
	var no := seated.find(null)
	if no == 6 and count() < 6: return
	if no >= 0:
		var b := _bravest(cat)
		if b: seated[no] = b


## The bravest of those that are near. When nobody is, one gathers out of the dust behind the cat.
func _bravest(cat: Cat) -> Bunny:
	var c := cat.global_position
	var far: Bunny = null
	for b: Bunny in herd.list:
		if seated.has(b) or b.state != Bunny.SIT or b.home or b.offended > 0.0 or b.whole < 1.0: continue
		var d := b.global_position - c
		if absf(d.y) < 0.5 and d.length() < FAR: return b
		if far == null: far = b
	if far:
		far.burst()
		far.gathers_in = 99.0
		var at: Vector3 = herd._free_place(far, c - cat.ahead() * 0.5, 0.5, 1.3)
		herd.get_tree().create_timer(0.4, false).timeout.connect(func() -> void: if far.state == Bunny.DUST: far.gather(at))
	return null


## Who has a seat hops there, a little at a time, and at last up.
func _settle() -> void:
	var cat := World.cat as Cat
	for i in seated.size():
		var b: Bunny = seated[i]
		if b == null or b.state != Bunny.SIT or b.whole < 1.0 or b.wait > 0.25: continue
		var at := place_of(i).origin
		var d := Vector2(at.x - b.global_position.x, at.z - b.global_position.z).length()
		if d > 0.42:
			if not herd._hop_to(b, at, randf_range(0.16, 0.26), 0.06, 0.24) and randf() < 0.02: seated[i] = null
			b.wait = 0.25 + randf_range(0.02, 0.25)
		else:
			b.seat_no = i
			b.press = 1.0
			b.snug_goal = clampf((0.040 if i == 1 else 0.046) / b.small, 0.6, 1.0)          # between two ears there is not much room
			b.sit_on(place_of.bind(i))
			b.yaw_to(cat.yaw + (0.0 if i == 1 else randf_range(-1.1, 1.1)))
	var n := count()
	most = maxi(most, n)
	if n >= FIVE and not paid:
		paid = true
		Bus.trick.emit(&"under_duvet", "Under a blanket", 40, cat.global_position)
		Bus.cute.emit(&"bunnies", cat.global_position, 0.9)


## Down the side, half asleep.
func _slide(i: int, cat: Cat) -> void:
	var b: Bunny = seated[i]
	seated[i] = null
	if b.state != Bunny.SEAT:
		b.fly(Vector3.UP * 0.3)
		return
	var side := cat.global_basis.x * (1.0 if float(SEATS[i][2]) > 0.0 or float(SEATS[i][2]) == 0.0 and randf() < 0.5 else -1.0)
	b.fly(side * randf_range(0.55, 0.8) + Vector3.UP * 0.35)
	b.wait = 0.6


func _throw(cat: Cat) -> void:
	var n := 0
	for i in seated.size():
		var b: Bunny = seated[i]
		if b == null: continue
		seated[i] = null
		if b.state != Bunny.SEAT:
			b.fly(Vector3.UP * 0.3)
			continue
		var out := b.global_position - cat.global_position + Vector3(randf_range(-0.12, 0.12), 0, randf_range(-0.12, 0.12))
		out.y = 0.0
		b.fly(out.normalized() * randf_range(1.0, 2.3) + Vector3.UP * randf_range(1.6, 2.7) + cat.velocity * 0.25)
		n += 1
	if n >= 3:
		Bus.trick.emit(&"under_popcorn", "Popcorn", 10 + 5 * n, cat.global_position)
		Sfx.play(&"soot_puff", cat.global_position, -11.0, 1.9)
