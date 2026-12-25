class_name ThreeOClock
extends Node3D
## For three minutes the house believes that it is three in the morning: two clocks knocked down, an alarm clock hit three times in ten seconds, or the real hour. World.clock goes on as always.
##   Hours.me.three.start(&"clocks")      .stop(&"over")      .on      .left

const LONG := 180.0
const ZOOM := 12.0               ## seconds until the zoomies are back
const BLUE := Color(0.35, 0.48, 0.90)
const DARK := 0.62               ## seconds until the lights are out. Then everything changes at once
const HITS := 3
const WITHIN := 10.0
const ENDS: Array[StringName] = [&"bath_day", &"vet", &"guest", &"plumber", &"baking"]

var on := false
var left := 0.0
var walk := ShelfWalk.new()
var why: StringName
var starts := 0
var _t := 0.0                    ## seconds since it began
var _back := -1.0                ## seconds since it has ended, the clocks still turn back
var _night := false              ## the dark moment is over
var _time := 0.0
var _hits: Array[float] = []
var _hit_at := -1.0
var _down := {}                  ## clocks that were knocked down today
var _beats := 0
var _door := 0.0
var came := false                ## Robin has said what time it is
var _pillow: Node3D
var _lucky := false
var _clumsy := 0.4
var _spin_from := 0.0


func _init() -> void:
	name = "Three"
	process_mode = Node.PROCESS_MODE_PAUSABLE


func _ready() -> void:
	for p in Props.all: if p.kind == &"alarm_clock": ClockFace.on(p)
	Bus.spells_end.connect(stop)
	Bus.prop_fell.connect(_on_fell)
	Bus.morning.connect(func(_d: int) -> void: _down.clear())
	Bus.event_started.connect(func(id: StringName) -> void:
		if id == &"cat_hour": start(&"real")
		elif id in ENDS: stop(id))
	var cat := World.cat as Cat
	cat.stepped.connect(_on_step)
	cat.hit_wall.connect(_on_wall)
	var paw := cat.get_node_or_null(^"Paw") as CatPaw
	if paw:
		paw.swatted.connect(func(n: Node, _at: Vector3) -> void: _hit(n))
		paw.batted.connect(func(p: Prop, _n: int) -> void: _hit(p))
	_make_pillow()


func _exit_tree() -> void: LivingClock.pretend = -1.0


# =====================================================================  how it begins

func _hit(n: Node) -> void:
	var p := n as Prop
	if p == null or p.kind != &"alarm_clock" or on or World.state != &"playing" or _time - _hit_at < 0.12: return
	_hit_at = _time
	_hits.append(_time)
	while not _hits.is_empty() and _time - _hits[0] > WITHIN: _hits.remove_at(0)
	Sfx.play(&"ding", p.global_position, -1.0, 1.0 + 0.19 * _hits.size())
	if _hits.size() >= HITS: start(&"alarm")


func _clock_down(what: Node) -> void:
	if on: return
	_down[what.get_instance_id()] = true
	Sfx.play(&"ding", (what as Node3D).global_position, -3.0, 0.9)
	if _down.size() >= 2: start(&"clocks")


## The clock on the wall is screwed on, but a cat that is thrown against it counts too.
func _on_wall(_n: Vector3, speed: float) -> void:
	if on or speed < 2.0 or World.house == null: return
	var c := World.house.find_child("WallClock", true, false) as LivingClock
	if c == null or c.global_position.distance_to(World.cat.global_position) > 0.42: return
	c.jolt()
	_clock_down(c)


func _on_fell(p: Node, _speed: float, by_cat: bool) -> void:
	if on:
		if walk.fell(p): Bus.trick.emit(&"gallop", "Herd of horses", 9 + walk.fallen, (p as Node3D).global_position)
		return
	if by_cat and p is Prop and (p as Prop).kind == &"alarm_clock": _clock_down(p)


func start(reason: StringName) -> void:
	if on or World.state != &"playing" or World.light == null: return
	if World.sim: for id in ENDS: if World.sim.director.is_on(id): return        # what ends it does not let it begin either
	on = true
	why = reason
	starts += 1
	left = LONG
	_t = 0.0
	_back = -1.0
	_night = false
	came = false
	_door = 2.0
	_hits.clear()
	_down.clear()
	walk.forget()
	walk.fallen = 0
	_spin_from = World.clock.hour if World.clock else 12.0
	_beats = 0
	if reason == &"real":                        # it is dark already, and nobody has to be deceived
		_fall_night()
		return
	World.light.mood(&"hours_dark", Color(0.015, 0.02, 0.05), 1.0, 0.25)
	Sfx.play(&"lamp_creak" if Sfx.find(&"lamp_creak") != &"" else &"floor_creak", World.cat.global_position + Vector3.UP, 4.0, 0.6)


## The lights are out: now it is three.
func _fall_night() -> void:
	_night = true
	World.light.mood(&"hours", BLUE, 0.35 if why == &"real" else 0.92, 0.0)
	var cat := World.cat as Cat
	cat.energy_burst = 1.0
	var window := cat.global_position + (Vector3(3.0, 1.4, 0) if cat.global_position.x > 0.0 else Vector3(-3.0, 1.4, 0))
	Sfx.play(&"bird_owl", window, 19.0)
	var h := World.human as Human
	if h:
		if h.body.outfit != "pyjama": h.body.wear("pyjama")
		h.body.glasses = false
		_lucky = h.fall.lucky
		_clumsy = h.clumsy
		h.fall.lucky = true
		h.clumsy = 0.9
	if Hours.me.still_new("three", 3): Bus.thought.emit("Three in the morning. At last. RUN.", 4.0)


