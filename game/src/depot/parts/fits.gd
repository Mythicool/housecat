extends Node3D
## Returns sorted from a whole cat down to a single toe. No invisible floor or
## collision rim to trap a paw. The display box becomes Wear's travelling one.
const ORDER := 59
const Depot := preload("res://src/depot/depot.gd")
const Carton := preload("res://src/depot/carton.gd")
const Wear := preload("res://src/depot/wear.gd")
const Steel := preload("res://src/depot/steel.gd")
const TYPES := [&"moving",&"skis",&"hat",&"wine",&"boots",&"shoes",&"mug",&"ring"]
const SIZES := [Vector3(.62,.36,.39),Vector3(1.86,.128,.194),Vector3(.49,.17,.47),
	Vector3(.47,.12,.29),Vector3(.37,.15,.265),Vector3(.244,.102,.167),Vector3(.115,.088,.113),Vector3(.064,.048,.061)]
const LIMITS := [1.8,1.22,2.2,1.0,.82,.76,2.48,.45]
const COLORS := ["ba8b5c","b89a78","c9776f","a7825e","be9a6a","72a49b","ced6d1","913642"]

var boxes: Array[Node3D] = []
var current := -1
var _depot: Node3D
var _cat: Cat
var _paw: CatPaw
var _piece: Node3D
var _candidate := -1
var _seconds := 0.0
var _spinning := 0.0
var _cool := 0.0
var _called := false
var _won := {}
var _marker: Node3D


func build(depot: Node3D) -> void:
	_depot = depot
	_cat = World.cat
	_paw = _cat.get_node(^"Paw")
	var k := Kit.new()
	for i in TYPES.size():
		var p := Depot.at(7.8+(i%4)*2.24,.006,12.31+float(i/4)*2.32)
		var opts := _options(i)
		var box := Carton.open(self,Transform3D(Basis(Vector3.UP,PI*.5),p),SIZES[i],opts)
		box.body.collision_layer = 0
		box.flaps(.89)
		boxes.append(box)
		for side: float in [-1.,1.]:
			k.box(Vector3(.032,.003,.91),p+Vector3(side*.78,-.004,0),Steel.paint(Steel.YELLOW))
		if i==3: _divider(box)
		if i==7:
			var silk := Mats.plain(Color("842543"))
			k.slab(Vector3(.38,.012,.36),.024,p,silk)
			var arrow := Kit.new()
			arrow.tube([Vector3(-.03,.04,0),Vector3.ZERO,Vector3(.03,.04,0)],.006,Kit.HERE,Steel.screen(Steel.YELLOW))
			_marker = arrow.build(self,"Smallest",Transform3D(Basis.IDENTITY,p+Vector3.UP*.146))
		await depot.breath()
	k.build(self,"Returns")


func _options(i: int) -> Dictionary:
	return {"seed":117+i,"tint":Color(COLORS[i]),"tape":false,"hole":i==0,"label":&"white" if i<5 else &"none"}


func _divider(box: Node3D) -> void:
	var k := Kit.new()
	var paper := Mats.of(&"cardboard")
	k.box(Vector3(.45,.096,.006),Vector3(0,.049,0),paper)
	k.box(Vector3(.006,.096,.275),Vector3(0,.049,0),paper)
	k.build(box,"FourPaws")


func wake() -> void:
	_paw.swatted.connect(_swat)
	_cat.stepped.connect(_step)
	_won.clear()


func sleep() -> void:
	_paw.swatted.disconnect(_swat)
	_cat.stepped.disconnect(_step)
	if current >= 0 and _piece == Wear.now: Wear.off(false)
	_leave()
	_cool = 0.0


