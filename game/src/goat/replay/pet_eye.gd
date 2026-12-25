class_name PetEye
extends Node
## Takes the small pictures. One view of 384 x 216 that is drawn once for each picture and rests otherwise. A second, flat view paints it into the next free place of a ring of twelve,
## with the faults of a cheap lens and with number and time in the corner. Nothing is read back from the card before a film is complete, and then without waiting for it.
##   eye.take(lens, "CAM 2 16:41", true)      eye.read([3, 4, 5 ...], path, func(i: Image) -> void: ...)      PetEye.photo(...)

const RING := 12
const COLS := 4
const FOV := 60.0                ## up and down. The bent lens shows about 85 degrees from side to side

var taken := 0                   ## all pictures so far, for the tests
var last_usec := 0
var _view := SubViewport.new()
var _cam := Camera3D.new()
var _strip := SubViewport.new()
var _paint := TextureRect.new()
var _mat := ShaderMaterial.new()
var _dots := Dots.new()
var _env: Environment
var _next := 0
static var _jobs: Array[int] = []          ## films that are being cut on another core
static var _shut := false                  ## the house is going, no more films


## Number and time, in the letters that such cameras have: 5 x 7 points.
class Dots extends Control:
	const LETTERS := {
		"0": "0e11131519110e", "1": "040c040404040e", "2": "0e11010204081f", "3": "1f02040201110e", "4": "02060a121f0202", "5": "1f101e0101110e", "6": "0608101e11110e", "7": "1f010204080808",
		"8": "0e11110e11110e", "9": "0e11110f01020c", ":": "000c0c000c0c00", "C": "0e11101010110e", "A": "0e1111111f1111", "M": "111b1515111111", " ": "00000000000000",
	}
	var words := "": set = _put

	func _put(w: String) -> void:
		words = w
		queue_redraw()

	func _draw() -> void:
		var x := 0.0
		for k in words.length():
			var code: String = LETTERS.get(words[k], LETTERS[" "])
			for y in 7:
				var bits := code.substr(y * 2, 2).hex_to_int()
				for b in 5: if bits & (1 << (4 - b)): 
					draw_rect(Rect2(x + b * 2.0 + 1.0, y * 2.0 + 1.0, 2.0, 2.0), Color(0, 0, 0, 0.55))
					draw_rect(Rect2(x + b * 2.0, y * 2.0, 2.0, 2.0), Color(0.96, 0.97, 0.94))
			x += 12.0


func _ready() -> void:
	_shut = false
	name = "Eye"
	var root := get_tree().root
	_strip.disable_3d = true
	_strip.size = Film.SIZE * Vector2i(COLS, RING / COLS)
	_strip.render_target_clear_mode = SubViewport.CLEAR_MODE_NEVER
	_strip.render_target_update_mode = SubViewport.UPDATE_DISABLED
	_strip.gui_disable_input = true
	add_child(_strip)
	_view.size = Film.SIZE
	_view.msaa_3d = root.msaa_3d                              # the same way of drawing as the game itself, or every material is prepared twice
	_view.positional_shadow_atlas_size = 0                    # lamps throw no shadows in here. Nobody sees that in a picture of this size, and it is half of the price
	_view.render_target_update_mode = SubViewport.UPDATE_DISABLED
	_view.gui_disable_input = true
	_strip.add_child(_view)                                   # a view inside of a view is drawn first
	_view.add_child(_cam)
	_cam.fov = FOV
	_cam.near = 0.012
	_cam.far = 40.0
	_cam.current = true
	_cam.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF      # it jumps from one camera to the other
	_mat.shader = load("res://shaders/goat/pet_cam.gdshader")
	_mat.set_shader_parameter("size", Vector2(Film.SIZE))
	_paint.texture = _view.get_texture()
	_paint.size = Film.SIZE
	_paint.material = _mat
	_strip.add_child(_paint)
	_strip.add_child(_dots)


func _environment() -> Environment:
	var e := World.light.env.duplicate() as Environment
	e.ssao_enabled = false
	e.ssr_enabled = false
	e.glow_enabled = false
	e.volumetric_fog_enabled = false
	e.adjustment_enabled = false
	return e