## Everything is given back. It may be called at any time, also twice.
func stop(_why: StringName = &"over") -> void:
	if not on: return
	on = false
	left = 0.0
	_back = 0.0
	if World.light:
		World.light.mood(&"hours_dark", Color.WHITE, 0.0, 0.0)
		World.light.mood(&"hours", Color.WHITE, 0.0, 0.0)
	walk.forget()
	give_pillow(false)
	var h := World.human as Human
	if _night and is_instance_valid(h):
		h.fall.lucky = _lucky
		h.clumsy = _clumsy
		if h.mind: h.mind.wear_now()
		else: h.dress(World.clock.hour if World.clock else 12.0)
	_night = false


# =====================================================================  while it lasts

func _physics_process(dt: float) -> void:
	_time += dt
	if not on: return
	_t += dt
	left -= dt
	if left <= 0.0:
		stop()
		return
	if not _night:
		if _t >= DARK: _fall_night()
		return
	var cat := World.cat as Cat
	if not cat.zooming: cat.energy_burst = minf(cat.energy_burst + dt / ZOOM, 1.0)
	walk.look(cat)
	_door -= dt
	if _door <= 0.0:
		_door = randf_range(5.0, 9.0)
		_creak(cat)
	if not came and _t > 1.5 and Engine.get_physics_frames() % 30 == 0: _call_robin()


## Until it was played: something more important may be in the way.
func _call_robin() -> void:
	var h := World.human as Human
	if h == null or h.mind == null or h.mind.scene and h.mind.scene.level >= HumanMind.STERN: return
	if h.motion.face.asleep and _beats < 16: return                        # nobody gets up for a cat that sits still
	h.mind.want(&"hours_three", HumanMind.STERN, World.cat, 2.0)          # before Robin has eyes for the shelves


## A hoof. The dice of a gallop: two close together, then a gap, as the legs of the cat really come down.
func _on_step(beat: int, strength: float) -> void:
	if not _night: return
	var cat := World.cat as Cat
	if cat.mode != Cat.Mode.GROUND or absf(cat.speed) < 2.7: return
	_beats += 1
	var hard := clampf(absf(cat.speed) / 5.0, 0.5, 1.2)
	Toys.sound(&"hoof", &"heavy_step", cat.global_position, linear_to_db(hard) + 2.0 * strength, [1.0, 1.09, 0.93, 1.04][beat % 4])
	if _beats % 4 == 0:
		World.noise(cat.global_position, 0.24, &"hoof", cat)
		if cat.camera: cat.camera.kick(0.05)
	walk.beat(cat, _time)


## One door in the neighbourhood moves although nobody is there.
func _creak(cat: Cat) -> void:
	if World.house == null: return
	var best: Door = null
	var least := 6.0
	for d: Door in World.house.doors.values():
		if d.locked or cat.bite.what == d or absf(d.speed) > 0.01: continue
		var mid := d.global_transform * Vector3(d.wide * 0.5, 1.0, 0)
		var far := Vector2(mid.x - cat.global_position.x, mid.z - cat.global_position.z).length()
		if far < 1.3 or far > least: continue
		if World.human and Vector2(mid.x - World.human.global_position.x, mid.z - World.human.global_position.z).length() < 1.4: continue
		best = d
		least = far
	if best: best.open_to(rad_to_deg(best.angle) + 28.0 if best.openness() < 0.5 else 14.0, 0.5)


func _process(dt: float) -> void:
	if on or _back >= 0.0: _turn_clocks(dt)
	if _pillow.visible: _hold_pillow()


## They race to three, and afterwards back to the real hour.
func _turn_clocks(dt: float) -> void:
	var real := World.clock.hour if World.clock else 12.0
	if on:
		var u := smoothstep(0.0, 1.5, _t)
		LivingClock.pretend = lerpf(_spin_from, 27.0, u)
		return
	_back += dt
	var u := smoothstep(0.0, 1.2, _back)
	LivingClock.pretend = lerpf(27.0, 24.0 + real if real > 3.0 else 27.0 + real, u) if u < 1.0 else -1.0
	if u >= 1.0: _back = -1.0


# =====================================================================  the pillow

func _make_pillow() -> void:
	var k := Kit.new()
	k.pillow(Vector3(0.44, 0.12, 0.30), Vector3(0, 0, 0), Mats.of("cotton", Color(0.93, 0.90, 0.83)), 0.0017, 0.0, 0.9)
	_pillow = k.build(self, "Pillow")
	_pillow.top_level = true
	_pillow.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_pillow.visible = false


func give_pillow(yes: bool) -> void: _pillow.visible = yes


## Held by one corner, it hangs down beside the leg.
func _hold_pillow() -> void:
	var h := World.human as Human
	if not is_instance_valid(h):
		_pillow.visible = false
		return
	var hand := h.motion.palm(0).origin
	var b := Basis(Vector3.UP, h.yaw) * Basis(Vector3.BACK, -0.16) * Basis(Vector3.UP, Vector3.BACK, Vector3.RIGHT)          # broad from the front, narrow from the side
	_pillow.global_transform = Transform3D(b, hand + Vector3.DOWN * 0.18 - h.global_basis.x * 0.12)
