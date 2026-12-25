extends Node
## Autoload "World". Holds the shared references and small helpers. Any reference can be null when a test loads only some modules, so check first.

signal booted                    ## all modules are built

const L_WORLD := 1 << 0          ## physics layers, same order as in project.godot
const L_FURNITURE := 1 << 1
const L_PROPS := 1 << 2
const L_CAT := 1 << 3
const L_HUMAN := 1 << 4
const L_INTERACT := 1 << 5
const L_PAW := 1 << 6
const L_DEBRIS := 1 << 7
const L_CAMERA := 1 << 8
const SOLID := L_WORLD | L_FURNITURE   ## everything the cat can stand on that does not move by itself
const SEE_CAT := 1 << 10         ## picture layers (VisualInstance3D.layers) of bodies that always move, see src/house/mover_lamps.gd
const SEE_HUMAN := 1 << 11

var main: Node
var stage: Node3D                ## every 3D thing goes under here
var clock: Clock
var house: Node3D
var light: Node
var cat: Node3D
var human: Node3D
var sim: Node
var ui: Node
var props: Node3D                ## all loose things, see src/props/props.gd
var cam: Camera3D                ## the camera of the game (a test can use its own)
var scenes := {}                 ## name -> Callable: what Robin can do besides, see HumanMind.add_scene. Not a static variable, or the program crashes when it ends
var rng := RandomNumberGenerator.new()
var args := {}                   ## words after "--" on the command line: --hour=8 gives args.hour = "8"
var is_booted := false
var is_test := false
## No compute shaders: the browser, or --rendering-method gl_compatibility on a PC. Everything that they would make comes from a pack, see src/gen/web_pack.gd. False in a test without a window.
var web := DisplayServer.get_name() != "headless" and RenderingServer.get_rendering_device() == null
var state: StringName = &"title"


func read_args() -> void:
	for a: String in OS.get_cmdline_user_args():
		var s := a.trim_prefix("--")
		var i := s.find("=")
		if i < 0: args[s] = "1"
		else: args[s.left(i)] = s.substr(i + 1)
	is_test = args.has("auto")
	rng.seed = int(arg("seed", "20261222"))


func arg(key: String, fallback := "") -> String:
	return str(args.get(key, fallback))


func set_state(s: StringName) -> void:
	if s == state: return
	state = s
	Bus.state_changed.emit(s)


## Waits until the next picture is drawn. A test without a window never draws one, there it waits for the next round of the game.
func drawn() -> void:
	if DisplayServer.get_name() == "headless": await get_tree().process_frame
	else: await RenderingServer.frame_post_draw


## Straight line test. Returns {} or {position, normal, collider, rid, shape}.
func ray(from: Vector3, to: Vector3, mask := SOLID, exclude: Array[RID] = []) -> Dictionary:
	var q := PhysicsRayQueryParameters3D.create(from, to, mask, exclude)
	return stage.get_world_3d().direct_space_state.intersect_ray(q)


## What a body is made of, for steps, claws and impacts: wood tile carpet fabric metal glass ceramic paper plant plastic stone skin.
func surface(body: Object, fallback := &"wood") -> StringName:
	if body and body.has_meta("surf"): return body.get_meta("surf")
	return fallback


## Tells everybody about a sound that people can hear.
func noise(pos: Vector3, loudness: float, kind: StringName, source: Node = null) -> void:
	Bus.noise.emit(pos, loudness, kind, source)


func _process(delta: float) -> void:
	_time += delta
	RenderingServer.global_shader_parameter_set(&"game_time", _time)
	if cat: RenderingServer.global_shader_parameter_set(&"cat_pos", Vector4(cat.global_position.x, cat.global_position.y, cat.global_position.z, 1.0))
var _time := 0.0
