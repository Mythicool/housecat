class_name OnceMore
extends Node
## A great run is over (300 points or more), and a paper tab "Again?" stands at the edge for 5 s. The key of the notes shows the end of it once more: the game stands still, and the real cat, the real Robin
## and copies of everything that moved go through the places that were written down, slowly where it was best, seen from the place in the room that sees it best. Any key leaves it.
## Nothing of the game is moved: only the looks of the cat and of Robin (their bodies hang on the nodes that the game moves) and copies of things. So afterwards everything is exactly where it was.
## It writes only while a run of tricks goes on or the pet cameras are awake.
##   OnceMore.me.offered      a clip waits        OnceMore.me.play()   stop()   on        closed     signal: it is over

signal closed

const EACH := 1.0 / 30.0
const KEEP := 13.0               ## seconds in memory: a run lives some seconds longer than its last trick
const BEFORE := 5.6              ## seconds before the last trick
const AFTER := 1.1
const LEAST := 300
const OFFER := 5.0
const MOST := 24                 ## things
const SHARDS := 40
const CAT := [&"pupil", &"lids", &"wink", &"gaze", &"jaw", &"tongue", &"ear_l", &"ear_r", &"whiskers", &"claws", &"puff", &"wet", &"breath"]
const MAN := [&"lids", &"brow_up", &"brow_in", &"smile", &"pucker", &"part", &"pupil", &"gaze", &"breath", &"bends"]

static var me: OnceMore


## One that moves with bones.
class Actor extends RefCounted:
	var body: Node3D             ## CatBody or HumanBody
	var skel: Skeleton3D
	var names: Array
	var _bones: Array = []       ## [position, rotation, scale] of each bone, as it was
	var _values: Array = []
	var _at := Transform3D.IDENTITY

	func _init(of: Node3D, values: Array) -> void:
		body = of
		skel = of.get("skel")
		names = values

	func now() -> Array:
		var b: Array[Transform3D] = []
		for i in skel.get_bone_count(): b.append(skel.get_bone_pose(i))
		return [(body.get_parent() as Node3D).get_global_transform_interpolated() * body.transform, b, names.map(func(n: StringName) -> Variant: return body.get(n))]

	func keep() -> void:
		_bones.clear()
		for i in skel.get_bone_count(): _bones.append([skel.get_bone_pose_position(i), skel.get_bone_pose_rotation(i), skel.get_bone_pose_scale(i)])
		_values = names.map(func(n: StringName) -> Variant: return body.get(n))
		_at = body.transform
		body.top_level = true
		body.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF

	func show(a: Array, b: Array, f: float, dt: float) -> void:
		# A teleport has no places between its two samples.
		if (a[0] as Transform3D).origin.distance_squared_to((b[0] as Transform3D).origin) > 1.0: f = roundf(f)
		body.global_transform = (a[0] as Transform3D).interpolate_with(b[0], f)
		for i in skel.get_bone_count(): skel.set_bone_pose(i, (a[1][i] as Transform3D).interpolate_with(b[1][i], f))
		for i in names.size(): body.set(names[i], lerp(a[2][i], b[2][i], f))
		body._process(dt)

	func give_back() -> void:
		if not is_instance_valid(body): return
		body.top_level = false
		body.transform = _at
		body.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_INHERIT
		for i in _bones.size():
			skel.set_bone_pose_position(i, _bones[i][0])
			skel.set_bone_pose_rotation(i, _bones[i][1])
			skel.set_bone_pose_scale(i, _bones[i][2])
		for i in names.size(): body.set(names[i], _values[i])
		body._process(0.0)
		body.reset_physics_interpolation()


