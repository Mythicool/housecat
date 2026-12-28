extends Node3D
## The paper is visual. Only tags.gd owns the rules, duration and transfer locks.
const ORDER := 22
const Depot := preload("res://src/depot/depot.gd")
const Printer := preload("res://src/depot/labels/printer.gd")
const Steel := preload("res://src/depot/steel.gd")
const Tags := preload("res://src/depot/tags.gd")
const MOUNTS := {
	&"express": [1.5,13, -90.0], &"heavy": [5.6,-4, 90.0], &"dangerous": [5.6,7, 90.0],
	&"fragile": [6.5,11, 165.0], &"return": [-12,17, -30.0], &"cat": [-1.55,13.48, 15.0]
}
const MASK := World.SOLID | World.L_CAT | World.L_PROPS
const LIFE := .50
const HOLD := .24

var printers: Array[Printer] = []
var _depot: Node3D
var _tags: Tags
var _cat: Cat
var _body: CatBody
var _paw: CatPaw
var _press := 0.0
var _wild := 1.0
var _next := 0
var _backlog: Array[Printer] = []
var _stock := {}
var _kind: StringName = &""
var _life := 0.0
var _paw_label: MeshInstance3D
var _flying: Array[Dictionary] = []
var _worn: Array[Dictionary] = []
var _away: Array[Dictionary] = []
var _last_rub := 0.0


func build(depot: Node3D) -> void:
	_depot = depot
	_tags = depot.tags
	_cat = World.cat
	_body = _cat.get_node_or_null(^"Body") as CatBody
	_paw = _cat.get_node_or_null(^"Paw") as CatPaw
	# Read the contact queue before Props consumes it.
	process_physics_priority = -4
	var kit := Kit.new()
	for kind: StringName in MOUNTS:
		var where: Array = MOUNTS[kind]
		var p := Printer.new()
		p.labels = self
		printers.append(p)
		add_child(p)
		var m := Steel.own("label_paper")
		m.set_shader_parameter("stamp",Printer.INK.keys().find(kind))
		m.set_shader_parameter("dye",Printer.INK[kind])
		var q := QuadMesh.new()
		q.size = Vector2(.109,.076)
		q.subdivide_width = 6
		q.subdivide_depth = 4
		q.material = m
		_stock[kind] = q
		var xf := Transform3D(Basis(Vector3.UP,deg_to_rad(where[2])),Depot.at(where[0],0,where[1]))
		if kind == &"cat":
			var extra := Kit.new()
			p.build(xf,kind,extra,q)
			extra.build(p,"Casing",xf.affine_inverse())
			p.enable(false)
		else:
			p.build(xf,kind,kit,q)
		await depot.breath()
	kit.build(self,"Printers")
	_paw_label = _paper(&"express")
	_paw_label.visible = false
	_paw_label.scale = Vector3.ONE*.58
	_tags.put_on.connect(_put_on)
	_tags.taken_off.connect(_off)


func wake() -> void:
	# Away stops the house gadget's ticks. Signals still run while paused, so mute
	# only its paw callbacks for the trip, including the anonymous push listener.
	var old := Labels.now
	if is_instance_valid(old):
		for event: Signal in [_cat.stepped,_paw.swatted,_paw.pushing]:
			for link in event.get_connections():
				if link.callable.get_object() == old:
					_away.append({"event":event,"callable":link.callable,"flags":link.flags})
					event.disconnect(link.callable)
		_cat.pace_by(&"label",1.0)
	_paw.swatted.connect(_swat)
	_paw.pushing.connect(_push)
	_cat.bumped.connect(_bump)
	Bus.cute.connect(_cute)
	unlock(_depot.kept(&"scanner").get("known",false))
	_next = 0
	_press = 0.0
	_wild = 1.0


func sleep() -> void:
	_paw.swatted.disconnect(_swat)
	_paw.pushing.disconnect(_push)
	_cat.bumped.disconnect(_bump)
	Bus.cute.disconnect(_cute)
	for link in _away:
		if link.callable.is_valid() and not link.event.is_connected(link.callable):
			link.event.connect(link.callable,link.flags)
	_away.clear()
	_backlog.clear()
	if is_instance_valid(Labels.now) and Labels.now.of(&"paw"): _cat.pace_by(&"label",.86)
	for p in printers: p.reset()
	hold(&"")
	for f in _flying: f.paper.queue_free()
	_flying.clear()
	for w in _worn: w.paper.queue_free()
	_worn.clear()


func running() -> bool:
	return _depot.inside and not _depot.is_travelling and not _depot.pulse.is_stopped()


## When the belt starts again the four sorting slots fire from south to north.
## The cat has the whole silent interval to get in front of the one it wants.
func full_stop() -> void:
	_backlog.clear()
	for p in printers:
		if p.kind in [&"express", &"fragile", &"dangerous", &"heavy"]: _backlog.append(p)
	_backlog.sort_custom(func(a: Printer, b: Printer) -> bool: return a.position.z > b.position.z)
	_wild = 0.10


