extends Node3D
## Knock one end of the row and the last stack reaches the fast lane. A tower
## pivots around its foot until contact. The last third of the fall is physics.
const ORDER := 58
const Depot := preload("res://src/depot/depot.gd")
const Carton := preload("res://src/depot/carton.gd")
const Skyline := preload("res://src/depot/city/skyline.gd")
const Contacts := preload("res://src/depot/floor_contacts.gd")
const ROW := 8
const BEAT := .195
const HANDOFF := .43
const CAP := 24
const LAST_ARC := 1.16

var stacks: Array[Dictionary] = []
var _depot: Node3D
var _cat: Cat
var _paw: CatPaw
var _many: Node3D
var _contacts: Contacts
var _loose: Array[Prop] = []
var _down := 0
var _scored := 0
var _bonus := false
var _rebuilds := 0
var _due := -1.0
var _settling := 0.0
var _redraw := false
var _last_from := Transform3D.IDENTITY
var _last_air := -1.0


func build(depot: Node3D) -> void:
	_depot = depot
	_cat = World.cat
	_paw = _cat.get_node(^"Paw")
	process_physics_priority = -5
	add_to_group(&"depot_tidy")
	var street := Skyline.new()
	add_child(street)
	await street.build(depot)
	var feet := Carton.many(self,&"middle",ROW)
	_many = Carton.many(self,&"tall",ROW*3+24)
	# Part discovery can precede a visit by minutes. Create the node only
	# once it can be parented, so quitting during loading leaves no orphan.
	_contacts = Contacts.new()
	_contacts.setup(ROW + 6)
	add_child(_contacts)
	for i in ROW:
		var p := Depot.at(-15.2+8.0*i/(ROW-1),0,9)
		feet.set_one(i,Transform3D(Basis.IDENTITY,p),{"seed":17*i})
		# Only the three tall boxes above this plinth ever fall.
		var base: Vector3 = Carton.SIZE[&"middle"]
		_contacts.put(i, p, Vector2(base.x, base.z), 0.44)
		_add_stack(p,3,true)
	# A second, smaller wall faces the pusher. Its silhouette changes on a rebuild.
	for i in 6: _add_stack(_wall(i),3,false)
	await depot.breath()


func _wall(i: int) -> Vector3:
	return Depot.at(-8.65+.44*i,0,7.10)


func _add_stack(p: Vector3, n: int, row: bool) -> void:
	var i := stacks.size()
	var b := Kit.solid(self,Vector3(.40,.90*n+.30*float(row),.40),p+Vector3.UP*(.45*n+.15*float(row)),&"paper")
	b.set_meta(&"city_stack",i)
	var s := {"base":p,"n":n,"b":b,"tap":-1.0,"gone":false,"first":3*i if row else ROW*3+4*(i-ROW),
		"row":row,"next":false,"pieces":[],"recall":false,"return":-1.0,"home":[],"target":p,"height":n}
	stacks.append(s)
	_stand(s)
	for j in (3 if row else 4):
		_many.set_one(s.first+j,_rest(s,j),{"seed":i*11+j*17,"worn":.8 if j==0 else .25,"hole":j==1})
		if j >= n: _many.hide_one(s.first+j)


func _rest(s: Dictionary,j: int) -> Transform3D:
	return Transform3D(Basis.IDENTITY,s.base+Vector3.UP*(.3*float(s.row)+j*.90))


func _stand(s: Dictionary, draw := true) -> void:
	var high := .90*int(s.n)+.30*float(s.row)
	s.b.position = s.base+Vector3.UP*high*.5
	s.b.get_child(0).shape.size = Vector3(.40,high,.40)
	s.b.collision_layer = World.L_FURNITURE
	if draw: _draw_stack(s)
	s.next = false
	s.tap = -1.0
	s.gone = false
	s.by_cat = false
	s.cork = false
	s.recall = false
	s["return"] = -1.0
	s.home.clear()


func _draw_stack(s: Dictionary) -> void:
	if not s.row:
		var base: Vector3 = Carton.SIZE[&"tall"]
		_contacts.put(s.b.get_meta(&"city_stack"), s.base, Vector2(base.x, base.z), 0.39)
	for j in (3 if s.row else 4):
		if j < s.n: _many.move_one(s.first+j,_rest(s,j))
		else: _many.hide_one(s.first+j)


func wake() -> void:
	_paw.swatted.connect(_swat)
	_cat.bumped.connect(_bump)


