extends Node3D
## The dust bunnies: a herd of fourteen, made of the hair that this cat has lost. Dust, no animals: sneeze at one and it goes "pff" and gathers somewhere else.
##   Under.now.part(&"bunnies").herd.list         all of them, src/under/bunnies/bunny.gd: burst(), roll(v), fly(v), hear(at, loud)
##   Under.now.part(&"bunnies").on_cat()          how many lie on the cat
## For machines: each bunny is in the group "under_blow". The storm (T11) may call fly(v) as often as it likes.

const ORDER := 60
const Looks := preload("res://src/under/bunnies/looks.gd")
const Herd := preload("res://src/under/bunnies/herd.gd")
const Blanket := preload("res://src/under/bunnies/blanket.gd")
const Slipper := preload("res://src/under/bunnies/slipper.gd")

var herd: Herd
var looks: Looks
var slipper: Slipper
var cost_usec := 0

var _under: Node3D
var _metronome: Node


func _init() -> void:
	process_priority = 5                          # after the body of the cat, on which some of them sit
	set_process(false)


func other(id: StringName) -> Node: return _under.call(&"part", id)


func on_cat() -> int: return herd.blanket.call(&"count") if herd else 0


func build(under: Node3D) -> void:
	_under = under
	looks = Looks.new()
	await looks.build(self, under, Herd.COUNT)
	slipper = Slipper.new()
	slipper.found_place.connect(looks.on_fleece)
	(under.call(&"zone", &"dunes") as Node3D).add_child(slipper)
	await slipper.build(under)
	herd = Herd.new()
	herd.name = "Herd"
	herd.blanket = Blanket.new(herd)
	add_child(herd)
	herd.process_priority = 4
	herd.setup(slipper)
	herd.set_process(false)


func wake() -> void:
	var cat := World.cat as Cat
	var body := cat.get_meta("body") as CatBody if cat.has_meta("body") else null
	looks.dye(CatBody.COATS.get(body.coat_name if body else &"gray", CatBody.COATS[&"gray"]))
	_join(cat.landed, _landed)
	_join(Bus.noise, _noise)
	_join(Bus.cat_meowed, _meowed)
	var paw := cat.get_node_or_null(^"Paw")
	if paw: _join(Signal(paw, &"swatted"), _swatted)
	_metronome = other(&"metronome")
	if _metronome and _metronome.has_signal(&"ticked"): _join(Signal(_metronome, &"ticked"), _ticked)
	herd.settle()
	herd.set_process(true)
	set_process(true)


func sleep() -> void:
	herd.set_process(false)
	set_process(false)
	herd.blanket.call(&"clear")


static func _join(s: Signal, to: Callable) -> void: if not s.is_connected(to): s.connect(to)


func _process(_dt: float) -> void:
	var t0 := Time.get_ticks_usec()
	for i in herd.list.size():
		var b := herd.list[i]
		if b.is_new: looks.show(i, b.place(), b.custom(), b.colour())
	looks.send(get_viewport().get_camera_3d())
	cost_usec = herd.cost_usec + Time.get_ticks_usec() - t0


# --- what happens in the hall. All of these are called while the cat is in the house, too ---

func _landed(fall: float, high: float) -> void:
	if not is_processing() or fall < 1.0 and high < 0.15: return
	herd.landed_on(World.cat.global_position - World.cat.global_basis.z * 0.05, 0.13)


func _swatted(_what: Variant, at: Vector3) -> void:
	if not is_processing(): return
	var cat := World.cat as Cat
	if not herd.batted(at, cat.ahead()): herd.batted(cat.global_transform * Vector3(0, 0.07, -0.26), cat.ahead())


func _noise(at: Vector3, loud: float, kind: StringName, source: Node) -> void: if is_processing() and kind != &"tick": herd.heard(at, loud, source)          # the tufts would never do anything else
func _meowed(_kind: StringName, at: Vector3) -> void: if is_processing(): herd.called(at)
func _ticked(_side: Variant = null) -> void: if is_processing(): herd.ticked((_under.call(&"zone", &"spire") as Node3D).global_position + Vector3(33.2, 3.2, 0.0))
