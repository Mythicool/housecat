class_name MoverLamps
extends Node
## A lamp draws all its shadows again as soon as something moves in its light, and a cat never stands still: eleven lamps cost 4800 draws in every picture.
## So the cat and the human are on layers of their own. Only the strongest lamps around them (KEEP) throw their shadow.
## Every other lamp has a twin without shadows that lights only this one mover, and rays dim the twin when furniture stands in between.
## A lamp that gives a mover up must not have it in its shadows any more either: they are only drawn again when something else moves, and until then the shape of the mover would stay on the wall.
## A lamp that is weak beside the light of the room, or that cannot see the mover at all, never throws its shadow: nobody would see it, but all things around the lamp would be drawn again.
## Use: MoverLamps.add(root of the looks, World.SEE_CAT, height of the middle)

const KEEP := [1, 1, 2, 3]       ## by quality
const WEAK := 0.02               ## a lamp with less than this share of the strongest one is not worth a twin
const FAINT := 0.06              ## a shadow is only worth it when the lamp gives this share of the light at the place of the mover
const SHARED := 1.5              ## a lamp that already draws its shadows for somebody else costs nothing more, so it is taken before one that is a little stronger
const HOLD := 0.6                ## seconds that a lamp counts as clear after the last ray got through

var on := true
var movers: Array[Dictionary] = []         ## {root, bit, mid, own: ids of lamps with shadow, twins: id -> {light, clear}, next}
var _age := 0.0
var _lamps := {}                ## id -> [visible light, position, reach, energy, colour]
var _doors := {}
var _keep := 0
var _changed := 0               ## layers whose owners changed this picture


static func add(root: Node3D, bit: int, mid: float) -> void:
	var me := World.light.get_node_or_null("MoverLamps") as MoverLamps if World.light else null
	if me == null: return
	me.movers.append({"root": root, "bit": bit, "mid": mid, "own": {}, "twins": {}, "next": 0, "sight": {}, "bright": 0.0,
			"wait": 0.0, "since": 0.0, "pose": null, "moving": false, "dirty": true, "fading": false})
	me._changed |= bit
	join(root, bit)


## Something that a mover holds without being part of its body (wand, broom, shovel). On the layer of the room it would make every lamp in reach draw everything again in every picture.
static func join(what: Node, bit: int) -> void:
	for g: Node in [what] + what.find_children("*", "VisualInstance3D", true, false):
		if g is VisualInstance3D and not g is Light3D: RoomShadows.to_layer(g, bit)


func _ready() -> void:
	name = "MoverLamps"
	process_priority = 95


func _process(delta: float) -> void:
	if movers.is_empty(): return
	_age += delta
	var layers := _age > 2.0     # hair, cups in the hand and other late pieces
	if layers: _age = 0.0
	var awake := false
	for i in range(movers.size() - 1, -1, -1):
		if not is_instance_valid(movers[i].root):
			_forget(i)
			continue
		var m := movers[i]
		if (m.root as Node3D).is_visible_in_tree():
			awake = true
			if layers or m.pose == null: join(m.root, m.bit)
		elif m.pose != null:
			m.pose = null
			m.moving = false
			m.since = 0.0
			m.own.clear()
			for t: Dictionary in m.twins.values():
				t.light.visible = false
				t.clear = 0.0
			_changed |= m.bit
	if awake: _poll()
	for i in range(movers.size() - 1, -1, -1):
		var m := movers[i]
		var root := m.root as Node3D
		if not root.is_visible_in_tree(): continue
		var pose := root.global_transform
		var moved: bool = m.pose != null and pose != m.pose
		m.wait -= delta
		if not moved and not m.moving and not m.dirty and not m.fading and m.pose != null and m.wait > 0.0: continue
		m.since += delta
		if m.moving and not m.dirty and (Engine.get_process_frames() + i) % 2: continue       # cat and human take turns
		# Check every ray on waking and at the final pose. At rest the slow brightness check also catches furniture moving across a ray.
		if m.pose == null or (moved and not m.moving): _changed |= m.bit
		if m.pose == null or moved != m.moving or (not moved and m.wait <= 0.0):
			m.sight.clear()
			m.wait = 0.0
		m.pose = pose
		m.moving = moved
		m.dirty = false
		m.fading = false
		_choose(m, m.since)
		m.since = 0.0
	if _changed:
		_masks(_changed)
		_changed = 0


