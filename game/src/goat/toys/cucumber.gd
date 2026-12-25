class_name Cucumber
extends Node
## The law of nature: a cat that has not looked at a cucumber for a while, and then finds it close by, goes straight up. The longer it has not looked, the higher.
## So a cucumber is a trampoline that can be carried around: put it down, walk three steps, turn round.
## The cucumbers themselves are common loose things (Props, kind "cucumber"). This node watches them: five times a second when the cat is far away, in every tick when it is near.

const NEAR := 1.25               ## metres. Farther away it is only a vegetable
const VIEW := 4.5                ## metres. Up to here the cat notices it calmly
const FORGET := 1.4              ## seconds without a look, and it is a stranger again
const LONG := 8.0                ## seconds after which it cannot get worse
const LOW := 5.6                 ## metres per second upwards, from .. to
const HIGH := 6.6
const BACK := 1.6
const CONE := 0.42               ## cosine of the half angle in which the cat sees, 65 degrees
const GASP := 0.10               ## seconds between the look and the jump
const DOUBT := 1.6               ## seconds after the landing in which the cat stares at it

static var now: Cucumber

var jumps := 0
var _seen := {}                  ## id of the prop -> time of the last look
var _gasp := -1.0
var _doubt := 0.0
var _which: Prop
var _long := 0.0
var _held := []                  ## attention and moods of the cat before the fright
var _air := false
var _list: Array[Prop] = []
var _timer := Timer.new()


static func steps() -> Array:
	return [
		{"at": 402, "name": "Buying vegetables", "run": func() -> void:
			if World.house == null or World.house.get_node_or_null("Kitchen") == null: return
			Props.make(&"cucumber", Kit.put(-3.30, KitchenParts.TOP, -4.47, 82), {}, false)
			Props.make(&"cucumber", KitchenMachines.FRIDGE * Kit.put(-0.05, 0.337, 0.44, 84), {"hanging": true})},          # it hangs, because the shelves of a shut refrigerator are asleep
		{"at": 722, "name": "Misunderstanding vegetables", "run": func() -> void:
			if World.cat == null or World.props == null: return
			World.stage.add_child(Cucumber.new())},
	]


func _init() -> void:
	name = "Cucumbers"


func _ready() -> void:
	now = self
	process_physics_priority = 20          # after the cat
	set_physics_process(false)
	_timer.wait_time = 0.2
	_timer.timeout.connect(_look_out)
	add_child(_timer)
	_timer.start()


func _exit_tree() -> void:
	if now == self: now = null


## Is one of them close enough to matter?
func _look_out() -> void:
	_list.clear()
	var at := World.cat.global_position
	for p: Prop in get_tree().get_nodes_in_group(&"prop_cucumber"):
		if p.is_broken or p.is_queued_for_deletion(): continue
		if p.global_position.distance_squared_to(at) < (VIEW + 0.5) * (VIEW + 0.5): _list.append(p)
	set_physics_process(not _list.is_empty() or _gasp >= 0.0 or _doubt > 0.0 or _air)


func _physics_process(dt: float) -> void:
	var cat := World.cat as Cat
	if _gasp >= 0.0:
		_gasp += dt
		_scare(cat)
		if _gasp > GASP: _up(cat)
		return
	if _air or _doubt > 0.0:
		_after(cat, dt)
		return
	for p in _list:
		if not is_instance_valid(p) or p.is_broken or p.is_queued_for_deletion(): continue
		var id := p.get_instance_id()
		if cat.holding == p:                       # in the mouth it is only a green thing
			_seen[id] = Props.now()
			continue
		if not sees(cat, p): continue
		var away: float = Props.now() - float(_seen.get(id, -100.0))
		var near := p.center().distance_to(cat.global_position + Vector3.UP * 0.12) < NEAR
		var calm := cat.mode != Cat.Mode.GROUND or cat.acts.is_busy() or cat.locked or cat.recover > 0.8
		if away > FORGET and near:
			if calm: continue                      # not now. It is not seen yet either
			_begin(cat, p, away)
			return
		_seen[id] = Props.now()


## The cat has it in front of its eyes, and nothing stands in between.
static func sees(cat: Cat, p: Prop) -> bool:
	var eye := cat.global_transform * Vector3(0, 0.22, -0.14)
	var to := p.center() - eye
	var far := to.length()
	if far > VIEW: return false
	var flat := Vector3(to.x, 0.0, to.z)
	if far > 0.12 and flat.length() > 0.06 and flat.normalized().dot(cat.ahead()) < CONE: return false
	var h := cat.ray(eye, p.center() + Vector3.UP * 0.02)
	return h.is_empty() or (h.position as Vector3).distance_to(p.center()) < 0.13


func _begin(cat: Cat, p: Prop, away: float) -> void:
	_which = p
	_long = clampf((away - FORGET) / (LONG - FORGET), 0.0, 1.0)
	_seen[p.get_instance_id()] = Props.now()
	_gasp = 0.0
	var m := Toys.motion()
	_held = [cat.attention, m.mood_scared if m else 0.0, m.mood_annoyed if m else 0.0]
	cat.attention = p
	_scare(cat)
	Sfx.play(&"meow_hiss", cat.global_position + Vector3.UP * 0.2, 6.0, 1.1)


## Every hair up, ears flat, the mouth open.
func _scare(_cat: Cat) -> void:
	var m := Toys.motion()
	if m == null: return
	m.mood_scared = 1.0
	m.mood_annoyed = 0.95
	m.face.fright = 1.0


func _up(cat: Cat) -> void:
	_gasp = -1.0
	if not is_instance_valid(_which) or cat.mode == Cat.Mode.CARRIED:
		_calm_down(cat)
		return
	jumps += 1
	_air = true
	_doubt = DOUBT
	var from := cat.global_position - _which.center()
	from.y = 0.0
	from = from.normalized() if from.length() > 0.05 else -cat.ahead()
	var top := cat.global_position + Vector3.UP * 0.3
	Toys.sound(&"cucumber_boing", &"spring", top, 6.0, 0.8)
	World.noise(top, 0.45, &"hiss", cat)
	cat.launch(Vector3.UP * lerpf(LOW, HIGH, _long) + from * BACK, &"cucumber")
	Toys.trick(&"cucumber", "CUCUMBER", 40, top)
	Bus.moment.emit(0.5, top)


## In the air, and for a while after it: the cat does not take its eyes off the thing.
func _after(cat: Cat, dt: float) -> void:
	if is_instance_valid(_which): _seen[_which.get_instance_id()] = Props.now()
	if _air:
		_scare(cat)
		if cat.mode != Cat.Mode.FALL: _air = false
		return
	_doubt -= dt
	var m := Toys.motion()
	if m:
		m.mood_annoyed = minf(m.mood_annoyed, 0.75)
		m.mood_scared = minf(m.mood_scared, 0.55)
	if _doubt <= 0.0 or not is_instance_valid(_which): _calm_down(cat)


func _calm_down(cat: Cat) -> void:
	_doubt = 0.0
	_air = false
	if is_same(cat.attention, _which) or not is_instance_valid(_which): cat.attention = null
	var m := Toys.motion()
	if m and _held.size() == 3:
		m.mood_scared = _held[1]
		m.mood_annoyed = _held[2]
	_held = []