func sleep() -> void:
	_paw.swatted.disconnect(_swat)
	_cat.bumped.disconnect(_bump)
	for i in stacks.size():
		var s := stacks[i]
		_retire(s)
		if i >= ROW:
			s.base = _wall(i-ROW)
			s.n = 3
		_stand(s,false)
	# Leaving can happen on a render frame. Restore the interpolated meshes
	# on the first physics tick of the next visit.
	_redraw = true
	_loose.clear()
	_down = 0
	_scored = 0
	_bonus = false
	_settling = 0.0
	_due = -1.0
	_last_air = -1.0


func fallen() -> int: return _down


func _swat(b: Node,_at: Vector3) -> void:
	if b and b.has_meta(&"city_stack"): knock(b.get_meta(&"city_stack"))


func _bump(b: Object,_at: Vector3,speed: float) -> void:
	if speed >= 2.6 and b and b.has_meta(&"city_stack"): knock(b.get_meta(&"city_stack"))


func knock(i: int, by_cat := true, cork := false) -> void:
	var s := stacks[i]
	if s.tap >= 0.0 or s.gone or _depot.is_travelling: return
	s.tap = 0.0
	s.by_cat = by_cat
	# Only an uninterrupted fall passes the kick from the tube to STOP.
	# A missing tower, a paw or a parcel already there breaks the chain.
	s.cork = cork
	s.b.collision_layer = 0
	_due = 31.0
	if by_cat and i == ROW-1 and not _bonus and stacks[0].by_cat:
		_bonus = true
		Bus.trick.emit(&"depot_domino","One paw",60,s.base)


func _physics_process(dt: float) -> void:
	if _depot == null or not _depot.inside: return
	if _redraw:
		for s in stacks: _draw_stack(s)
		_redraw = false
	if _depot.is_travelling: return
	if _last_air >= 0.0 and not _depot.pulse.is_stopped(): _to_button(dt)
	_settling = maxf(0.0,_settling-dt)
	for hit: Array in Props.hits:
		if hit[2] > 1.0 and is_instance_valid(hit[1]) and hit[1].has_meta(&"city_stack"):
			# Fresh stacks can overlap an incoming parcel. Leave paw and shoulder hits live.
			if _settling > 0.0 and is_instance_valid(hit[0]) and hit[0].who == &"depot_pusher": continue
			knock(hit[1].get_meta(&"city_stack"), is_instance_valid(hit[0]) and hit[0].who == &"cat")
	if _due >= 0.0:
		_due -= dt
		if _due < 0.0: rebuild()
	for i in stacks.size():
		var s := stacks[i]
		if s.gone:
			if i == ROW - 1 and _last_air >= 0.0: continue
			if s.recall: _home(i,s,dt)
			continue
		if s.tap < 0.0: continue
		if s.cork and _depot.pulse.is_stopped(): continue
		if not s.row and s.tap == 0.0: _contacts.lift(i)
		s.tap += dt
		var u := minf(1.0,s.tap/HANDOFF)
		var angle := -1.07*(.58*u+.42*u*u)
		var turn := Basis(Vector3.BACK if s.row else Vector3.RIGHT,angle)
		var pivot: Vector3 = s.base+Vector3(.2,.30,0) if s.row else s.base+Vector3.FORWARD*.20
		if not s.next and s.tap >= BEAT:
			s.next = true
			if i < ROW-1 or i >= ROW and i < stacks.size()-1: knock(i+1,s.by_cat,s.cork)
			Sfx.play(&"thud_paper",s.base,2.0,.78+.08*(i%5))
		for j in s.n:
			var xf := Transform3D(turn,pivot+turn*(_rest(s,j).origin-pivot))
			if u < 1.0: _many.move_one(s.first+j,xf)
			elif s.cork and i == ROW-1 and j == s.n-1 and _depot.part(&"belts"):
				_last_from = xf
				_last_air = 0.0
				Sfx.play(&"whoosh_flip", xf.origin, 0.0, 0.72)
			else: _release(i,s,j,xf)
		if u >= 1.0:
			s.gone = true
			_down += int(s.n)
			_depot.pulse.add(float(s.n),&"city")
			# Unattended freight can flatten the wall during the first ride.
			# It must not start a combo or spend the player's points.
			if not s.by_cat: continue
			var paid := mini(int(s.n),16-_scored)
			_scored += int(s.n)
			if paid > 0: Bus.trick.emit(&"depot_timber","City planning",5*paid,s.base)


