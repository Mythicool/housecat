extends Node3D
## Each course is three layers of cartons high. Solid stair treads keep leaps
## predictable, with real gaps between piers to go under the high road.
const Carton := preload("res://src/depot/carton.gd")
const Depot := preload("res://src/depot/depot.gd")
const Contacts := preload("res://src/depot/floor_contacts.gd")
const LEVEL := 1.30
const SIZE := Vector3(.6,LEVEL / 3.0,.45)
var _blocks: Array[Transform3D] = []
var _walls: Array[Dictionary] = []


func build(depot: Node3D) -> void:
	for i in 5:
		# Five landings rising north from z=3.4. The last three are hollow.
		var z := 3.4-i*1.35
		if i <= 1:
			_block(-10.6,0,z,2,3*(i+1),3)
		else:
			_block(-10.6,LEVEL,z,2,3*i,3)
			_block(-10.6,0,z-.45,2,3,1)
			_block(-10.6,0,z+.45,2,3,1)
	# The deck ends just shy of the chute rail. A leap puts the cat in the turn.
	_block(-6.4,LEVEL*4+SIZE.y*2,-2,12,1,2)
	for x: float in [-8.5,-6.1]:
		_block(x,0,-2,1,14,2)
	# The west wall has windows and a low, double-ended tunnel.
	for i in 6:
		var z := -1.6+1.35*i
		var n: int = [8,7,9,7,11,7][i]
		_block(-15.6,0,z,2,n,3)
		_block(-13.2,0,z,1,n,3)
		_block(-14.25,LEVEL,z,3,1,3)
		if i%2 == 1: _block(-14.25,LEVEL*2.0,z,3,1,3)
	# A second stair from the fast lane, with places to sit inside the skyline.
	for i in 4:
		_block(-7.0,0,4.2-i*1.35,2,(i+1)*3,3)
	var ground := _walls.filter(func(w: Dictionary) -> bool: return w.at.y - w.size.y * 0.5 < 0.01)
	var contact := Contacts.new()
	contact.setup(ground.size() + 3)
	for i in ground.size():
		var wall: Dictionary = ground[i]
		contact.put(i, wall.at, Vector2(wall.size.x, wall.size.z), 0.57)
	add_child(contact)
	for i in 3:
		var at := Transform3D(Basis(Vector3.UP,PI*.5),Depot.at(-8.9+i*.98,0,6.05))
		var cave := Carton.open(self,at,Vector3(.97,.53,.86),{"hole":true,"tape":false,"worn":.65,"seed":11+i})
		contact.put(ground.size() + i, at.origin, Vector2(0.86, 0.97), 0.30)
		cave.flaps(1.0)
		await depot.breath()
	var boxes := Carton.many(self,&"large",_blocks.size())
	# Fixed scenery is filled across render frames while the house is awake.
	boxes.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	for i in _blocks.size():
		var worn := .84 if _blocks[i].origin.y < .1 else .32
		boxes.set_one(i,_blocks[i],{"seed":i%251,"worn":worn,"hole":i%4==0,"tape":i%7!=0})
		if i%72 == 71: await depot.breath()
	for w in _walls:
		var body := Kit.solid(self,w.size,w.at,&"paper")
		body.add_to_group(&"climbable")
	# Grease pencil heart on the bottom step.
	var ink := Kit.new()
	var points: Array = []
	for i in 25:
		var t := i*TAU/24.0
		var u := sin(t)
		var v := 13*cos(t)-5*cos(2*t)-2*cos(3*t)-cos(4*t)
		points.append(Depot.at(-10.90+.11*u*u*u,.243+.007*v,4.08))
	ink.tube(points,.008,Kit.HERE,Mats.plain(Color("b5322b")),true,1,5)
	ink.build(self,"ForYou",Kit.HERE,false)


func _block(x: float,y: float,z: float,nx: int,ny: int,nz: int) -> void:
	var full := Vector3(nx,ny,nz)*SIZE
	var middle := Depot.at(x,y+full.y*.5,z)
	_walls.append({"at":middle,"size":full})
	for ix in nx:
		for iy in ny:
			for iz in nz:
				var p := middle+(Vector3(ix+.5,iy,iz+.5)*SIZE-full*.5)
				var turn := .013*sin(_blocks.size()*4.56)
				var axes := Basis(Vector3.UP,turn).scaled_local(Vector3(.995,SIZE.y/.45,.994))
				_blocks.append(Transform3D(axes,p))
