extends Node3D
## The arch faces the docks (+Z). All dimensions below are relative to the lane surface.
const Steel := preload("res://src/depot/steel.gd")
const BLUE := Color("74dcff")
const BLACK := Color("081b29")
const SIGN := Vector2(3.48,.34)
const PANEL := Vector2(1.53,.95)
const WORDS := Vector2(1.53,.41)

var sign_ink: ShaderMaterial
var word_ink: ShaderMaterial
var screen: ShaderMaterial
var laser: ShaderMaterial
var eye: SpotLight3D
var _plus: Node3D


func build(depot: Node3D) -> void:
	var k := Kit.new()
	var paint := Steel.paint(Color.WHITE,.45)
	var trim := Steel.rubber()
	var lens := Steel.screen(Color("ff1d07"),2.2)
	var yellow := Steel.stripes()
	var steel := Steel.bare()
	for side: float in [-1,1]:
		var x := .813*side
		k.tint = Steel.DARK
		Steel.post(k,Vector3(x,-2,0),3.26,paint,.185)
		k.tint = Color("d2cdb7")
		k.slab(Vector3(.302,1.40,.56),.052,Vector3(x,.55,0),paint,.019)
		k.tint = Color.WHITE
		k.box(Vector3(.29,.081,.021),Vector3(x,-.05,.284),yellow,.005)
		k.box(Vector3(.025,.98,.19),Vector3(side*.654,.57,0),trim,.005)
		k.box(Vector3(.008,.95,.035),Vector3(side*.637,.57,0),lens,.002)
		_service_panel(k, x, side, paint, trim, steel)
		for y: float in [.07,1.127]:
			for dx: float in [-.11,.11]:
				Steel.bolt(k,Kit.put(x+dx,y,.281,0,90),.016)
		Kit.solid(self,Vector3(.302,1.40,.56),Vector3(x,.55,0),&"metal")
		Kit.solid(self,Vector3(.185,1.85,.185),Vector3(x,-1.075,0),&"metal")
		await depot.breath()
	k.tint = Color("d2cdb7")
	k.box(Vector3(1.92,.204,.556),Vector3(0,1.276,0),paint,.04)
	k.tint = Steel.DARK
	k.box(Vector3(3.62,.45,.121),Vector3(0,1.61,.167),paint,.022)
	k.tint = Color.WHITE
	k.box(Vector3(1.38,.033,.198),Vector3(0,1.168,0),trim)
	k.box(Vector3(1.23,.02,.056),Vector3(0,1.15,0),lens)
	k.box(Vector3(3.5,.017,.014),Vector3(0,1.8,.236),steel)
	_reader(k, paint, trim, steel, lens)
	Kit.solid(self,Vector3(1.92,.204,.556),Vector3(0,1.276,0),&"metal")
	Kit.solid(self,Vector3(3.62,.45,.121),Vector3(0,1.61,.167),&"metal")
	sign_ink = _words(Transform3D(Basis.IDENTITY,Vector3(0,1.61,.231)),SIGN,Color("ffad48"))
	await depot.breath()
	# The weighing screen is canted toward the cat in the incoming box.
	var xf := Kit.put(-1.84,.622,.06,17)
	k.frame = xf
	k.tint = Steel.DARK
	k.box(Vector3(1.68,1.56,.148),Vector3.ZERO,paint,.042)
	k.tint = Color.WHITE
	k.box(Vector3(1.58,1.41,.031),Vector3(0,0,.074),trim,.012)
	for y: float in [-.73,.73]:
		for x: float in [-.781,.781]:
			Steel.bolt(k,Kit.put(x,y,.076,0,90),.026)
	k.frame = Kit.HERE
	Steel.post(k,Vector3(-1.96,-2,-.195),2.68,steel,.115)
	Steel.cable(k,[Vector3(-1.92,-.1,-.07),Vector3(-1.84,-.30,-.05),Vector3(-1.98,-.53,-.08),Vector3(-1.96,-.63,-.19)],.031)
	Kit.solid(self,Vector3(1.68,1.56,.148),xf,&"metal")
	Kit.solid(self,Vector3(.115,2,.115),Vector3(-1.96,-1,-.195),&"metal")
	k.build(self,"Scale")
	await depot.breath()
	word_ink = _words(xf*Kit.put(0,-.497,.099),WORDS,BLUE)
	screen = Steel.own("scan_plate")
	var glass := QuadMesh.new()
	glass.size = PANEL
	glass.material = screen
	var monitor := MeshInstance3D.new()
	monitor.mesh = glass
	monitor.transform = xf*Kit.put(0,.212,.10)
	monitor.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(monitor)
	var plus := Kit.new()
	var signal_ink := Steel.screen(Steel.YELLOW)
	plus.box(Vector3(.1,.02,.008),Vector3.ZERO,signal_ink)
	plus.box(Vector3(.02,.1,.008),Vector3.ZERO,signal_ink)
	plus.box(Vector3(.021,.125,.008),Vector3(.095,0,0),signal_ink)
	_plus = plus.build(self,"InMouth",xf*Kit.put(.58,.58,.108),false)
	_plus.hide()
	laser = Steel.own("scan_ray")
	laser.set_shader_parameter("origin",global_position)
	var box := BoxMesh.new()
	box.size = Vector3(1.29,1.25,1.04)
	box.material = laser
	var cone := MeshInstance3D.new()
	cone.mesh = box
	cone.position = Vector3(0,.548,0)
	cone.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(cone)
	var at := global_position + Vector3(0,1.12,0)
	eye = depot.light.spot(&"barcode",at,global_position,Color("ff452e"),1.34,1.51,24.0)
	depot.light.fill(&"weigh",global_position+Vector3(-1.25,.62,.45),BLUE,.79,2.7)


