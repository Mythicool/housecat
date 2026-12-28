class_name StirLamps
extends RefCounted
## A lamp draws all its shadows again in every picture in which something moves within its reach, also behind a wall. One parcel that crept on the doormat made ten lamps draw 2300 things, and two of them could see it.
## So the shadow of a loose thing that moves is on a picture layer of its own, and only lamps that light one of these things have that layer: no wall in between, and not faint beside the strongest lamp there.
## Resting things outside a shared room shadow (RestingShadows) have separate layers for the original furnishings and for deliveries. A parcel arriving at the door cannot disturb the lamps of the original furnishings.
## Sun and moon have all three layers. The looks of the thing stay on the layer of the room, every lamp lights them as before. RoomShadows owns this and tells what moves.

const MOVES := 1 << 16
const LIES := 1 << 17
const STOCK := 1 << 14           ## the house's original loose things at rest
const FAINT := 0.02              ## less than this share of the strongest lamp at the place of the thing: nobody sees the shadow of a thing that moves
const HOLD := 1.0                ## seconds that a lamp stays with a moving thing after it has last lit it
const AGAIN := 0.1               ## seconds until the same moving thing is asked again

var things := {}                 ## Prop -> {layer, asked, lamps: {lamp -> when it last lit the thing}, at, size}
var _moving: Array[Prop] = []
var _stock := {}                 ## initial instance IDs, never keep deleted props alive
var _extras := {}                ## Prop -> shadows added after its shared room mesh was made
var _lamps := {}                 ## id -> [light, position, reach with shadows, visible]
var _dirty := 0                  ## layers whose lamp masks still need updating
var _turn := 0


## Nothing moves yet, so no lamp has the layers. Otherwise all of them would lose one, and draw again, in the picture in which the first thing moves.
func begin() -> void:
	# The original unbatched sleepers together reach almost every lamp. A
	# delivery must not inherit all those lamps on its first contact.
	_stock.clear()
	for p in Props.all:
		if is_instance_valid(p): _stock[p.get_instance_id()] = true
	_check_lamps()
	_give(MOVES)
	_give(LIES)
	_give(STOCK)


## It is awake. at_once: it has just begun to move.
func add(p: Prop, at_once := false) -> void: _note(p, MOVES, at_once)


## It lies still and throws a shadow of its own.
func lay(p: Prop) -> void: _note(p, STOCK if _stock.has(p.get_instance_id()) else LIES, false)


## An extra piece such as a parcel label has no slot in RestingShadows.
## Keep its exact mesh on the same shadow layer as its host from the first
## picture. Its colour still receives the full lighting of the room.
func attach(p: Prop, m: MeshInstance3D) -> void:
	m.layers = RoomShadows.BIT.get(p.room, 1)
	var s := MeshInstance3D.new()
	s.mesh = m.mesh
	s.visibility_range_end = m.visibility_range_end
	s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	s.layers = p._stirs if p._stirs else m.layers
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.add_child(s)
	_extras.get_or_add(p, []).append(s)
	s.tree_exiting.connect(func() -> void:
		_extras[p].erase(s)
		if _extras[p].is_empty(): _extras.erase(p), CONNECT_ONE_SHOT)


func _stir(p: Prop, layer: int) -> void:
	p.stir(layer)
	if not _extras.has(p): return
	for s: MeshInstance3D in _extras[p]:
		RoomShadows.to_layer(s, layer if layer else (s.get_parent() as MeshInstance3D).layers)


func _note(p: Prop, layer: int, at_once: bool) -> void:
	if not p._throws_now or p.is_broken or p.is_queued_for_deletion():
		remove(p)
		return
	if not things.has(p):
		things[p] = {"layer": 0, "asked": -INF, "lamps": {}}
		p.tree_exiting.connect(_forget.bind(p), CONNECT_ONE_SHOT)
	var t: Dictionary = things[p]
	var other: bool = t.layer != layer
	if other:
		_dirty |= t.layer
		if t.layer == MOVES: _moving.erase(p)
		if layer == MOVES:
			_moving.append(p)
			t.lamps.clear()      # HOLD applies only to lamps that saw it move
		t.layer = layer
		_stir(p, layer)
	if layer != MOVES:
		# RoomShadows also visits sleepers. A lost thing can come back elsewhere without waking up.
		var at := p.center()
		var size := p.look.box.size.length() * 0.5
		if not other and t.at == at and t.size == size: return
		t.at = at
		t.size = size
		t.asked = _now()
		t.lamps.clear()
		for id: StringName in World.light.lamps:
			var l: Dictionary = World.light.lamps[id]
			if l.light.shadow_enabled: _near(t, id, l.light.global_position, l.reach)
	else:
		if not (other or at_once) and _now() - t.asked < AGAIN: return
		_ask(p, t)
	_give(layer)


