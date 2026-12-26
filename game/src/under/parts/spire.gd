extends Node3D
## The spire: a crooked tower of books, tins and records that somebody has piled up in forty years, and the bridge of clothes-pegs that leads to it. The way to the last step is fun, the crown above it is a riddle.
## Others use: Pile.CROWN, Pile.LAST and Pile.TOP (heights), bridge and loose.springs to make things swing.

const ORDER := 20
const Pile := preload("res://src/under/spire/pile.gd")
const Work := preload("res://src/under/shell_work.gd")
const Loose := preload("res://src/under/spire/loose.gd")
const Bridge := preload("res://src/under/spire/bridge.gd")
const Drops := preload("res://src/under/spire/drops.gd")

var pile: Pile
var loose: Loose
var bridge: Bridge
var drops: Drops


func build(under: Node3D) -> void:
	var zone: Node3D = under.call(&"zone", &"spire")
	pile = Pile.new()
	await pile.ask(under)
	Work.show(zone, "Heap", await Work.mesh(under, func(k: Kit) -> void:
		pile.plinth(k)
		pile.tower(k)))
	await under.call(&"breath")
	await pile.bodies(zone, under)
	loose = Loose.new()
	loose.name = "Loose"
	zone.add_child(loose)
	await loose.build(pile.m, under)
	bridge = Bridge.new()
	bridge.name = "Bridge"
	zone.add_child(bridge)
	await bridge.build(pile.m, under)
	drops = Drops.new()
	drops.name = "Drops"
	zone.add_child(drops)
	await drops.build(pile.m, under)
	_shine(under)


## One lamp with a shadow from the side of the bridge, so that whoever arrives sees the tower glow. The other sides get what the hall gives.
func _shine(under: Node3D) -> void:
	var air: Node = under.get("air")
	if air == null: return
	var lamp: SpotLight3D = air.call(&"spot", &"spire", Vector3(26.6, 13.0, 6.4), Vector3(36.2, 8.4, 0.0), Color(1.0, 0.78, 0.48), 95.0, 27.0, 36.0, true)
	lamp.light_volumetric_fog_energy = 0.03          # nobody should see where it hangs
	air.call(&"fill", &"spire_room", Vector3(36.0, 1.75, 0.0), Color(1.0, 0.70, 0.36), 1.5, 4.6)
	air.call(&"fill", &"spire_back", Vector3(41.5, 9.5, -5.0), Color(0.70, 0.78, 1.0), 0.9, 11.0)


func sleep() -> void:
	if loose: loose.still()
	if bridge: bridge.still()
	if drops: drops.still()
