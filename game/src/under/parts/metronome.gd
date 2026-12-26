extends Node3D
## The great metronome on the plinth of the spire. It ticks through the whole hall, and one can hold on.
##   Under.now.part(&"metronome").beat()     beats a second: 0.75 to 2.3, 0 when it stands still
##   signal ticked(side)                     1: the rod passes the middle to the south, -1: to the north
##   .own_sound = false                      somebody else makes the tick (T10)
##   .rock(3.0)                              a blow against the weight, metres per second to the south. A stopped one goes again
##   .weight_at()                            where the weight is, in the world
##   .has_cat()                              the cat rides on it

signal ticked(side: int)

const ORDER := 35
const Work := preload("res://src/under/shell_work.gd")
const Case := preload("res://src/under/metronome/case.gd")
const Swing := preload("res://src/under/metronome/swing.gd")
const Rider := preload("res://src/under/metronome/rider.gd")
const Bat := preload("res://src/under/metronome/bat.gd")

var swing: Swing
var rider: Rider
var bat: Bat
var own_sound := true
var cost_usec := 0


func build(under: Node3D) -> void:
	process_physics_priority = -20           # the weight moves before the cat goes with it
	set_physics_process(false)
	await Case.ask(under)
	swing = Swing.new()
	(under.call(&"zone", &"spire") as Node3D).add_child(swing)
	Work.show(swing, "Case", await Work.mesh(under, func(k: Kit) -> void:
		Case.case(k, Swing.height_of)
		Case.reel(k)))
	Work.show(swing.rod, "Steel", await Work.mesh(under, Case.rod))
	Work.show(swing.bob, "Brass", await Work.mesh(under, Case.bob))
	Work.show(swing.key, "Wings", await Work.mesh(under, Case.key))
	Case.bodies(swing)
	swing.ticked.connect(_tock)
	rider = Rider.new(swing)
	add_child(rider)
	bat = Bat.new(swing)
	CatStunt.catchers.append(rider.aimed)
	set_physics_process(true)


func wake() -> void:
	var paw := World.cat.get_node_or_null(^"Paw")
	if paw and not paw.is_connected(&"swatted", _swatted): paw.connect(&"swatted", _swatted)


func sleep() -> void:
	if swing == null: return
	rider.stop()
	swing.rest()


func _exit_tree() -> void:
	if rider: CatStunt.catchers.erase(rider.aimed)


func beat() -> float: return swing.beat() if swing else 0.0
func rock(v: float) -> void: swing.rock(v)
func weight_at() -> Vector3: return swing.weight_at()
func has_cat() -> bool: return rider != null and rider.rider != null


func _physics_process(dt: float) -> void:
	var t0 := Time.get_ticks_usec()
	swing.tick(dt)
	bat.tick(dt)
	cost_usec = Time.get_ticks_usec() - t0


func _tock(side: int) -> void:
	var at := Swing.PLACE + Vector3(-1.0, 1.4, 0.0)
	if own_sound: Sfx.impact(&"wood", &"wood", 3.2 if side > 0 else 2.8, at, 1.5 if side > 0 else 1.1)
	World.noise(at, 0.25, &"tick", swing)
	ticked.emit(side)


## A paw against the key winds it, a paw against the weight gives it a push.
func _swatted(what: Variant, _at: Vector3) -> void:
	if swing == null or not swing.is_visible_in_tree() or what is Prop: return
	var cat := World.cat as Cat
	var paw := cat.global_transform * Vector3(0.0, 0.15, -0.30)
	if paw.distance_to(swing.key.global_position + Vector3.BACK * 0.3) < 0.75:
		swing.wind()
		Sfx.impact(&"metal", &"metal", 1.6, swing.key.global_position, 0.4)
	elif paw.distance_to(swing.weight_at()) < 0.8: rock(signf(cat.ahead().z) * 2.0)
