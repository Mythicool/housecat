extends Node3D
## Warm charging plates below the control room.

const ORDER := 70
const Depot := preload("res://src/depot/depot.gd")
const Steel := preload("res://src/depot/steel.gd")
var plates: Array[StaticBody3D] = []
var resting := 0.0
var gathered := 0
var _depot: Node3D
var _dim := false
var _fort := false
var _glow: ShaderMaterial


func build(depot: Node3D) -> void:
	_depot = depot
	var den: Node3D = depot.zone(&"den")
	var k := Kit.new()
	var rubber := Steel.rubber()
	var copper := Steel.paint(Color("a26630"))
	_glow = Steel.screen(Color("ffad48"), 1.6).duplicate() as ShaderMaterial
	for i in 12:
		var at := Depot.at((i % 6 - 2.5) * 1.16,0.022,-19.45 + (i / 6) * 1.53)
		k.slab(Vector3(1.04,0.04,1.22),0.08,at,rubber)
		k.slab(Vector3(0.97,0.02,1.14),0.06,at + Vector3.UP * 0.02,Steel.bare())
		for side: float in [-1.0,1.0]:
			k.box(Vector3(0.092,0.005,0.67), at + Vector3(0.27 * side,0.032,0), copper)
			k.box(Vector3(0.016,0.007,0.83), at + Vector3(0.433 * side,0.032,0), _glow)
		k.box(Vector3(0.15,0.008,0.035), at + Vector3(0,0.032,0.49), _glow)
		var plate := Kit.solid(den,Vector3(1.03,0.052,1.21),at,&"metal")
		plate.set_meta(&"warm", true)
		plates.append(plate)
		await depot.breath()
	k.build(den, "ChargingContacts")
	depot.light.fill(&"chargers", Depot.at(0,1.7,-18.5), Color("ffbc68"), 3.2, 5.6)


func sleep() -> void:
	if _dim:
		_depot.pulse.release(&"den")
		_depot.light.dim(1.0, 1.5)
		_depot.light.power(&"chargers", 1.0)
		_glow.set_shader_parameter("power", 1.6)
	_dim = false
	_fort = false
	resting = 0
	gathered = 0


func _physics_process(dt: float) -> void:
	if not _depot or not _depot.inside: return
	var cat := World.cat as Cat
	if cat.mode != Cat.Mode.GROUND or not plates.has(cat.floor_body) or cat.pose not in [&"loaf", &"curl", &"sleep", &"side"] or _depot.pulse.step == &"sort":
		if resting > 0.0: sleep()
		return
	resting += dt
	if resting < 8.0: return
	if not _dim:
		_dim = true
		_depot.pulse.hold(&"den", 0.4)
		_depot.light.dim(0.55, 1.8)
		_depot.voice("Good CAT", &"calm")
		Bus.trick.emit(&"depot_nap","Do not stack",20,cat.global_position)
		var arm: Node = _depot.part(&"arm")
		if arm and arm.has_method(&"lay_over") and arm.love >= 2: arm.lay_over(cat)
	var share := 0.75 + 0.25 * cos(resting * PI * 0.5)
	_depot.light.power(&"chargers",share * 1.5)
	_glow.set_shader_parameter("power",share * 2.1)
	if gathered < 6 and resting >= 8.0 + 1.6 * gathered:
		var movers: Node = _depot.part(&"movers")
		if movers and movers.has_method(&"call_to"):
			var where := cat.global_position + Vector3.FORWARD.rotated(Vector3.UP, gathered * PI / 3.0) * 1.13
			movers.call_to(where, 1)
		gathered += 1
	if not _fort and cat.pose == &"sleep":
		_fort = true
		var city: Node = _depot.part(&"city")
		if city and city.has_method(&"rebuild"): city.rebuild(&"fort")
