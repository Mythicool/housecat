extends Node3D
## The spire: a crooked tower of books, tins and records that somebody has piled up in forty years, and the bridge of clothes-pegs that leads to it. The way to the last step is fun, the crown above it is a riddle.
## Others use: bridge and loose.springs to make things swing. Heights and free places stand at the top of spire/pile.gd.

const ORDER := 20
const Work := preload("res://src/under/shell_work.gd")
const DIR := "res://src/under/spire/%s.gd"
const FILES: Array[String] = ["shapes", "pile", "give", "pincushion", "loose", "bridge", "drops"]

var bridge: Node3D               ## bridge.gd: blown(), rock(), swing
var loose: Node3D                ## loose.gd: springs, the tin, the ruler and the sleeve
var drops: Node3D                ## drops.gd: things, cans, rungs

var _files: Array[Resource] = []          ## held, so that they are read only once


func build(under: Node3D) -> void:
	await _read(under)
	var zone: Node3D = under.call(&"zone", &"spire")
	var pile: RefCounted = load(DIR % "pile").new()
	await pile.ask(under)
	var heap: Array[ArrayMesh] = []
	await under.call(&"aside", func() -> void: heap.assign(pile.draw()))
	Work.show(zone, "Heap", heap[0], false)
	var shade := Work.show(zone, "HeapShade", heap[1])
	shade.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	await under.call(&"breath")
	await pile.bodies(zone, under)
	loose = _add(zone, "Loose", "loose")
	await loose.build(pile.m, under)
	bridge = _add(zone, "Bridge", "bridge")
	await bridge.build(pile.m, under)
	drops = _add(zone, "Drops", "drops")
	await drops.build(pile.m, under)
	_shine(under)


## The files are read beside the game. Read in one go they would stop the living room for a tenth of a second.
func _read(under: Node3D) -> void:
	for f in FILES: await under.call(&"aside", func() -> void: _files.append(load(DIR % f)))


func _add(zone: Node3D, title: String, file: String) -> Node3D:
	var n: Node3D = load(DIR % file).new()
	n.name = title
	zone.add_child(n)
	return n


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
