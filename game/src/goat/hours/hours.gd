class_name Hours
extends Node3D
## Its own time and space. Two parts: Hours.me.can (OpenCan) and Hours.me.three (ThreeOClock).
## In the saved life: only which words the player has read. A life that is opened begins at its real hour, with real clocks.

static var me: Hours

var can := OpenCan.new()
var three := ThreeOClock.new()
var known := {}                  ## words that need not be said again


func _init() -> void:
	name = "Hours"
	me = self


func _ready() -> void:
	add_child(can)
	add_child(three)
	if World.sim: (World.sim as Sim).keepers["hours"] = self


func _exit_tree() -> void:
	if me == self: me = null


func pack() -> Dictionary: return {"known": known}


func unpack(d: Dictionary) -> void:
	can.stop()
	three.stop(&"life")
	known = d.get("known", {})


## A line for the first times: true as long as it was not said often enough.
func still_new(what: String, times := 3) -> bool:
	known[what] = int(known.get(what, 0)) + 1
	return int(known[what]) <= times


## Everything new is drawn once behind the loading screen.
func warm_up() -> void:
	if World.cam == null: return
	can.ghost.show_at(World.cam.global_transform * Transform3D(Basis.IDENTITY, Vector3(0, 0, -0.9)), 9.0)
	for i in 3: await get_tree().process_frame
	can.ghost.gone()