## Keep the top carton in the tower batch for one more turn. It becomes the
## stack's third loose body when it lands, so collecting the row still works.
func _to_button(dt: float) -> void:
	var button: Node3D = _depot.part(&"belts").button
	var s := stacks[ROW - 1]
	_last_air += dt
	var u := minf(_last_air / LAST_ARC, 1.0)
	var turn := Basis(Vector3.BACK, lerpf(-1.07, -TAU, u))
	var half := Vector3.UP * 0.45
	var goal := button.global_position + Vector3.UP * 1.02
	var centre := (_last_from * half).lerp(goal + half, u) + Vector3.UP * 8.8 * u * (1.0 - u)
	var xf := Transform3D(turn, centre - turn * half)
	if u < 1.0:
		_many.move_one(s.first + s.n - 1, xf)
		return
	_last_air = -1.0
	_release(ROW - 1, s, s.n - 1, xf)
	if button.shut:
		Sfx.play(&"robot_bump", goal)
	else:
		button.press()


func _release(i: int,s: Dictionary,j: int,xf: Transform3D) -> void:
	_many.hide_one(s.first+j)
	while _loose.size() >= CAP:
		var oldest: Prop = _loose.pop_front()
		if is_instance_valid(oldest) and not oldest.carried:
			oldest.sleeping = true
			oldest.freeze = true
	var p := Carton.loose(xf,&"tall",{"seed":(i*3+j)%9})
	s.pieces.append(p)
	_loose.append(p)
	var direction := Vector3.RIGHT if s.row else Vector3.FORWARD
	var speed := 1.25+j*.29
	if i == ROW-1: speed += 2.1
	p.shove(p.center(),(direction*speed+Vector3.UP*.47+Vector3.BACK*(j-1)*.21)*p.mass, &"cat" if s.by_cat else &"depot_pusher")
	p.angular_velocity = Vector3(.13*j,(-.42 if j%2==0 else .42),-1.85)


func tidy(_seconds: float) -> void: rebuild()


func rebuild(shape: StringName = &"wall") -> void:
	# Each stack belongs to one collection. A box in someone's mouth can wait
	# without making every subsequent knock spring straight back upright.
	var pending: Array[int] = []
	for i in stacks.size():
		var s := stacks[i]
		if s.tap >= 0.0 and not s.recall: pending.append(i)
	if pending.is_empty(): return
	_rebuilds += 1
	var style := &"cat" if _rebuilds%3==0 and shape==&"wall" else shape
	var fort := _cat.global_position
	if _cat.pose == &"sleep" and absf(fort.y)<.09 and fort.distance_to(Depot.at(-10,0,6))<3.1: style = &"fort"
	for i in pending:
		var s := stacks[i]
		s.recall = true
		if i < ROW: continue
		var a := i-ROW
		s.target = _wall(a)
		s.height = [1,4,3,3,4,1][a] if style == &"cat" else 4
		if style == &"fort":
			s.target = fort+Vector3.FORWARD.rotated(Vector3.UP,(a+1)*TAU/7.0)*.94
			s.height = 2
	# Up to 1.82 s in flight, then a beat for freight to clear the wall.
	_settling = 2.8
	_due = -1.0


func _retire(s: Dictionary) -> void:
	for p: Variant in s.pieces:
		if not is_instance_valid(p) or p.carried: continue
		_loose.erase(p)
		p.queue_free()
	s.pieces.clear()


func _home(i: int,s: Dictionary,dt: float) -> void:
	if s["return"] < 0.0:
		for p: Variant in s.pieces:
			if is_instance_valid(p) and (p.carried or p.global_position.distance_to(_cat.global_position)<1.20): return
		if s.target.distance_to(_cat.global_position)<.86: return
		s.home.clear()
		for p: Variant in s.pieces:
			s.home.append(p.global_transform if is_instance_valid(p) else _rest(s,0))
		_retire(s)
		s.base = s.target
		s["return"] = 0.0
	s["return"] += dt
	var t := clampf((float(s["return"])-i*.064)/.99,0,1)
	for j in s.n:
		var at: Transform3D = s.home[j]
		var xf := at.interpolate_with(_rest(s,j),smoothstep(0.0,1.0,t))
		xf.origin.y += 1.4*sin(t*PI)
		_many.move_one(s.first+j,xf)
	if t < 1.0: return
	if s.base.distance_to(_cat.global_position)<.62: return
	_down -= int(s.n)
	if s.by_cat: _scored -= int(s.n)
	s.n = s.height
	if i == 0: _bonus = false
	_stand(s)