## Once for all movers. The fire flickers every picture, but cannot wake the robot in its dock.
func _poll() -> void:
	var doors := {}
	if World.house:
		for door: Door in World.house.doors.values(): doors[door] = door.global_transform
	var keep: int = KEEP[clampi(int(Cfg.v("video/quality")), 0, 3)] if on else -1
	var door_moved := doors != _doors
	var refresh := _keep != keep
	_doors = doors
	_keep = keep
	var lamps := {}
	for id: StringName in World.light.lamps:
		var l: Dictionary = World.light.lamps[id]
		if not is_instance_valid(l.light): continue
		var light: Light3D = l.light
		if not light.is_visible_in_tree(): continue
		var at := light.global_position
		var sample := [light, at, l.reach, light.light_energy, light.light_color]
		lamps[id] = sample
		if not _lamps.has(id) or _lamps[id][0] != light:
			refresh = true
			for m in movers: _changed |= m.bit
		elif sample != _lamps[id]:
			for m in movers:
				if m.pose == null: continue
				var pos: Vector3 = m.pose.origin + Vector3.UP * m.mid
				if not m.sight.has(id) and pos.distance_squared_to(at) >= l.reach * l.reach: continue
				if at != _lamps[id][1]: m.sight.erase(id)
				if not m.moving: m.dirty = true
	for id: StringName in _lamps:
		if lamps.has(id) and lamps[id][0] == _lamps[id][0]: continue
		refresh = true
		var old: Variant = _lamps[id][0]
		for m in movers:
			if is_instance_valid(old):
				old.light_cull_mask &= ~m.bit
				old.shadow_caster_mask &= ~m.bit
			if m.twins.has(id):
				m.twins[id].light.visible = false
				m.twins[id].light.queue_free()
				m.twins.erase(id)
	_lamps = lamps
	if refresh or door_moved:
		for m in movers:
			if m.pose == null or (m.moving and not refresh): continue
			m.sight.clear()
			m.dirty = true
			if refresh: m.wait = 0.0


func _choose(m: Dictionary, delta: float) -> void:
	var at: Vector3 = (m.root as Node3D).global_position + Vector3.UP * m.mid
	if m.wait <= 0.0:            # it adds up a whole room, twice a second is enough
		m.wait = 0.5
		m.bright = maxf(World.light.bounce.brightness(at, Vector3.DOWN), 0.0)
	var list := []
	var best := 0.0
	for id: StringName in _lamps:
		var sample: Array = _lamps[id]
		var light: Light3D = sample[0]
		var power := 0.0
		if light is OmniLight3D:
			var d := at.distance_to(sample[1])
			var edge := maxf(1.0 - pow(d / sample[2], 4.0), 0.0)
			power = sample[3] * edge * edge / maxf(d * d, 0.04)
		if power <= 0.0 and (on or light is OmniLight3D):
			m.sight.erase(id)
			if m.twins.has(id): _twin(m, id, null, false, delta)
			continue
		if power > 0.0 and (not m.sight.has(id) or m.moving and (list.size() == m.next or list.size() == m.next + 1)): _peer(m, id, at, sample[1])
		elif m.moving: m.sight[id] = m.sight.get(id, 0.0) - delta
		best = maxf(best, power)
		var worth: bool = power > FAINT * m.bright * (0.7 if m.own.has(id) else 1.0) and m.sight[id] > 0.0 or not on
		var liked := 1.35 if m.own.has(id) else 1.0               # the present choice wins a draw
		if movers.any(func(o: Dictionary) -> bool: return not is_same(o, m) and o.own.has(id)): liked *= SHARED
		list.append([power * liked if worth else 0.0, id, power])
	list.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
	var before: Dictionary = m.own
	m.own = {}
	for i in list.size():
		var id: StringName = list[i][1]
		var power: float = list[i][2]
		var light: Light3D = _lamps[id][0]
		var own: bool = not on or i < _keep and list[i][0] > 0.0
		if own: m.own[id] = true
		_twin(m, id, light as OmniLight3D, not own and power > best * WEAK, delta)
	if before != m.own: _changed |= m.bit
	m.next = (m.next + 2) % maxi(list.size(), 1)


