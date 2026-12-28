class_name PorchRobin
extends Node
## Robin and the snow shovel. In the afternoon somebody has to clear the porch, and there is only one somebody. Three strokes, a clean path, a proud look. Then the snow of the roof comes down.
## They stand in it up to the chest and look up. They look at the cat. They begin again, and the last lump was only waiting for that.
## A cat that is loud enough brings it down earlier. Robin's map ends at the door, so out there every step is written down here.
##   Porch.now.robin   clear() asks Robin to do it, on (somebody shovels), PATH

const HOUR := 15                 ## when it is done
const AT := Vector3(-3.74, 0.0, 5.74)            ## where Robin stands
const DOOR := Vector3(-3.76, 0.0, 4.50)
const PATH := 0.46               ## half a width
const STROKES := 3
const BEFORE := [["Somebody has to clear the PORCH. Me. It is ME.", &"sigh"], ["ONE path. How long can it take?", &"calm"], ["It SNOWS, I shovel. That is the deal.", &"sigh"]]
const PROUD := [["THERE. A PATH.", &"happy"], ["LOOK at that. CLEAN.", &"happy"]]
const UNDER := [["I had JUST done that.", &"sigh"], ["Of course.", &"sigh"], ["FINE. It is FINE.", &"sigh"]]
const CAT_DID := [["SMOKEY. Not a WORD. Not one MEOW.", &"scold"], ["You did that with your VOICE?", &"surprised"]]
const LAST := [["NO.", &"sigh"], ["I am going IN.", &"sigh"]]

var on := false                  ## Robin is out there with the shovel
var buried := 0                  ## for the tests
var strokes := 0
var plops := 0
var _human: Human
var _heap: MeshInstance3D        ## the snow that Robin stands in
var _caps: Array[MeshInstance3D] = []            ## on the head and on both shoulders
var _high := 0.0                 ## of that heap, 0 .. 1
var _cap := 0.0
var _by_cat := false
var _told_day := -1
var _step := Vector3.INF


func _ready() -> void:
	name = "PorchRobin"
	HumanMind.add_scene(&"porch_clear", _clear_scene)
	Bus.hour_passed.connect(func(h: int, day: int) -> void:
		if h != HOUR or day == _told_day or not Porch.now.roof.hangs: return
		_told_day = day
		clear())
	set_physics_process(false)
	set_process(false)


func clear() -> void:
	var h := World.human as Human
	if h and h.mind and not on: h.mind.want(&"porch_clear", HumanMind.SMALL, {"what": Porch.now.shovel}, 90.0)


## The roof falls: does it fall on somebody? by_cat: a meow has done it. Called by RoofFall.
func roof_falls(by_cat: bool) -> void:
	var h := World.human as Human
	if h == null: return
	var p := h.global_position
	if p.x < RoofFall.X0 or p.x > RoofFall.X1 or p.z < Porch.Z0 or p.z > RoofFall.EDGE + 0.9: return
	_human = h
	_by_cat = by_cat
	buried += 1
	if on and h.mind and h.mind.scene and h.mind.scene.id == &"porch_clear": h.mind.scene.level = HumanMind.STERN          # now nothing small is worth a look
	_high = 1.0
	_cap = 1.0
	_make()
	set_process(true)
	Toys.trick(&"porch_roof", "Special delivery" if by_cat else "The roof has an opinion", 80 if by_cat else 30, p + Vector3.UP * 1.4)
	Bus.moment.emit(0.8, p + Vector3.UP)


# =====================================================================  the scene

static func _one(of: Array) -> Array: return of[randi() % of.size()]


