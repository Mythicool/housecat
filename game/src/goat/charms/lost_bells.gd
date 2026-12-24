class_name LostBells
extends Node3D
## Nine bells of cats that lived here before, on places where only a trick leads. Charms owns this node and keeps what was found.
##   nearest() -> Vector3 or null: for the key V. A bell answers the bell of the cat from RINGS metres, and a meow from CALLS metres.

signal taken(id: String)

const RINGS := 2.5
const CALLS := 3.5
const TOUCH := 0.24              ## metres between the body of the cat and the bell
const LIST := [                  # id, name, one sentence, colour of the collar
	["shelf", "Minka", "Slept here from 1998 to 2009. Mostly.", Color(0.10, 0.22, 0.46)],
	["fridge", "Professor", "Knew how the refrigerator opens. Told nobody.", Color(0.16, 0.30, 0.17)],
	["wardrobe", "The Duchess", "Owned this wardrobe. The people were allowed to use the lower part.", Color(0.36, 0.08, 0.30)],
	["lamp", "Edison", "Wanted to know where the light sleeps. It was warm there.", Color(0.66, 0.44, 0.08)],
	["television", "Olga", "Always watched from behind. The end was the same.", Color(0.30, 0.30, 0.32)],
	["curtain", "Captain", "Went up in spring. Came down with the fire brigade.", Color(0.05, 0.10, 0.26)],
	["tree", "Angel", "Was the star of this tree. For eleven minutes.", Color(0.74, 0.70, 0.60)],
	["tub", "Moby", "Fell in once. It was never mentioned again.", Color(0.10, 0.44, 0.46)],
	["door", "", "That is your name. The collar is very old.", Color(0.40, 0.05, 0.06)],
]
## The tones of the bells. All nine together are one chord.
const TONES := [60, 64, 67, 71, 74, 76, 79, 83, 86]


class Bell:
	extends Node3D
	var id := ""
	var nr := 0
	var on: Node3D               ## what it hangs on or lies on. It goes with it
	var at := Transform3D.IDENTITY
	var looks: MeshInstance3D
	var ring := 0.0              ## how much it swings now
	var lost := true

	func place() -> Vector3: return global_position + Vector3.UP * 0.02


var bells: Array[Bell] = []
var cost_usec := 0
var _time := 0.0
var _turn := 0
var _quiet := 0.0
var _later: Array = []           ## [seconds, bell, how loud]
var _body: CatBody


func _init() -> void:
	name = "LostBells"


func _ready() -> void:
	for i in LIST.size():
		var spot := _spot(LIST[i][0])
		if spot.is_empty(): continue             # that room is not there
		var b := Bell.new()
		b.name = "Bell_" + LIST[i][0]
		b.id = LIST[i][0]
		b.nr = i
		b.at = spot.at
		b.looks = MeshInstance3D.new()
		b.looks.mesh = CharmShapes.lost_bell(LIST[i][3])
		b.looks.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		b.looks.visibility_range_end = 12.0
		b.add_child(b.looks)
		if spot.has("on"):
			b.on = spot.on
			b.on.add_child(b)
			b.transform = b.at
		else:
			add_child(b)
			b.global_transform = b.at
			if World.house and World.house.get("view"): World.house.view.attach(spot.room, b)
		bells.append(b)
	Bus.cat_meowed.connect(_on_meow)
	var c := World.cat as Cat
	if c and c.has_meta("body"):
		_body = c.get_meta("body") as CatBody
		if _body: _body.jingled.connect(_on_jingle)


## Where it is: at in the world, or in the space of the thing `on` that carries it.
static func _spot(id: String) -> Dictionary:
	var house := World.house
	if house == null: return {}
	match id:
		"shelf":
			if house.find_child("OpenShelf", true, false) == null: return {}
			return {"room": &"kitchen", "at": KitchenPlaces.SHELF * Kit.put(-0.03, KitchenPlaces.BOARDS[3], 0.255, 170)}
		"fridge": return {"room": &"kitchen", "at": Kit.put(-1.775, 1.80, -3.235, 100)} if house.find_child("FridgeDoor", true, false) else {}
		"wardrobe": return {"room": &"bedroom", "at": Kit.put(2.72, 2.19, 2.66, 70)} if house.find_child("WardrobeCarcassClothes", true, false) else {}
		"lamp":                                  # on the rim of the shade that swings: who hangs on it, has it
			var swing := LampSwing.all.get(&"living") as LampSwing
			if swing: return {"on": swing.shade, "at": Transform3D(Basis(Vector3.BACK, PI) * Basis(Vector3.UP, 0.6), Vector3(0.0, -0.522, 0.232))}
			var l := house.find_child("FloorLamp", true, false) as Node3D
			if l == null: return {}
			var body := l.find_child("Body", true, false) as Node3D           # what swings when somebody lets it swing
			return {"on": body if body else l, "at": Transform3D(Basis(Vector3.BACK, PI) * Basis(Vector3.UP, 0.6), Vector3(0.075, 1.425, 0.085))}
		"television": return {"room": &"living", "at": Kit.put(-1.34, 0.50, -0.635, 200)} if house.find_child("TvScreen", true, false) else {}
		"curtain": return {"room": &"living", "at": Kit.put(-2.62, 2.330, 4.905, 10)} if house.find_child("CurtainRod_living_south", true, false) else {}
		"tree":
			var t := FirTree.now
			return {"on": t._top, "at": Kit.put(-0.13, 1.62, -0.16, 50)} if t else {}
		"tub": return {"room": &"bath", "at": Transform3D(Basis.IDENTITY, BathFixtures.P.TUB) * Kit.put(-0.19, 0.0, 0.66, 30)} if house.find_child("ClawfootBath", true, false) else {}
		"door": return {"room": &"entry", "at": Transform3D(Basis(Vector3(0, 0, -1), Vector3(-1, 0, 0), Vector3(0, 1, 0)), Vector3(2.319, 2.032, 1.095))} if house.find_child("Hall", true, false) else {}          # its collar hangs over the corner of the frame
	return {}


