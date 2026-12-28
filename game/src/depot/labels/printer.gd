extends Node3D
## Local +Z points out of the mouth. One whirr then a short train of tickets.
const Steel := preload("res://src/depot/steel.gd")
const INK := {
	&"express": Color("e23825"), &"fragile": Color("1675bf"), &"dangerous": Color("ffb519"),
	&"heavy": Color("252731"), &"cat": Color("736777"), &"return": Color("119956")
}
const SLOT := Vector3(0, 0.123, 0.153) # below the top of the 15 cm collision sphere
var kind: StringName
var body: StaticBody3D
var stock: MeshInstance3D
var labels: Node
var printed := 0
var presses := 0
var _job: StringName
var _left := 0
var _time := 0.0
var _fan := false
var _on_paw := false
var _sat := false
var _by_cat := false
var _active := true


func build(at: Transform3D, what: StringName, into: Kit, stock_mesh: Mesh) -> void:
	transform = at
	kind = what
	name = String(kind).capitalize()
	add_to_group(&"depot_print")
	body = Kit.solid(self, Vector3(.39, .30, .30), Vector3(0,.15,0), &"metal")
	body.set_meta(&"depot_printer", self)
	into.frame = at
	var paint := Steel.paint(Color.WHITE, .45)
	var trim := Steel.rubber()
	into.tint = Color.WHITE
	into.slab(Vector3(.39,.044,.30), .024, Vector3(0,.025,0), trim)
	into.tint = Color("c4c0ad")
	into.slab(Vector3(.38,.20,.29), .03, Vector3(0,.138,0), paint, .009)
	into.tint = INK[kind]
	into.slab(Vector3(.397,.065,.311), .034, Vector3(0,.266,0), paint, .014)
	into.tint = Color.WHITE
	into.box(Vector3(.243,.078,.022), Vector3(0,.125,.141), trim, .007)
	Steel.roller(into, Kit.put(0,.107,.151), .18, .022)
	for x: float in [-.142,.142]:
		Steel.bolt(into,Kit.put(x,.299,-.092),.012)
		into.box(Vector3(.012,.004,.105),Vector3(x,.299,.026),trim)
	for i in 5:
		into.box(Vector3(.062,.005,.006),Vector3(-.107,.171+.011*i,.144),trim)
	into.cylinder(.015,.005,Vector3(.144,.299,.11),Steel.screen(Color("80ffb1"),2.0))
	Steel.cable(into,[Vector3(0,.08,-.14),Vector3(0,.06,-.185),Vector3(-.038,.01,-.24),Vector3(-.17,.01,-.22),Vector3(-.16,.01,-.1)],.015)
	if kind == &"return":
		_return_case(into, paint, trim, stock_mesh)
	else:
		Steel.sign(self,String(kind),Kit.put(0,.3,0,0,-90),Vector2(.246,.079),Color.WHITE,INK[kind],.28)
	into.frame = Kit.HERE
	stock = MeshInstance3D.new()
	stock.mesh = stock_mesh
	stock.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(stock)
	reset()


## Approaching the van, the cat sees the power lead first. The rear display
## repeats the lid in one draw. A sample of the return ticket marks each side.
func _return_case(k: Kit, paint: Material, trim: Material, ticket: Mesh) -> void:
	var faces := Kit.new()
	var display := QuadMesh.new()
	display.size = Vector2(.246,.079)
	display.material = Steel.words("RETURN",display.size,Color("e1ffed"),INK[kind],.64)
	faces.add(display,Kit.put(0,.3,0,0,-90))
	faces.add(display,Kit.put(0,.17,-.155,180))
	k.slab(Vector3(.26,.005,.092),.009,Vector3(0,.297,0),trim,.001)
	k.tint = INK[kind]
	k.box(Vector3(.276,.105,.015),Vector3(0,.17,-.144),paint,.007)
	k.tint = Color.WHITE
	k.box(Vector3(.26,.092,.01),Vector3(0,.17,-.149),trim,.004)
	k.slab(Vector3(.389,.009,.302),.03,Vector3(0,.234,0),trim,.002)
	for s: float in [-1,1]:
		faces.add(ticket,Kit.put(.191*s,.155,-.01,90*s,0,-5*s))
		# Ribbed release tabs and the two roll-cover hinges.
		k.box(Vector3(.008,.056,.043),Vector3(.19*s,.212,.082),trim,.004)
		k.tint = INK[kind]
		k.box(Vector3(.012,.043,.033),Vector3(.193*s,.214,.082),paint,.005)
		k.tint = Color.WHITE
		for i in 3:
			k.box(Vector3(.002,.003,.021),Vector3(.199*s,.206+i*.007,.082),trim,0)
		k.cylinder(.012,.072,Kit.put(.113*s-.036,.234,-.15,0,0,-90),trim)
		k.cylinder(.013,.038,Kit.put(.113*s-.019,.234,-.15,0,0,-90),Steel.bare())
		Steel.bolt(k,Kit.put(.15*s,.171,-.145,0,-90),.011)
		k.box(Vector3(.105,.035,.005),Vector3(.096*s,.082,-.145),trim,.002)
		k.tint = Color("c4c0ad")
		for i in 11:
			k.box(Vector3(.005,.036,.005),Kit.put((.046+i*.01)*s,.082,-.148,18*s),paint,0)
		k.tint = Color.WHITE
	faces.build(self,"ReturnDisplays",Kit.HERE,false)
	# Strain relief follows the lead down from the socket.
	k.box(Vector3(.062,.052,.011),Vector3(0,.08,-.146),trim,.004)
	k.cylinder(.019,.009,Kit.put(0,.08,-.149,0,-90),Steel.bare())
	var lead := Kit.put(0,.074,-.154,0,-114)
	k.cylinder(.011,.033,lead,trim)
	for i in 4:
		k.cylinder(.014,.004,lead.translated_local(Vector3(0,.002+i*.007,0)),trim,.001)
	_tear_bar(k,paint,trim)