func _clear_scene(s: MindScene) -> void:
	s.most = 95.0
	_human = s.human
	var door := Porch.now.door
	var shovel := Porch.now.shovel
	if Porch.now.ball.on or not await s.empty_hands() or s.over: return
	var l := _one(BEFORE)
	s.human.say(l[0], l[1])
	if door.leaf.amount < 0.8 and not await s.order(s.human.open.bind(door.leaf, 1.0), 34.0) or s.over: return
	if not await s.near(Vector3(DOOR.x, 0.0, 5.0), 0.55) or s.over: return
	on = true
	_step = Vector3.INF
	set_physics_process(true)
	await s.order(s.human.walk.bind([DOOR, AT]), 9.0)
	if s.over or not on: return _way_in(s)
	# the shovel stands within reach
	s.look(shovel.global_position + Vector3.UP * 0.8)
	s.human.reach("l", shovel.global_position + Vector3.UP * 1.1, &"side")
	await s.wait(0.7)
	if s.over: return _way_in(s)
	s.human.let_go("l")
	_take_shovel(true)
	await s.order(s.human.face.bind(Vector3(0.0, 0.0, 1.0)), 4.0)
	for i in STROKES:
		if s.over: return _way_in(s)
		if buried > 0 and _high > 0.0: break
		await _stroke(s, i)
	if s.over: return _way_in(s)
	if _high <= 0.0:
		l = _one(PROUD)
		s.mood(&"happy")
		await s.wait(s.human.say(l[0], l[1]) * 0.8)
		if s.over: return _way_in(s)
		if _high <= 0.0 and Porch.now.roof.hangs:         # the shovel goes down, hard. That is enough
			s.sound(&"thud_wood", AT + Vector3.UP * 0.1, 4.0)
			Porch.now.roof.drop(&"shovel")
	await s.until(func() -> bool: return _high > 0.0, 3.0)
	if s.over: return _way_in(s)
	if _high > 0.0: await _under(s)
	_way_in(s)
	if s.over: return
	await s.order(s.human.walk.bind([DOOR, DOOR + Vector3(-0.55, 0.0, -0.5)]), 9.0)
	on = false
	if s.over: return
	await s.order(s.human.close.bind(door.leaf), 16.0)


## One stroke: the snow before the feet goes to the side.
func _stroke(s: MindScene, nr: int) -> void:
	s.human.play(&"sweep")
	s.look(AT + Vector3(0.0, 0.0, 1.0))
	await s.wait(1.1)
	if s.over: return
	strokes += 1
	var field := Porch.now.field
	var z := AT.z + 0.30 + nr * 0.27
	for k in 7: field.press(Vector3(AT.x + (k - 3) * 0.13, 0.0, z), 0.115, Porch.TREAD + 0.012, 0.3)
	var to := Vector3(AT.x + (1.02 if nr % 2 == 0 else -0.95), 0.0, z + 0.15)
	SnowCat.puff(Vector3(AT.x, 0.10, z), 46, 0.8, (to - AT).normalized() * 1.9 + Vector3.UP * 1.3)
	Sfx.play(&"dig", Vector3(AT.x, 0.0, z), 3.0, 0.7)
	World.noise(Vector3(AT.x, 0.0, z), 0.3, &"steps", s.human)
	await s.wait(0.45)
	if s.over: return
	field.mound(to, 0.34, 0.15)
	Sfx.play(&"land_snow", to, 0.0, 0.9)
	await s.wait(0.5)
	s.human.stop_play()


## Up to the chest in it.
func _under(s: MindScene) -> void:
	s.human.stop_play()
	s.look(null)
	s.mood(&"oh")
	await s.wait(1.5)
	if s.over: return
	s.look(Vector3(AT.x, 3.4, 6.3))                       # up. There is nothing left up there
	await s.wait(1.3)
	if s.over: return
	var cat := World.cat as Cat
	s.look(cat)
	var l := _one(CAT_DID if _by_cat else UNDER)
	await s.wait(s.human.say(l[0], l[1]) + 0.5)
	if s.over: return
	_shed()
	await s.wait(0.5)
	# they begin again
	for i in 2:
		if s.over: return
		await _stroke(s, i)
	if s.over: return
	await s.wait(0.5)
	_plop()
	s.mood(&"oh")
	await s.wait(1.1)
	if s.over: return
	l = _one(LAST)
	await s.wait(s.human.say(l[0], l[1]))
	s.tell(&"sigh")


## The end, whatever has ended it: nobody takes a shovel into the house, and nobody stays outside of the map.
func _way_in(s: MindScene) -> void:
	_shed()
	_take_shovel(false)
	if s.over:
		on = false
		if _human and _human.global_position.z > 4.7:
			_human.walk([DOOR])                              # another scene waits: it begins inside


func _take_shovel(take: bool) -> void:
	var h := _human
	if h == null or take == (h.hands.broom != null and h.hands.broom.has_meta(&"shovel")): return
	var shovel := Porch.now.shovel
	if take:
		if h.hands.broom: return
		h.hands.take_broom(true)
		h.hands.broom.set_meta(&"shovel", true)
		for c in h.hands.broom.get_children(): c.queue_free()
		var n := Node3D.new()
		n.rotation.y = PI                                 # the hollow side away from Robin
		h.hands.broom.add_child(n)
		PorchMake.shovel_looks(n)
		MoverLamps.join(n, World.SEE_HUMAN)
		shovel.visible = false
		shovel.solids.collision_layer = 0
	else:
		h.hands.take_broom(false)
		shovel.visible = true
		shovel._put(shovel.home)
		shovel.solids.collision_layer = World.L_FURNITURE