## Something loose. Its looks are remembered, because it may be broken and gone when it is shown.
class Thing extends RefCounted:
	var node: Node3D
	var parts: Array = []        ## [mesh, place, materials, material over all]
	var born := -INF
	var gone := INF              ## when it broke
	var copy: Node3D
	var was_seen := true

	func _init(of: Node3D) -> void:
		node = of
		for c in of.get_children():
			var m := c as MeshInstance3D
			if m == null or m.mesh == null or not m.visible: continue
			parts.append([m.mesh, m.transform, range(m.get_surface_override_material_count()).map(func(i: int) -> Material: return m.get_surface_override_material(i)), m.material_override, m.cast_shadow])

	func make(under: Node) -> void:
		copy = Node3D.new()
		copy.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		for p: Array in parts:
			var m := MeshInstance3D.new()
			m.mesh = p[0]
			m.transform = p[1]
			for i in p[2].size(): m.set_surface_override_material(i, p[2][i])
			m.material_override = p[3]
			m.cast_shadow = p[4]
			copy.add_child(m)
		copy.visible = false
		under.add_child(copy)
		if is_instance_valid(node):
			was_seen = node.visible
			node.visible = false

	func give_back() -> void:
		if copy: copy.queue_free()
		copy = null
		if is_instance_valid(node): node.visible = was_seen


var on := false
var offered := false
var clip: Array[Dictionary] = []
var marks: Array = []            ## [time, words, points] of the tricks
var cost_usec := 0

var _ring: Array[Dictionary] = []          ## {t, cat, man, things {id: place}}
var _tricks: Array = []
var _things := {}                ## id -> Thing
var _wet: Array = []             ## [puddle, time]
var _shards := {}                ## id -> true: those that have been there before
var _now := 0.0
var _due := 0.0
var _cat: Actor
var _man: Actor
var _tab: Control
var _left := 0.0
var _u := 0.0                    ## the place in the clip
var _best := 0.0                 ## time of its greatest trick
var _said := 0
var _eye: Camera3D
var _aim := Vector3.ZERO
var _over: Control
var _view_mode := Node.PROCESS_MODE_INHERIT
var _spare_born := {}            ## body id -> time of its life mark
var _spares: Array = []          ## [spare cat, born, was active] borrowed for playback


static func steps() -> Array:
	return [{"at": 768, "name": "Threading the film", "run": func() -> void:
			if World.cat == null or World.house == null or PetCams.me == null or not World.cat.has_meta("body"): return
			World.stage.add_child(OnceMore.new())}]


func _init() -> void:
	name = "OnceMore"
	me = self
	process_mode = Node.PROCESS_MODE_ALWAYS
	process_priority = 70                      # after the bones are set


func _ready() -> void:
	_cat = Actor.new(World.cat.get_meta("body"), CAT)
	var h := World.human as Human
	if h and h.body: _man = Actor.new(h.body, MAN)
	Bus.trick.connect(func(_id: StringName, words: String, points: int, _at: Vector3) -> void:
		if on: return
		_tricks.append([_now, words, points])
		# Keep the body with its mark because a newer spare may leave before an older one.
		if _id == &"life" and is_instance_valid(Ghosts.me) and not Ghosts.me.lives.spares.is_empty():
			var spare: SpareCat = Ghosts.me.lives.spares.back()
			if is_instance_valid(spare.body): _spare_born[spare.body.get_instance_id()] = _now)
	Bus.run_banked.connect(_on_run)
	Bus.prop_broke.connect(func(p: Node, _at: Vector3, _c: bool) -> void:
		var t: Thing = _things.get(p.get_instance_id())
		if t: t.gone = _now)
	Bus.spells_end.connect(func(why: StringName) -> void: if not on and why != &"paused": _forget())
	if World.props: World.props.child_entered_tree.connect(func(n: Node) -> void: if n is Puddle and not on: _wet.append([n, _now]))


func _exit_tree() -> void:
	if on: _give_back()
	if me == self: me = null


# --- writing down ---

func _awake() -> bool: return Tricks.me != null and Tricks.me.run.is_on() or PetCams.me != null and PetCams.me._alert > 0.0


func _process(dt: float) -> void:
	if on:
		_run(dt)
		return
	if World.state != &"playing" or get_tree().paused:
		if offered: _withdraw()
		return
	_now += dt
	if offered:
		_left -= dt
		if _left <= 0.0: _withdraw()
	if not _awake():
		if not _ring.is_empty() and _now - float(_ring.back().t) > 6.0: _forget()
		return
	_due -= dt
	if _due > 0.0: return
	_due = maxf(_due + EACH, 0.0)
	var t0 := Time.get_ticks_usec()
	_write()
	cost_usec = Time.get_ticks_usec() - t0