func has_sound() -> bool: return _depot.part(&"sound") != null


func unlock(on := true) -> void:
	printers.back().enable(on)


func held() -> StringName: return _kind


func hold(kind: StringName) -> void:
	if kind != &"" and not _stock.has(kind): return
	if kind != &"" and not _tags.can_wear(_cat): return
	_kind = kind
	_life = Tags.LASTS_LESS.get(kind,Tags.LASTS)
	_paw_label.visible = kind != &""
	if _paw_label.visible:
		_paw_label.mesh = _stock[kind]
		Sfx.play(&"label_peel",_cat.global_position,-4.0)


func stick(to: Node3D, kind: StringName, from_cat := true, at := Vector3.INF, normal := Vector3.UP) -> bool:
	if kind == &"return" and to != _cat: return false
	return _tags.put(to,kind,from_cat,at,normal)


func _swat(what: Node, at: Vector3) -> void:
	if _depot.is_travelling: return
	if what and what.has_meta(&"depot_printer"):
		var p: Printer = what.get_meta(&"depot_printer")
		p.start()
	elif _kind != &"":
		# A swatted parcel can be well past the tip of the paw by now.
		# Use the top face instead of guessing a surface normal at the tip.
		if not _give(what) and (what == null or _kind == &"return"): _give(_cat,at)


func _push(what: Node, _seconds: float) -> void:
	if _kind != &"" and not _depot.is_travelling: _give(what)


func _give(what: Node, at := Vector3.INF, normal := Vector3.UP) -> bool:
	if what is Node3D and stick(what,_kind,true,at,normal):
		hold(&"")
		return true
	return false


func _bump(what: Object, _at: Vector3, speed: float) -> void:
	if what is Node3D and not _depot.is_travelling: _tags.bump(_cat,what,speed)


func _cute(kind: StringName, at: Vector3, _amount: float) -> void:
	if kind == &"rub" and _kind != &"": _rub(at)


func _rub(at: Vector3) -> void:
	# The deed module sleeps at home. Groom at a cheek touching a thing works here.
	var start := _cat.global_position + Vector3.UP*.14
	for side: float in [0.0,1.0,-1.0]:
		var hit := World.ray(start,at + _cat.global_basis.x*.19*side,World.SOLID|World.L_PROPS)
		if not hit.is_empty() and _give(hit.collider,hit.position,hit.normal): return


func _keys(dt: float) -> void:
	if not _cat.listening(): return
	if _kind != &"" and Input.is_action_pressed(&"groom"):
		_last_rub += dt
		if _last_rub >= .16:
			_last_rub = 0.0
			_rub(_cat.global_transform * Vector3(0,.14,-.39))
	else: _last_rub = 0.0
	if not Input.is_action_pressed(&"paw"):
		_press = 0.0
	elif _press < HOLD:
		_press += dt
		if _press >= HOLD:
			var h := _cat.ray(_cat.global_transform*Vector3(0,.15,-.05),_cat.global_transform*Vector3(0,.14,-.44))
			if not h.is_empty() and h.collider.has_meta(&"depot_printer"):
				var p: Printer = h.collider.get_meta(&"depot_printer")
				p.start(true)


func _physics_process(dt: float) -> void:
	if _depot == null or not _depot.inside or _depot.is_travelling: return
	if _kind != &"":
		_life -= dt
		if _life <= 0.0 or not _tags.can_wear(_cat):
			var scrap := _paper(_kind)
			scrap.transform = _paw_label.transform
			_fall(scrap)
			hold(&"")
	_keys(dt)
	for h: Array in Props.hits:
		if h[2] <= Tags.HARD or not is_instance_valid(h[0]) or not is_instance_valid(h[1]): continue
		if h[1] is Node3D:
			_tags.bump(h[0],h[1],h[2])
			if h[1].has_meta(&"depot_printer"): h[1].get_meta(&"depot_printer").fire()
	if running():
		for p in printers: p.tick(dt,_cat)
		if not _backlog.is_empty():
			_wild -= dt
			# Give a ticket already on the rollers time to finish, even a strip of ten.
			if _wild <= 0.0 and (_backlog[0].start(false, false, false) or _wild < -1.4):
				_backlog.pop_front()
				_wild = .19 if not _backlog.is_empty() else .87
		elif _depot.pulse.step == &"wild":
			_wild -= dt
			if _wild <= 0.0:
				printers[_next].fire()
				_next = (_next+1)%4
				_wild = .87
	_tick_flights(dt)


## Share the printed artwork with the carton. Only loose tickets carry a tag.
func stock(kind: StringName) -> Mesh:
	return _stock.get(kind)


func _paper(kind: StringName) -> MeshInstance3D:
	var s := MeshInstance3D.new()
	s.mesh = _stock[kind]
	s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	s.visibility_range_end = 15.0
	s.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(s)
	return s


