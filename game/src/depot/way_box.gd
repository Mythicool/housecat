extends Node3D
## The box that takes the cat to the Depot and home again. One stands beside the front door (light of the house), one in the hall.
## Its long side lies along z, the cat looks to -z, where the hand hole is. While somebody rides in it: Cat.ride(this, seat(), "loaf"), the box leans, slides and jumps, and a paw can go out of the hole.

const Carton := preload("res://src/depot/carton.gd")
const Steel := preload("res://src/depot/steel.gd")

const SIZE := Vector3(0.60, 0.36, 0.46)        ## of the carton, whose long side lies along its x
const FLOOR := 0.014
const SEAT := Vector3(0.0, FLOOR, 0.055)
const SLIDE := 0.062                           ## so far the cat slides to the side
const LEAN := 0.13                             ## radians
const HOLE := Vector3(0.0, 0.272, -0.30)       ## the middle of the hand hole
const OPEN_AT_HOME := 0.5                      ## the flaps stand up and out. Wide open the long one hangs down before the label
const STEEP := 0.60                            ## how steep the eye of the game stands over the open box: flatter it sees only cardboard
const GROPES := 0.7                            ## seconds that a paw feels around out there
const RED := Color(0.62, 0.05, 0.035)
const PAPER := Color(0.86, 0.85, 0.80)

var carton: Node3D
var rider: Cat = null
var leans := false                             ## the stick leans the box, the paw key sends a paw out of the hole
var open_share := 0.0
var _lean := 0.0
var _lean_v := 0.0
var _hop := 0.0                                ## metres above the ground after a bump
var _hop_v := 0.0
var _paw := 0.0
var _from := Transform3D.IDENTITY
var _settled := 1.0
var _hit := false                              ## it lies against one side already
var _label: MeshInstance3D
var _ticket: MeshInstance3D


## words: what the label says. at_home: lit by the rooms of the house.
func setup(words: String, at_home: bool) -> void:
	carton = Carton.open(self, Transform3D(Basis(Vector3.UP, -PI * 0.5), Vector3.ZERO), SIZE, {"seed": 11, "tint": Color(0.93, 0.89, 0.84), "worn": 0.72, "hole": true, "label": &"none"})
	_label = Steel.sign(carton, words, Transform3D(Basis(Vector3.BACK, 0.035), Vector3(-0.02, 0.165, SIZE.z * 0.5 + 0.0022)), Vector2(0.40, 0.19), RED, PAPER)
	if not at_home: return
	var look := carton.look as MeshInstance3D
	look.material_override = _for_home(look.mesh.surface_get_material(0), "way_carton")
	_label.material_override = _for_home((_label.mesh as QuadMesh).material, "way_words")


func _for_home(from: Material, shader: String) -> ShaderMaterial:
	var m := from.duplicate() as ShaderMaterial
	m.shader = load("res://shaders/depot/%s.gdshader" % shader)
	return m


func say(words: String, ticket: Mesh = null) -> void:
	var m := _label.get_active_material(0).duplicate() as ShaderMaterial
	Steel.write(m, words)
	_label.material_override = m
	# The long-side address faces the aisle. Repeat the printer's sticker on
	# the short end facing the loading plate, only for the trip home.
	if ticket and not _ticket:
		_ticket = MeshInstance3D.new()
		_ticket.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_ticket.transform = Kit.put(SIZE.x * 0.5 + 0.0025, 0.174, 0.068, 90, 0, -6).scaled_local(Vector3.ONE * 1.57)
		carton.add_child(_ticket)
	if _ticket:
		_ticket.mesh = ticket
		_ticket.visible = ticket != null


## 0 shut, 1 open.
func flaps(share: float) -> void:
	open_share = clampf(share, 0.0, 1.0)
	carton.call(&"flaps", open_share)


## Moves the flaps there. Stops when the box leaves the tree.
func swing(to: float, seconds: float) -> void:
	var from := open_share
	var t := 0.0
	while t < seconds:
		await get_tree().physics_frame
		t += 1.0 / Engine.physics_ticks_per_second
		flaps(lerpf(from, to, smoothstep(0.0, 1.0, t / seconds)))


## Is the cat in here, on its paws, near the middle?
func holds(cat: Cat) -> bool:
	var p := to_local(cat.global_position)
	return absf(p.x) < SIZE.z * 0.5 - 0.03 and absf(p.z) < SIZE.x * 0.5 - 0.03 and p.y > -0.02 and p.y < 0.12