func _write() -> void:
	if not _ring.is_empty() and _now - float(_ring.back().t) > 0.5:          # it slept in between
		_ring.clear()
		_things.clear()
	if _ring.is_empty():
		_shards.clear()
		for b in PropShards._bodies: if is_instance_valid(b): _shards[b.get_instance_id()] = true
	var moved := {}
	var eye: Vector3 = World.cat.global_position
	var count := 0
	for p in Props.all:
		if p.sleeping and not p.carried and not _things.has(p.get_instance_id()): continue
		var id := p.get_instance_id()
		if not _things.has(id):
			if count >= MOST or _things.size() >= MOST or p.global_position.distance_squared_to(eye) > 64.0: continue
			_things[id] = Thing.new(p)
		count += 1
		moved[id] = p.get_global_transform_interpolated()
	for b in PropShards._bodies:
		if not is_instance_valid(b) or _shards.has(b.get_instance_id()): continue
		var id := b.get_instance_id()
		if not _things.has(id):
			if _things.size() >= MOST + SHARDS: break
			_things[id] = Thing.new(b)
			_things[id].born = _now
		moved[id] = b.get_global_transform_interpolated()
	_ring.append({"t": _now, "cat": _cat.now(), "man": _man.now() if _man else [], "things": moved})
	while _now - float(_ring[0].t) > KEEP: _ring.pop_front()


func _forget() -> void:
	_withdraw()
	_ring.clear()
	_tricks.clear()
	_things.clear()
	_wet.clear()
	_spare_born.clear()


# --- the tab ---

