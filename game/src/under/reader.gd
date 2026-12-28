extends RefCounted
## Every shader of the place, and the aged ones of the house, are read and translated on another core before a part asks for them. On the main core each of them stopped the picture for 10 to 60 ms. The textures are asked for here too.
## Another core alone is not enough: while the engine translates, whoever changes a thing in the picture waits for the same lock. So the program begins with it while the house is still being built (start.gd), where nobody plays.
##   Reader.begin()      at the start of the program, or never
##   await Reader.done(node)      before the first part is built
##   Reader.end()        when the program ends: a job that nobody has collected crashes it at its very end (docs/under/REVIEW.md, exit1)

const Close := preload("res://src/under/close.gd")
const Boards := preload("res://src/under/above/boards.gd")
## The shaders that get an aged copy down here (close.gd). One that is missing in this list costs a stop while somebody plays, nothing else: t_under_ways --only=smooth names it.
const AGED: Array[String] = ["res://shaders/house/house.gdshader", "res://shaders/house/cloth.gdshader", "res://shaders/house/velvet.gdshader", "res://shaders/house/mint.gdshader", "res://shaders/house/fibres.gdshader",
	"res://shaders/house/homespun.gdshader", "res://shaders/house/living_book.gdshader", "res://src/under/cliffs/binding.gdshader"]

## The textures of the place. The house waits for all that were asked for before it shows its first picture (TexBaker.finish), and the card needs a tenth of a second and more for each.
const TEXTURES: Array[StringName] = [&"tex_close", &"tex_felt", &"floor_tex", &"stone_tex", &"wool_knit", &"velvet_pile"]

static var _job := -1
static var _is_done := false


## Stands for the place: Close.teach() rests between two shaders, and here nobody waits for a picture.
class Hasty extends Node3D:
	func breath() -> void: pass


static func begin() -> void:
	if _is_done or _job >= 0: return
	Close.need_cracks()
	for t in TEXTURES: Close.texture(t)
	_job = WorkerThreadPool.add_task(_read, false, "The Under reads its shaders")


static func done(node: Node) -> void:
	begin()
	while _job >= 0 and not WorkerThreadPool.is_task_completed(_job): await node.get_tree().process_frame
	end()


static func end() -> void:
	if _job < 0: return
	# The engine may need this core for what it does on the other one. Only waiting here would never end.
	while not WorkerThreadPool.is_task_completed(_job):
		RenderingServer.force_sync()
		OS.delay_msec(1)
	WorkerThreadPool.wait_for_task_completion(_job)
	_job = -1
	_is_done = true


static func _read() -> void:
	var hasty := Hasty.new()
	Close.teach(hasty)
	hasty.free()
	for s: Shader in Close._taught.values(): s.get_rid()
	for path in AGED:
		var old := Close.aged(load(path)) if ResourceLoader.exists(path) else null
		if old: old.get_rid()
	var sky := Boards.moving(Close.aged(load(AGED[0])))
	if sky: sky.get_rid()