func shoot(at: Vector3, way: Vector3, kind: StringName, from_cat: bool) -> void:
	if _flying.size() >= 26: _flying.pop_front().paper.queue_free()
	var s := _paper(kind)
	s.transform = Transform3D(Basis.looking_at(-way,Vector3.UP),at)
	_flying.append({"kind":kind,"paper":s,"left":LIFE,"v":way*4.0,"loose":false,"mine":from_cat})
	if has_sound(): Sfx.play(&"depot_spit",at)
	else: Sfx.play(&"label_peel",at,-5,1.5)


func _fall(s: MeshInstance3D) -> void:
	if _flying.size() >= 26: _flying.pop_front().paper.queue_free()
	_flying.append({"paper":s,"left":1.4,"v":Vector3.ZERO,"loose":true})


func _tick_flights(dt: float) -> void:
	for i in range(_flying.size()-1,-1,-1):
		if i >= _flying.size(): continue
		var f := _flying[i]
		var s: MeshInstance3D = f.paper
		var t := minf(dt,f.left)
		f.left -= t
		if f.loose:
			s.position += Vector3(.32*cos(f.left*10.0),-.61,.11)*t
			s.rotate_x(1.4*t)
			s.rotate_y(4.7*t)
			if s.position.y <= .022 or f.left <= 0.0:
				s.queue_free()
				_flying.remove_at(i)
			continue
		var next: Vector3 = s.position + f.v*t
		var hit := World.ray(s.position,next,MASK)
		if not hit.is_empty() or f.left <= 0.0:
			_flying.remove_at(i)
			if not hit.is_empty() and stick(hit.collider,f.kind,f.mine,hit.position,hit.normal):
				s.queue_free()
			else: _fall(s)
		else:
			s.position = next
			s.rotate_object_local(Vector3.RIGHT,.26*sin(f.left*22.0))


func _put_on(who: Node3D, kind: StringName, by_cat: bool) -> void:
	# RETURN can only be used by the cat, including after a hard bump.
	if kind == &"return" and who != _cat:
		_tags.off(who,&"off",kind)
		return
	var s := _paper(kind)
	var local := _on_side(who,kind)
	_worn.append({"who":who,"kind":kind,"paper":s,"local":local})
	s.transform = who.global_transform*local
	if who == _cat: s.set_instance_shader_parameter("curl",.022)
	if by_cat and Tags.is_machine(who): Bus.trick.emit(&"depot_label","Return to sender",15,who.global_position)
	Sfx.play(&"label_stick",who.global_position,1.0)


func _on_side(who: Node3D, kind: StringName) -> Transform3D:
	var lane := -1.0 if _tags.kinds(who).size() < 2 else 1.0
	for w in _worn:
		if is_same(w.who,who):
			lane = -1.0 if w.local.origin.x >= 0.0 else 1.0
			break
	if who == _cat:
		return Transform3D(Basis(Vector3.UP,lane*PI*.5), Vector3(.09*lane,-.017,0))
	if who is Prop:
		var box: AABB = who.look.box
		var at := box.get_center() + Vector3(lane*box.size.x*.17,box.size.y*.5+.003,0)
		var place := _tags.place_of(who,kind)
		if place.at != Vector3.INF and (place.normal as Vector3).length_squared() > .9 and box.grow(.01).has_point(place.at):
			var n: Vector3 = place.normal
			var b := Basis.looking_at(-n,Vector3.UP if absf(n.y) < .95 else Vector3.FORWARD)
			return Transform3D(b,place.at+n*.004)
		return Transform3D(Basis(Vector3.RIGHT,-PI*.5),at)
	var face := Vector3(.075*lane,.16,-.454) if who.is_in_group(&"depot_mover") else Vector3(.075*lane,.13,-.184)
	return Transform3D(Basis(Vector3.UP,PI),face)


func _off(who: Node3D, kind: StringName, why: StringName) -> void:
	for w in _worn:
		if not is_same(w.who,who) or w.kind != kind: continue
		_worn.erase(w)
		if why in [&"passed",&"home"]: w.paper.queue_free()
		else: _fall(w.paper)
		return


func _process(_dt: float) -> void:
	if _kind == &"" and _worn.is_empty(): return
	if _kind != &"":
		var paw := _bone("toes_r",Vector3(.038,.013,-.1))
		_paw_label.transform = paw*Kit.put(.008,.019,-.012,0,-68,19).scaled_local(Vector3.ONE*.58)
	for i in range(_worn.size()-1,-1,-1):
		var w := _worn[i]
		var s: MeshInstance3D = w.paper
		if not is_instance_valid(w.who):
			s.queue_free()
			_worn.remove_at(i)
		elif w.who == _cat:
			s.transform = _bone("spine3",Vector3(0,.21,.02))*w.local
			s.set_instance_shader_parameter("flutter",clampf(absf(_cat.speed)/3.0,0,1))
		else: s.transform = w.who.get_global_transform_interpolated()*w.local


func _bone(id: String, fallback: Vector3) -> Transform3D:
	if _body and _body.skel:
		return _body.skel.global_transform*_body.skel.get_bone_global_pose(_body.skel.find_bone(id))
	return _cat.global_transform*Transform3D(Basis.IDENTITY,fallback)
