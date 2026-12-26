class_name StirLamps
extends RefCounted
## A lamp draws all its shadows again in every picture in which something moves within its reach, also behind a wall. One parcel that crept on the doormat made ten lamps draw 2300 things, and two of them could see it.
## So the shadow of a loose thing that moves is on a picture layer of its own, and only lamps that light one of these things have that layer: no wall in between, and not faint beside the strongest lamp there.
## Sun, moon and all other lights have the layer always. The looks of the thing stay on the layer of the room, every lamp lights them as before. RoomShadows owns this and tells what moves.

const LAYER := 1 << 16
const FAINT := 0.02              ## less than this share of the strongest lamp at the place of the thing: nobody sees that shadow
const HOLD := 1.0                ## seconds that a lamp keeps the layer after it has last lit a moving thing
const AGAIN := 0.1               ## seconds until the same thing is asked again

var things := {}                 ## Prop -> when it was asked last
var _lit := {}                   ## lamp -> when it last lit one of them
var _turn := 0


## at_once: it has just begun to move.
func add(p: Prop, at_once := false) -> void:
	if not things.has(p):
		things[p] = -INF
		p.stir(LAYER)
	if not p._throws_now or not at_once and _now() - float(things[p]) < AGAIN: return          # awake, but its shadow is still that of the room
	_ask(p)
	_give()


func remove(p: Prop) -> void:
	if not things.erase(p): return
	p.stir(0)


## Everything is as if this did not exist, for comparison.
func clear() -> void:
	for p: Variant in things.keys():
		if is_instance_valid(p): remove(p)
	things.clear()
	for id: StringName in World.light.lamps: _put(World.light.lamps[id].light, true)


## One thing in every picture.
func step() -> void:
	if things.is_empty(): return
	_turn = (_turn + 1) % things.size()
	var p: Variant = things.keys()[_turn]
	if not is_instance_valid(p):
		things.erase(p)
		return
	if _now() - float(things[p]) < AGAIN: return
	if p._throws_now and p.is_visible_in_tree(): _ask(p)
	_give()


func _give() -> void:
	var now := _now()
	for id: StringName in World.light.lamps:
		var l: Light3D = World.light.lamps[id].light
		if l.visible and l.shadow_enabled: _put(l, now - float(_lit.get(id, -INF)) < HOLD)


## Both masks: the first one says for whom a lamp draws again, the second one what it then draws.
static func _put(l: Light3D, yes: bool) -> void:
	var lights: int = l.light_cull_mask | LAYER if yes else l.light_cull_mask & ~LAYER
	var throws: int = l.shadow_caster_mask | LAYER if yes else l.shadow_caster_mask & ~LAYER
	if l.light_cull_mask != lights: l.light_cull_mask = lights
	if l.shadow_caster_mask != throws: l.shadow_caster_mask = throws


## Notes all lamps that light this thing, the strongest first.
func _ask(p: Prop) -> void:
	var now := _now()
	things[p] = now
	var at := p.center()
	var size := p.look.box.size.length() * 0.5
	var list := []
	for id: StringName in World.light.lamps:
		var l: Dictionary = World.light.lamps[id]
		var light: Light3D = l.light
		if not light.visible or not light.shadow_enabled: continue
		var d := maxf(light.global_position.distance_to(at) - size, 0.05)
		if d >= l.reach: continue
		var edge := 1.0 - pow(d / l.reach, 4.0)
		list.append([light.light_energy * edge * edge / (d * d), id, light.global_position])
	list.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
	var best := 0.0
	for l: Array in list:
		if l[0] < best * FAINT: return
		if not _sees(l[2], at, size): continue
		best = maxf(best, l[0])
		_lit[l[1]] = now


static func _sees(lamp: Vector3, at: Vector3, size: float) -> bool:
	var aside := (lamp - at).cross(Vector3.UP).normalized() * size
	for off: Vector3 in [Vector3.ZERO, Vector3.UP * size, aside, -aside]: if _clear(lamp, at + off, size): return true
	return false


## No wall in between. Light goes through the panes of the windows, and what is close to the lamp is the lamp itself.
static func _clear(from: Vector3, to: Vector3, size: float) -> bool:
	var without: Array[RID] = []
	for i in 4:
		var hit := World.ray(from, to, World.L_WORLD, without)
		if hit.is_empty() or (hit.position as Vector3).distance_to(to) < size + 0.03: return true
		if World.surface(hit.collider) != &"glass" and (hit.position as Vector3).distance_to(from) > 0.4: return false
		without.append(hit.rid)
	return true


static func _now() -> float: return Time.get_ticks_msec() / 1000.0
