class_name Tricks
extends Node
## The judge of the nonsense. Tricks.me is null when this part is not loaded. Others only send Bus.trick(id, words, points, pos), the rest is done here:
##   run       tricks that follow each other are one run, with points (TrickRun)

static var me: Tricks

var run := TrickRun.new()


func _init() -> void:
	name = "Tricks"
	me = self


func _ready() -> void:
	run.name = "Run"
	add_child(run)


func _exit_tree() -> void:
	if me == self: me = null
