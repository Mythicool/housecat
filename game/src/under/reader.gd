extends RefCounted
## Every shader of the place, and the aged ones of the house, are read and translated on other cores before a part asks for them. On the main core each of them stopped the picture for 10 to 60 ms. The textures are asked for here too.
## Another core alone is not enough: while the engine translates, whoever changes a thing in the picture waits for the same lock. So the program begins with it while the house is still being built (start.gd), where nobody plays.
##   Reader.begin(node)      at the start of the program, or never
##   await Reader.done(node)      before the first part is built
##   Reader.end()        when the program ends: a job that nobody has collected crashes it at its very end (docs/under/REVIEW.md, exit1)
## The files are read by the engine's own readers, never with load() inside a job: a file that includes others waits there until the main core has gone through its list of calls. While the program ends nobody goes through it any more. The window was closed, and the program stayed for ever (exit2).

const Close := preload("res://src/under/close.gd")
const Boards := preload("res://src/under/above/boards.gd")
const Plain := preload("res://src/under/plain.gd")
## The shaders that get an aged copy down here (close.gd). One that is missing in this list costs a stop while somebody plays, nothing else: t_under_ways --only=smooth names it.
const AGED: Array[String] = ["res://shaders/house/house.gdshader", "res://shaders/house/cloth.gdshader", "res://shaders/house/velvet.gdshader", "res://shaders/house/mint.gdshader", "res://shaders/house/fibres.gdshader",
	"res://shaders/house/homespun.gdshader", "res://shaders/house/living_book.gdshader", "res://src/under/cliffs/binding.gdshader"]

## The textures of the place. The house waits for all that were asked for before it shows its first picture (TexBaker.finish). Later each of them makes one picture of 40 to 60 ms.
const TEXTURES: Array[StringName] = [&"tex_close", &"tex_felt", &"floor_tex", &"stone_tex", &"wool_knit", &"velvet_pile"]

static var _job := -1
static var _is_done := false
static var _has_begun := false
static var _in_a_hurry := false          ## the program ends: the job stops after the shader that it has in its hands
static var _files: Array[Resource] = []          ## held until the job has seen them
static var _plain: Array[StandardMaterial3D] = []          ## held as long as the program runs, see plain.gd


## Stands for the place: Close.teach() rests between two shaders, and here nobody waits for a picture.
class Hasty extends Node3D:
	func breath() -> void: pass


static func begin(node: Node) -> void:
	if _is_done or _has_begun: return
	_has_begun = true
	Close.need_cracks()
	for t in TEXTURES: Close.texture(t)
	var paths: Array[String] = []
	paths.assign(AGED.filter(func(path: String) -> bool: return ResourceLoader.exists(path)))
	for folder in Close.OURS: paths.append_array(_shaders_in(folder))
	for path in paths: ResourceLoader.load_threaded_request(path)
	for path in paths:
		while ResourceLoader.load_threaded_get_status(path) == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			await node.get_tree().process_frame
			if not is_instance_valid(node) or not node.is_inside_tree():          # whoever comes next begins again
				_has_begun = false
				return
		_files.append(ResourceLoader.load_threaded_get(path))
	_job = WorkerThreadPool.add_task(_read, false, "The Under reads its shaders")


static func done(node: Node) -> void:
	begin(node)
	while not _is_done or _job >= 0:
		if _job >= 0 and WorkerThreadPool.is_task_completed(_job): end()
		else: await node.get_tree().process_frame


static func end() -> void:
	if _job < 0: return
	_in_a_hurry = true
	# The engine may need this core for what it does on the other one. Only waiting here would never end.
	while not WorkerThreadPool.is_task_completed(_job):
		RenderingServer.force_sync()
		OS.delay_msec(1)
	WorkerThreadPool.wait_for_task_completion(_job)
	_in_a_hurry = false
	_job = -1
	_has_begun = _is_done
	_files.clear()


## The files with the shared parts too. The aged shaders ask for them, and all of them have to be in memory before the job begins.
static func _shaders_in(folder: String) -> Array[String]:
	var r: Array[String] = []
	for f in ResourceLoader.list_directory(folder):
		if f.ends_with("/"): r.append_array(_shaders_in(folder.path_join(f.trim_suffix("/"))))
		elif f.get_extension() in ["gdshader", "gdshaderinc"]: r.append(folder.path_join(f))
	return r


## The job. Every file is in memory by now, so no load() in here has to wait for the main core.
static func _read() -> void:
	var hasty := Hasty.new()
	Close.teach(hasty)
	hasty.free()
	for s: Shader in Close._taught.values():
		if _in_a_hurry: return
		s.get_rid()
	for path in AGED:
		if _in_a_hurry: return
		var old := Close.aged(load(path)) if ResourceLoader.exists(path) else null
		if old: old.get_rid()
	if _in_a_hurry: return
	var sky := Boards.moving(Close.aged(load(AGED[0])))
	if sky: sky.get_rid()
	_plain = Plain.all()
	for m in _plain:
		if _in_a_hurry: return
		m.get_rid()
	_is_done = true