func _tear_bar(k: Kit, paint: Material, trim: Material) -> void:
	k.cylinder(.022,.004,Vector3(.144,.297,.11),trim)
	k.cylinder(.018,.003,Vector3(.144,.299,.11),Steel.bare())
	# A strip of the roll shows through the stock inspection window.
	k.box(Vector3(.096,.038,.009),Vector3(.085,.198,.145),trim,.004)
	k.tint = Color("a0ada5")
	k.cylinder(.014,.08,Kit.put(.045,.198,.14,0,0,-90),paint)
	k.tint = Steel.DARK
	for i in 3:
		k.box(Vector3(.009,.002,.002),Vector3(.142,.188+i*.01,.145),paint,0)
	k.tint = INK[kind]
	k.box(Vector3(.206,.018,.017),Vector3(0,.157,.155),paint,.005)
	k.tint = Color.WHITE
	for s: float in [-1,1]:
		k.box(Vector3(.021,.052,.016),Vector3(.106*s,.121,.154),Steel.bare(),.004)
		Steel.bolt(k,Kit.put(.106*s,.122,.162,0,90),.009)
	# The teeth stay above the moving paper even during a jam.
	var teeth := [Vector2(-.094,.154),Vector2(.094,.154)]
	for i in 24:
		var x := .094-i*.0078
		teeth.append(Vector2(x,.144))
		teeth.append(Vector2(x-.0039,.14))
	teeth.append(Vector2(-.094,.144))
	k.extrude(teeth,.003,Vector3(0,0,.163),Steel.bare(),.0004)


func enable(on: bool) -> void:
	_active = on
	visible = on
	body.collision_layer = World.L_FURNITURE if on else 0
	if not on: reset()


func reset() -> void:
	_left = 0
	_time = 0.0
	presses = 0
	_sat = false
	stock.transform = Kit.put(0, SLOT.y-.015, SLOT.z+.029,0,-58)


func fire(what: StringName = &"") -> void:
	start(false,false,false,what)


func start(paw := false, strip := false, by_cat := true, what: StringName = &"") -> bool:
	if not _active or _left > 0 or not labels.running(): return false
	if what != &"" and what != kind: return false
	_job = kind
	_by_cat = by_cat
	presses += 1
	_fan = presses % 10 == 0
	_on_paw = paw and not _fan
	_left = 6 if _fan else (10 if strip else 1)
	_time = .78 if _fan else .4
	if labels.has_sound(): Sfx.play(&"depot_jam" if _fan else &"depot_print",global_position)
	else: Sfx.play(&"label_peel",global_position,-1.0,.61 if _fan else .95)
	return true


func tick(dt: float, cat: Cat) -> void:
	if not _active: return
	var sitting := cat.floor_body == body and cat.pose in [&"sit",&"loaf",&"sleep"]
	if sitting and not _sat: _sat = start(false,true)
	if not sitting: _sat = false
	if _left == 0: return
	_time -= dt
	stock.position.z = SLOT.z + .03 + .025 * sin(40.0*_time)
	stock.rotation.z = .16 * sin(78.0*_time) if _fan else 0.0
	if _time > 0.0: return
	var who: Node3D = cat
	var here := global_transform * SLOT
	if _on_paw and who.global_position.distance_to(here) < .84:
		labels.hold(_job)
	elif _job == &"return" and _by_cat and who.global_position.distance_to(here) < .94:
		labels.stick(who,_job,true)
	else:
		var yaw := float(_left-3.5)*.34 if _fan else (.03*sin(_left*3.4))
		var way := global_basis.z.rotated(Vector3.UP,yaw)
		labels.shoot(here+way*.021,way,_job,_by_cat)
	_left -= 1
	printed += 1
	_time = .042 if _fan else .094
	stock.position.z = SLOT.z+.029
	stock.rotation.z = 0.0