# =====================================================================  what lies on them

func _make() -> void:
	if _heap != null: return
	var k := Kit.new()
	k.sheet(40, 14, func(u: float, v: float) -> Vector3:
		var a := TAU * u
		var r := lerpf(0.20, 0.66, pow(v, 0.85))
		var y := 1.02 * (1.0 - smoothstep(0.0, 1.0, v)) + 0.03
		var p := Vector3(cos(a) * r, y, -sin(a) * r * 0.86)
		return p * (1.0 + 0.10 * PorchMake.bumps(p * 3.0) + 0.05 * PorchMake.bumps(p * 9.0)), Kit.HERE, PorchMake.snow(), Vector2(3.0, 1.0))
	_heap = k.build(self, "Heap", Kit.HERE, false)
	_heap.top_level = true
	for size: Vector3 in [Vector3(0.23, 0.13, 0.24), Vector3(0.17, 0.075, 0.15), Vector3(0.17, 0.075, 0.15)]:
		var c := Kit.new()
		PorchMake.cushion(c, size, Kit.HERE, PorchMake.snow(), size.x * 30.0)
		var m := c.build(self, "Cap", Kit.HERE, false)
		m.top_level = true
		_caps.append(m)


## It slides off when Robin moves.
func _shed() -> void:
	if _high <= 0.0 and _cap <= 0.0: return
	if _human:
		SnowCat.puff(_human.global_position + Vector3.UP * 0.8, 70, 1.6, Vector3.UP * 0.6)
		SnowCat.puff(_human.motion.head_at(), 24, 1.0, Vector3.UP * 0.4)
		if _high > 0.0: Porch.now.field.mound(_human.global_position, 0.5, 0.10)
		Sfx.play(&"land_snow", _human.global_position, 3.0, 0.8)
	_high = 0.0
	_cap = 0.0


## One lump was still up there.
func _plop() -> void:
	if _human == null: return
	plops += 1
	_make()
	_cap = 1.0
	set_process(true)
	var p := _human.motion.head_at()
	SnowCat.puff(p + Vector3.UP * 0.16, 40, 1.1, Vector3.UP * 0.5)
	Sfx.play(&"land_snow", p, 5.0, 0.75)
	World.noise(p, 0.3, &"thud", self)
	get_tree().create_timer(4.5, false, true).timeout.connect(_shed)


func _process(_dt: float) -> void:
	if _human == null or _heap == null: return
	_heap.visible = _high > 0.0
	_heap.global_position = Vector3(_human.global_position.x, Porch.TREAD, _human.global_position.z)
	var m := _human.motion
	var b := _human.global_basis.orthonormalized()
	var c := m.chest_at()
	for i in 3:
		_caps[i].visible = _cap > 0.0
		_caps[i].global_transform = Transform3D(b, m.head_at() + Vector3.UP * 0.115) if i == 0 else Transform3D(b * Basis(Vector3.BACK, 0.35 if i == 1 else -0.35), c + b * Vector3(-0.17 if i == 1 else 0.17, 0.135, 0.02))
	if _high <= 0.0 and _cap <= 0.0:
		_heap.visible = false
		set_process(false)


## The boards are a hand lower than the floor of the room, and who walks there leaves a trail.
func _physics_process(_dt: float) -> void:
	if _human == null: return
	var p := _human.global_position
	var y := (Porch.TREAD + 0.01) * smoothstep(5.02, 5.42, p.z)
	if absf(p.y - y) > 0.0005: _human.global_position.y = y
	if p.z > Porch.Z0 and p.distance_to(_step) > 0.24:
		_step = p
		var side := _human.global_basis.x * (0.09 if fposmod(p.z, 0.5) < 0.25 else -0.09)
		Porch.now.field.press(p + side, 0.085, Porch.TREAD + 0.015, 0.8)
		Sfx.play(&"step_snow", p, 2.0, 0.75)
	if not on and p.z < 4.9:
		_human.global_position.y = 0.0
		set_physics_process(false)


## A new day, or the title.
func back() -> void:
	_high = 0.0
	_cap = 0.0
	if _human: _take_shovel(false)
	on = false