# --- what was found ---

## found: ids that are not lost any more
func show_lost(found: Array) -> void:
	_later.clear()
	for b in bells:
		b.lost = not found.has(b.id)
		b.looks.visible = b.lost


func by_id(id: String) -> Bell:
	for b in bells: if is_instance_valid(b) and b.id == id: return b
	return null


## The nearest one that is still lost, or null.
func nearest(most := INF) -> Bell:
	var c := World.cat as Node3D
	if c == null: return null
	var best: Bell = null
	var far := most
	for b in bells:
		if not is_instance_valid(b) or not b.lost or not b.is_inside_tree(): continue
		var d := b.global_position.distance_to(c.global_position + Vector3.UP * 0.15)
		if d < far:
			far = d
			best = b
	return best


static func title(nr: int) -> String:
	var n: String = LIST[nr][1]
	return n if n != "" else str(Cfg.v("game/cat_name"))


# --- how it sounds ---

func _on_meow(_kind: StringName, _at: Vector3) -> void:
	for b in bells:
		if not is_instance_valid(b) or not b.lost or b.global_position.distance_to((World.cat as Node3D).global_position) > CALLS: continue
		_later.append([0.4 + 0.14 * _later.size(), b, -1.0])


func _on_jingle(strength: float) -> void:
	if _quiet > 0.0 or strength < 0.08 or World.state != &"playing": return
	var b := nearest(RINGS)
	if b == null: return
	_quiet = 1.5
	_later.append([0.22, b, -7.0])


func _sound(b: Bell, db: float) -> void:
	b.ring = 1.0
	Sfx.play(&"bell", b.place(), db + 6.0, 0.80 + 0.02 * b.nr)


## Every new bell plays the ones before it, too. The ninth ends the chord.
func chord(count: int, at: Vector3) -> void:
	Toys.sound(&"bell_found", &"", at)
	for i in count:
		get_tree().create_timer(0.085 * i, false).timeout.connect(func() -> void: Sfx.note(&"vibes", TONES[i], at, 2.0 if i == count - 1 else -7.0))


# --- the tick ---

func _physics_process(dt: float) -> void:
	var t0 := Time.get_ticks_usec()
	_time += dt
	_quiet -= dt
	for i in range(_later.size() - 1, -1, -1):
		_later[i][0] -= dt
		if _later[i][0] > 0.0: continue
		var b: Variant = _later[i][1]
		if is_instance_valid(b) and (b as Bell).lost: _sound(b, _later[i][2])
		_later.remove_at(i)
	for b in bells:
		if not is_instance_valid(b) or b.ring <= 0.0: continue
		b.ring = maxf(b.ring - dt * 1.3, 0.0)
		b.looks.basis = Basis(Vector3.BACK, 0.42 * b.ring * sin(_time * 21.0))
	_turn += 1
	if _turn % 2 == 0 and World.state == &"playing": _touch()
	cost_usec = Time.get_ticks_usec() - t0


func _touch() -> void:
	var c := World.cat as Cat
	if c == null or c.mode == Cat.Mode.CARRIED: return
	var x := c.global_transform
	var a := x * Vector3(0, 0.15, 0.16)
	var b := x * Vector3(0, 0.16, -0.24)
	for l in bells:
		if not is_instance_valid(l) or not l.lost: continue
		var p := l.place()
		if p.distance_squared_to(x.origin) > 0.8: continue
		if c.mode == Cat.Mode.RIDE and is_instance_valid(c.stunt.on) and l.on and c.stunt.on.get_parent() == l.on.get_parent():          # the cat hugs the lamp on which it hangs
			taken.emit(l.id)
			continue
		var near := Geometry3D.get_closest_point_to_segment(p, a, b).distance_to(p)
		var m := c.get_node_or_null(^"Motion") as CatMotion
		if m: near = minf(near, minf(m.mouth().origin.distance_to(p), minf(m.paw_at(0).distance_to(p), m.paw_at(1).distance_to(p))) + 0.05)
		if near < TOUCH: taken.emit(l.id)