# --- somebody rides in it ---

static func seat() -> Transform3D: return Transform3D(Basis.IDENTITY, SEAT)


## softly: from where it stands now it turns to its place within a moment.
func take(cat: Cat, softly := false) -> void:
	rider = cat
	_from = global_transform.affine_inverse() * cat.global_transform if softly else seat()
	_settled = 0.0 if softly else 1.0
	cat.ride(self, _from, &"loaf")
	cat.set_meta(&"taste", Vector2(0.0, STEEP))
	carton.body.collision_layer = 0            # the eye of the game would climb straight up to see the cat behind these walls


func let_go() -> void:
	if is_instance_valid(rider):
		_paw_back(rider)
		rider.remove_meta(&"taste")
	rider = null
	_paw = 0.0
	carton.body.collision_layer = World.L_FURNITURE
	leans = false
	_lean = 0.0
	_lean_v = 0.0
	_hop = 0.0
	_hop_v = 0.0
	carton.transform = Transform3D(Basis(Vector3.UP, -PI * 0.5), Vector3.ZERO)


## The street is bad. v: metres per second upwards.
func bump(v: float) -> void: _hop_v = maxf(_hop_v, v)


func ride_words() -> String: return "Out of the box"


## CatStunt asks this in every tick before it puts the cat on its seat.
func steer(cat: Cat, stick: Vector2, dt: float) -> void:
	var goal := stick.x if leans else 0.0
	_lean_v += ((goal - _lean) * 70.0 - _lean_v * 8.0) * dt
	_lean = clampf(_lean + _lean_v * dt, -1.0, 1.0)
	if absf(_lean) > 0.92 and not _hit:
		_hit = true
		var hard := clampf(absf(_lean_v) * 0.2, 0.2, 1.0)
		Sfx.play(&"depot_box_slide", global_position, 0.0, randf_range(0.9, 1.1))
		Sfx.play(&"thud_paper", global_position, lerpf(-8.0, 2.0, hard), 0.8)
		World.cam.kick(0.10 * hard)
		_lean_v *= -0.25
	elif absf(_lean) < 0.6: _hit = false
	_hop_v -= 9.8 * dt
	_hop = _hop + _hop_v * dt
	if _hop <= 0.0:
		if _hop_v < -0.25:
			Sfx.play(&"depot_box_bump", global_position)
			Sfx.play(&"thud_paper", global_position, clampf(-12.0 - _hop_v * 8.0, -12.0, 2.0), 0.65)
			World.cam.kick(clampf(-_hop_v * 0.14, 0.03, 0.16))
		_hop = 0.0
		_hop_v = 0.0
	carton.transform = Transform3D(Basis(Vector3.BACK, -_lean * LEAN) * Basis(Vector3.UP, -PI * 0.5), Vector3(0.0, _hop, 0.0))
	_settled = minf(_settled + dt / 0.4, 1.0)
	cat.stunt.at = _from.interpolate_with(Transform3D(Basis(Vector3.BACK, -_lean * LEAN), SEAT + Vector3(_lean * SLIDE, _hop * 1.6, 0.0)), smoothstep(0.0, 1.0, _settled))
	_reach(cat, dt)


## The paw goes out of the hand hole and feels around.
func _reach(cat: Cat, dt: float) -> void:
	if leans and _paw <= 0.0 and Input.is_action_just_pressed(&"paw") and cat.listening():
		_paw = GROPES
		Sfx.play(&"whoosh_flip", global_position, -8.0, 1.5)
	if _paw <= 0.0: return
	_paw -= dt
	if _paw <= 0.0:
		_paw_back(cat)
		return
	cat.stunt.how = &"push"
	var motion := cat.get_node_or_null(^"Motion") as CatMotion
	if motion: motion.paw_target = global_transform * (HOLE + Vector3(_lean * SLIDE + sin(_paw * 24.0) * 0.022, -0.01, -0.07 * sin(_paw / GROPES * PI)))


func _paw_back(cat: Cat) -> void:
	if cat.stunt.how == &"push": cat.stunt.how = &"loaf"
	var motion := cat.get_node_or_null(^"Motion") as CatMotion
	if motion: motion.paw_target = null
