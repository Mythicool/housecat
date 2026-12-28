extends Node3D
## The player stays free throughout. D2 listens to built to remember the answer.

signal built()
const ORDER := 68
const Depot := preload("res://src/depot/depot.gd")
const Statue := preload("res://src/depot/sort/statue.gd")
var statue := Statue.new()
var elapsed := 0.0
var _depot: Node3D
var _on := false
var _known := false
var _beat := -1
var _peanut: MeshInstance3D


func build(depot: Node3D) -> void:
	_depot = depot
	await statue.make(depot, Depot.at(0, 0, 2.25))
	var k := Kit.new()
	k.tube([Vector3(-0.035, -0.012, 0), Vector3(-0.015, 0.012, 0), Vector3(0.015, -0.012, 0), Vector3(0.035, 0.012, 0)], 0.016, Kit.HERE, Mats.plain(Color("fff4ce")), true, 2)
	_peanut = k.build(depot.zone(&"stage"), "OneMore")
	_peanut.visible = false
	depot.pulse.step_changed.connect(_step)
	var paw := World.cat.get_node_or_null("Paw")
	if paw and paw.has_signal(&"swatted"): paw.connect(&"swatted", _swat)


func is_on() -> bool: return _on


func sleep() -> void:
	_on = false
	statue.clear()
	_peanut.visible = false
	_depot.pulse.release(&"statue")


func _step(now: StringName, _before: StringName) -> void:
	if now != &"sort" or not _depot.inside: return
	_on = true
	_known = false
	_beat = -1
	elapsed = 0.0
	_peanut.visible = false
	var visits := int(_depot.kept(&"sort").get("count", 0))
	statue.begin(visits % 2 == 1)
	_depot.pulse.hold(&"statue", 2.4)
	Sfx.play(&"depot_sort_horn", statue.centre)
	_depot.voice("All PARCELS", &"offended")
	Bus.trick.emit(&"depot_sort", "The great sort", 100, World.cat.global_position)


func _physics_process(dt: float) -> void:
	if not _depot or not _depot.inside: return
	if statue.crumbled:
		statue.scatter()
		return
	if not _on:
		if statue.landed == Statue.COUNT: _touch()
		return
	if _depot.pulse.is_stopped(): return
	elapsed += dt
	if elapsed < 28.0:
		var beat := int(elapsed / 0.8)
		if beat != _beat:
			_beat = beat
			_salvo()
		statue.stack(elapsed - 2.0)
	elif not _known:
		_known = true
		statue.stack(26.0)
		_depot.pulse.hold(&"statue", 0.0)
		_depot.stare(statue.centre + Vector3.UP * 2.91, 2.1)
	elif elapsed >= 30.2 and not _peanut.visible:
		_peanut.position = statue.centre + Vector3(0,4.6,1.16)
		_peanut.visible = true
		_depot.stare(World.cat, 2.5)
		var kept: Dictionary = _depot.kept(&"sort")
		kept["count"] = int(kept.get("count", 0)) + 1
		if kept.count == 1: Bus.trick.emit(&"depot_item", "ITEM: CAT", 100, statue.centre)
		built.emit()
		var scanner: Node = _depot.part(&"scanner")
		if scanner and scanner.has_method(&"say_on_screen"): scanner.say_on_screen("ITEM: CAT")
	elif elapsed >= 30.2:
		var t := elapsed - 30.2
		_peanut.position = statue.centre + Vector3(0.22 * sin(t * 5), maxf(0.026, 4.6 - 1.9 * t), 1.16)
		_peanut.rotation.z = t * 5.0
		if elapsed >= 34.0:
			_on = false
			_depot.pulse.release(&"statue")
			_depot.pulse.calm_down()


func _salvo() -> void:
	if _beat % 6 == 0:
		get_tree().call_group(&"depot_print", &"fire")
	if _beat == 4 or _beat == 24:
		var movers: Node = _depot.part(&"movers")
		if movers and movers.has_method(&"call_to"): movers.call_to(Depot.at(0, 0, 7.2), 8)
	var tube: Node = _depot.part(&"tube")
	if tube and tube.has_method(&"fire"): tube.fire(null)


func _swat(what: Node, _at: Vector3) -> void:
	if not _on and what and what.has_meta(&"statue") and int(what.get_meta(&"statue")) < 6:
		statue.push(World.cat.global_position)


func _touch() -> void:
	var cat := World.cat as Cat
	var d := cat.global_position - statue.centre
	if d.y > 0.35 or absf(d.x) > 1.12 or absf(d.z) > 0.68: return
	if cat.wish.dot(-d.normalized()) > 0.4: statue.push(cat.global_position)