## The cat and garden mice share a layer. Even a sleeping neighbour must give up its twin when another takes the real lamp, and get it back on release.
func _masks(bits: int) -> void:
	var owners := {}
	for m in movers:
		if not (m.bit & bits): continue
		for id: StringName in m.own: owners[id] = owners.get(id, 0) | m.bit
	for id: StringName in World.light.lamps:
		if not is_instance_valid(World.light.lamps[id].light): continue
		var light: Light3D = World.light.lamps[id].light
		var owned: int = owners.get(id, 0)
		var mask := (light.light_cull_mask & ~bits) | owned
		if mask != light.light_cull_mask: light.light_cull_mask = mask
		mask = (light.shadow_caster_mask & ~bits) | owned
		if mask != light.shadow_caster_mask: light.shadow_caster_mask = mask
	for m in movers:
		if not (m.bit & bits): continue
		for id: StringName in m.twins:
			var t: Dictionary = m.twins[id]
			t.light.visible = t.clear > 0.01 and not (owners.get(id, 0) & m.bit)


## Can the lamp see any part of the mover? Five rays, two lamps every second picture: all of them have their turn before HOLD is over.
func _peer(m: Dictionary, id: StringName, at: Vector3, lamp: Vector3) -> void:
	var space := get_viewport().world_3d.direct_space_state
	var aside := (lamp - at).cross(Vector3.UP).normalized() * 0.2
	for off: Vector3 in [Vector3.ZERO, Vector3.UP * m.mid * 0.8, Vector3.DOWN * m.mid * 0.7, aside, -aside]:
		var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(lamp, at + off, World.L_WORLD | World.L_FURNITURE))
		if hit.is_empty() or (hit.position as Vector3).distance_to(lamp) < 0.4:           # the shade of the lamp itself does not count
			m.sight[id] = HOLD
			return
	m.sight[id] = minf(m.sight.get(id, 0.0), 0.0)


func _twin(m: Dictionary, id: StringName, light: OmniLight3D, yes: bool, delta: float) -> void:
	var t: Dictionary = m.twins.get(id, {})
	if not yes:
		if not t.is_empty():
			t.light.visible = false
			t.clear = 0.0
		return
	if t.is_empty():
		var o := OmniLight3D.new()
		o.visible = false       # no previous light to fade from if a door just blocked a shadow lamp
		o.shadow_enabled = false
		o.omni_attenuation = light.omni_attenuation
		o.omni_range = light.omni_range
		o.light_specular = light.light_specular
		o.light_volumetric_fog_energy = 0.0
		o.light_cull_mask = m.bit
		add_child(o)
		t = {"light": o, "clear": 1.0}
		m.twins[id] = t
	var o: OmniLight3D = t.light
	o.global_position = light.global_position
	o.light_color = light.light_color
	var want := 1.0 if m.sight[id] > 0.0 else 0.0
	t.clear = move_toward(t.clear, want, delta * 3.0) if o.visible else want
	o.light_energy = light.light_energy * t.clear
	o.visible = t.clear > 0.01 and not (light.light_cull_mask & m.bit)
	if o.visible and t.clear != want: m.fading = true


func _forget(i: int) -> void:
	var m := movers[i]
	for t: Dictionary in m.twins.values():
		t.light.visible = false
		t.light.queue_free()
	movers.remove_at(i)
	_masks(m.bit)
	_changed &= ~m.bit