func _physics_process(dt: float) -> void:
	if _depot == null or not _depot.inside or _depot.is_travelling: return
	if current >= 0:
		if not is_instance_valid(_piece) or _piece != Wear.now:
			_leave()
			return
		_seconds += dt
		match current:
			0: _piece.box.flaps(1.0-smoothstep(.08,.67,_seconds))
			2:
				_piece.box.rotate_y(dt*_spinning)
				_spinning = move_toward(_spinning,0.0,dt*5.3)
			6:
				var motion := _cat.get_node_or_null(^"Motion") as CatMotion
				if motion: _piece.box.global_position = motion.paw_at(1)-Vector3.UP*.014
			7:
				if _seconds >= 3.0 and not _called:
					_called = true
					_filled()
					_depot.pulse.stop()
					_depot.stare(_cat,4.0)
		return
	_cool -= dt
	if _cool > 0.0 or Wear.now or _cat.mode != Cat.Mode.GROUND: return
	var here := _cat.global_position
	var picked := -1
	if here.z > 10 and here.z < 16 and absf(here.y)<.07 and absf(_cat.speed)<.27:
		for i in boxes.size():
			var local := boxes[i].to_local(here)
			if absf(local.x)<maxf(.14,SIZES[i].x*.52) and absf(local.z)<maxf(.13,SIZES[i].z*.61):
				picked = i
				break
	if picked != _candidate:
		_candidate = picked
		_seconds = 0.0
	if picked < 0: return
	_seconds += dt
	if _seconds >= .41 or _cat.pose in [&"loaf",&"sit"]: _try_on(picked)


func _try_on(i: int) -> void:
	var opts := _options(i)
	opts["limit"] = LIMITS[i]
	opts["disguise"] = i==0
	opts["flaps"] = .96
	opts["offset"] = Vector3(0,.01,-.119 if i==5 else 0.0)
	_piece = Wear.put(TYPES[i],SIZES[i],opts)
	if not _piece: return
	current = i
	_seconds = 0.0
	_spinning = 0.0
	_called = false
	boxes[i].hide()
	_marker.visible = i!=7
	match i:
		1:
			if not _cat.driver.is_valid(): _cat.driver = _steer
		2: _spinning = 2.2
		3: _divider(_piece.box)
		4:
			_cat.acts.rest = &"loaf"
			_filled()
		7:
			_cat.acts.rest = &"sit"
			_piece.box.hide()
	if not _won.has(i):
		_won[i] = true
		Bus.trick.emit(&"depot_fits","It fits",20+roundi(i*80.0/7.0),_cat.global_position)
		if i==1: Bus.trick.emit(&"depot_skis","Long vehicle",40,_cat.global_position)
	Sfx.play(&"thud_paper",_cat.global_position,-3.0,.75+i*.1)


func _leave() -> void:
	if _cat.driver == _steer: _cat.driver = Callable()
	if current >= 0: boxes[current].show()
	_marker.show()
	_piece = null
	_candidate = -1
	current = -1
	_seconds = 0.0
	_cool = .77


func _steer(cat: Cat) -> void:
	if cat.wish.length_squared()<.001: return
	var forward := cat.ahead()
	var turn := clampf(forward.signed_angle_to(cat.wish,Vector3.UP),-.20,.20)
	cat.wish = forward.rotated(Vector3.UP,turn)*cat.wish.length()


func _filled() -> void:
	var screen: Node = _depot.part(&"scanner")
	if screen and screen.has_method(&"say_on_screen"): screen.say_on_screen("FILLING: 100%")
	_depot.voice("FILLING: 100%", &"offended")


func _swat(what: Node, at: Vector3) -> void:
	if current == 2:
		_spinning = 12.6
		Sfx.play(&"label_peel",_cat.global_position)
	elif current == 6:
		Sfx.impact(&"ceramic",&"wood",1.6,at,.15)
		if what is Prop and not what.carried:
			what.shove(at,(_cat.ahead()+Vector3.UP*.32)*what.mass*2.0/(1.0+what.mass/.28))


func _step(_beat: int,strength: float) -> void:
	if current in [3,6]:
		Sfx.impact(&"glass" if current==3 else &"ceramic",&"wood",maxf(.72,strength),_cat.global_position,.16)
