class_name Tricks
extends Node
## The judge of the nonsense. Tricks.me is null when this part is not loaded. Others only send Bus.trick(id, words, points, pos), the rest is done here:
##   run       tricks that follow each other are one run, with points (TrickRun)
##   innocent  the cat washes a paw, nothing happened (Innocent)

static var me: Tricks

var run := TrickRun.new()
var innocent := Innocent.new()


func _init() -> void:
	name = "Tricks"
	me = self


func _ready() -> void:
	run.name = "Run"
	innocent.name = "Innocent"
	add_child(run)                   # first, the key to wash ends the run before it looks innocent
	add_child(innocent)
	run.ended.connect(innocent.after_run)


func _exit_tree() -> void:
	if me == self: me = null


## The best run of a room, 0 = nobody has done anything here yet.
func best_in(_room: StringName) -> int: return 0


static func room_name(room: StringName) -> String: return {&"bath": "Bathroom", &"living": "Living room", &"utility": "Laundry room", &"outside": "Garden"}.get(room, String(room).capitalize())
