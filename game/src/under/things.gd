extends RefCounted
## The loose things of the Under. They are ordinary Props, so while the cat is in the house nobody there may find, count, tidy or draw them: they leave Props.all, sleep and are hidden.
## What the cat carries through the crack changes sides, what it has left down here goes back to its place in the house.

const Away := preload("res://src/under/away.gd")
const BOX := AABB(Vector3(14.5, -0.5, -30.0), Vector3(43.5, 29.5, 60.0))          ## the same as in under.gd, which needs this file first

var _sleeping: Array[Prop] = []                ## what waits here
var _slept := {}                               ## thing -> it lay still when the cat went


## Everything that lies in the place now leaves the lists of the house. It stands being called at any time, also in the middle of building.
func put_away() -> void:
	for i in range(Props.all.size() - 1, -1, -1):
		var p: Variant = Props.all[i]
		if not is_instance_valid(p) or not BOX.has_point((p as Prop).global_position) or (p as Prop).carried: continue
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
	for p: Prop in Props.all.duplicate():
		if not is_instance_valid(p) or p.is_broken or p.carried or not BOX.has_point(p.global_position) or not Props.INSIDE.has_point(p.home.origin): continue
		p.global_transform = p.home
		p.linear_velocity = Vector3.ZERO
		p.angular_velocity = Vector3.ZERO
		p.sleeping = true
		p.reset_physics_interpolation()
		p.start_again()
		_join_house(p)


## What broke and what ran out down here is swept up: shards, puddles, heaps of soil and buttons, the plant without a pot. So each visit finds a clean hall, and nothing piles up.
func sweep() -> void:
	var tree := World.props.get_tree()
	for n: Node in tree.get_nodes_in_group(&"mess") + tree.get_nodes_in_group(&"shard"):
		if (n is Grains or n is Puddle or n is RigidBody3D) and BOX.has_point((n as Node3D).global_position): n.queue_free()
	for n: Node in tree.get_nodes_in_group(&"under_puff"): n.queue_free()          # dust in the air (cloud.gd, veil.gd). Its clock stands still while the hall sleeps, so after many short visits several of them hung there
	for p: Prop in Props.all.duplicate():
		if not is_instance_valid(p) or p.kind != &"plant" or p.carried or not BOX.has_point(p.global_position) or Props.INSIDE.has_point(p.home.origin): continue
		Props.all.erase(p)
		Props.leave_room(p)
		p.queue_free()


## The thing in the mouth has come along to the other side.
func follow(p: Prop) -> void:
	if p == null or not is_instance_valid(p): return
	if BOX.has_point(World.cat.global_position):
		_leave_house(p)
		p.visible = true
		return
	if not Props.INSIDE.has_point(p.home.origin): p.home = Transform3D(p.home.basis, Away.DOOR)          # it has never had a place in the house. Robin would walk through the wall to bring it back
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
