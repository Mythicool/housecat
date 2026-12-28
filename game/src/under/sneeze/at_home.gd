extends Node
## A cat that comes home dusty: gray paws on the carpet, dust in the coat for a minute, and one small sneeze before Robin. It sleeps while the cat is clean and costs nothing then.

const Face := preload("res://src/under/sneeze/face.gd")
const Blast := preload("res://src/under/sneeze/blast.gd")

const LONG := 80.0               ## seconds until a cat full of dust is clean
const PAW := Color(0.40, 0.375, 0.345)
const NEAR := 2.6                ## metres from Robin
const ENDS: Array[StringName] = [&"title", &"quit", &"vet", &"bath_day"]          ## after these it is another cat, or a washed one

var coat := 0.0
var sneezed := false
var prints := 0                  ## gray ones, for the tests
var _count := 0
var _had := [0, 0, 0, 0]         ## what each paw carried a tick ago
var _wait := 0.0
var _shown := -1.0


func _init() -> void: set_physics_process(false)


func _ready() -> void:
	Bus.spells_end.connect(func(why: StringName) -> void: if why in ENDS: clean())


func start(how: float) -> void:
	coat = how
	sneezed = how < 0.25
	prints = 0
	_wait = 0.0
	_shown = -1.0
	if coat < 0.04:
		clean()
		return
	var p := _prints()
	_count = p.count if p else 0
	_had = [0, 0, 0, 0]
	set_physics_process(true)


## Back into the Under: the coat goes along, see parts/sneeze.gd.
func stop() -> void:
	coat = 0.0
	set_physics_process(false)


func clean() -> void:
	stop()
	var b := Face._body()
	if b: b._dye()


static func _prints() -> Prints: return World.props.get_node_or_null(^"Prints") as Prints if World.props else null


func _physics_process(dt: float) -> void:
	var cat := World.cat as Cat
	if cat == null: return
	coat -= dt / LONG * (6.0 if cat.acts.rest == &"groom" else 1.0)
	if coat <= 0.0:
		clean()
		return
	if absf(coat - _shown) > 0.02:
		_shown = coat
		var b := Face._body()
		if b: Face.dye(b, coat)
	_paws()
	if not sneezed: _sneeze(cat, dt)


## The prints of the game know no dust, so they are laid as an unknown dirt and painted gray right after.
## Whose print it is the paws tell: one that carries less than a tick ago has just left one. The colour of the print itself cannot be read yet, a MultiMesh gives back what it draws between two ticks.
func _paws() -> void:
	var p := _prints()
	if p == null: return
	var stepped: Array[int] = []
	for i in 4: if p._dirt[i] < _had[i]: stepped.append(i)
	var ground := (World.cat as Cat).floor_body
	var in_snow := is_instance_valid(ground) and ground.has_meta(&"paw_tracks")          # there a paw leaves a hole, whatever it carries
	if p.count - _count == stepped.size() and not in_snow:
		for k in stepped.size():
			if p._kind[stepped[k]] != &"dust": continue          # milk and soil stay what they are
			prints += 1
			p.multimesh.set_instance_custom_data((_count + k) % Prints.MOST, Color(PAW.r, PAW.g, PAW.b, World._time))
	_count = p.count
	if coat > 0.12:
		for i in 4:
			if p._dirt[i] > 0 and p._kind[i] != &"dust": continue
			p._kind[i] = &"dust"
			p._dirt[i] = maxi(p._dirt[i], int(Prints.STEPS * clampf(coat * 0.9, 0.15, 0.7)))
	for i in 4: _had[i] = p._dirt[i]


func _sneeze(cat: Cat, dt: float) -> void:
	var robin := World.human as Human
	if robin == null or robin.global_position.distance_to(cat.global_position) > NEAR or cat.mode != Cat.Mode.GROUND or absf(cat.speed) > 0.6: return
	_wait += dt
	if _wait < 0.8: return
	sneezed = true
	var at := Blast.mouth_of(cat)
	Sfx.play(&"sneeze", at, 3.0, 1.2)
	Grains.toss(&"fluff", at, cat.ahead() * 0.9, 9, 0.5, Color(0.62, 0.58, 0.53))
	World.noise(at, 0.2, &"sneeze", cat)
	Bus.cat_did.emit(&"small_sneeze", null)
	Bus.cute.emit(&"sneeze", at, 0.4)
	get_tree().create_timer(0.9).timeout.connect(func() -> void:
		if is_instance_valid(robin): robin.say(["Bless you. Where have you BEEN?", "Bless you, Smokey. Is that DUST?", "Under the sofa again? Bless you."][randi() % 3], &"happy"))
