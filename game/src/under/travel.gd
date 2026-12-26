extends RefCounted
## What both ways need: it takes the body of the cat out of the hands of the player for a moment, moves it along a line, and gives it back. Also the blink of an eye between the two worlds.
## Whoever has called take() has to call give(), or stop() when something breaks it off.

var on := false
var eyes := Eyelids.new()
var _was_locked := false
var _lens_from := Transform3D.IDENTITY
var _filming := false
var _screen := CanvasLayer.new()


func _init(owner: Node) -> void:
	_screen.name = "Blink"
	_screen.layer = 40
	_screen.add_child(eyes)
	owner.add_child(_screen)


func cat() -> Cat: return World.cat as Cat


## The keys and the physics of the cat rest. pose: how it looks until give().
func take(mode: Cat.Mode, pose: StringName) -> void:
	var c := cat()
	if not on: _was_locked = c.locked
	on = true
	c.acts.stop()
	c.finder.forget()
	c.ground_move.end_slide()
	c.ground_move.halt()
	c.jump = {}
	c.climbing = {}
	c.locked = true
	c.set_physics_process(false)
	c.mode = mode
	show_as(pose)


func show_as(pose: StringName) -> void:
	var c := cat()
	if c.pose == pose: return
	c.pose = pose
	c.pose_time = 0.0


## One tick of the way. v: metres per second, for the paws and the fur.
func put(at: Transform3D, v: Vector3, dt: float) -> void:
	var c := cat()
	c.global_transform = at
	c.velocity = v
	c.speed = v.length()
	c.pose_time += dt


## The player has the cat again, and it keeps its speed along the floor.
func give(v := Vector3.ZERO) -> void:
	if not on: return
	on = false
	var c := cat()
	c.mode = Cat.Mode.GROUND
	c.global_basis = Basis(Vector3.UP, c.yaw)
	c.locked = _was_locked
	c.set_physics_process(true)
	c.ground_move.start_with(v)


func stop() -> void:
	unfilm()
	give()
	unflat()
	eyes.half(0.0)


## Waits for the next tick of the game, not of a menu. Returns its length.
func tick() -> float:
	var tree := World.stage.get_tree()
	await tree.physics_frame
	while tree.paused: await tree.physics_frame
	return 1.0 / Engine.physics_ticks_per_second


## The cat is a liquid: flat before and behind the gap. much 0 .. 1, gap: metres from its middle, negative is ahead. The same numbers as below a door, see CatSqueeze.
func flat(much: float, gap: float) -> void:
	var s := cat().squeeze
	s.reacher = _still
	s.press = smoothstep(0.0, 0.5, much)
	s.behind = much
	s.beyond = much
	s.gap_at = gap
	s.longer = 0.05 * much
	s.show()


func _still(_goal: PackedVector3Array, _free: PackedByteArray, _dt: float) -> void: pass


## Round again, with the spring of CatSqueeze.
func unflat() -> void:
	var s := cat().squeeze
	if s.reacher == _still: s.reacher = Callable()


## The height of what lies below this place, or the fallback.
func floor_at(p: Vector3, up := 0.25, down := 4.0, fallback := 0.0) -> float:
	var hit := World.ray(p + Vector3.UP * up, p + Vector3.DOWN * down)
	return float(hit.position.y) if not hit.is_empty() else fallback


# --- the eye of the player ---

## The camera of the game stands still and does as we say. In a gap of 17 cm it would look for a better place in every picture, and the fur close to it would dissolve.
func film() -> void:
	var eye := World.cam as CatCamera
	if eye == null: return
	_filming = true
	_lens_from = eye.global_transform
	eye.set_process(false)
	eye._show_cat(true)
	for m: ShaderMaterial in eye._coats:
		m.set_shader_parameter(&"lens_a", Vector3(0.0, -90.0, 0.0))
		m.set_shader_parameter(&"lens_b", Vector3(0.0, -90.0, 0.1))


## share 0 .. 1 of the way from where the eye was to this place.
func film_to(from: Vector3, to: Vector3, share: float) -> void:
	if not _filming or not is_instance_valid(World.cam): return
	World.cam.global_transform = _lens_from.interpolate_with(Transform3D(Basis.looking_at(to - from), from), smoothstep(0.0, 1.0, share))


func unfilm() -> void:
	if not _filming: return
	_filming = false
	var eye := World.cam as CatCamera
	if eye == null: return
	eye._told = Vector3.INF          # it has to tell the fur anew where the lens is
	eye.set_process(true)
	eye.snap()