func remove(p: Prop) -> void:
	if not things.has(p): return
	p.tree_exiting.disconnect(_forget.bind(p))
	_forget(p)
	_stir(p, 0)


## Children have already left the tree here. Only the lamp masks need to change.
func _forget(p: Prop) -> void:
	var layer: int = things[p].layer
	_dirty |= layer
	if layer == MOVES: _moving.erase(p)
	things.erase(p)


## Everything is as if this did not exist, for comparison.
func clear() -> void:
	for p: Prop in things.keys(): remove(p)
	_lamps.clear()
	_dirty = 0
	for id: StringName in World.light.lamps: _put(World.light.lamps[id].light, MOVES | LIES | STOCK, true)


## One moving thing in every picture. A quiet room needs no rays.
func step() -> void:
	_check_lamps()
	if not _moving.is_empty():
		_turn = (_turn + 1) % _moving.size()
		var p := _moving[_turn]
		if p.rests(): lay(p)
		else: add(p)
	if _dirty & MOVES: _give(MOVES)
	if _dirty & LIES: _give(LIES)
	if _dirty & STOCK: _give(STOCK)


## These rays test walls (L_WORLD). Door leaves are on L_FURNITURE. RoomShadows handles their room bits.
## Keep the shadow ready even behind a shut door or for a lamp that VisibleRooms switches off.
## Only a changed bulb or reach needs a fresh test, and only for that lamp.
func _check_lamps() -> void:
	var lamps: Dictionary = World.light.lamps
	var ask_moving := false
	for id: StringName in lamps:
		var l: Dictionary = lamps[id]
		var light: Light3D = l.light
		var reach: float = l.reach if light.shadow_enabled else 0.0
		var at := light.global_position if reach > 0.0 else Vector3.ZERO
		if _lamps.has(id):
			var old: Array = _lamps[id]
			if old[0] == light and old[1] == at and old[2] == reach:
				if old[3] != light.visible:
					old[3] = light.visible
					if reach > 0.0: ask_moving = true
				continue
		_lamps[id] = [light, at, reach, light.visible]
		for t: Dictionary in things.values():
			t.lamps.erase(id)
			if t.layer != MOVES and reach > 0.0: _near(t, id, at, reach)
		_dirty |= MOVES | LIES | STOCK
		ask_moving = true
	if lamps.size() != _lamps.size():
		for id: StringName in _lamps.keys():
			if lamps.has(id): continue
			_lamps.erase(id)
			for t: Dictionary in things.values(): t.lamps.erase(id)
			ask_moving = true
	# A switch can change which lamp is strongest. Let moving things take their next turn without waiting.
	if ask_moving:
		for p in _moving: things[p].asked = -INF


static func _near(t: Dictionary, id: StringName, at: Vector3, reach: float) -> void:
	if maxf(at.distance_to(t.at) - t.size, 0.05) < reach and _sees(at, t.at, t.size): t.lamps[id] = t.asked


func _give(layer: int) -> void:
	_dirty &= ~layer
	var lit := {}
	if layer == MOVES:
		for p in _moving: lit.merge(things[p].lamps)
	else:
		for t: Dictionary in things.values(): if t.layer == layer: lit.merge(t.lamps)
	for id: StringName in World.light.lamps:
		var l: Light3D = World.light.lamps[id].light
		_put(l, layer, lit.has(id))


## Both masks: the first one says for whom a lamp draws again, the second one what it then draws.
static func _put(l: Light3D, layer: int, yes: bool) -> void:
	var lights: int = l.light_cull_mask | layer if yes else l.light_cull_mask & ~layer
	var throws: int = l.shadow_caster_mask | layer if yes else l.shadow_caster_mask & ~layer
	if l.light_cull_mask != lights: l.light_cull_mask = lights
	if l.shadow_caster_mask != throws: l.shadow_caster_mask = throws


## Only moving things need their lamps ranked by strength.
func _ask(p: Prop, t: Dictionary) -> void:
	var now := _now()
	t.asked = now
	for id: StringName in t.lamps.keys(): if now - t.lamps[id] > HOLD: t.lamps.erase(id)
	var at := p.center()
	var size := p.look.box.size.length() * 0.5
	var list := []
	for id: StringName in World.light.lamps:
		var l: Dictionary = World.light.lamps[id]
		var light: Light3D = l.light
		if not light.shadow_enabled or not light.visible: continue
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
		t.lamps[l[1]] = now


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
