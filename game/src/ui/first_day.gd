class_name FirstDay
extends Node
## What a new player meets in the first minute of the first life: Robin comes in with a mug, puts it on the coffee table and says no. And an open box stands in the hall from the first morning.
## Only for a player: a test has it with --ui.

const BOX := Vector3(1.95, 0.0, 1.25)                ## in sight of the arch to the living room, beside the way
const STAND := Vector3(-1.75, 0.0, 0.52)             ## before the coffee table, on the side of the cat bed
const TABLE := Vector3(-1.62, 0.0, 1.16)             ## where the mug goes, about
const UNTIL := 7.6                                   ## hour. Later Robin has other things to do

static var me: FirstDay

var done := false
var stood := false                                   ## the mug stands there, for the test


static func steps() -> Array:
	return [
		{"at": 581, "name": "Leaving a box in the hall", "run": func() -> void:
			if World.house == null or World.house.find_child("Hall", true, false) == null: return
			Sled.box(World.stage, Kit.put(BOX.x, BOX.y, BOX.z, 8.0), Vector3(0.56, 0.36, 0.52), "first box")},
		{"at": 745, "name": "Filling a mug", "run": func() -> void:
			if World.human == null or World.is_test and not World.args.has("ui"): return
			HumanMind.add_scene(&"first_mug", _mug)
			me = FirstDay.new()
			World.stage.add_child(me)},
	]


func _ready() -> void:
	name = "FirstDay"
	Bus.state_changed.connect(func(to: StringName) -> void: if to == &"playing": _begin())


func _exit_tree() -> void: if me == self: me = null


func _begin() -> void:
	var sim := World.sim as Sim
	var robin := World.human as Human
	if done or sim == null or robin == null or robin.mind == null or not robin.mind.has_day: return
	done = true
	if World.clock.day != 1 or World.clock.hour > UNTIL or int(sim.hints.get("robin_mug", 0)) > 0: return
	sim.hints["robin_mug"] = 1
	robin.mind.want(&"first_mug", HumanMind.REACT, World.cat, 20.0)


static func _mug(s: MindScene) -> void:
	s.most = 45.0
	var robin := s.human
	if robin.held("r") == null and robin.held("l") == null: s.mind.things.take_mug()
	var at := Transform3D(Basis.looking_at(TABLE - STAND), STAND)
	if not await s.go(at) or s.over: return
	var mug := robin.held("r") if robin.held("r") else robin.held("l")
	if mug == null: return
	var place: Variant = s.mind.surface_near(mug)
	if place == null: return
	if not await s.order(robin.put_down.bind("r" if robin.held("r") else "l", place), 12.0) or s.over: return
	if me: me.stood = true
	s.look(World.cat)
	await s.face(World.cat.global_position)
	if s.over: return
	await s.wait(robin.say("My coffee. %s. NO." % s.mind.cat_name.to_upper(), &"calm") + 0.5)
	if not s.over: await s.wait(0.6)