## Folded louvers above the inspection cover. The yellow decal indicates
## the beam height, with a small burst and a line pointing towards it.
func _service_panel(k: Kit, x: float, side: float, paint: Material, trim: Material, steel: Material) -> void:
	for i in 6:
		var y := 0.82 + i * 0.037
		k.box(Vector3(0.155, 0.015, 0.008), Vector3(x, y, 0.283), trim, 0.003)
		k.tint = Color("adae9f")
		k.box(Vector3(0.162, 0.006, 0.020), Kit.put(x, y + 0.008, 0.287, 0, 18), paint, 0.0015)
		k.tint = Color.WHITE
	k.box(Vector3(0.211, 0.377, 0.009), Vector3(x, 0.367, 0.281), trim, 0.004)
	k.tint = Color("c2bdab")
	k.box(Vector3(0.202, 0.368, 0.012), Vector3(x, 0.367, 0.285), paint, 0.003)
	k.tint = Color.WHITE
	for y: float in [0.204, 0.53]:
		k.cylinder(0.009, 0.004, Kit.put(x, y, 0.29, 0, 90), steel)
		k.box(Vector3(0.012, 0.002, 0.001), Kit.put(x, y, 0.294, 0, 0, 24 * side), trim)
	k.tint = Color("f2ba1e")
	k.box(Vector3(0.159, 0.097, 0.002), Vector3(x, 0.402, 0.292), paint)
	k.tint = Color.WHITE
	var hub := x + side * 0.027
	for i in 4:
		k.box(Vector3(0.061, 0.008, 0.002), Kit.put(hub, 0.402, 0.294, 0, 0, 45 * i), trim)
	k.box(Vector3(0.075, 0.008, 0.002), Vector3(hub - side * 0.04, 0.402, 0.294), trim)
	k.box(Vector3(0.157, 0.029, 0.002), Vector3(x, 0.333, 0.292), trim)
	for i in 13:
		k.box(Vector3(0.003 if i % 3 else 0.006, 0.016, 0.002), Vector3(x + (i - 6) * 0.011, 0.333, 0.294), steel)


## A recessed optical head and a scale on either side of the centre line.
## Everything sits in front of the casing, outside the box clearances.
func _reader(k: Kit, paint: Material, trim: Material, steel: Material, lens: Material) -> void:
	k.tint = Color("37414a")
	k.box(Vector3(1.37, 0.062, 0.016), Vector3(0, 1.28, 0.279), paint, 0.005)
	k.tint = Color.WHITE
	for side: float in [-1, 1]:
		for i in 20:
			var h := 0.032 if i % 5 == 0 else 0.016
			k.box(Vector3(0.005, h, 0.002), Vector3(side * (0.15 + 0.026 * i), 1.26 + h * 0.5, 0.288), paint)
		Steel.bolt(k, Kit.put(side * 0.844, 1.283, 0.279, 0, 90), 0.021)
	k.box(Vector3(0.221, 0.156, 0.057), Vector3(0, 1.28, 0.302), trim, 0.016)
	var axis := Kit.put(0, 1.28, 0.324, 0, 90)
	k.lathe([[0.041, 0.0], [0.063, 0.0], [0.063, 0.021], [0.057, 0.026], [0.041, 0.022]], axis, steel, 0.001, 24)
	k.cylinder(0.043, 0.013, axis, trim)
	k.cylinder(0.017, 0.015, axis, lens)
	k.cylinder(0.009, 0.016, axis, trim)


func _words(at: Transform3D, size: Vector2, tint: Color) -> ShaderMaterial:
	var sign_board := Steel.sign(self," ",at,size,tint,BLACK,1.15)
	var ink := sign_board.mesh.surface_get_material(0).duplicate() as ShaderMaterial
	sign_board.material_override = ink
	return ink


func text(words: String, more := false) -> void:
	Steel.write(word_ink,words.replace(", ","\n"))
	_plus.visible = more


func days(count: int) -> void:
	Steel.write(sign_ink,"DAYS WITHOUT CAT: %d" % count)
