class_name SnowSled
extends RefCounted
## A box with a cat in it comes out through the glass door. The bow pushes the door wide open, and on snow a box is a bobsleigh: hardly anything holds it (Sled asks for the surface "snow").
## It leaves its track, and it throws up snow at the bow. Porch asks once in every tick while somebody is near.
##   Porch.now.sleds   gone (metres on snow in this ride)

const RUN := 2.6                 ## metres on snow that count as a ride

var gone := 0.0
var runs := 0                    ## for the tests
var jumps := 0
var _on: Sled
var _told := false
var _flew := false
var _puff := 0.0
var _floors: Array[StaticBody3D] = []            ## between the room and the garden


func tick(dt: float) -> void:
	for s in Sled.all:
		if not is_instance_valid(s): continue
		var p := s.global_position
		var near := s.awake and p.z > 2.4 and p.z < Porch.Z1 + 0.3 and p.x > Porch.X0 and p.x < Porch.X1
		_glide(s, near and p.z > 4.2 and s.global_basis.y.y > 0.6)
		if s.awake and p.z > Porch.Z0 + 1.0 and Porch.beyond(p.x, p.z) > 0.05: _over(s, p)
		if not near: continue
		var flat := Vector3(s.linear_velocity.x, 0.0, s.linear_velocity.z)
		if s.rider: _door(s, p, flat, dt)
		if p.z > Porch.Z0 + 0.05: _track(s, p, flat, dt)
	if _on and (not is_instance_valid(_on) or _on.rider == null):
		_on = null
		gone = 0.0
		_told = false
		_flew = false


## Here only its feet hold a box: with its belly it would lie on the sill like a boat on a sandbank, and at the foot of the heap the bow would dig itself in. A box that has tipped over is a thing like all others.
func _glide(s: Sled, yes: bool) -> void:
	if not yes: s.tilt = Vector3.UP
	if yes == s.has_meta(&"glides"): return
	if _floors.is_empty():
		_floors.assign([Porch.now.ground, Porch.now.sill])
		for n: String in ["Foundation", "Floor_living"]:
			var f := World.house.find_child(n, true, false) as StaticBody3D
			if f: _floors.append(f)
	for b in _floors:
		if yes: s.add_collision_exception_with(b)
		else: s.remove_collision_exception_with(b)
	if yes: s.set_meta(&"glides", true)
	else: s.remove_meta(&"glides")


## Whoever paddles towards a door that stands open a hand wide means it. The leaf needs half a second, a box in full swing does two metres in that time.
## A box is half as wide as the gap: like at every other door it gets a little help to the middle.
func _door(s: Sled, p: Vector3, flat: Vector3, dt: float) -> void:
	var leaf := Porch.now.door.leaf
	if leaf.value < 0.10 or p.x < -5.0: return
	var comes := -signf(p.z - 5.05) * flat.z
	var from := absf(p.z - 5.05) - s.half.y
	if comes < (0.5 if from > 0.2 else 0.1): return
	var wide := maxf(s.half.x, s.half.y) + 0.06
	var off := clampf(-3.76 if flat.z > 0.0 else -3.66, -3.25 - leaf.travel + wide, -3.25 - wide) - p.x          # out there the heap waits, in here the bar of the kitchen
	if from / comes < 1.0 and absf(off) < 0.7 and s.rider.wish.x * signf(off) > -0.5: s.linear_velocity.x = move_toward(s.linear_velocity.x, clampf(off * 5.0, -1.3, 1.3), 9.0 * dt)
	if from > 0.2 and from / comes > 0.62 or leaf.amount > 0.9 or leaf.is_moving(): return
	leaf.open(1.0, 4.2)
	Sfx.play(&"slider_stop", leaf.global_transform * leaf.handle, 1.0)
	World.noise(p, 0.3, &"bump", s)


## Over the heap and over the rail. The garden is soft: the box stays in it for a moment, the cat goes on, and out there it is a mole (SnowMole).
func _over(s: Sled, p: Vector3) -> void:
	# A hard landing can tip the rider out in the physics step before
	# the box reaches the drift. Arm the dive while still in flight.
	if s.rider: Porch.now.mole.dive()
	if s.rider and not _flew:
		_flew = true
		jumps += 1
		Toys.trick(&"ski_jump", "Ski jump", 90, p)
		Bus.moment.emit(0.9, p)
	if p.y > World.house.garden.snow_level(p.x, p.z) + 0.14 or s.linear_velocity.length() < 1.0: return
	var v := s.linear_velocity
	SnowCat.puff(p, 90, 2.0, Vector3(v.x, 0.0, v.z) * 0.4 + Vector3.UP * 1.4)
	Sfx.play(&"snow_burst", p, 0.0)
	World.noise(p, 0.4, &"thud", s)
	if s.rider:
		s._throw(s.rider, Vector3(v.x, 0.0, v.z) * 0.7 + Vector3.UP * 2.6, &"")
	s.linear_velocity = v * 0.2


func _track(s: Sled, p: Vector3, flat: Vector3, dt: float) -> void:
	var field := Porch.now.field
	var fast := flat.length()
	# the feet of a toy only hold it up. The heap is a hill: up it gets slow, down it gets fast, and the box lies on its slope
	var down := Vector3(Porch.floor_at(p.x - 0.2, p.z) - Porch.floor_at(p.x + 0.2, p.z), 0.0, Porch.floor_at(p.x, p.z - 0.2) - Porch.floor_at(p.x, p.z + 0.2)) / 0.4
	s.tilt = (down + Vector3.UP).normalized() if p.z > Porch.Z0 + 0.35 else Vector3.UP
	var aside := Porch.HEAP.x - p.x
	if s.rider and flat.z > 2.0 and p.z < Porch.HEAP.z + 0.1 and absf(aside) < 0.55 and s.rider.wish.x * signf(aside) > -0.5:          # luck: who comes this fast meets the crest, and does not slide off at its side
		down.x = 0.0
		s.linear_velocity.x = move_toward(s.linear_velocity.x, clampf(aside * 5.0, -1.5, 1.5), 12.0 * dt)
	if s.grounded > 0 and down.length() > 0.05: s.apply_central_force(down.limit_length(0.9) * 9.8 * 0.6 * s.mass)
	var under := Porch.floor_at(p.x, p.z) - p.y           # a steep hill at full speed is too much for the feet
	if under > -0.02 and s.has_meta(&"glides"): s.linear_velocity.y = maxf(s.linear_velocity.y, -flat.dot(down) + under * 14.0)
	if Engine.get_physics_frames() % 2 == 0 and fast > 0.05:
		var b := s.global_basis.orthonormalized()
		for side: float in [-0.52, 0.0, 0.52]: field.press(p + b.x * s.half.x * side, s.half.x * 0.62, minf(p.y - 0.004, p.y + (b.x * s.half.x * side).y), 0.5)
	_puff -= fast * dt
	if _puff < 0.0 and fast > 0.7:
		_puff = 0.16
		var bow := p + flat / fast * s.half.y
		if field.deep_at(bow + flat / fast * 0.12) > 0.03: SnowCat.puff(bow + Vector3.UP * 0.05, int(4.0 + fast * 5.0), 0.7 + fast * 0.25, flat * 0.55 + Vector3.UP * (0.4 + fast * 0.22))
		Sfx.play(&"step_snow", p, -4.0 + fast * 1.5, 0.7)
	if s.rider == null: return
	if _on != s:
		_on = s
		gone = 0.0
		_told = false
	gone += fast * dt
	if gone > RUN and not _told:
		_told = true
		runs += 1
		Toys.trick(&"snow_sled", "Bobsleigh", 45, p)