func _on_run(points: int, _list: Array, _room: StringName) -> void:
	if points < LEAST or on or _ring.size() < 40 or _tricks.is_empty(): return
	var end: float = _tricks.back()[0]
	clip.assign(_ring.filter(func(f: Dictionary) -> bool: return f.t >= end - BEFORE and f.t <= end + AFTER))
	if clip.size() < 40: return
	marks = _tricks.filter(func(m: Array) -> bool: return m[0] >= clip[0].t)
	_tricks.clear()
	offered = true
	_left = OFFER
	if World.ui == null: return
	if _tab: _tab.queue_free()
	var p := Paper.new(Vector2(226, 74), Paper.NOTE, Paper.RIGHT)
	var k := KeyCap.make("notes", 40.0)
	k.position = Vector2(20, 17)
	p.add_child(k)
	var i := Ink.new("Again?", 42.0, Ink.BLUE, Ink.PEN, {"weight": 1.2})
	i.position = Vector2(34.0 + k.size.x, 12)
	p.add_child(i)
	i.write_in(0.25, 0.15)
	p.rotation_degrees = 2.0
	_tab = p
	var ui := World.ui as Ui
	ui.root.add_child(p)
	p.position = Vector2(ui.wide + 20.0, 470.0)
	p.create_tween().tween_property(p, ^"position:x", ui.wide - 206.0, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	Sfx.ui(&"ui_note", -6.0)


func _withdraw() -> void:
	offered = false
	if _tab == null: return
	var p := _tab
	_tab = null
	var t := p.create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	t.tween_property(p, ^"position:x", p.position.x + 260.0, 0.18).set_ease(Tween.EASE_IN)
	t.tween_callback(p.queue_free)


func _input(e: InputEvent) -> void:
	if on:
		var key := e is InputEventKey or e is InputEventMouseButton or e is InputEventJoypadButton or e is InputEventAction
		if key: get_viewport().set_input_as_handled()
		if key and e.is_pressed() and not e.is_echo() and _u > 0.15: stop()
	elif offered and World.state == &"playing" and e.is_action_pressed(&"notes") and not e.is_echo():
		get_viewport().set_input_as_handled()
		play()


# --- once more ---

func play() -> void:
	if on or clip.size() < 2 or World.state != &"playing": return
	_withdraw()
	World.set_state(&"paused")                # ends all spells, as every pause does
	get_tree().paused = true
	on = true
	_u = 0.0
	_said = 0
	_best = clip.back().t - AFTER
	var top := 0
	for m: Array in marks: if m[2] >= top:
		top = m[2]
		_best = m[0]
	_cat.keep()
	if _man and is_instance_valid(_man.body): _man.keep()
	if is_instance_valid(Ghosts.me):
		for spare in Ghosts.me.lives.spares:
			if not spare.is_gone and is_instance_valid(spare.body): _spares.append([spare, _spare_born.get(spare.body.get_instance_id(), -INF), spare.body.is_on])
	for id: int in _things: (_things[id] as Thing).make(self)
	for w: Array in _wet: if is_instance_valid(w[0]): w[0].visible = w[1] < clip[0].t
	for n in World.stage.get_children(): if n is PawMark: n.visible = false          # it comes back by itself
	_eye = Camera3D.new()
	_eye.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_eye.near = 0.03
	_eye.fov = 44.0
	if World.cam: _eye.attributes = World.cam.attributes
	add_child(_eye)
	_eye.global_position = _best_place()
	_aim = _middle(0)
	_look(1.0)
	_eye.make_current()
	var v: VisibleRooms = World.house.view
	_view_mode = v.process_mode
	v.process_mode = Node.PROCESS_MODE_ALWAYS
	v.look(_eye.global_position)
	_frame()
	_run(0.0)


func stop() -> void:
	if not on: return
	_give_back()
	if World.ui: (World.ui as Ui).go_on()
	else:
		get_tree().paused = false
		World.set_state(&"playing")
	closed.emit()


func _give_back() -> void:
	on = false
	_cat.give_back()
	if _man: _man.give_back()
	for id: int in _things: (_things[id] as Thing).give_back()
	for w: Array in _wet: if is_instance_valid(w[0]): w[0].visible = true
	for s: Array in _spares:
		var spare: SpareCat = s[0]
		if not spare.is_gone and is_instance_valid(spare.body): spare.body.set_active(s[2])
	_spares.clear()
	if is_instance_valid(World.cam): World.cam.make_current()
	if _eye: _eye.queue_free()
	_eye = null
	if _over: _over.queue_free()
	_over = null
	if is_instance_valid(World.house) and World.house.view:
		World.house.view.process_mode = _view_mode
		if World.cam: World.house.view.look(World.cam.global_position)
	clip.clear()
	_forget()


## Slow where it was best.
func _rate(t: float) -> float: return lerpf(0.26, 1.0, smoothstep(0.30, 0.65, absf(t - _best - 0.05)))


func _run(dt: float) -> void:
	var t0: float = clip[0].t
	var before := _u
	_u += dt * _rate(t0 + _u)
	var t := t0 + _u
	if t >= float(clip.back().t):
		stop()
		return
	var i := 0
	while i < clip.size() - 2 and float(clip[i + 1].t) <= t: i += 1
	var a := clip[i]
	var b := clip[i + 1]
	var f := clampf((t - a.t) / maxf(b.t - a.t, 0.0001), 0.0, 1.0)
	_cat.show(a.cat, b.cat, f, _u - before)
	if _man and is_instance_valid(_man.body) and not a.man.is_empty(): _man.show(a.man, b.man, f, _u - before)
	for id: int in _things:
		var g: Thing = _things[id]
		if g.copy == null: continue
		var there: bool = t >= g.born and t < g.gone
		if there and a.things.has(id): g.copy.global_transform = (a.things[id] as Transform3D).interpolate_with(b.things.get(id, a.things[id]), f)
		elif there and not g.copy.has_meta("set"): there = _first_place(g, id)
		g.copy.set_meta("set", true)
		g.copy.visible = there
	for w: Array in _wet: if is_instance_valid(w[0]): w[0].visible = t >= w[1]
	for s: Array in _spares:
		var spare: SpareCat = s[0]
		if not spare.is_gone and is_instance_valid(spare.body): spare.body.set_active(bool(s[2]) and t >= float(s[1]))
	_aim = _aim.lerp(_middle(i), 1.0 - exp(-dt * 7.0))
	_look(1.0 - exp(-dt * 3.0))
	while _said < marks.size() and t >= float(marks[_said][0]) - 0.02:
		_word(marks[_said][1])
		_said += 1


## It has not moved yet at the beginning of the clip: it lies where it moves first.
func _first_place(g: Thing, id: int) -> bool:
	for f in clip: if f.things.has(id):
		g.copy.global_transform = f.things[id]
		return true
	if is_instance_valid(g.node):
		g.copy.global_transform = g.node.global_transform
		return true
	return false


# --- the eye ---

## The middle of the cat in this picture: its bone "root", or its place on the floor.
func _middle(i: int) -> Vector3: return (clip[i].cat[0] as Transform3D) * ((clip[i].cat[1][0] as Transform3D) * CatMotionAir.MID)


## From where is it seen best? Places around it at three heights: what counts is that the cat is seen all the time, then a good distance, then Robin.
func _best_place() -> Vector3:
	var points: Array[Vector3] = []
	var mans: Array[Vector3] = []
	var middle := Vector3.ZERO
	for k in 9:
		var i := k * (clip.size() - 1) / 8
		points.append(_middle(i) + Vector3.UP * 0.05)
		middle += points[k] / 9.0
		if not clip[i].man.is_empty(): mans.append((clip[i].man[0] as Transform3D).origin + Vector3.UP * 1.2)
	var best := middle + Vector3(1.2, 1.0, 1.2)
	var most := -INF
	for far: float in [1.5, 2.2, 3.0]: for high: float in [0.35, 0.9, 1.6]: for k in 12:
		var p := Vector3(middle.x, 0.0, middle.z) + Vector3(sin(TAU * k / 12.0) * far, high, cos(TAU * k / 12.0) * far)
		if Plan.room_at(p) == &"outside" or not _free(p): continue
		var good := 0.0
		for q in points:
			var d := p.distance_to(q)
			if World.ray(p, q, World.L_WORLD | World.L_FURNITURE).is_empty(): good += clampf(1.25 - absf(d - 2.0) * 0.22, 0.2, 1.25) - (1.0 if d < 0.7 else 0.0)
		for q in mans: if p.distance_to(q) < 5.0 and World.ray(p, q, World.L_WORLD).is_empty(): good += 0.12
		good += 0.4 if high < 0.5 else 0.25 if high < 1.0 else 0.0
		if good > most:
			most = good
			best = p
	return best


func _free(p: Vector3) -> bool:
	var q := PhysicsShapeQueryParameters3D.new()
	var s := SphereShape3D.new()
	s.radius = 0.14
	q.shape = s
	q.transform.origin = p
	q.collision_mask = World.L_WORLD | World.L_FURNITURE
	return World.stage.get_world_3d().direct_space_state.intersect_shape(q, 1).is_empty()


func _look(_share: float) -> void:
	var to := _aim - _eye.global_position
	if to.length() < 0.05: return
	_eye.look_at(_aim, Vector3.UP if absf(to.normalized().y) < 0.98 else Vector3.FORWARD)
	_eye.fov = clampf(rad_to_deg(atan(1.0 / to.length())) * 1.35, 26.0, 56.0)


# --- on the screen ---

func _frame() -> void:
	if World.ui == null: return
	var ui := World.ui as Ui
	_over = Control.new()
	_over.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.root.add_child(_over)
	for y: float in [-4.0, 984.0]:
		var r := ColorRect.new()
		r.color = Color.BLACK
		r.position = Vector2(-10.0, y)
		r.size = Vector2(ui.wide + 20.0, 100.0)
		r.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_over.add_child(r)
	Sfx.ui(&"tv_hiss", 6.0)


## The words of a trick, big, in the moment in which it happened.
func _word(words: String) -> void:
	if _over == null: return
	var i := Ink.new(words, 74.0, Ink.CHALK, Ink.PEN, {"weight": 1.4}).outlined()
	i.position = Vector2(((World.ui as Ui).wide - i.size.x) * 0.5, 850.0)
	for c in _over.get_children(): if c is Ink: c.queue_free()
	_over.add_child(i)
	i.rotation_degrees = -1.5
	i.pivot_offset = i.size * 0.5
	i.scale = Vector2.ONE * 1.3
	var t := i.create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	t.tween_property(i, ^"scale", Vector2.ONE, 0.12).set_ease(Tween.EASE_OUT)
	t.tween_interval(1.3)
	t.tween_property(i, ^"modulate:a", 0.0, 0.2)
	t.tween_callback(i.queue_free)
	Sfx.ui(&"run_tick")