## One picture from this place. Returns its place in the ring.
func take(lens: Transform3D, words: String) -> int:
	var t0 := Time.get_ticks_usec()
	if _env == null and World.light:
		_env = _environment()
		_cam.environment = _env
	var night := 0.0
	if World.light:
		var l: float = World.light.bounce.brightness(lens.origin, -lens.basis.z)
		if l < 0.0: l = World.light.sky_side.y
		night = 1.0 - smoothstep(0.035, 0.075, l)
		_env.tonemap_exposure = HouseLight.EYE * pow(maxf(l, 0.012), -HouseLight.ADAPT) * lerpf(1.0, 2.2, night)
	_cam.global_transform = lens.orthonormalized()
	_mat.set_shader_parameter("night", night)
	_mat.set_shader_parameter("dice", float(taken % 97) * 1.37)
	var i := _next
	_next = (_next + 1) % RING
	var at := Vector2(i % COLS, i / COLS) * Vector2(Film.SIZE)
	_paint.position = at
	_dots.position = at + Vector2(12, 10)
	_dots.words = words
	_view.render_target_update_mode = SubViewport.UPDATE_ONCE
	_strip.render_target_update_mode = SubViewport.UPDATE_ONCE
	taken += 1
	last_usec = Time.get_ticks_usec() - t0
	return i


## The pictures at these places of the ring as one film. It is cut and written to `path` on another core, then `done` gets the finished Image. Call it one picture of the game after the last take.
func read(places: Array, path: String, done: Callable) -> bool:
	var rd := RenderingServer.get_rendering_device()
	if rd == null: return false
	var t := RenderingServer.texture_get_rd_texture(_strip.get_texture().get_rid())
	if not t.is_valid(): return false
	var size := _strip.size
	return rd.texture_get_data_async(t, 0, PetEye._arrived.bind(size, places, path, done)) == OK


static func _arrived(d: PackedByteArray, size: Vector2i, places: Array, path: String, done: Callable) -> void:
	if _shut or d.size() != size.x * size.y * 4: return
	_tidy(false)
	_jobs.append(WorkerThreadPool.add_task(PetEye._cut.bind(d, size, places, path, done), false, "a film of a pet camera"))


## Forgets the films that are finished. all: waits for the others, too.
static func _tidy(all: bool) -> void:
	for j: int in _jobs.duplicate():
		if not all and not WorkerThreadPool.is_task_completed(j): continue
		WorkerThreadPool.wait_for_task_completion(j)
		_jobs.erase(j)


## A film that is still being cut when the program ends meets scripts that are not there any more, and the program crashes without a word (exit 139).
func _exit_tree() -> void:
	_shut = true
	_tidy(true)


static func _cut(d: PackedByteArray, size: Vector2i, places: Array, path: String, done: Callable) -> void:
	var all := Image.create_from_data(size.x, size.y, false, Image.FORMAT_RGBA8, d)
	var film := Image.create_empty(Film.SIZE.x * Film.GRID.x, Film.SIZE.y * Film.GRID.y, false, Image.FORMAT_RGBA8)
	for k in places.size():
		film.blit_rect(all, Rect2i(Vector2i(places[k] % COLS, places[k] / COLS) * Film.SIZE, Film.SIZE), Film.cell(k).position)
	film.convert(Image.FORMAT_RGB8)
	# Keep compression off the main thread even when the camera hasn't decided to save yet.
	if path != "": film.save_jpg(path, 0.82)
	else: film.set_meta(&"replay_jpeg", film.save_jpg_to_buffer(0.82))
	_hand_over.call_deferred(film, done)


static func jpeg(film: Image) -> PackedByteArray:
	if film.has_meta(&"replay_jpeg"): return film.get_meta(&"replay_jpeg")
	return film.save_jpg_to_buffer(0.82)


static func _hand_over(film: Image, done: Callable) -> void:
	if done.is_valid(): done.call(film)
