extends RefCounted
## The loose things of the Depot. They are ordinary Props, so while the cat is in the house nobody there may find, count, tidy or draw them: they leave Props.all, sleep and are hidden.
## What the cat carries changes sides, what it has left in the hall goes back to its place in the house. The same idea as src/under/things.gd, with another box.

const BOX := AABB(Vector3(-58.5, -0.5, -22.0), Vector3(38.1, 14.5, 48.0))          ## the same as in depot.gd, which needs this file first
const BESIDE := Vector3(1.55, 0.02, 3.75)     ## the floor beside the box at the front door

var _sleeping: Array[Prop] = []                ## what waits here
var _slept := {}                               ## thing -> it lay still when the cat went


## Everything that lies in the hall now leaves the lists of the house. It stands being called at any time, also in the middle of building.
## A thing that a machine holds leaves too, only the one in the mouth of the cat stays.
func put_away() -> void:
	var in_mouth: Variant = (World.cat as Cat).holding
	for i in range(Props.all.size() - 1, -1, -1):
		var p: Variant = Props.all[i]
		if not is_instance_valid(p) or not BOX.has_point((p as Prop).global_position) or is_same(p, in_mouth): continue
		var thing := p as Prop
		Props.all.remove_at(i)
		_leave_house(thing)
		_sleeping.append(thing)
		_slept[thing] = thing.sleeping
		thing.visible = false
		thing.process_mode = Node.PROCESS_MODE_DISABLED


func take_out() -> void:
	for p in _sleeping:
		if not is_instance_valid(p) or p.is_queued_for_deletion(): continue
		p.process_mode = Node.PROCESS_MODE_INHERIT
		p.visible = true
		p.sleeping = _slept.get(p, true)
		Props.all.append(p)
	_sleeping.clear()
	_slept.clear()


## The cat goes home. A thing of the house that it has left somewhere here lies in its place again.
func send_home() -> void:
	for thing: Variant in Props.all.duplicate():
		if not is_instance_valid(thing): continue
		var p := thing as Prop
		if p.is_broken or p.carried or not BOX.has_point(p.global_position) or not Props.INSIDE.has_point(p.home.origin): continue
		p.global_transform = p.home
		p.linear_velocity = Vector3.ZERO
		p.angular_velocity = Vector3.ZERO
		p.sleeping = true
		p.reset_physics_interpolation()
		p.start_again()
		_join_house(p)


## The thing in the mouth has come along to the other side.
func follow(p: Prop) -> void:
	if p == null or not is_instance_valid(p): return
	if BOX.has_point(World.cat.global_position):
		_leave_house(p)
		p.visible = true
		return
	if not Props.INSIDE.has_point(p.home.origin): p.home = Transform3D(p.home.basis, BESIDE)          # it has never had a place in the house. Robin would walk through the wall to bring it back
	_join_house(p)


static func _leave_house(p: Prop) -> void:
	Props.leave_room(p)
	RoomShadows.paint(p, 1)
	p.throw_shadow(true)


static func _join_house(p: Prop) -> void:
	Props.leave_room(p)
	p.room = Props.room_of(p.global_position if not p.carried else World.cat.global_position)
	if World.house and World.house.view: World.house.view.attach(p.room, p)


## How many wait here, for the tests.
func count() -> int: return _sleeping.size()
