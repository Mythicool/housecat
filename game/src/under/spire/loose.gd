extends Node3D
## What moves a little when the cat stands on it: the tin on the two pencils, the ruler, the record sleeve, and the pincushion below the crown.

const Work := preload("res://src/under/shell_work.gd")
const Shapes := preload("res://src/under/spire/shapes.gd")
const Pile := preload("res://src/under/spire/pile.gd")
const Give := preload("res://src/under/spire/give.gd")
const Pincushion := preload("res://src/under/spire/pincushion.gd")
const Press := preload("res://src/under/vinyl/looks.gd")

var springs: Array[Give] = []


func build(m: Dictionary, under: Node3D) -> void:
	var record := Press.vinyl(0, Shapes.RECORD_RADIUS)
	record.set_shader_parameter("spindle", Vector2(Shapes.RECORD_SHIFT, 0))
	# a long nap holds it by one corner
	var sleeve := _make("Sleeve", Transform3D(Basis(Vector3.UP, deg_to_rad(-7.0)) * Basis(Vector3.BACK, deg_to_rad(-5.0)), Vector3(38.62, 9.22, 1.36)), await Work.mesh(under, func(k: Kit) -> void: Shapes.sleeve(k, m, record, 2.6, 0.075, Pile.TEAL)), &"paper")
	_box(sleeve, Vector3(2.6, 0.075, 2.6), Vector3(0, 0.0375, 0))
	sleeve.hinge = Vector3(-1.3, 0, 0)
	sleeve.soft = 0.0
	sleeve.tips = 2.2
	sleeve.most = 5.0
	sleeve.pitch = 0.8
	# the end of the ruler is a diving board
	var ruler := _make("Ruler", Kit.put(38.60, 10.23, -0.35, -4.0), await Work.mesh(under, func(k: Kit) -> void: Shapes.ruler(k, m, Kit.HERE, Vector3(4.6, 0.09, 0.62))), &"wood")
	_box(ruler, Vector3(4.6, 0.09, 0.62), Vector3(0, 0.045, 0))
	ruler.hinge = Vector3(-1.1, 0, 0)
	ruler.soft = 0.0
	ruler.tips = 1.9
	ruler.most = 6.0
	ruler.stiff = 16.0
	ruler.damp = 1.3
	ruler.voice = &"floor_creak"
	# half full of something that nobody wants to know about
	var tin := _make("Tin", Kit.put(36.40, 11.66, -2.55, 160.0), await Work.mesh(under, func(k: Kit) -> void:
		Shapes.tin(k, m, Kit.HERE, 0.70, 1.30, Pile.PLUM, {"second": Pile.CREAM, "words": "FULL", "moon": true})), &"metal")
	var can := CylinderShape3D.new()
	can.radius = 0.70
	can.height = 1.294
	_shape(tin, can, Vector3(0, 0.647, 0))
	tin.soft = 0.012
	tin.tips = 10.0
	tin.most = 7.0
	tin.stiff = 8.0
	tin.damp = 1.0
	# the way to the crown
	var pins := _make("Pincushion", Kit.put(35.75, Pile.LAST, 1.88, 24.0), await Work.mesh(under, func(k: Kit) -> void: Shapes.pincushion(k, m, 0.50, 0.62, Pile.MOSS, [Pile.CREAM, Pile.TEAL, Pile.MUSTARD])), &"fabric", Pincushion.new())
	var round_ := CylinderShape3D.new()
	round_.radius = 0.46
	round_.height = 0.62
	_shape(pins, round_, Vector3(0, 0.31, 0))
	pins.set_meta(&"bounce", 0.82)          # as good as a cushion of the house, and it is called one
	pins.set_meta(&"dust", 0.2)
	pins.soft = 0.09
	pins.tips = 5.0
	pins.stiff = 13.0
	pins.damp = 2.0
	pins.voice = &"land_fabric"


func still() -> void:
	for s in springs: s.still()


func _make(what: String, at: Transform3D, mesh: ArrayMesh, surf: StringName, g := Give.new()) -> Give:
	g.name = what
	g.transform = at
	g.set_meta(&"surf", surf)
	g.set_meta(&"dust", 0.5)
	Work.show(g, "Looks", mesh)
	add_child(g)
	springs.append(g)
	return g


func _box(g: Give, size: Vector3, at: Vector3) -> void:
	var b := BoxShape3D.new()
	b.size = size
	_shape(g, b, at)


func _shape(g: Give, s: Shape3D, at: Vector3) -> void:
	var c := CollisionShape3D.new()
	c.shape = s
	c.position = at
	g.add_child(c)
